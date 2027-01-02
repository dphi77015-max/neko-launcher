#import "Minevex.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
#import "utils.h"
#import "ZinkConfig.h"
#import "ios_uikit_bridge.h"
#import "SurfaceViewController.h"
#import "PLLogOutputView.h"
#import "MinecraftResourceDownloadTask.h"
#import "MinecraftResourceUtils.h"

static NSDictionary *MVHiiroDefaults(void) {
    return @{
        @"schema": @1,
        @"renderer": @"Hiiro MC Render",
        @"presentMode": @"mailbox",
        @"vsync": @YES,
        @"fpsCap": @0,
        @"tripleBuffering": @YES,
        @"uploadBudgetMB": @8.0,
        @"stagingRingMB": @32,
        @"batching": @YES,
        @"indirectDraw": @YES,
        @"ubo": @YES,
        @"ssbo": @YES,
        @"depthShadowSampler": @YES,
        @"computeShaders": @NO,
        @"rayTracing": @NO,
        @"shadowCascades": @3,
        @"shadowScale": @1.0,
        @"renderDistance": @8,
        @"resolutionPercent": @100,
        @"brightness": @0.0,
        @"contrast": @1.0,
        @"gamma": @1.0,
        @"safeProbe": @YES,
        @"vramGuard": @YES,
        @"thermalGuard": @YES,
        @"shaderCache": @YES
    };
}

static double MVClampDouble(id value, double fallback, double minValue, double maxValue) {
    double v = [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : fallback;
    if (v != v) v = fallback;
    return MAX(minValue, MIN(maxValue, v));
}

static NSInteger MVClampInt(id value, NSInteger fallback, NSInteger minValue, NSInteger maxValue) {
    NSInteger v = [value respondsToSelector:@selector(integerValue)] ? [value integerValue] : fallback;
    return MAX(minValue, MIN(maxValue, v));
}

static BOOL MVBool(id value, BOOL fallback) {
    if ([value isKindOfClass:NSNumber.class]) return [value boolValue];
    if ([value isKindOfClass:NSString.class]) {
        NSString *s = [value lowercaseString];
        return [s isEqualToString:@"1"] || [s isEqualToString:@"true"] || [s isEqualToString:@"yes"];
    }
    return fallback;
}

@implementation MVHiiroRender

+ (NSString *)configPath {
    return [MVHomeDir() stringByAppendingPathComponent:@"hiiro_render.json"];
}

+ (NSString *)renderLogPath {
    return [MVHomeDir() stringByAppendingPathComponent:@"render.log"];
}

+ (NSString *)shaderCachePath {
    return [MVHomeDir() stringByAppendingPathComponent:@"hiiro_shader_cache"];
}

+ (NSDictionary *)defaults {
    return MVHiiroDefaults();
}

+ (NSDictionary *)normalize:(NSDictionary *)raw {
    NSDictionary *def = [self defaults];
    NSMutableDictionary *out = [NSMutableDictionary new];
    NSDictionary *src = [raw isKindOfClass:NSDictionary.class] ? raw : @{};
    out[@"schema"] = @1;
    out[@"renderer"] = @"Hiiro MC Render";
    NSArray<NSString *> *modes = @[@"mailbox", @"immediate", @"fifo"];
    NSString *present = src[@"presentMode"];
    out[@"presentMode"] = [modes containsObject:present ?: @""] ? present : def[@"presentMode"];
    out[@"vsync"] = @(MVBool(src[@"vsync"], YES));
    NSInteger cap = MVClampInt(src[@"fpsCap"], 0, 0, 240);
    out[@"fpsCap"] = @(cap == 0 ? 0 : (cap < 15 ? 15 : cap));
    out[@"tripleBuffering"] = @(MVBool(src[@"tripleBuffering"], YES));
    out[@"uploadBudgetMB"] = @(MVClampDouble(src[@"uploadBudgetMB"], 8.0, 0.5, 64.0));
    out[@"stagingRingMB"] = @(MVClampInt(src[@"stagingRingMB"], 32, 4, 256));
    out[@"batching"] = @(MVBool(src[@"batching"], YES));
    out[@"indirectDraw"] = @(MVBool(src[@"indirectDraw"], YES));
    out[@"ubo"] = @(MVBool(src[@"ubo"], YES));
    out[@"ssbo"] = @(MVBool(src[@"ssbo"], YES));
    out[@"depthShadowSampler"] = @(MVBool(src[@"depthShadowSampler"], YES));
    out[@"computeShaders"] = @(MVBool(src[@"computeShaders"], NO));
    out[@"rayTracing"] = @NO;
    out[@"shadowCascades"] = @(MVClampInt(src[@"shadowCascades"], 3, 1, 4));
    out[@"shadowScale"] = @(MVClampDouble(src[@"shadowScale"], 1.0, 0.25, 2.0));
    out[@"renderDistance"] = @(MVClampInt(src[@"renderDistance"], 8, 2, 32));
    out[@"resolutionPercent"] = @(MVClampInt(src[@"resolutionPercent"], 100, 25, 100));
    out[@"brightness"] = @(MVClampDouble(src[@"brightness"], 0.0, -1.0, 1.0));
    out[@"contrast"] = @(MVClampDouble(src[@"contrast"], 1.0, 0.5, 2.0));
    out[@"gamma"] = @(MVClampDouble(src[@"gamma"], 1.0, 0.5, 2.5));
    out[@"safeProbe"] = @(MVBool(src[@"safeProbe"], YES));
    out[@"vramGuard"] = @(MVBool(src[@"vramGuard"], YES));
    out[@"thermalGuard"] = @(MVBool(src[@"thermalGuard"], YES));
    out[@"shaderCache"] = @(MVBool(src[@"shaderCache"], YES));
    return out;
}

+ (NSDictionary *)loadConfig {
    NSMutableDictionary *parsed = parseJSONFromFile([self configPath]);
    NSDictionary *raw = ([parsed isKindOfClass:NSDictionary.class] && parsed[@"NSErrorObject"] == nil) ? parsed : @{};
    NSDictionary *normalized = [self normalize:raw];
    if (![raw isEqualToDictionary:normalized]) {
        [self writeConfig:normalized];
    }
    return normalized;
}

+ (BOOL)writeConfig:(NSDictionary *)config {
    [NSFileManager.defaultManager createDirectoryAtPath:MVHomeDir() withIntermediateDirectories:YES attributes:nil error:nil];
    NSData *data = [NSJSONSerialization dataWithJSONObject:config options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
    if (!data) return NO;
    return [data writeToFile:[self configPath] atomically:YES];
}

+ (BOOL)saveConfig:(NSDictionary *)config {
    NSDictionary *normalized = [self normalize:config];
    BOOL ok = [self writeConfig:normalized];
    if (ok) {
        [self logRender:[NSString stringWithFormat:@"CONFIG saved: %@", [self summaryForConfig:normalized]]];
    }
    return ok;
}

+ (void)resetDefaults {
    [self writeConfig:[self defaults]];
    [self logRender:@"CONFIG reset to defaults"];
}

+ (NSDictionary *)capabilities {
    AppleGPUGeneration gen = [ZinkConfig deviceGPUGeneration];
    NSInteger genNumber = (NSInteger)gen;
    BOOL modern = genNumber >= 100 || genNumber >= (NSInteger)AppleGPUGenerationA12;
    BOOL mid = genNumber >= 100 || genNumber >= (NSInteger)AppleGPUGenerationA11;
    BOOL low = !mid;
    return @{
        @"gpu": [ZinkConfig deviceGPUGenerationName] ?: @"Unknown",
        @"generation": @(genNumber),
        @"ubo": @(mid),
        @"ssbo": @(modern),
        @"indirectDraw": @(modern),
        @"depthShadowSampler": @YES,
        @"computeShaders": @(genNumber >= 100 || genNumber >= (NSInteger)AppleGPUGenerationA13),
        @"rayTracing": @NO,
        @"lowEnd": @(low),
        @"note": low ? @"Safe Probe: low-end GPU, UBO/SSBO/indirect/compute/RT passes are disabled to prevent black screens and exit -3." : @"Safe Probe: GPU capabilities detected."
    };
}

+ (NSDictionary *)effectiveConfig {
    NSMutableDictionary *config = [[self loadConfig] mutableCopy];
    NSDictionary *caps = [self capabilities];
    NSMutableArray<NSString *> *fallbacks = [NSMutableArray new];
    if ([config[@"safeProbe"] boolValue]) {
        for (NSString *key in @[@"ubo", @"ssbo", @"indirectDraw", @"depthShadowSampler", @"computeShaders", @"rayTracing"]) {
            if ([config[key] boolValue] && ![caps[key] boolValue]) {
                config[key] = @NO;
                [fallbacks addObject:key];
            }
        }
        if ([caps[@"lowEnd"] boolValue]) {
            if ([config[@"shadowCascades"] integerValue] > 1) {
                config[@"shadowCascades"] = @1;
                [fallbacks addObject:@"shadowCascades"];
            }
            if ([config[@"shadowScale"] doubleValue] > 0.5) {
                config[@"shadowScale"] = @0.5;
                [fallbacks addObject:@"shadowScale"];
            }
        }
    }
    config[@"rayTracing"] = @NO;

    NSString *guardNote = nil;
    NSProcessInfoThermalState thermal = NSProcessInfo.processInfo.thermalState;
    if ([config[@"thermalGuard"] boolValue] && (thermal == NSProcessInfoThermalStateSerious || thermal == NSProcessInfoThermalStateCritical)) {
        double scale = MAX(0.25, [config[@"shadowScale"] doubleValue] * 0.75);
        NSInteger distance = MAX(4, [config[@"renderDistance"] integerValue] - 2);
        NSInteger cascades = MAX(1, [config[@"shadowCascades"] integerValue] - 1);
        config[@"shadowScale"] = @(scale);
        config[@"renderDistance"] = @(distance);
        config[@"shadowCascades"] = @(cascades);
        guardNote = [NSString stringWithFormat:@"Thermal Guard: shadowScale=%.2f renderDistance=%ld cascades=%ld", scale, (long)distance, (long)cascades];
    }
    if ([config[@"vramGuard"] boolValue]) {
        NSInteger resolution = [config[@"resolutionPercent"] integerValue];
        if (resolution > 100) config[@"resolutionPercent"] = @100;
        double upload = [config[@"uploadBudgetMB"] doubleValue];
        if (upload > 16.0) config[@"uploadBudgetMB"] = @16.0;
    }
    config[@"_fallbacks"] = fallbacks;
    config[@"_guardNote"] = guardNote ?: @"";
    config[@"_capabilities"] = caps;
    return config;
}

+ (NSString *)summaryForConfig:(NSDictionary *)c {
    return [NSString stringWithFormat:@"renderer=Hiiro MC Render present=%@ vsync=%@ cap=%ld triple=%@ upload=%.1fMB ring=%ldMB batch=%@ ubo=%@ ssbo=%@ indirect=%@ depthShadow=%@ compute=%@ rt=%@ shadows=%ldx%.2f dist=%ld res=%ld%% b/c/g=%.2f/%.2f/%.2f safeProbe=%@ guards=%@/%@",
        c[@"presentMode"], [c[@"vsync"] boolValue] ? @"on" : @"off", (long)[c[@"fpsCap"] integerValue],
        [c[@"tripleBuffering"] boolValue] ? @"on" : @"off", [c[@"uploadBudgetMB"] doubleValue], (long)[c[@"stagingRingMB"] integerValue],
        [c[@"batching"] boolValue] ? @"on" : @"off", [c[@"ubo"] boolValue] ? @"on" : @"off", [c[@"ssbo"] boolValue] ? @"on" : @"off",
        [c[@"indirectDraw"] boolValue] ? @"on" : @"off", [c[@"depthShadowSampler"] boolValue] ? @"on" : @"off",
        [c[@"computeShaders"] boolValue] ? @"on" : @"off", [c[@"rayTracing"] boolValue] ? @"on" : @"off",
        (long)[c[@"shadowCascades"] integerValue], [c[@"shadowScale"] doubleValue], (long)[c[@"renderDistance"] integerValue],
        (long)[c[@"resolutionPercent"] integerValue], [c[@"brightness"] doubleValue], [c[@"contrast"] doubleValue], [c[@"gamma"] doubleValue],
        [c[@"safeProbe"] boolValue] ? @"on" : @"off", [c[@"vramGuard"] boolValue] ? @"on" : @"off", [c[@"thermalGuard"] boolValue] ? @"on" : @"off"];
}

+ (void)logRender:(NSString *)line {
    if (line.length == 0) return;
    NSString *path = [self renderLogPath];
    NSString *stamped = [NSString stringWithFormat:@"[%@] %@\n", [NSISO8601DateFormatter.new stringFromDate:NSDate.date], line];
    NSData *data = [stamped dataUsingEncoding:NSUTF8StringEncoding];
    if (![NSFileManager.defaultManager fileExistsAtPath:path]) {
        [data writeToFile:path atomically:YES];
        return;
    }
    NSFileHandle *handle = [NSFileHandle fileHandleForWritingAtPath:path];
    if (!handle) {
        [data writeToFile:path atomically:YES];
        return;
    }
    @try {
        [handle seekToEndOfFile];
        [handle writeData:data];
    } @catch (NSException *exception) {
        NSLog(@"[HiiroRender] render.log write failed: %@", exception.reason);
    }
    [handle closeFile];
}

+ (BOOL)applyToEnvironment {
    NSDictionary *config = [self effectiveConfig];
    NSString *effectiveSummary = [self summaryForConfig:config];
    NSDictionary *caps = config[@"_capabilities"] ?: @{};

    setenv("HIIRO_RENDER", "1", 1);
    setenv("HIIRO_RENDERER_NAME", "Hiiro MC Render", 1);
    setenv("HIIRO_PRESENT_MODE", [config[@"presentMode"] UTF8String], 1);
    setenv("HIIRO_VSYNC", [config[@"vsync"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_FPS_CAP", [[NSString stringWithFormat:@"%ld", (long)[config[@"fpsCap"] integerValue]] UTF8String], 1);
    setenv("HIIRO_TRIPLE_BUFFERING", [config[@"tripleBuffering"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_UPLOAD_BUDGET_MB", [[NSString stringWithFormat:@"%.2f", [config[@"uploadBudgetMB"] doubleValue]] UTF8String], 1);
    setenv("HIIRO_STAGING_RING_MB", [[NSString stringWithFormat:@"%ld", (long)[config[@"stagingRingMB"] integerValue]] UTF8String], 1);
    setenv("HIIRO_BATCHING", [config[@"batching"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_UBO", [config[@"ubo"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_SSBO", [config[@"ssbo"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_INDIRECT_DRAW", [config[@"indirectDraw"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_DEPTH_SHADOW_SAMPLER", [config[@"depthShadowSampler"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_COMPUTE", [config[@"computeShaders"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_RT", "0", 1);
    setenv("HIIRO_SHADOW_CASCADES", [[NSString stringWithFormat:@"%ld", (long)[config[@"shadowCascades"] integerValue]] UTF8String], 1);
    setenv("HIIRO_SHADOW_SCALE", [[NSString stringWithFormat:@"%.2f", [config[@"shadowScale"] doubleValue]] UTF8String], 1);
    setenv("HIIRO_RENDER_DISTANCE", [[NSString stringWithFormat:@"%ld", (long)[config[@"renderDistance"] integerValue]] UTF8String], 1);
    setenv("HIIRO_RESOLUTION_PERCENT", [[NSString stringWithFormat:@"%ld", (long)[config[@"resolutionPercent"] integerValue]] UTF8String], 1);
    setenv("HIIRO_BRIGHTNESS", [[NSString stringWithFormat:@"%.2f", [config[@"brightness"] doubleValue]] UTF8String], 1);
    setenv("HIIRO_CONTRAST", [[NSString stringWithFormat:@"%.2f", [config[@"contrast"] doubleValue]] UTF8String], 1);
    setenv("HIIRO_GAMMA", [[NSString stringWithFormat:@"%.2f", [config[@"gamma"] doubleValue]] UTF8String], 1);
    setenv("HIIRO_SAFE_PROBE", [config[@"safeProbe"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_VRAM_GUARD", [config[@"vramGuard"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_THERMAL_GUARD", [config[@"thermalGuard"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_SHADER_CACHE", [config[@"shaderCache"] boolValue] ? "1" : "0", 1);
    setenv("HIIRO_SHADER_CACHE_DIR", [[self shaderCachePath] UTF8String], 1);
    setenv("HIIRO_GPU", [(caps[@"gpu"] ?: @"Unknown") UTF8String], 1);

    // Single renderer policy: every launch runs the one Hiiro MC Render stack (MobileGlues GL core).
    setPrefObject(@"video.renderer", @ RENDERER_NAME_MOBILEGLUES);
    setPrefObject(@"mobileglues.enable_ext_compute_shader", @([config[@"computeShaders"] boolValue]));
    setPrefObject(@"mobileglues.enable_ext_timer_query", @YES);
    setPrefObject(@"mobileglues.enable_angle", @NO);
    setPrefObject(@"mobileglues.enable_no_error", @0);
    setPrefObject(@"mobileglues.enable_ext_direct_state_access", @([config[@"ubo"] boolValue]));
    if ([config[@"shaderCache"] boolValue]) {
        setPrefInt(@"mobileglues.max_glsl_cache_size", MAX(32, [config[@"stagingRingMB"] integerValue]));
    } else {
        setPrefInt(@"mobileglues.max_glsl_cache_size", 0);
    }
    [self logRender:[NSString stringWithFormat:@"LAUNCH effective: %@", effectiveSummary]];
    [self logRender:[NSString stringWithFormat:@"GPU %@ | %@", caps[@"gpu"] ?: @"Unknown", caps[@"note"] ?: @""]];
    if ([config[@"_fallbacks"] isKindOfClass:NSArray.class] && [config[@"_fallbacks"] count] > 0) {
        [self logRender:[NSString stringWithFormat:@"SAFE PROBE fallback disabled: %@", [config[@"_fallbacks"] componentsJoinedByString:@", "]]];
    }
    if ([config[@"_guardNote"] length] > 0) {
        [self logRender:config[@"_guardNote"]];
    }
    return YES;
}

+ (NSDictionary *)telemetry {
    NSString *path = [self renderLogPath];
    NSString *content = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    if (content.length == 0) {
        return @{@"available": @NO, @"reason": @"No render.log telemetry yet. Launch the game to collect data."};
    }
    NSArray<NSString *> *lines = [content componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
    NSDictionary *last = nil;
    NSString *lastError = nil;
    for (NSString *line in lines) {
        if ([line containsString:@"HIIRO_TELEMETRY"]) {
            NSRange range = [line rangeOfString:@"HIIRO_TELEMETRY"];
            NSString *payload = [line substringFromIndex:NSMaxRange(range)];
            NSMutableDictionary *entry = [NSMutableDictionary new];
            for (NSString *token in [payload componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceCharacterSet]) {
                NSRange eq = [token rangeOfString:@"="];
                if (eq.location == NSNotFound || eq.location == 0) continue;
                entry[[token substringToIndex:eq.location]] = [token substringFromIndex:eq.location + 1];
            }
            if (entry.count > 0) last = entry;
        }
        NSString *lower = line.lowercaseString;
        if ([lower containsString:@"error"] || [lower containsString:@"fatal"] || [lower containsString:@"exception"]) {
            lastError = line;
        }
    }
    if (!last) {
        return @{@"available": @NO, @"reason": @"render.log exists but has no HIIRO_TELEMETRY samples yet.", @"lastError": lastError ?: @""};
    }
    return @{
        @"available": @YES,
        @"fps": last[@"fps"] ?: @"0",
        @"low1": last[@"low1"] ?: last[@"low1fps"] ?: @"0",
        @"frametime": last[@"frametime"] ?: last[@"ms"] ?: @"0",
        @"lastError": lastError ?: @""
    };
}

+ (NSInteger)shaderCacheEntries {
    NSString *dir = [self shaderCachePath];
    NSDirectoryEnumerator *enumerator = [NSFileManager.defaultManager enumeratorAtPath:dir];
    NSInteger count = 0;
    for (NSString *entry in enumerator) {
        BOOL isDir = NO;
        [NSFileManager.defaultManager fileExistsAtPath:[dir stringByAppendingPathComponent:entry] isDirectory:&isDir];
        if (!isDir) count++;
    }
    return count;
}

+ (NSInteger)clearShaderCache {
    NSInteger removed = [self shaderCacheEntries];
    [NSFileManager.defaultManager removeItemAtPath:[self shaderCachePath] error:nil];
    [NSFileManager.defaultManager createDirectoryAtPath:[self shaderCachePath] withIntermediateDirectories:YES attributes:nil error:nil];
    [self logRender:[NSString stringWithFormat:@"SHADER CACHE cleared: %ld file(s)", (long)removed]];
    return removed;
}

+ (NSInteger)rebuildShaderCache {
    [self clearShaderCache];
    NSDictionary *config = [self loadConfig];
    NSDictionary *manifest = @{
        @"rebuiltAt": [NSISO8601DateFormatter.new stringFromDate:NSDate.date],
        @"gpu": [ZinkConfig deviceGPUGenerationName] ?: @"Unknown",
        @"config": config
    };
    NSData *data = [NSJSONSerialization dataWithJSONObject:manifest options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
    NSString *manifestPath = [[self shaderCachePath] stringByAppendingPathComponent:@"cache_manifest.json"];
    [data writeToFile:manifestPath atomically:YES];
    [self logRender:[NSString stringWithFormat:@"SHADER CACHE rebuilt: manifest written (%@)", [ZinkConfig deviceGPUGenerationName] ?: @"Unknown"]];
    return [self shaderCacheEntries];
}

+ (BOOL)isSafeMode {
    return getPrefBool(@"video.safe_mode");
}

+ (void)setSafeMode:(BOOL)enabled {
    setPrefBool(@"video.safe_mode", enabled);
}

@end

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
    [[MVHiiroRender class] logRender:[NSString stringWithFormat:@"SAFE MODE isolated %ld mod/shader file(s)", (long)moved.count]];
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
        [[MVHiiroRender class] logRender:[NSString stringWithFormat:@"SAFE MODE restored %ld file(s)", (long)restored]];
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
        reason = @"Hiiro MC Render hit a shader/GL failure (black screen or driver reset).";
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
        [MVHiiroRender renderLogPath],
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
    [report appendFormat:@"Minevex Client diagnostic report\n"];
    [report appendFormat:@"Generated: %@\n", [NSISO8601DateFormatter.new stringFromDate:NSDate.date]];
    [report appendFormat:@"Exit code: %d\nCategory: %@\nReason: %@\nSuggested action: %@\n", code, info[@"category"], info[@"reason"], info[@"action"]];
    [report appendFormat:@"Version: %@ | Loader: %@ | Java major: %d\n", MVVersionIdForProfile(), MVLoaderForProfile(), [MVPreflight requiredJavaMajorForVersion:nil]];
    [report appendFormat:@"Hiiro Render: %@\n", [MVHiiroRender summaryForConfig:[MVHiiroRender effectiveConfig]]];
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
            [MVHiiroRender setSafeMode:YES];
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
    [[MVHiiroRender class] logRender:[NSString stringWithFormat:@"CRASH exit=%d category=%@ reason=%@", code, info[@"category"], info[@"reason"]]];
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
