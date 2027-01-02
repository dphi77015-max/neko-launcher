#import "Minevex.h"
#import "utils.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
// MARK: - Preflight

@implementation MVPreflight

+ (NSString *)resolveVersionId:(NSString *)versionId {
    if (versionId.length == 0) versionId = MVVersionIdForProfile();
    if ([versionId isEqualToString:@"latest-release"]) {
        versionId = getPrefObject(@"internal.latest_version.release") ?: versionId;
    } else if ([versionId isEqualToString:@"latest-snapshot"]) {
        versionId = getPrefObject(@"internal.latest_version.snapshot") ?: versionId;
    }
    return versionId;
}

+ (NSDictionary *)versionJSONForId:(NSString *)versionId {
    NSString *path = [NSString stringWithFormat:@"%@/versions/%@/%@.json", MVGameDir(), versionId, versionId];
    NSMutableDictionary *json = parseJSONFromFile(path);
    if (json[@"NSErrorObject"]) return nil;
    return json;
}

+ (int)requiredJavaMajorForVersion:(NSString *)versionId {
    versionId = [self resolveVersionId:versionId];
    NSDictionary *json = [self versionJSONForId:versionId];
    NSNumber *major = json[@"javaVersion"][@"majorVersion"];
    if (major) return MAX(8, major.intValue);
    NSString *lower = versionId.lowercaseString;
    if ([lower hasPrefix:@"26"] || [lower hasPrefix:@"latest"] || [lower containsString:@"26."]) return 25;
    NSDictionary *gameJson = json;
    if (json[@"inheritsFrom"]) gameJson = [self versionJSONForId:json[@"inheritsFrom"]] ?: json;
    NSString *gameVersion = gameJson[@"id"] ?: versionId;
    if ([gameVersion hasPrefix:@"26."]) return 25;
    if ([gameVersion hasPrefix:@"1.21"] || [gameVersion hasPrefix:@"1.20.5"] || [gameVersion hasPrefix:@"1.20.6"]) return 21;
    if ([gameVersion hasPrefix:@"1.17"]) return 17;
    return 8;
}

+ (NSArray<NSString *> *)issueListForVersion:(NSString *)versionId needsRepair:(BOOL *)outNeedsRepair {
    NSMutableArray<NSString *> *issues = [NSMutableArray new];
    BOOL needsRepair = NO;
    versionId = [self resolveVersionId:versionId];
    NSString *gameDir = MVGameDir();
    NSString *versionDir = [gameDir stringByAppendingPathComponent:[@"versions/" stringByAppendingString:versionId]];
    NSDictionary *json = [self versionJSONForId:versionId];
    if (!json) {
        [issues addObject:[NSString stringWithFormat:@"Missing version.json for %@", versionId]];
        needsRepair = YES;
        if (outNeedsRepair) *outNeedsRepair = YES;
        return issues;
    }
    NSString *inherits = json[@"inheritsFrom"];
    NSString *jarVersionId = inherits.length > 0 ? inherits : versionId;
    NSString *jarPath = [NSString stringWithFormat:@"%@/versions/%@/%@.jar", gameDir, jarVersionId, jarVersionId];
    if (![NSFileManager.defaultManager fileExistsAtPath:jarPath]) {
        [issues addObject:[NSString stringWithFormat:@"Missing client.jar (%@)", jarVersionId]];
        needsRepair = YES;
    }
    NSDictionary *baseJson = json;
    if (inherits.length > 0) {
        NSDictionary *inheritedJson = [self versionJSONForId:inherits];
        if (!inheritedJson) {
            [issues addObject:[NSString stringWithFormat:@"Missing base version %@.json", inherits]];
            needsRepair = YES;
        } else {
            baseJson = inheritedJson;
        }
    }
    // Libraries listed by the version json.
    NSArray *libraries = baseJson[@"libraries"];
    if ([libraries isKindOfClass:NSArray.class] && libraries.count > 0) {
        NSInteger missing = 0;
        NSString *sample = nil;
        for (NSDictionary *library in libraries) {
            if (![library isKindOfClass:NSDictionary.class]) continue;
            if (library[@"natives"] != nil || library[@"downloads"][@"classifiers"] != nil) continue;
            NSString *name = library[@"name"];
            NSString *artifactPath = library[@"downloads"][@"artifact"][@"path"];
            if (artifactPath.length == 0 && [name isKindOfClass:NSString.class]) {
                NSArray *parts = [name componentsSeparatedByString:@":"];
                if (parts.count >= 3) {
                    artifactPath = [NSString stringWithFormat:@"%@/%@/%@/%@-%@.jar",
                        [parts[0] stringByReplacingOccurrencesOfString:@"." withString:@"/"], parts[1], parts[2], parts[1], parts[2]];
                }
            }
            if (artifactPath.length == 0) continue;
            if ([artifactPath hasPrefix:@"org/lwjgl"]) continue;
            NSString *full = [gameDir stringByAppendingPathComponent:[@"libraries/" stringByAppendingString:artifactPath]];
            if (![NSFileManager.defaultManager fileExistsAtPath:full]) {
                missing++;
                if (!sample) sample = artifactPath.lastPathComponent;
            }
        }
        if (missing > 0) {
            [issues addObject:[NSString stringWithFormat:@"Missing %ld librar%@ (e.g. %@)", (long)missing, missing == 1 ? @"y" : @"ies", sample ?: @"?"]];
            needsRepair = YES;
        }
    }
    // Natives: legacy versions ship a natives folder; all versions need bundled LWJGL natives.
    if (json[@"natives"] != nil) {
        NSString *nativesDir = [versionDir stringByAppendingPathComponent:@"natives"];
        NSArray *nativeFiles = [NSFileManager.defaultManager contentsOfDirectoryAtPath:nativesDir error:nil];
        if (nativeFiles.count == 0) {
            [issues addObject:@"Missing natives folder"];
            needsRepair = YES;
        }
    }
    NSString *androidLib = [[NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"Frameworks"] stringByAppendingPathComponent:@"libmobileglues.dylib"];
    if (![NSFileManager.defaultManager fileExistsAtPath:androidLib]) {
        [issues addObject:@"Missing native renderer libmobileglues.dylib"];
    }
    // Assets.
    NSDictionary *assetIndex = baseJson[@"assetIndex"] ?: json[@"assetIndex"];
    NSString *assetId = assetIndex[@"id"];
    if (assetId.length > 0) {
        NSString *assetPath = [NSString stringWithFormat:@"%@/assets/indexes/%@.json", gameDir, assetId];
        if (![NSFileManager.defaultManager fileExistsAtPath:assetPath]) {
            [issues addObject:[NSString stringWithFormat:@"Missing assets index %@.json", assetId]];
            needsRepair = YES;
        }
    }
    // Write permission on game directory.
    NSString *probe = [gameDir stringByAppendingPathComponent:@".minevex_write_test"];
    BOOL writable = [[@"ok" dataUsingEncoding:NSUTF8StringEncoding] writeToFile:probe atomically:YES];
    [NSFileManager.defaultManager removeItemAtPath:probe error:nil];
    if (!writable) {
        [issues addObject:@"Game directory is not writable (permissions)"];
    }
    // Stale lock files.
    for (NSString *dir in @[gameDir, versionDir]) {
        for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil]) {
            if ([name hasSuffix:@".lock"] || [name hasSuffix:@".pid"] || [name isEqualToString:@"session.lock"]) {
                [NSFileManager.defaultManager removeItemAtPath:[dir stringByAppendingPathComponent:name] error:nil];
            }
        }
    }
    if (outNeedsRepair) *outNeedsRepair = needsRepair;
    return issues;
}

+ (NSDictionary *)runWithProgress:(void (^)(NSString *))progress {
    void (^report)(NSString *) = ^(NSString *text) {
        if (progress) {
            dispatch_async(dispatch_get_main_queue(), ^{ progress(text); });
        }
    };
    NSString *versionId = [self resolveVersionId:nil];
    int javaMajor = [self requiredJavaMajorForVersion:versionId];
    report([NSString stringWithFormat:@"Preflight: Java %d + files for %@", javaMajor, versionId]);

    BOOL needsRepair = NO;
    NSMutableArray<NSString *> *issues = [[self issueListForVersion:versionId needsRepair:&needsRepair] mutableCopy];

    NSString *defaultJRETag = javaMajor <= 8 ? @"1_16_5_older" : @"1_17_newer";
    NSString *javaHome = getSelectedJavaHome(defaultJRETag, javaMajor);
    if (javaHome.length == 0) {
        [issues addObject:[NSString stringWithFormat:@"Java %d runtime not found or invalid", javaMajor]];
    } else {
        NSString *jli = [javaHome stringByAppendingPathComponent:@"lib/libjli.dylib"];
        NSString *jli8 = [javaHome stringByAppendingPathComponent:@"lib/jli/libjli.dylib"];
        if (![NSFileManager.defaultManager fileExistsAtPath:jli] && ![NSFileManager.defaultManager fileExistsAtPath:jli8]) {
            [issues addObject:[NSString stringWithFormat:@"Java runtime at %@ has no libjli", javaHome.lastPathComponent]];
        }
    }

    // Clamp RAM to a safe window for this device.
    long long physicalMB = (long long)(NSProcessInfo.processInfo.physicalMemory >> 20);
    NSInteger maxRAM = (NSInteger)MAX(512, physicalMB * 45 / 100);
    NSInteger minRAM = 256;
    if (!getPrefBool(@"java.auto_ram")) {
        NSInteger allocated = getPrefInt(@"java.allocated_memory");
        NSInteger clamped = MAX(minRAM, MIN(maxRAM, allocated));
        if (clamped != allocated) {
            setPrefInt(@"java.allocated_memory", clamped);
            report([NSString stringWithFormat:@"RAM clamped %ld MB -> %ld MB", (long)allocated, (long)clamped]);
        }
    }

    return @{
        @"ok": @(issues.count == 0),
        @"issues": issues,
        @"needsRepair": @(needsRepair),
        @"versionId": versionId,
        @"javaHome": javaHome ?: @"",
        @"javaMajor": @(javaMajor)
    };
}

+ (NSArray<NSString *> *)applySafeModeIsolation {
    NSMutableArray<NSString *> *moved = [NSMutableArray new];
    NSString *profile = MVProfileDir();
    NSArray<NSString *> *targets = @[
        [profile stringByAppendingPathComponent:@"mods"],
        [profile stringByAppendingPathComponent:@"shaderpacks"]
    ];
    for (NSString *dir in targets) {
        for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil]) {
            if ([name hasSuffix:@".disabled"]) continue;
            BOOL isJar = [name hasSuffix:@".jar"];
            BOOL isZip = [name hasSuffix:@".zip"] && [dir hasSuffix:@"shaderpacks"];
            if (!isJar && !isZip) continue;
            NSString *src = [dir stringByAppendingPathComponent:name];
            NSString *dst = [dir stringByAppendingPathComponent:[name stringByAppendingString:@".disabled"]];
            if ([NSFileManager.defaultManager moveItemAtPath:src toPath:dst error:nil]) {
                [moved addObject:dst];
            }
        }
    }
    NSString *record = [MVHomeDir() stringByAppendingPathComponent:@"safe_mode_isolated.json"];
    NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"files": moved, @"at": [NSISO8601DateFormatter.new stringFromDate:NSDate.date]} options:NSJSONWritingPrettyPrinted error:nil];
    [data writeToFile:record atomically:YES];
        return moved;
}

+ (NSInteger)restoreSafeModeIsolation {
    NSString *record = [MVHomeDir() stringByAppendingPathComponent:@"safe_mode_isolated.json"];
    NSMutableDictionary *parsed = parseJSONFromFile(record);
    NSDictionary *data = ([parsed isKindOfClass:NSDictionary.class] && parsed[@"NSErrorObject"] == nil) ? parsed : @{};
    NSArray *files = [data[@"files"] isKindOfClass:NSArray.class] ? data[@"files"] : @[];
    NSInteger restored = 0;
    for (NSString *path in files) {
        if (![path isKindOfClass:NSString.class] || ![path hasSuffix:@".disabled"]) continue;
        NSString *dst = [path stringByDeletingPathExtension];
        if ([NSFileManager.defaultManager moveItemAtPath:path toPath:dst error:nil]) restored++;
    }
    if (restored > 0) {
        [NSFileManager.defaultManager removeItemAtPath:record error:nil];
            }
    return restored;
}

@end

// MARK: - Crash parser

@implementation MVCrashParser

+ (NSString *)maskedText:(NSString *)text {
    if (text.length == 0) return @"";
    NSMutableString *out = [text mutableCopy];
    NSArray<NSArray<NSString *> *> *patterns = @[
        @[@"(?i)(\"?(?:accessToken|refreshToken|clientToken|sessionId|session|token|password|authorization|profileId|xuid)\"?\\s*[:=]\\s*\"?)([^\"\\s,}]+)", @"$1<masked>"],
        @[@"(?i)(Bearer\\s+)([A-Za-z0-9._\\-]+)", @"$1<masked>"],
        @[@"(?i)(\\(Session ID is )([^)]+)", @"$1<censored>"],
        @[@"(?i)(--accessToken\\s+)(\\S+)", @"$1<masked>"],
        @[@"(?i)(--uuid\\s+)(\\S+)", @"$1<masked>"]
    ];
    for (NSArray<NSString *> *entry in patterns) {
        NSError *regexError = nil;
        NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:entry[0] options:0 error:&regexError];
        if (!regex) continue;
        [regex replaceMatchesInString:out options:0 range:NSMakeRange(0, out.length) withTemplate:entry[1]];
    }
    return out;
}

+ (NSArray<NSString *> *)errorLinesFromLog:(NSString *)log limit:(NSInteger)limit {
    NSArray<NSString *> *lines = [log componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
    NSMutableArray<NSString *> *hits = [NSMutableArray new];
    for (NSString *line in lines) {
        NSString *lower = line.lowercaseString;
        if ([lower containsString:@"exception"] || [lower containsString:@"error"] || [lower containsString:@"fatal"] ||
            [lower containsString:@"crash"] || [lower containsString:@"exit code"] || [lower containsString:@"sigsegv"] ||
            [lower containsString:@"sigabrt"] || [lower containsString:@"shader"] || [lower containsString:@"glfw"] ||
            [lower containsString:@"natives"] || [lower containsString:@"unsatisfiedlink"]) {
            [hits addObject:line];
            if (limit > 0 && (NSInteger)hits.count >= limit) break;
        }
    }
    return hits;
}

+ (NSDictionary *)classifyLog:(NSString *)log exitCode:(int)code {
    NSString *lower = log.lowercaseString ?: @"";
    NSString *category = @"renderer_shader";
    NSString *reason = @"Renderer or shader pipeline failed before the game window opened.";
    NSString *actionTitle = @"Launch Safe Mode";

    BOOL javaRuntime = [lower containsString:@"unsupportedclassversionerror"] || [lower containsString:@"could not reserve enough space"] ||
        [lower containsString:@"cannot allocate memory"] || [lower containsString:@"outofmemoryerror"] ||
        [lower containsString:@"classformaterror"] || [lower containsString:@"invalid maximum heap size"] ||
        [lower containsString:@"could not create the java virtual machine"];
    BOOL corrupt = [lower containsString:@"zipexception"] || [lower containsString:@"invalid entry crc"] ||
        [lower containsString:@"invalid or corrupt jarfile"] || [lower containsString:@"nosuchfileexception"] ||
        [lower containsString:@"filenotfoundexception"] || [lower containsString:@"error downloading"] ||
        [lower containsString:@"classnotfoundexception"] || [lower containsString:@"corrupt"];
    BOOL natives = [lower containsString:@"unsatisfiedlinkerror"] || [lower containsString:@"libglfw"] ||
        [lower containsString:@"natives"] || [lower containsString:@"lwjgl"] && [lower containsString:@"failed to load"];
    BOOL shader = [lower containsString:@"gl error"] || [lower containsString:@"shader"] || [lower containsString:@"egl_bad"] ||
        [lower containsString:@"vulkan"] || [lower containsString:@"vkcreate"] || [lower containsString:@"mobileglues"] ||
        [lower containsString:@"opengl"] || [lower containsString:@"sigsegv"] || [lower containsString:@"sigabrt"] ||
        [lower containsString:@"native crash"];
    BOOL modConflict = [lower containsString:@"mixin"] || [lower containsString:@"modresolution"] ||
        [lower containsString:@"incompatible mod"] || [lower containsString:@"missing dependencies"] ||
        [lower containsString:@"duplicate mod"] || [lower containsString:@"mod loading"] || [lower containsString:@"fabric-loader"];
    BOOL permissions = [lower containsString:@"permission denied"] || [lower containsString:@"operation not permitted"] ||
        [lower containsString:@"resource temporarily unavailable"] || [lower containsString:@"lock"] && [lower containsString:@"failed"];

    if (javaRuntime) {
        category = @"java_runtime";
        reason = @"Java runtime rejected the launch (wrong version or insufficient memory).";
        actionTitle = @"Switch Java 25";
    } else if (corrupt) {
        category = @"corrupt_download";
        reason = @"Missing or corrupt game files were found during startup.";
        actionTitle = @"Repair Files";
    } else if (natives) {
        category = @"natives_lwjgl";
        reason = @"LWJGL/GLFW native library failed to load.";
        actionTitle = @"Repair Files";
    } else if (shader) {
        category = @"renderer_shader";
        reason = @"Renderer hit a shader/GL failure (black screen or driver reset).";
        actionTitle = @"Launch Safe Mode";
    } else if (modConflict) {
        category = @"mod_conflict";
        reason = @"A mod or shader conflicts with this Minecraft version.";
        actionTitle = @"Launch Safe Mode";
    } else if (permissions) {
        category = @"permissions_lock";
        reason = @"File permission or stale lock blocked the launch.";
        actionTitle = @"Repair Files";
    } else if (code == -3) {
        category = @"renderer_shader";
        reason = @"Process exited with code -3. Likely JVM abort from renderer/native failure.";
        actionTitle = @"Launch Safe Mode";
    } else {
        reason = [NSString stringWithFormat:@"Process exited with code %d.", code];
    }
    return @{
        @"exitCode": @(code),
        @"category": category,
        @"reason": reason,
        @"action": actionTitle,
        @"errorLines": [self errorLinesFromLog:log limit:20]
    };
}

+ (NSString *)latestLogText {
    NSMutableString *all = [NSMutableString new];
    NSArray<NSString *> *paths = @[
        [MVHomeDir() stringByAppendingPathComponent:@"latestlog.txt"],
        [MVProfileDir() stringByAppendingPathComponent:@"logs/latest.log"]
    ];
    for (NSString *path in paths) {
        NSData *data = [NSData dataWithContentsOfFile:path];
        if (data.length == 0) continue;
        NSUInteger maxBytes = 512 * 1024;
        if (data.length > maxBytes) data = [data subdataWithRange:NSMakeRange(data.length - maxBytes, maxBytes)];
        NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        if (text.length == 0) text = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
        if (text.length > 0) {
            [all appendFormat:@"===== %@ =====\n%@\n", path.lastPathComponent, text];
        }
    }
    return all;
}

+ (NSString *)diagnosticReportWithExitCode:(int)code {
    NSString *raw = [self latestLogText];
    NSDictionary *info = [self classifyLog:raw exitCode:code];
    NSMutableString *report = [NSMutableString new];
    [report appendFormat:@"Neko Launcher diagnostic report\n"];
    [report appendFormat:@"Generated: %@\n", [NSISO8601DateFormatter.new stringFromDate:NSDate.date]];
    [report appendFormat:@"Exit code: %d\nCategory: %@\nReason: %@\nSuggested action: %@\n", code, info[@"category"], info[@"reason"], info[@"action"]];
    [report appendFormat:@"Version: %@ | Loader: %@ | Java major: %d\n", MVVersionIdForProfile(), MVLoaderForProfile(), [MVPreflight requiredJavaMajorForVersion:nil]];
    [report appendFormat:@"Profile: %@\n\nRecent error lines:\n", PLProfiles.current.selectedProfileName ?: @"?"];
    for (NSString *line in info[@"errorLines"]) {
        [report appendFormat:@"%@\n", line];
    }
    [report appendFormat:@"\n===== Masked log tail =====\n"];
    NSArray<NSString *> *lines = [raw componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
    NSUInteger start = lines.count > 200 ? lines.count - 200 : 0;
    for (NSUInteger i = start; i < lines.count; i++) {
        [report appendFormat:@"%@\n", lines[i]];
    }
    return [self maskedText:report];
}

+ (void)presentCrashAlertForCode:(int)code info:(NSDictionary *)info {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *window = UIApplication.sharedApplication.windows.firstObject;
        UIViewController *top = window.rootViewController;
        while (top.presentedViewController) top = top.presentedViewController;
        if (!top) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"Crash detected · exit code %d", code]
            message:[NSString stringWithFormat:@"%@\nCategory: %@\n\nChoose a recovery action.", info[@"reason"], info[@"category"]]
            preferredStyle:UIAlertControllerStyleAlert];
        NSString *versionId = MVVersionIdForProfile();
        [alert addAction:[UIAlertAction actionWithTitle:@"Repair Files" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            dispatch_async(dispatch_get_global_queue(0, 0), ^{
                [MVVersionsManager repairVersion:versionId completion:^(BOOL ok, NSString *message) {
                    [MVTheme toast:message inView:window.rootViewController.view];
                }];
            });
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Switch Java 25" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            NSString *java25 = [NSString stringWithFormat:@"%@/java_runtimes/java-25-openjdk", NSBundle.mainBundle.bundlePath];
            if ([NSFileManager.defaultManager fileExistsAtPath:[java25 stringByAppendingPathComponent:@"release"]]) {
                setPrefObject(@"java.custom_java_home", java25);
                [MVTheme toast:@"Java runtime switched to bundled Java 25" inView:window.rootViewController.view];
            } else {
                setPrefObject(@"java.custom_java_home", @"");
                NSDictionary *homes = getPrefObject(@"java.java_homes");
                if ([homes isKindOfClass:NSDictionary.class] && homes[@"25"]) {
                    NSMutableDictionary *updated = [homes mutableCopy];
                    NSMutableDictionary *selected = [updated[@"0"] mutableCopy];
                    selected[@"1_17_newer"] = @"25";
                    updated[@"0"] = selected;
                    setPrefObject(@"java.java_homes", updated);
                    [MVTheme toast:@"Java 25 selected for newer versions" inView:window.rootViewController.view];
                } else {
                    [MVTheme toast:@"Java 25 is not installed. Open Versions > Install Java." inView:window.rootViewController.view];
                }
            }
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Reset JVM Args" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            setPrefObject(@"java.java_args", @"");
            [MVTheme toast:@"JVM args reset" inView:window.rootViewController.view];
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Launch Safe Mode" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                        UIKit_returnToSplitView();
            [NSNotificationCenter.defaultCenter postNotificationName:@"MVLaunchRequested" object:nil];
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Copy Diagnostic Log" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            UIPasteboard.generalPasteboard.string = [self diagnosticReportWithExitCode:code];
            [MVTheme toast:@"Diagnostic log copied (tokens masked)" inView:window.rootViewController.view];
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Dismiss" style:UIAlertActionStyleCancel handler:nil]];
        [top presentViewController:alert animated:YES completion:nil];
    });
}

+ (void)handleExitCode:(int)code {
    NSString *raw = [self latestLogText];
    NSDictionary *info = [self classifyLog:raw exitCode:code];
    NSString *report = [self diagnosticReportWithExitCode:code];
    NSString *logsDir = [MVHomeDir() stringByAppendingPathComponent:@"logs"];
    [NSFileManager.defaultManager createDirectoryAtPath:logsDir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *stamp = [NSString stringWithFormat:@"%.0f", NSDate.date.timeIntervalSince1970];
    NSString *reportPath = [logsDir stringByAppendingPathComponent:[NSString stringWithFormat:@"crash_%@.txt", stamp]];
    [report writeToFile:reportPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
        NSMutableDictionary *post = [info mutableCopy];
    post[@"reportPath"] = reportPath;
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:@"MVCrashDetected" object:nil userInfo:post];
    });
    if (code == -3 || code != 0) {
        [self presentCrashAlertForCode:code info:info];
    }
}

@end
