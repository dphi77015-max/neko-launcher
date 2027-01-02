#import "Minevex.h"
#include <math.h>
#import "UnzipKit.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
#import "utils.h"
#import "ios_uikit_bridge.h"
#import "MinecraftResourceDownloadTask.h"
#import "MinecraftResourceUtils.h"
#import "LauncherNavigationController.h"
#import "authenticator/BaseAuthenticator.h"

static NSString *const kMVIndexFormat = @"https://api.modrinth.com/v2/";
static NSString *const kMVUserAgent = @"MinevexClient-iOS/1.0 (https://github.com/dphi77015-max/neko-launcher)";

static NSString *MVURLEncode(NSString *value) {
    NSCharacterSet *set = [NSCharacterSet URLQueryAllowedCharacterSet];
    return [value stringByAddingPercentEncodingWithAllowedCharacters:set] ?: @"";
}

NSString *MVHomeDir(void) { return @(getenv("POJAV_HOME")); }
NSString *MVGameDir(void) { return @(getenv("POJAV_GAME_DIR")); }

NSString *MVProfileDir(void) {
    NSString *base = [NSString stringWithFormat:@"%s/instances/%@", getenv("POJAV_GAME_DIR"), getPrefObject(@"general.game_directory")];
    NSString *gd = [PLProfiles resolveKeyForCurrentProfile:@"gameDir"];
    if (gd.length > 0 && ![gd isEqualToString:@"."]) {
        base = [base stringByAppendingPathComponent:gd];
    }
    return base;
}

NSString *MVVersionIdForProfile(void) {
    NSDictionary *profile = PLProfiles.current.selectedProfile;
    NSString *versionId = profile[@"lastVersionId"] ?: @"latest-release";
    if ([versionId isEqualToString:@"latest-release"]) {
        versionId = getPrefObject(@"internal.latest_version.release") ?: versionId;
    } else if ([versionId isEqualToString:@"latest-snapshot"]) {
        versionId = getPrefObject(@"internal.latest_version.snapshot") ?: versionId;
    }
    return versionId;
}

static NSDictionary *MVSelectedVersionJSON(void) {
    NSString *versionId = MVVersionIdForProfile();
    NSString *path = [NSString stringWithFormat:@"%s/versions/%@/%@.json", getenv("POJAV_GAME_DIR"), versionId, versionId];
    NSMutableDictionary *json = parseJSONFromFile(path);
    if (json[@"NSErrorObject"]) return nil;
    return json;
}

NSString *MVGameVersionForProfile(void) {
    NSDictionary *json = MVSelectedVersionJSON();
    if (json[@"inheritsFrom"]) return json[@"inheritsFrom"];
    if (json[@"id"]) return json[@"id"];
    NSString *id = MVVersionIdForProfile();
    NSArray *parts = [id componentsSeparatedByString:@"-"];
    return parts.firstObject ?: @"1.20.1";
}

NSString *MVLoaderForProfile(void) {
    NSString *versionId = MVVersionIdForProfile().lowercaseString;
    if ([versionId containsString:@"neoforge"]) return @"neoforge";
    if ([versionId containsString:@"forge"]) return @"forge";
    if ([versionId containsString:@"quilt"]) return @"quilt";
    if ([versionId containsString:@"fabric"]) return @"fabric";
    return @"fabric";
}

NSString *MVModsDir(void) {
    NSString *dir = [MVProfileDir() stringByAppendingPathComponent:@"mods"];
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

static void MVJSONRequest(NSString *url, NSString *method, NSDictionary *body, void (^completion)(id json, NSError *error)) {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    request.HTTPMethod = method;
    [request setValue:kMVUserAgent forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    if (body) {
        request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
        [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    }
    NSURLSessionDataTask *task = [NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, error); });
            return;
        }
        NSError *jsonError = nil;
        id json = data.length ? [NSJSONSerialization JSONObjectWithData:data options:kNilOptions error:&jsonError] : nil;
        if (!json && data.length) {
            jsonError = jsonError ?: [NSError errorWithDomain:@"NekoLauncher" code:1 userInfo:@{NSLocalizedDescriptionKey: @"Invalid response from server"}];
        }
        dispatch_async(dispatch_get_main_queue(), ^{ completion(json, jsonError); });
    }];
    [task resume];
    (void)task;
}

static void MVJSONRequestHeaders(NSString *url, NSDictionary *headers, void (^completion)(id json, NSError *error)) {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    request.HTTPMethod = @"GET";
    [request setValue:kMVUserAgent forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    for (NSString *key in headers) [request setValue:headers[key] forHTTPHeaderField:key];
    NSURLSessionDataTask *task = [NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) { dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, error); }); return; }
        NSError *jsonError = nil;
        id json = data.length ? [NSJSONSerialization JSONObjectWithData:data options:kNilOptions error:&jsonError] : nil;
        if (!json && data.length) jsonError = jsonError ?: [NSError errorWithDomain:@"NekoLauncher" code:1 userInfo:@{NSLocalizedDescriptionKey: @"Invalid response from server"}];
        dispatch_async(dispatch_get_main_queue(), ^{ completion(json, jsonError); });
    }];
    [task resume];
    (void)task;
}

static void MVDownloadData(NSString *url, void (^completion)(NSData *data, NSError *error)) {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]];
    [request setValue:kMVUserAgent forHTTPHeaderField:@"User-Agent"];
    NSURLSessionDataTask *task = [NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, error); });
            return;
        }
        if ([response isKindOfClass:NSHTTPURLResponse.class] && ((NSHTTPURLResponse *)response).statusCode >= 400) {
            NSError *httpError = [NSError errorWithDomain:@"NekoLauncher" code:((NSHTTPURLResponse *)response).statusCode userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"Server error %ld", (long)((NSHTTPURLResponse *)response).statusCode]}];
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, httpError); });
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{ completion(data, nil); });
    }];
    [task resume];
    (void)task;
}

static void MVToastOnMain(UIView *view, NSString *text) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [MVTheme toast:text inView:view];
    });
}

// MARK: - Mods
@implementation MVModsManager

+ (NSString *)dirForType:(NSString *)projectType {
    if ([projectType isEqualToString:@"resourcepack"]) return [MVProfileDir() stringByAppendingPathComponent:@"resourcepacks"];
    if ([projectType isEqualToString:@"shader"]) return [MVProfileDir() stringByAppendingPathComponent:@"shaderpacks"];
    if ([projectType isEqualToString:@"modpack"]) return [MVProfileDir() stringByAppendingPathComponent:@"modpacks"];
    return MVModsDir();
}

+ (NSString *)metaPathForType:(NSString *)projectType {
    return [[self dirForType:projectType] stringByAppendingPathComponent:@".neko_installed.json"];
}

+ (NSMutableDictionary *)metaForType:(NSString *)projectType {
    NSMutableDictionary *parsed = parseJSONFromFile([self metaPathForType:projectType]);
    if (![parsed isKindOfClass:NSDictionary.class] || parsed[@"NSErrorObject"] != nil) return [NSMutableDictionary new];
    return [parsed mutableCopy] ?: [NSMutableDictionary new];
}

+ (void)search:(NSString *)query type:(NSString *)projectType completion:(void (^)(NSArray *hits, NSError *error))completion {
    [self search:query type:projectType source:@"modrinth" offset:0 completion:completion];
}

+ (void)search:(NSString *)query type:(NSString *)projectType source:(NSString *)source offset:(NSInteger)offset completion:(void (^)(NSArray *hits, NSError *error))completion {
    NSString *type = projectType ?: @"mod";
    if ([source isEqualToString:@"curseforge"]) {
        NSString *key = getPrefObject(@"mods.curseforge_api_key");
        if (![key isKindOfClass:NSString.class] || key.length == 0) {
            completion(@[], [NSError errorWithDomain:@"CurseForge" code:401 userInfo:@{NSLocalizedDescriptionKey: @"CurseForge API key is not set. Open the API key button and enter your key."}]);
            return;
        }
        NSDictionary *classIds = @{@"mod": @6, @"modpack": @4471, @"resourcepack": @12, @"shader": @6552};
        NSNumber *classId = classIds[type] ?: @6;
        NSString *url = [NSString stringWithFormat:@"https://api.curseforge.com/v1/mods/search?gameId=432&classId=%@&searchFilter=%@&sortField=2&sortOrder=desc&index=%ld&pageSize=20&gameVersion=%@",
            classId, MVURLEncode(query ?: @""), (long)MAX(0, offset), MVURLEncode(MVGameVersionForProfile())];
        MVJSONRequestHeaders(url, @{@"x-api-key": key}, ^(id json, NSError *error) {
            NSArray *data = [json isKindOfClass:NSDictionary.class] && [json[@"data"] isKindOfClass:NSArray.class] ? json[@"data"] : nil;
            if (error || !data) {
                completion(@[], error ?: [NSError errorWithDomain:@"CurseForge" code:2 userInfo:@{NSLocalizedDescriptionKey: @"Bad CurseForge response"}]);
                return;
            }
            NSMutableArray *hits = [NSMutableArray new];
            for (NSDictionary *mod in data) {
                if (![mod isKindOfClass:NSDictionary.class]) continue;
                NSString *pid = mod[@"id"] ? [NSString stringWithFormat:@"%@", mod[@"id"]] : @"";
                if (pid.length == 0) continue;
                NSArray *authors = [mod[@"authors"] isKindOfClass:NSArray.class] ? mod[@"authors"] : @[];
                NSString *author = [authors.firstObject isKindOfClass:NSDictionary.class] ? authors.firstObject[@"name"] : @"unknown";
                [hits addObject:@{
                    @"project_id": pid, @"id": pid, @"title": mod[@"name"] ?: @"Unknown",
                    @"description": mod[@"summary"] ?: @"", @"author": author ?: @"unknown",
                    @"downloads": mod[@"downloadCount"] ?: @0, @"versions": @[],
                    @"project_type": type, @"source": @"curseforge"
                }];
            }
            completion(hits, nil);
        });
        return;
    }
    NSMutableString *facets = [NSMutableString stringWithFormat:@"[[\"project_type:%@\"]", type];
    if ([type isEqualToString:@"mod"]) [facets appendString:@",[\"categories:%@\"]"];
    [facets appendString:@"]"];
    NSString *url = [NSString stringWithFormat:@"%@search?query=%@&limit=20&offset=%ld&index=downloads&facets=%@",
        kMVIndexFormat, MVURLEncode(query ?: @""), (long)MAX(0, offset), MVURLEncode(facets)];
    MVJSONRequest(url, @"GET", nil, ^(id json, NSError *error) {
        if (error || ![json isKindOfClass:NSDictionary.class]) {
            completion(@[], error ?: [NSError errorWithDomain:@"NekoLauncher" code:2 userInfo:@{NSLocalizedDescriptionKey: @"Bad search response"}]);
            return;
        }
        NSMutableArray *hits = [NSMutableArray new];
        for (NSDictionary *hit in json[@"hits"] ?: @[]) {
            if (![hit isKindOfClass:NSDictionary.class]) continue;
            NSMutableDictionary *copy = [hit mutableCopy];
            copy[@"source"] = @"modrinth";
            copy[@"project_type"] = type;
            [hits addObject:copy];
        }
        completion(hits, nil);
    });
}

+ (NSArray<NSDictionary *> *)installedMods {
    return [self installedContentType:@"mod"];
}

+ (NSArray<NSDictionary *> *)installedContentType:(NSString *)projectType {
    NSString *dir = [self dirForType:projectType];
    NSMutableDictionary *meta = [self metaForType:projectType];
    NSMutableArray *result = [NSMutableArray new];
    NSArray *files = [[NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil] sortedArrayUsingSelector:@selector(compare:)] ?: @[];
    for (NSString *name in files) {
        if ([projectType isEqualToString:@"mod"]) {
            if (![name hasSuffix:@".jar"] && ![name hasSuffix:@".jar.disabled"]) continue;
        } else if ([projectType isEqualToString:@"resourcepack"]) {
            if (![name hasSuffix:@".zip"] && ![name hasSuffix:@".zip.disabled"]) continue;
        } else if ([projectType isEqualToString:@"shader"]) {
            if (![name hasSuffix:@".zip"] && ![name hasSuffix:@".zip.disabled"]) continue;
        } else if ([projectType isEqualToString:@"modpack"]) {
            if (![name hasSuffix:@".mrpack"] && ![name hasSuffix:@".zip"]) continue;
        }
        BOOL enabled = !([name hasSuffix:@".disabled"]);
        NSString *title = name;
        for (NSString *projectId in meta) {
            if ([meta[projectId] isEqualToString:name] || [meta[projectId] isEqualToString:[name stringByDeletingPathExtension]]) {
                title = projectId;
            }
        }
        [result addObject:@{
            @"file": name,
            @"title": title,
            @"enabled": @(enabled),
            @"projectId": [[meta allKeysForObject:name] firstObject] ?: @""
        }];
    }
    return result;
}

+ (BOOL)isInstalledProject:(NSString *)projectId {
    if (projectId.length == 0) return NO;
    for (NSString *type in @[@"mod", @"resourcepack", @"shader"]) {
        NSDictionary *meta = [self metaForType:type];
        if (meta[projectId]) return YES;
    }
    return NO;
}

+ (void)installProject:(NSDictionary *)hit completion:(void (^)(BOOL, NSString *))completion {
    NSString *projectId = hit[@"project_id"] ?: hit[@"id"];
    if (![projectId isKindOfClass:NSString.class] || projectId.length == 0) {
        completion(NO, @"Missing project id");
        return;
    }
    NSString *type = hit[@"project_type"] ?: @"mod";
    if ([hit[@"source"] isEqualToString:@"curseforge"]) {
        [self installCurseForgeProjectId:projectId type:type completion:completion];
        return;
    }
    [self installProjectId:projectId type:type completion:completion];
}

static NSMutableSet *gMVInstallingProjects(void) {
    static NSMutableSet *set;
    if (!set) set = [NSMutableSet new];
    return set;
}

+ (void)installDependencies:(NSArray *)dependencies index:(NSUInteger)index type:(NSString *)type source:(NSString *)source completion:(void (^)(void))completion {
    if (![dependencies isKindOfClass:NSArray.class] || index >= dependencies.count) {
        completion();
        return;
    }
    NSDictionary *dep = dependencies[index];
    NSString *depId = nil;
    BOOL required = NO;
    if ([dep isKindOfClass:NSDictionary.class]) {
        if ([source isEqualToString:@"curseforge"]) {
            required = [dep[@"relationType"] integerValue] == 3;
            depId = dep[@"modId"] ? [NSString stringWithFormat:@"%@", dep[@"modId"]] : nil;
        } else {
            required = [dep[@"dependency_type"] isEqualToString:@"required"];
            depId = [dep[@"project_id"] isKindOfClass:NSString.class] ? dep[@"project_id"] : nil;
        }
    }
    __weak typeof(self) weakSelf = self;
    if (!required || depId.length == 0 || [self isInstalledProject:depId] || [gMVInstallingProjects() containsObject:depId]) {
        [self installDependencies:dependencies index:index + 1 type:type source:source completion:completion];
        return;
    }
    void (^next)(void) = ^{
        [weakSelf installDependencies:dependencies index:index + 1 type:type source:source completion:completion];
    };
    if ([source isEqualToString:@"curseforge"]) {
        [self installCurseForgeProjectId:depId type:type completion:^(BOOL ok, NSString *message) { next(); }];
    } else {
        [self installProjectId:depId type:type completion:^(BOOL ok, NSString *message) { next(); }];
    }
}

+ (void)installCurseForgeProjectId:(NSString *)projectId type:(NSString *)projectType completion:(void (^)(BOOL, NSString *))completion {
    NSString *key = getPrefObject(@"mods.curseforge_api_key");
    if (![key isKindOfClass:NSString.class] || key.length == 0) {
        completion(NO, @"CurseForge API key is not set");
        return;
    }
    NSString *type = projectType ?: @"mod";
    if ([gMVInstallingProjects() containsObject:projectId]) {
        completion(YES, @"Dependency cycle skipped");
        return;
    }
    [gMVInstallingProjects() addObject:projectId];
    void (^finish)(BOOL, NSString *) = ^(BOOL ok, NSString *message) {
        [gMVInstallingProjects() removeObject:projectId];
        completion(ok, message);
    };
    NSString *url = [NSString stringWithFormat:@"https://api.curseforge.com/v1/mods/%@/files?gameVersion=%@&pageSize=50", projectId, MVURLEncode(MVGameVersionForProfile())];
    MVJSONRequestHeaders(url, @{@"x-api-key": key}, ^(id json, NSError *error) {
        NSArray *files = [json isKindOfClass:NSDictionary.class] && [json[@"data"] isKindOfClass:NSArray.class] ? json[@"data"] : nil;
        if (error || files.count == 0) {
            finish(NO, error.localizedDescription ?: @"No CurseForge file for this Minecraft version");
            return;
        }
        NSDictionary *chosen = nil;
        for (NSDictionary *f in files) {
            if (![f isKindOfClass:NSDictionary.class]) continue;
            if (!chosen) chosen = f;
            if ([f[@"releaseType"] integerValue] == 1) { chosen = f; break; }
        }
        NSString *fileName = chosen[@"fileName"];
        if (![fileName isKindOfClass:NSString.class] || fileName.length == 0) {
            finish(NO, @"CurseForge file has no name");
            return;
        }
        [self installDependencies:chosen[@"dependencies"] index:0 type:type source:@"curseforge" completion:^{
            void (^download)(NSString *) = ^(NSString *fileUrl) {
                MVDownloadData(fileUrl, ^(NSData *data, NSError *downloadError) {
                    if (downloadError || data.length == 0) {
                        finish(NO, downloadError.localizedDescription ?: @"Download failed");
                        return;
                    }
                    NSString *dir = [self dirForType:type];
                    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
                    NSError *writeError = nil;
                    BOOL ok = [data writeToFile:[dir stringByAppendingPathComponent:fileName] options:NSDataWritingAtomic error:&writeError];
                    if (ok) {
                        NSMutableDictionary *meta = [self metaForType:type];
                        meta[projectId] = fileName;
                        [meta writeToFile:[self metaPathForType:type] atomically:YES];
                    }
                    finish(ok, ok ? [NSString stringWithFormat:@"Installed %@", fileName] : (writeError.localizedDescription ?: @"Write failed"));
                });
            };
            NSString *fileUrl = chosen[@"downloadUrl"];
            if ([fileUrl isKindOfClass:NSString.class] && fileUrl.length > 0) {
                download(fileUrl);
                return;
            }
            NSString *idUrl = [NSString stringWithFormat:@"https://api.curseforge.com/v1/mods/%@/files/%@/download-url", projectId, chosen[@"id"] ?: @""];
            MVJSONRequestHeaders(idUrl, @{@"x-api-key": key}, ^(id idJson, NSError *idError) {
                NSString *resolved = [idJson isKindOfClass:NSDictionary.class] && [idJson[@"data"] isKindOfClass:NSString.class] ? idJson[@"data"] : nil;
                if (idError || resolved.length == 0) {
                    finish(NO, idError.localizedDescription ?: @"CurseForge did not return a download URL");
                    return;
                }
                download(resolved);
            });
        }];
    });
}

+ (void)installProjectId:(NSString *)projectId type:(NSString *)projectType completion:(void (^)(BOOL, NSString *))completion {
    NSString *type = projectType ?: @"mod";
    BOOL isMod = [type isEqualToString:@"mod"];
    if (isMod && [gMVInstallingProjects() containsObject:projectId]) {
        completion(YES, @"Dependency cycle skipped");
        return;
    }
    [gMVInstallingProjects() addObject:projectId];
    NSMutableArray *query = [NSMutableArray new];
    if ([type isEqualToString:@"mod"]) {
        [query addObject:[NSString stringWithFormat:@"loaders=%@", MVURLEncode([NSString stringWithFormat:@"[\"%@\"]", MVLoaderForProfile()])]];
        [query addObject:[NSString stringWithFormat:@"game_versions=%@", MVURLEncode([NSString stringWithFormat:@"[\"%@\"]", MVGameVersionForProfile()])]];
    }
    NSString *url = [NSString stringWithFormat:@"%@project/%@/version%@%@", kMVIndexFormat, projectId,
        query.count ? @"?" : @"", [query componentsJoinedByString:@"&"]];
    MVJSONRequest(url, @"GET", nil, ^(id json, NSError *error) {
        NSArray *versions = [json isKindOfClass:NSArray.class] ? json : nil;
        if (error || versions.count == 0) {
            // Retry without game/loader filters when no compatible version was found.
            NSString *fallback = [NSString stringWithFormat:@"%@project/%@/version", kMVIndexFormat, projectId];
            MVJSONRequest(fallback, @"GET", nil, ^(id json2, NSError *error2) {
                NSArray *all = [json2 isKindOfClass:NSArray.class] ? json2 : nil;
                if (error2 || all.count == 0) {
                    [gMVInstallingProjects() removeObject:projectId];
                    completion(NO, error2.localizedDescription ?: @"No compatible version found on Modrinth");
                    return;
                }
                [self downloadPrimaryFileOfVersion:all.firstObject projectId:projectId type:type completion:^(BOOL ok, NSString *message) {
                    [gMVInstallingProjects() removeObject:projectId];
                    completion(ok, message);
                }];
            });
            return;
        }
        NSDictionary *chosen = versions.firstObject;
        [self installDependencies:chosen[@"dependencies"] index:0 type:type source:@"modrinth" completion:^{
            [self downloadPrimaryFileOfVersion:chosen projectId:projectId type:type completion:^(BOOL ok, NSString *message) {
                [gMVInstallingProjects() removeObject:projectId];
                completion(ok, message);
            }];
        }];
    });
}

+ (void)downloadPrimaryFileOfVersion:(NSDictionary *)version projectId:(NSString *)projectId type:(NSString *)type completion:(void (^)(BOOL, NSString *))completion {
    NSArray *files = version[@"files"];
    NSDictionary *file = files.firstObject;
    for (NSDictionary *candidate in files) {
        if ([candidate[@"primary"] boolValue]) {
            file = candidate;
            break;
        }
    }
    NSString *fileUrl = file[@"url"];
    NSString *fileName = file[@"filename"];
    if (fileUrl.length == 0 || fileName.length == 0) {
        [gMVInstallingProjects() removeObject:projectId];
        completion(NO, @"Version has no downloadable file");
        return;
    }
    MVDownloadData(fileUrl, ^(NSData *data, NSError *error) {
        if (error || data.length == 0) {
            completion(NO, error.localizedDescription ?: @"Download failed");
            return;
        }
        NSString *dir = [self dirForType:type];
        [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *dest = [dir stringByAppendingPathComponent:fileName];
        BOOL ok = [data writeToFile:dest options:NSDataWritingAtomic error:&error];
        if (ok) {
            NSMutableDictionary *meta = [self metaForType:type];
            meta[projectId] = fileName;
            [meta writeToFile:[self metaPathForType:type] atomically:YES];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(ok, ok ? [NSString stringWithFormat:@"Installed %@", fileName] : (error.localizedDescription ?: @"Write failed"));
        });
    });
}

+ (BOOL)setMod:(NSString *)fileName enabled:(BOOL)enabled {
    NSString *mods = MVModsDir();
    NSString *current = [mods stringByAppendingPathComponent:fileName];
    NSString *base = [fileName stringByDeletingPathExtension];
    if ([fileName hasSuffix:@".disabled"]) {
        base = [[fileName stringByDeletingPathExtension] stringByDeletingPathExtension];
    }
    NSString *target = [mods stringByAppendingPathComponent:enabled ? base : [base stringByAppendingString:@".disabled"]];
    NSError *error = nil;
    BOOL ok = [NSFileManager.defaultManager moveItemAtPath:current toPath:target error:&error];
    if (!ok && [NSFileManager.defaultManager fileExistsAtPath:target]) ok = YES;
    return ok;
}

+ (BOOL)removeMod:(NSString *)fileName {
    NSString *path = [MVModsDir() stringByAppendingPathComponent:fileName];
    NSError *error = nil;
    BOOL ok = [NSFileManager.defaultManager removeItemAtPath:path error:&error];
    if (ok) {
        for (NSString *type in @[@"mod", @"resourcepack", @"shader"]) {
            NSMutableDictionary *meta = [self metaForType:type];
            for (NSString *key in [meta allKeysForObject:fileName]) [meta removeObjectForKey:key];
            [meta writeToFile:[self metaPathForType:type] atomically:YES];
        }
    }
    return ok;
}

+ (NSInteger)cleanMods {
    NSInteger removed = 0;
    NSString *mods = MVModsDir();
    for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:mods error:nil]) {
        if ([name hasSuffix:@".disabled"] || [name hasSuffix:@".part"] || [name hasSuffix:@".tmp"] || [name isEqualToString:@".DS_Store"]) {
            if ([NSFileManager.defaultManager removeItemAtPath:[mods stringByAppendingPathComponent:name] error:nil]) removed++;
        }
    }
    NSMutableDictionary *meta = [self metaForType:@"mod"];
    NSArray *remaining = [NSFileManager.defaultManager contentsOfDirectoryAtPath:mods error:nil];
    for (NSString *key in meta.allKeys) {
        if (![remaining containsObject:meta[key]]) [meta removeObjectForKey:key];
    }
    [meta writeToFile:[self metaPathForType:@"mod"] atomically:YES];
    return removed;
}

@end

// MARK: - Import
@implementation MVImportManager

+ (BOOL)extractArchiveAtPath:(NSString *)zipPath toPath:(NSString *)destDir error:(NSError **)error {
    UZKArchive *archive = [[UZKArchive alloc] initWithPath:zipPath error:error];
    if (!archive) return NO;
    __block BOOL success = YES;
    [archive performOnFilesInArchive:^(UZKFileInfo *fileInfo, BOOL *stop) {
        if (!fileInfo.filename.length) return;
        NSString *destItem = [destDir stringByAppendingPathComponent:fileInfo.filename];
        if (fileInfo.isDirectory) {
            [NSFileManager.defaultManager createDirectoryAtPath:destItem withIntermediateDirectories:YES attributes:nil error:nil];
            return;
        }
        [NSFileManager.defaultManager createDirectoryAtPath:destItem.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
        NSError *extractError = nil;
        NSData *data = [archive extractData:fileInfo error:&extractError];
        BOOL written = data && [data writeToFile:destItem options:NSDataWritingAtomic error:&extractError];
        if (!written) {
            success = NO;
            if (error) *error = extractError;
            *stop = YES;
        }
    } error:error];
    return success;
}

+ (void)copyItem:(NSURL *)url toDirectory:(NSString *)dir completion:(void (^)(BOOL, NSString *))completion {
    NSString *dest = [dir stringByAppendingPathComponent:url.lastPathComponent];
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    [NSFileManager.defaultManager removeItemAtPath:dest error:nil];
    NSError *error = nil;
    BOOL ok = [NSFileManager.defaultManager copyItemAtURL:url toURL:[NSURL fileURLWithPath:dest] error:&error];
    completion(ok, ok ? [NSString stringWithFormat:@"Imported to %@", dest.lastPathComponent] : error.localizedDescription);
}

+ (void)handleModpackURL:(NSURL *)url completion:(void (^)(BOOL, NSString *))completion {
    NSError *error = nil;
    UZKArchive *archive = [[UZKArchive alloc] initWithPath:url.path error:&error];
    if (!archive) {
        completion(NO, error.localizedDescription ?: @"Cannot open modpack zip");
        return;
    }
    NSData *indexData = [archive extractDataFromFile:@"modrinth.index.json" error:&error];
    if (!indexData) {
        // Plain zip: extract overrides into profile directory.
        NSString *target = MVProfileDir();
        [NSFileManager.defaultManager createDirectoryAtPath:target withIntermediateDirectories:YES attributes:nil error:nil];
        dispatch_async(dispatch_get_global_queue(0, 0), ^{
            NSError *extractError = nil;
            BOOL ok = [self extractArchiveAtPath:url.path toPath:target error:&extractError];
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(ok, ok ? @"Extracted zip into profile directory" : (extractError.localizedDescription ?: @"Extract failed"));
            });
        });
        return;
    }
    NSDictionary *index = [NSJSONSerialization JSONObjectWithData:indexData options:0 error:&error];
    NSArray *files = index[@"files"];
    if (![files isKindOfClass:NSArray.class]) {
        completion(NO, @"Invalid modrinth.index.json");
        return;
    }
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        __block NSError *extractError = nil;
        NSString *dest = MVProfileDir();
        [NSFileManager.defaultManager createDirectoryAtPath:dest withIntermediateDirectories:YES attributes:nil error:nil];
        [self extractArchiveAtPath:url.path toPath:dest error:&extractError];
        NSInteger failed = 0;
        for (NSDictionary *entry in files) {
            NSString *downloadUrl = [entry[@"downloads"] firstObject];
            NSString *relative = entry[@"path"];
            if (![downloadUrl isKindOfClass:NSString.class] || ![relative isKindOfClass:NSString.class]) {
                failed++;
                continue;
            }
            // Keep files inside the profile directory.
            if ([relative containsString:@".."]) {
                failed++;
                continue;
            }
            NSString *outPath = [dest stringByAppendingPathComponent:relative];
            [NSFileManager.defaultManager createDirectoryAtPath:outPath.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
            __block NSData *data = nil;
            dispatch_semaphore_t sem = dispatch_semaphore_create(0);
            MVDownloadData(downloadUrl, ^(NSData *downloaded, NSError *downloadError) {
                data = downloaded;
                extractError = downloadError;
                dispatch_semaphore_signal(sem);
            });
            dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(120 * NSEC_PER_SEC)));
            if (data.length > 0 && [data writeToFile:outPath atomically:YES]) {
                // saved
            } else {
                failed++;
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(failed == 0, failed == 0 ? [NSString stringWithFormat:@"Modpack installed (%lu files)", (unsigned long)files.count]
                                               : [NSString stringWithFormat:@"Modpack installed with %ld failed downloads", (long)failed]);
        });
    });
}

+ (void)importURL:(NSURL *)url kind:(NSString *)kind completion:(void (^)(BOOL, NSString *))completion {
    if (!url) {
        completion(NO, @"No file selected");
        return;
    }
    [url startAccessingSecurityScopedResource];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        void (^finish)(BOOL, NSString *) = ^(BOOL ok, NSString *message) {
            [url stopAccessingSecurityScopedResource];
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(ok, message);
            });
        };
        __block NSError *error = nil;
        NSString *profileDir = MVProfileDir();
        NSString *lower = url.lastPathComponent.lowercaseString;
        if ([kind isEqualToString:@"mod"]) {
            if (![lower hasSuffix:@".jar"]) {
                finish(NO, @"Mod file must be a .jar");
                return;
            }
            [self copyItem:url toDirectory:MVModsDir() completion:finish];
        } else if ([kind isEqualToString:@"resourcepack"]) {
            if (![lower hasSuffix:@".zip"]) {
                finish(NO, @"Texture pack must be a .zip");
                return;
            }
            [self copyItem:url toDirectory:[profileDir stringByAppendingPathComponent:@"resourcepacks"] completion:finish];
        } else if ([kind isEqualToString:@"shader"]) {
            if (![lower hasSuffix:@".zip"]) {
                finish(NO, @"Shader pack must be a .zip");
                return;
            }
            [self copyItem:url toDirectory:[profileDir stringByAppendingPathComponent:@"shaderpacks"] completion:finish];
        } else if ([kind isEqualToString:@"schematic"]) {
            if (!([lower hasSuffix:@".litematic"] || [lower hasSuffix:@".schematic"] || [lower hasSuffix:@".nbt"])) {
                finish(NO, @"Schematic must be .litematic, .schematic or .nbt");
                return;
            }
            [self copyItem:url toDirectory:[profileDir stringByAppendingPathComponent:@"schematics"] completion:finish];
        } else if ([kind isEqualToString:@"touch"]) {
            if (![lower hasSuffix:@".json"]) {
                finish(NO, @"Touch control file must be .json");
                return;
            }
            NSString *destDir = [NSString stringWithFormat:@"%s/controlmap", getenv("POJAV_HOME")];
            [self copyItem:url toDirectory:destDir completion:^(BOOL ok, NSString *message) {
                if (ok) {
                    [NSFileManager.defaultManager createDirectoryAtPath:destDir withIntermediateDirectories:YES attributes:nil error:nil];
                    // Validate JSON and optionally register as gamepad layout.
                    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:[NSData dataWithContentsOfURL:url] options:0 error:&error];
                    if ([json isKindOfClass:NSDictionary.class] && json[@"buttons"]) {
                        finish(YES, [NSString stringWithFormat:@"Touch control imported: %@", url.lastPathComponent]);
                        return;
                    }
                }
                finish(ok, message);
            }];
        } else if ([kind isEqualToString:@"world"]) {
            if (![lower hasSuffix:@".zip"]) {
                finish(NO, @"World import needs a .zip");
                return;
            }
            NSString *worldsDir = [profileDir stringByAppendingPathComponent:@"worlds"];
            [NSFileManager.defaultManager createDirectoryAtPath:worldsDir withIntermediateDirectories:YES attributes:nil error:nil];
            NSString *name = url.lastPathComponent.stringByDeletingPathExtension;
            NSString *target = [worldsDir stringByAppendingPathComponent:name];
            [NSFileManager.defaultManager removeItemAtPath:target error:nil];
            NSError *extractError = nil;
            BOOL ok = [self extractArchiveAtPath:url.path toPath:target error:&extractError];
            if (!ok) {
                finish(NO, extractError.localizedDescription ?: @"World extract failed");
                return;
            }
            // Flatten a single wrapper directory if level.dat is one level down.
            if (![NSFileManager.defaultManager fileExistsAtPath:[target stringByAppendingPathComponent:@"level.dat"]]) {
                for (NSString *child in [NSFileManager.defaultManager contentsOfDirectoryAtPath:target error:nil]) {
                    NSString *nested = [target stringByAppendingPathComponent:child];
                    if ([NSFileManager.defaultManager fileExistsAtPath:[nested stringByAppendingPathComponent:@"level.dat"]]) {
                        NSString *temp = [worldsDir stringByAppendingPathComponent:@".neko_world_tmp"];
                        [NSFileManager.defaultManager removeItemAtPath:temp error:nil];
                        if ([NSFileManager.defaultManager moveItemAtPath:target toPath:temp error:nil]) {
                            [NSFileManager.defaultManager createDirectoryAtPath:target withIntermediateDirectories:YES attributes:nil error:nil];
                            for (NSString *inner in [NSFileManager.defaultManager contentsOfDirectoryAtPath:nested error:nil]) {
                                NSString *src = [nested stringByAppendingPathComponent:inner];
                                NSString *dst = [target stringByAppendingPathComponent:inner];
                                [NSFileManager.defaultManager moveItemAtPath:src toPath:dst error:nil];
                            }
                            [NSFileManager.defaultManager removeItemAtPath:temp error:nil];
                        }
                        break;
                    }
                }
            }
            finish(YES, [NSString stringWithFormat:@"World imported: %@", name]);
        } else if ([kind isEqualToString:@"modpack"]) {
            dispatch_async(dispatch_get_main_queue(), ^{
                [self handleModpackURL:url completion:finish];
            });
        } else {
            finish(NO, [NSString stringWithFormat:@"Unknown import type: %@", kind]);
        }
    });
}

@end

// MARK: - HUD
@implementation MVHudManager

+ (NSArray<NSString *> *)widgetNames {
    return @[@"FPS", @"CPS", @"Keystrokes", @"Coords", @"Direction", @"Biome", @"Ping", @"Armor", @"Potion", @"Reach",
             @"Speed", @"Durability", @"Item Counter", @"Clock", @"Real Time", @"Day", @"Weather", @"Dimension",
             @"Health", @"Hunger", @"XP", @"Target", @"Scoreboard", @"Server", @"Compass", @"Watermark"];
}

+ (NSArray<NSString *> *)toggleNames {
    // HUD-only indicators. PvP advantage toggles (Anti Bot, Fast Break, Auto Tool) were removed.
    return @[@"Sprint Reset", @"Jump Reset", @"Hit Color", @"Damage Tint", @"Crosshair", @"Enemy Info", @"Totem Pop",
             @"Potion Timer", @"Arrow Counter", @"Shield Status", @"Glowing", @"Pearl"];
}

+ (NSString *)statePath { return [MVProfileDir() stringByAppendingPathComponent:@"config/neko_hud.json"]; }
+ (NSString *)exportPath { return [MVProfileDir() stringByAppendingPathComponent:@"config/neko-hud.json"]; }

// Place enabled widgets on two columns with enough pitch so labels never overlap.
+ (NSDictionary *)snapWidgets:(NSDictionary *)widgets {
    NSMutableDictionary *out = [widgets mutableCopy];
    NSUInteger slot = 0;
    for (NSString *name in [self widgetNames]) {
        NSDictionary *info = widgets[name];
        if (![info isKindOfClass:NSDictionary.class]) continue;
        NSMutableDictionary *item = [info mutableCopy];
        if ([info[@"enabled"] boolValue]) {
            NSUInteger col = slot % 2;
            NSUInteger row = slot / 2;
            item[@"x"] = @(col == 0 ? 0.04 : 0.54);
            item[@"y"] = @(0.025 + row * 0.073);
            slot++;
        }
        out[name] = item;
    }
    return out;
}

+ (BOOL)usesLegacyDefaultLayout:(NSDictionary *)widgets {
    NSArray *names = [self widgetNames];
    for (NSUInteger i = 0; i < names.count; i++) {
        NSDictionary *info = widgets[names[i]];
        if (![info isKindOfClass:NSDictionary.class]) continue;
        double oldX = 0.04 + (i % 3) * 0.05;
        double oldY = 0.04 + ((i / 3) % 8) * 0.085;
        if (fabs([info[@"x"] doubleValue] - oldX) > 0.001 || fabs([info[@"y"] doubleValue] - oldY) > 0.001) return NO;
    }
    return YES;
}

+ (NSDictionary *)presetNamed:(NSString *)name {
    NSMutableDictionary *widgets = [NSMutableDictionary new];
    NSArray *names = [self widgetNames];
    NSArray<NSString *> *presetNames = nil;
    if ([name isEqualToString:@"Minimal"]) {
        presetNames = @[@"FPS", @"Coords", @"Watermark"];
    } else if ([name isEqualToString:@"Competitive"]) {
        presetNames = @[@"FPS", @"CPS", @"Keystrokes", @"Reach", @"Ping", @"Armor", @"Potion", @"Durability", @"Speed", @"Target"];
    } else {
        presetNames = names;
    }
    for (NSString *widget in names) {
        widgets[widget] = @{
            @"enabled": @([presetNames containsObject:widget]),
            @"x": @0.04,
            @"y": @0.025,
            @"scale": @(1.0),
            @"opacity": @(0.9),
            @"color": @"white",
            @"darkBox": @YES
        };
    }
    NSMutableDictionary *toggles = [NSMutableDictionary new];
    for (NSString *toggle in [self toggleNames]) {
        toggles[toggle] = @([toggle isEqualToString:@"Crosshair"] || [toggle isEqualToString:@"Hit Color"] || [toggle isEqualToString:@"Totem Pop"]);
    }
    return @{@"preset": name ?: @"Clean", @"widgets": [self snapWidgets:widgets], @"toggles": toggles, @"grid": @YES, @"snap": @YES, @"layoutVersion": @2};
}

+ (NSDictionary *)loadState {
    NSMutableDictionary *parsed = parseJSONFromFile([self statePath]);
    NSDictionary *state = ([parsed isKindOfClass:NSDictionary.class] && parsed[@"NSErrorObject"] == nil) ? parsed : nil;
    if (![state isKindOfClass:NSDictionary.class] || ![state[@"widgets"] isKindOfClass:NSDictionary.class]) {
        return [self presetNamed:@"Clean"];
    }
    if (![state[@"layoutVersion"] isEqual:@2]) {
        NSMutableDictionary *fixed = [state mutableCopy];
        if ([self usesLegacyDefaultLayout:state[@"widgets"]]) {
            fixed[@"widgets"] = [self snapWidgets:state[@"widgets"]];
        }
        fixed[@"layoutVersion"] = @2;
        [self saveState:fixed];
        return fixed;
    }
    return state;
}

+ (BOOL)saveState:(NSDictionary *)state {
    NSString *path = [self statePath];
    [NSFileManager.defaultManager createDirectoryAtPath:path.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
    NSData *data = [NSJSONSerialization dataWithJSONObject:state options:NSJSONWritingPrettyPrinted error:nil];
    if (!data) return NO;
    return [data writeToFile:path atomically:YES];
}

+ (BOOL)exportGameConfig:(NSDictionary *)state {
    NSString *path = [self exportPath];
    [NSFileManager.defaultManager createDirectoryAtPath:path.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
    NSData *data = [NSJSONSerialization dataWithJSONObject:state options:NSJSONWritingPrettyPrinted error:nil];
    if (!data) return NO;
    return [data writeToFile:path atomically:YES];
}

@end

// MARK: - Skins
@implementation MVSkinsManager

+ (BOOL)validateSkinPNG:(NSData *)data image:(UIImage **)outImage {
    if (data.length == 0) return NO;
    UIImage *image = [UIImage imageWithData:data];
    if (!image) return NO;
    CGSize pixel = CGSizeMake(image.size.width * image.scale, image.size.height * image.scale);
    if (pixel.width != 64 || pixel.height != 64) return NO;
    if (outImage) *outImage = image;
    return YES;
}

+ (void)lookupUsername:(NSString *)name completion:(void (^)(NSString *, NSError *))completion {
    if (name.length == 0) {
        completion(nil, [NSError errorWithDomain:@"NekoLauncher" code:10 userInfo:@{NSLocalizedDescriptionKey: @"Username is empty"}]);
        return;
    }
    NSString *url = [NSString stringWithFormat:@"https://api.mojang.com/users/profiles/minecraft/%@", MVURLEncode(name)];
    MVJSONRequest(url, @"GET", nil, ^(id json, NSError *error) {
        if (error || ![json isKindOfClass:NSDictionary.class] || !json[@"id"]) {
            completion(nil, error ?: [NSError errorWithDomain:@"NekoLauncher" code:11 userInfo:@{NSLocalizedDescriptionKey: @"Player not found"}]);
            return;
        }
        completion(json[@"id"], nil);
    });
}

+ (void)fetchSkinForUsername:(NSString *)name completion:(void (^)(UIImage *, NSData *, NSError *))completion {
    [self lookupUsername:name completion:^(NSString *uuid, NSError *error) {
        if (error || uuid.length == 0) {
            completion(nil, nil, error);
            return;
        }
        NSString *url = [NSString stringWithFormat:@"https://sessionserver.mojang.com/session/minecraft/profile/%@", uuid];
        MVJSONRequest(url, @"GET", nil, ^(id json, NSError *profileError) {
            NSArray *properties = json[@"properties"];
            NSString *encoded = nil;
            for (NSDictionary *property in properties) {
                if ([property[@"name"] isEqualToString:@"textures"]) {
                    encoded = property[@"value"];
                    break;
                }
            }
            NSData *decoded = encoded.length ? [[NSData alloc] initWithBase64EncodedString:encoded options:NSDataBase64DecodingIgnoreUnknownCharacters] : nil;
            NSDictionary *textures = decoded ? [NSJSONSerialization JSONObjectWithData:decoded options:0 error:nil] : nil;
            NSString *skinUrl = textures[@"textures"][@"SKIN"][@"url"];
            if (skinUrl.length == 0) {
                completion(nil, nil, profileError ?: [NSError errorWithDomain:@"NekoLauncher" code:12 userInfo:@{NSLocalizedDescriptionKey: @"Player has no skin"}]);
                return;
            }
            MVDownloadData(skinUrl, ^(NSData *data, NSError *downloadError) {
                UIImage *image = nil;
                if (downloadError || ![self validateSkinPNG:data image:&image]) {
                    completion(nil, nil, downloadError ?: [NSError errorWithDomain:@"NekoLauncher" code:13 userInfo:@{NSLocalizedDescriptionKey: @"Skin is not a valid 64x64 PNG"}]);
                    return;
                }
                [self storeSkinPNG:data username:name];
                completion(image, data, nil);
            });
        });
    }];
}

+ (NSString *)storeSkinPNG:(NSData *)data username:(NSString *)name {
    NSString *dir = [MVHomeDir() stringByAppendingPathComponent:@"skins"];
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *safeName = [[name componentsSeparatedByCharactersInSet:[[NSCharacterSet alphanumericCharacterSet] invertedSet]] componentsJoinedByString:@"_"];
    if (safeName.length == 0) safeName = @"skin";
    NSString *path = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.png", safeName]];
    [data writeToFile:path atomically:YES];
    return path;
}

+ (void)applySkinToProfile:(NSString *)skinPath {
    PLProfiles *profiles = PLProfiles.current;
    NSString *selectedName = profiles.selectedProfileName;
    if (selectedName.length == 0) return;
    NSMutableDictionary *profile = profiles.profiles[selectedName];
    if (!profile) return;
    if (skinPath.length > 0) profile[@"skin"] = skinPath;
    [profiles save];
}

+ (NSString *)currentSkinPath {
    NSDictionary *profile = PLProfiles.current.selectedProfile;
    NSString *path = profile[@"skin"];
    if (path.length > 0 && [NSFileManager.defaultManager fileExistsAtPath:path]) return path;
    NSString *stored = [MVHomeDir() stringByAppendingPathComponent:@"skins/current.png"];
    if ([NSFileManager.defaultManager fileExistsAtPath:stored]) return stored;
    return nil;
}

@end

// MARK: - Versions
@implementation MVVersionsManager

+ (NSArray<NSDictionary *> *)installedVersions {
    NSString *dir = [MVGameDir() stringByAppendingPathComponent:@"versions"];
    NSArray *list = [[NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil] sortedArrayUsingSelector:@selector(compare:)] ?: @[];
    NSMutableArray *result = [NSMutableArray new];
    NSString *active = MVVersionIdForProfile();
    for (NSString *name in list) {
        NSString *jsonPath = [NSString stringWithFormat:@"%@/%@/%@.json", dir, name, name];
        if (![NSFileManager.defaultManager fileExistsAtPath:jsonPath]) continue;
        NSMutableDictionary *parsedJson = parseJSONFromFile(jsonPath);
        NSDictionary *json = ([parsedJson isKindOfClass:NSDictionary.class] && parsedJson[@"NSErrorObject"] == nil) ? parsedJson : nil;
        if (!json) continue;
        NSString *type = json[@"type"] ?: @"custom";
        if (json[@"inheritsFrom"]) type = json[@"id"] ?: type;
        [result addObject:@{@"id": name, @"type": type, @"active": @([name isEqualToString:active])}];
    }
    return result;
}

+ (void)liveVersionList:(void (^)(NSArray *, NSError *))completion {
    MVJSONRequest(@"https://piston-meta.mojang.com/mc/game/version_manifest_v2.json", @"GET", nil, ^(id json, NSError *error) {
        if (error || !json[@"versions"]) {
            completion(@[], error);
            return;
        }
        setPrefObject(@"internal.latest_version", json[@"latest"]);
        remoteVersionList = [NSMutableArray new];
        [remoteVersionList addObject:@{@"id": @"latest-release", @"type": @"release"}];
        [remoteVersionList addObject:@{@"id": @"latest-snapshot", @"type": @"snapshot"}];
        [remoteVersionList addObjectsFromArray:json[@"versions"]];
        completion(remoteVersionList, nil);
    });
}

+ (NSArray<NSDictionary *> *)javaRuntimes {
    NSMutableArray *result = [NSMutableArray new];
    NSArray *paths = @[[NSString stringWithFormat:@"%@/java_runtimes", NSBundle.mainBundle.bundlePath],
                       [NSString stringWithFormat:@"%s/java_runtimes", getenv("POJAV_HOME")]];
    for (NSUInteger i = 0; i < paths.count; i++) {
        NSString *path = paths[i];
        for (NSString *name in [[NSFileManager.defaultManager contentsOfDirectoryAtPath:path error:nil] sortedArrayUsingSelector:@selector(compare:)]) {
            NSString *runtimeDir = [path stringByAppendingPathComponent:name];
            NSString *release = [NSString stringWithContentsOfFile:[runtimeDir stringByAppendingPathComponent:@"release"] encoding:NSUTF8StringEncoding error:nil];
            NSString *version = @"?";
            if (release) {
                NSArray *parts = [release componentsSeparatedByString:@"JAVA_VERSION=\""];
                if (parts.count > 1) version = [parts[1] componentsSeparatedByString:@"\""].firstObject;
            }
            [result addObject:@{@"name": name, @"version": version, @"internal": @(i == 0), @"path": runtimeDir}];
        }
    }
    return result;
}

+ (BOOL)deleteVersion:(NSString *)versionId error:(NSString **)errorMessage {
    if (versionId.length == 0) return NO;
    NSString *dir = [MVGameDir() stringByAppendingPathComponent:@"versions"];
    NSString *target = [dir stringByAppendingPathComponent:versionId];
    if (![[target stringByStandardizingPath] hasPrefix:[dir stringByStandardizingPath]]) {
        if (errorMessage) *errorMessage = @"Invalid version path";
        return NO;
    }
    NSError *error = nil;
    BOOL ok = [NSFileManager.defaultManager removeItemAtPath:target error:&error];
    if (!ok && errorMessage) *errorMessage = error.localizedDescription ?: @"Delete failed";
    return ok;
}

+ (void)repairVersion:(NSString *)versionId completion:(void (^)(BOOL, NSString *))completion {
    if (completion == nil) return;
    if (![versionId isKindOfClass:NSString.class] || versionId.length == 0) {
        completion(NO, @"No version selected");
        return;
    }
    if ([versionId containsString:@"/"] || [versionId containsString:@".."]) {
        completion(NO, @"Invalid version id");
        return;
    }
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *versionsDir = [MVGameDir() stringByAppendingPathComponent:@"versions"];
    NSString *versionDir = [versionsDir stringByAppendingPathComponent:versionId];
    [fm createDirectoryAtPath:versionsDir withIntermediateDirectories:YES attributes:nil error:nil];
    // Back up the existing version folder instead of deleting it first.
    // Fabric/Forge/Quilt version JSON and jars stay in place until the download succeeds.
    NSString *backupDir = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"neko-repair-%@", NSUUID.UUID.UUIDString]];
    BOOL hadExisting = [fm fileExistsAtPath:versionDir];
    BOOL backedUp = hadExisting && [fm copyItemAtPath:versionDir toPath:backupDir error:nil];
    __block BOOL finished = NO;
    void (^restore)(void) = ^{
        if (backedUp) {
            [fm removeItemAtPath:versionDir error:nil];
            [fm copyItemAtPath:backupDir toPath:versionDir error:nil];
        }
        [fm removeItemAtPath:backupDir error:nil];
    };
    void (^fail)(NSString *) = ^(NSString *message) {
        if (finished) return;
        finished = YES;
        restore();
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(NO, message ?: @"Repair failed while downloading");
        });
    };
    void (^run)(void) = ^{
        NSDictionary *manifestVersion = (NSDictionary *)[MinecraftResourceUtils findVersion:versionId inList:remoteVersionList];
        if (!manifestVersion) {
            // Loader version (Fabric/Forge/Quilt/NeoForge) is not in Mojang's manifest.
            // It needs an existing local JSON so the download task can resolve its base version.
            NSString *localJson = [versionDir stringByAppendingPathComponent:[versionId stringByAppendingString:@".json"]];
            NSMutableDictionary *json = parseJSONFromFile(localJson);
            if (![json isKindOfClass:NSDictionary.class] || json[@"NSErrorObject"] != nil) {
                fail(@"Version is not in the Mojang list and its local JSON is missing or unreadable");
                return;
            }
        }
        NSDictionary *version = manifestVersion ?: @{@"id": versionId, @"type": @"custom"};
        MinecraftResourceDownloadTask *task = [MinecraftResourceDownloadTask new];
        task.handleError = ^{
            fail(@"Repair failed while downloading");
        };
        dispatch_async(dispatch_get_global_queue(0, 0), ^{
            [task downloadVersion:version];
        });
        // Poll until download progress finishes.
        dispatch_async(dispatch_get_main_queue(), ^{
            NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t) {
                if (finished) {
                    [t invalidate];
                    return;
                }
                if (task.progress.finished) {
                    finished = YES;
                    [t invalidate];
                    [fm removeItemAtPath:backupDir error:nil];
                    completion(YES, [NSString stringWithFormat:@"Repaired %@", versionId]);
                }
            }];
            (void)timer;
        });
    };
    [self liveVersionList:^(NSArray *versions, NSError *error) {
        if (error && remoteVersionList.count == 0) {
            restore();
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(NO, error.localizedDescription ?: @"Cannot fetch version manifest");
            });
            return;
        }
        run();
    }];
}

// Download the Mojang version profile JSON, write versions/<id>/<id>.json,
// then let repairVersion download the client jar, libraries, natives and assets.
+ (void)installVanillaVersion:(NSString *)versionId completion:(void (^)(BOOL, NSString *))completion {
    if (completion == nil) return;
    if (![versionId isKindOfClass:NSString.class] || versionId.length == 0 || [versionId containsString:@"/"] || [versionId containsString:@".."]) {
        completion(NO, @"Invalid version id");
        return;
    }
    [self liveVersionList:^(NSArray *versions, NSError *error) {
        NSDictionary *version = nil;
        for (NSDictionary *v in versions) {
            if ([v isKindOfClass:NSDictionary.class] && [v[@"id"] isEqualToString:versionId]) { version = v; break; }
        }
        if (!version) {
            NSMutableDictionary *manifest = parseJSONFromFile([MVHomeDir() stringByAppendingPathComponent:@"version_manifest_v2.json"]);
            for (NSDictionary *v in [manifest isKindOfClass:NSDictionary.class] ? manifest[@"versions"] : nil) {
                if ([v isKindOfClass:NSDictionary.class] && [v[@"id"] isEqualToString:versionId]) { version = v; break; }
            }
        }
        NSString *url = version[@"url"];
        if (![url isKindOfClass:NSString.class] || url.length == 0) {
            completion(NO, error.localizedDescription ?: @"Version not found on Mojang");
            return;
        }
        MVDownloadData(url, ^(NSData *data, NSError *downloadError) {
            id profile = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
            if (downloadError || ![profile isKindOfClass:NSDictionary.class]) {
                completion(NO, downloadError.localizedDescription ?: @"Cannot download version JSON");
                return;
            }
            NSString *versionsDir = [MVGameDir() stringByAppendingPathComponent:@"versions"];
            NSString *versionDir = [versionsDir stringByAppendingPathComponent:versionId];
            NSError *fileError = nil;
            [NSFileManager.defaultManager createDirectoryAtPath:versionDir withIntermediateDirectories:YES attributes:nil error:nil];
            NSString *jsonPath = [versionDir stringByAppendingPathComponent:[versionId stringByAppendingString:@".json"]];
            if (![data writeToFile:jsonPath options:NSDataWritingAtomic error:&fileError]) {
                completion(NO, fileError.localizedDescription ?: @"Cannot save version JSON");
                return;
            }
            [self repairVersion:versionId completion:completion];
        });
    }];
}

// Loader version list, same endpoints as Witch Launcher (Fabric, Quilt, Forge, NeoForge).
+ (void)fetchLoaderVersions:(NSString *)loader mcVersion:(NSString *)mcVersion completion:(void (^)(NSArray *versions, NSError *error))completion {
    if (completion == nil) return;
    NSString *mc = mcVersion ?: @"";
    if (mc.length == 0) {
        completion(@[], [NSError errorWithDomain:@"NekoLauncher" code:20 userInfo:@{NSLocalizedDescriptionKey: @"No Minecraft version selected"}]);
        return;
    }
    NSString *apiURL = nil;
    BOOL forgeList = NO;
    if ([loader isEqualToString:@"Fabric"]) {
        apiURL = [NSString stringWithFormat:@"https://meta.fabricmc.net/v2/versions/loader/%@", MVURLEncode(mc)];
    } else if ([loader isEqualToString:@"Quilt"]) {
        apiURL = [NSString stringWithFormat:@"https://meta.quiltmc.org/v3/versions/loader/%@", MVURLEncode(mc)];
    } else if ([loader isEqualToString:@"Forge"]) {
        apiURL = [NSString stringWithFormat:@"https://bmclapi2.bangbang93.com/forge/minecraft/%@", MVURLEncode(mc)];
        forgeList = YES;
    } else if ([loader isEqualToString:@"NeoForge"]) {
        apiURL = @"https://maven.neoforged.net/api/maven/versions/releases/net/neoforged/neoforge";
    }
    if (apiURL == nil) {
        completion(@[], [NSError errorWithDomain:@"NekoLauncher" code:21 userInfo:@{NSLocalizedDescriptionKey: @"Unknown loader"}]);
        return;
    }
    MVJSONRequest(apiURL, @"GET", nil, ^(id json, NSError *error) {
        if (error) {
            completion(@[], error);
            return;
        }
        NSMutableArray *result = [NSMutableArray new];
        if ([loader isEqualToString:@"Fabric"] || [loader isEqualToString:@"Quilt"]) {
            for (NSDictionary *entry in [json isKindOfClass:NSArray.class] ? json : @[]) {
                if (![entry isKindOfClass:NSDictionary.class]) continue;
                NSDictionary *loaderInfo = [entry[@"loader"] isKindOfClass:NSDictionary.class] ? entry[@"loader"] : nil;
                NSString *ver = loaderInfo[@"version"];
                if (![ver isKindOfClass:NSString.class] || ver.length == 0) continue;
                NSString *name = [NSString stringWithFormat:@"%@-loader-%@-%@", loader.lowercaseString, ver, mc];
                NSString *base = [loader isEqualToString:@"Fabric"] ? @"https://meta.fabricmc.net/v2/versions/loader" : @"https://meta.quiltmc.org/v3/versions/loader";
                [result addObject:@{
                    @"name": name, @"version": ver, @"mc_version": mc,
                    @"stable": @([loaderInfo[@"stable"] boolValue]),
                    @"url": [NSString stringWithFormat:@"%@/%@/%@/profile/json", base, mc, ver]
                }];
            }
        } else if (forgeList) {
            for (id entry in [json isKindOfClass:NSArray.class] ? json : @[]) {
                NSString *ver = [entry isKindOfClass:NSDictionary.class] ? entry[@"version"] : ([entry isKindOfClass:NSString.class] ? entry : nil);
                if (![ver isKindOfClass:NSString.class] || ver.length == 0) continue;
                [result addObject:@{@"name": [NSString stringWithFormat:@"forge-%@-%@", mc, ver], @"version": ver, @"mc_version": mc, @"stable": @YES}];
            }
        } else if ([loader isEqualToString:@"NeoForge"]) {
            NSArray *all = [json isKindOfClass:NSDictionary.class] ? json[@"versions"] : ([json isKindOfClass:NSArray.class] ? json : nil);
            NSArray *parts = [mc componentsSeparatedByString:@"."];
            NSString *prefix = parts.count >= 3 ? [NSString stringWithFormat:@"%@.%@", parts[1], parts[2]] : (parts.count == 2 ? parts[1] : @"");
            for (id verObj in all ?: @[]) {
                NSString *ver = [verObj isKindOfClass:NSString.class] ? verObj : nil;
                if (ver.length == 0 || (prefix.length > 0 && ![ver hasPrefix:prefix])) continue;
                [result addObject:@{@"name": [NSString stringWithFormat:@"neoforge-%@-%@", mc, ver], @"version": ver, @"mc_version": mc, @"stable": @YES}];
            }
            [result sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
                return [b[@"version"] compare:a[@"version"] options:NSNumericSearch];
            }];
        }
        completion(result, nil);
    });
}

// Fabric/Quilt: write the loader profile JSON into versions/<name>/ then fetch the base version.
+ (void)installLoaderProfile:(NSDictionary *)entry loader:(NSString *)loader mcVersion:(NSString *)mcVersion completion:(void (^)(BOOL, NSString *))completion {
    if (completion == nil) return;
    NSString *name = entry[@"name"];
    NSString *url = entry[@"url"];
    if (![name isKindOfClass:NSString.class] || name.length == 0 || ![url isKindOfClass:NSString.class] || url.length == 0) {
        completion(NO, @"Unsupported loader entry");
        return;
    }
    MVDownloadData(url, ^(NSData *data, NSError *downloadError) {
        id profile = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        if (downloadError || ![profile isKindOfClass:NSDictionary.class]) {
            completion(NO, downloadError.localizedDescription ?: @"Cannot download loader profile");
            return;
        }
        NSString *versionDir = [MVGameDir() stringByAppendingPathComponent:[@"versions" stringByAppendingPathComponent:name]];
        [NSFileManager.defaultManager createDirectoryAtPath:versionDir withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *jsonPath = [versionDir stringByAppendingPathComponent:[name stringByAppendingString:@".json"]];
        if (![data writeToFile:jsonPath options:NSDataWritingAtomic error:nil]) {
            completion(NO, @"Cannot save loader profile JSON");
            return;
        }
        [self installVanillaVersion:mcVersion completion:^(BOOL ok, NSString *message) {
            if (!ok) {
                completion(NO, message);
                return;
            }
            // Download the loader libraries and create/select a profile for it.
            [self repairVersion:name completion:^(BOOL loaderOK, NSString *loaderMessage) {
                if (!loaderOK) {
                    completion(NO, loaderMessage ?: message);
                    return;
                }
                [PLProfiles updateCurrent];
                NSMutableDictionary *profile = [PLProfiles.current.selectedProfile isKindOfClass:NSDictionary.class]
                    ? [PLProfiles.current.selectedProfile mutableCopy] : [NSMutableDictionary dictionary];
                profile[@"lastVersionId"] = name;
                NSString *profileName = PLProfiles.current.selectedProfileName ?: @"(Default)";
                if (PLProfiles.current.profiles) {
                    PLProfiles.current.profiles[profileName] = profile;
                    [PLProfiles.current save];
                    [PLProfiles updateCurrent];
                }
                completion(YES, [NSString stringWithFormat:@"%@ installed", name]);
            }];
        }];
    });
}

// Minimal stored (no compression) zip writer for profile export.
static void MVAppendLE32(NSMutableData *data, uint32_t value) {
    uint8_t bytes[4] = {value & 0xff, (value >> 8) & 0xff, (value >> 16) & 0xff, (value >> 24) & 0xff};
    [data appendBytes:bytes length:4];
}
static void MVAppendLE16(NSMutableData *data, uint16_t value) {
    uint8_t bytes[2] = {value & 0xff, (value >> 8) & 0xff};
    [data appendBytes:bytes length:2];
}
static uint32_t MVCrc32(const uint8_t *bytes, NSUInteger length) {
    static uint32_t table[256];
    static BOOL ready = NO;
    if (!ready) {
        for (uint32_t i = 0; i < 256; i++) {
            uint32_t c = i;
            for (int k = 0; k < 8; k++) c = (c & 1) ? (0xEDB88320u ^ (c >> 1)) : (c >> 1);
            table[i] = c;
        }
        ready = YES;
    }
    uint32_t crc = 0xFFFFFFFFu;
    for (NSUInteger i = 0; i < length; i++) crc = table[(crc ^ bytes[i]) & 0xff] ^ (crc >> 8);
    return crc ^ 0xFFFFFFFFu;
}

static NSData *MVBuildZip(NSDictionary<NSString *, NSData *> *entries) {
    NSMutableData *out = [NSMutableData new];
    NSMutableData *central = [NSMutableData new];
    for (NSString *name in entries.allKeys) {
        NSData *data = entries[name];
        NSData *nameData = [name dataUsingEncoding:NSUTF8StringEncoding];
        uint32_t crc = MVCrc32(data.bytes, data.length);
        uint32_t offset = (uint32_t)out.length;
        MVAppendLE32(out, 0x04034b50);
        MVAppendLE16(out, 20);
        MVAppendLE16(out, 0);
        MVAppendLE16(out, 0); // stored
        MVAppendLE16(out, 0);
        MVAppendLE16(out, 0);
        MVAppendLE32(out, crc);
        MVAppendLE32(out, (uint32_t)data.length);
        MVAppendLE32(out, (uint32_t)data.length);
        MVAppendLE16(out, (uint16_t)nameData.length);
        MVAppendLE16(out, 0);
        [out appendData:nameData];
        [out appendData:data];

        MVAppendLE32(central, 0x02014b50);
        MVAppendLE16(central, 20);
        MVAppendLE16(central, 20);
        MVAppendLE16(central, 0);
        MVAppendLE16(central, 0);
        MVAppendLE16(central, 0);
        MVAppendLE16(central, 0);
        MVAppendLE32(central, crc);
        MVAppendLE32(central, (uint32_t)data.length);
        MVAppendLE32(central, (uint32_t)data.length);
        MVAppendLE16(central, (uint16_t)nameData.length);
        MVAppendLE16(central, 0);
        MVAppendLE16(central, 0);
        MVAppendLE16(central, 0);
        MVAppendLE16(central, 0);
        MVAppendLE32(central, 0);
        MVAppendLE32(central, offset);
        [central appendData:nameData];
    }
    uint32_t centralOffset = (uint32_t)out.length;
    [out appendData:central];
    MVAppendLE32(out, 0x06054b50);
    MVAppendLE16(out, 0);
    MVAppendLE16(out, 0);
    MVAppendLE16(out, (uint16_t)entries.count);
    MVAppendLE16(out, (uint16_t)entries.count);
    MVAppendLE32(out, (uint32_t)central.length);
    MVAppendLE32(out, centralOffset);
    MVAppendLE16(out, 0);
    return out;
}

+ (BOOL)exportSelectedProfileToURL:(NSURL *)url error:(NSString **)errorMessage {
    PLProfiles *profiles = PLProfiles.current;
    NSString *name = profiles.selectedProfileName;
    NSDictionary *profile = profiles.selectedProfile;
    if (name.length == 0 || !profile) {
        if (errorMessage) *errorMessage = @"No profile selected";
        return NO;
    }
    NSMutableDictionary *entries = [NSMutableDictionary new];
    NSDictionary *export = @{@"profiles": @{name: profile}, @"selectedProfile": name};
    entries[@"launcher_profiles.json"] = [NSJSONSerialization dataWithJSONObject:export options:NSJSONWritingPrettyPrinted error:nil];
    NSString *modsDir = MVModsDir();
    for (NSString *file in [NSFileManager.defaultManager contentsOfDirectoryAtPath:modsDir error:nil]) {
        if (![file hasSuffix:@".jar"]) continue;
        NSData *data = [NSData dataWithContentsOfFile:[modsDir stringByAppendingPathComponent:file]];
        if (data) entries[[@"mods/" stringByAppendingString:file]] = data;
    }
    NSData *zip = MVBuildZip(entries);
    [url startAccessingSecurityScopedResource];
    NSError *error = nil;
    BOOL ok = [zip writeToURL:url options:NSDataWritingAtomic error:&error];
    [url stopAccessingSecurityScopedResource];
    if (!ok && errorMessage) *errorMessage = error.localizedDescription ?: @"Cannot write zip";
    return ok;
}

+ (BOOL)importZipAtURL:(NSURL *)url error:(NSString **)errorMessage {
    __block BOOL success = NO;
    __block NSString *message = nil;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    [MVImportManager importURL:url kind:@"modpack" completion:^(BOOL ok, NSString *msg) {
        success = ok;
        message = msg;
        dispatch_semaphore_signal(sem);
    }];
    dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(120 * NSEC_PER_SEC)));
    if (!success && errorMessage) *errorMessage = message ?: @"Import failed";
    return success;
}

@end

// MARK: - Accounts
@implementation MVAccountsManager

+ (NSArray<NSDictionary *> *)accounts {
    NSString *dir = [MVHomeDir() stringByAppendingPathComponent:@"accounts"];
    NSArray *files = [[NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil] sortedArrayUsingSelector:@selector(compare:)] ?: @[];
    NSMutableArray *result = [NSMutableArray new];
    NSString *selected = [self selectedAccountName];
    for (NSString *file in files) {
        if (![file hasSuffix:@".json"]) continue;
        NSString *username = file.stringByDeletingPathExtension;
        NSMutableDictionary *parsedData = parseJSONFromFile([dir stringByAppendingPathComponent:file]);
        NSDictionary *data = ([parsedData isKindOfClass:NSDictionary.class] && parsedData[@"NSErrorObject"] == nil) ? parsedData : @{};
        NSString *type = data[@"elyBy"] ? @"Ely.by" : (data[@"expiresAt"] ? @"Microsoft" : @"Offline");
        [result addObject:@{@"username": username, @"type": type, @"selected": @([username isEqualToString:selected])}];
    }
    return result;
}

+ (NSString *)selectedAccountName {
    NSString *name = getPrefObject(@"internal.selected_account");
    return [name isKindOfClass:NSString.class] ? name : @"";
}

+ (BOOL)addOfflineAccount:(NSString *)username error:(NSString **)errorMessage {
    if (username.length < 3 || username.length > 16) {
        if (errorMessage) *errorMessage = @"Username must be 3-16 characters";
        return NO;
    }
    LocalAuthenticator *auth = [[LocalAuthenticator alloc] initWithInput:username];
    __block BOOL ok = NO;
    [auth loginWithCallback:^(id status, BOOL success) {
        ok = success;
    }];
    if (ok) {
        setPrefObject(@"internal.selected_account", username);
        BaseAuthenticator.current = auth;
    } else if (errorMessage) {
        *errorMessage = @"Cannot save account";
    }
    return ok;
}

+ (void)addElyByAccount:(NSString *)username password:(NSString *)password completion:(void (^)(BOOL, NSString *))completion {
    if (username.length == 0 || password.length == 0) {
        completion(NO, @"Email and password are required");
        return;
    }
    NSDictionary *body = @{
        @"agent": @{@"name": @"Minecraft", @"version": @1},
        @"username": username,
        @"password": password,
        @"clientToken": NSUUID.UUID.UUIDString,
        @"requestUser": @YES
    };
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://authserver.ely.by/auth/authenticate"]];
    request.HTTPMethod = @"POST";
    request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:kMVUserAgent forHTTPHeaderField:@"User-Agent"];
    [[NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSDictionary *json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        if (error || !json[@"accessToken"] || !json[@"selectedProfile"]) {
            NSString *message = json[@"errorMessage"] ?: error.localizedDescription ?: @"Ely.by login failed";
            dispatch_async(dispatch_get_main_queue(), ^{ completion(NO, message); });
            return;
        }
        NSString *name = json[@"selectedProfile"][@"name"] ?: username;
        NSDictionary *account = @{
            @"username": name,
            @"accessToken": json[@"accessToken"],
            @"clientToken": json[@"clientToken"] ?: @"",
            @"profileId": json[@"selectedProfile"][@"id"] ?: @"00000000-0000-0000-0000-000000000000",
            @"elyBy": @YES
        };
        NSString *dir = [MVHomeDir() stringByAppendingPathComponent:@"accounts"];
        [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *path = [dir stringByAppendingPathComponent:[name stringByAppendingString:@".json"]];
        NSError *writeError = saveJSONToFile(account, path);
        if (writeError) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(NO, writeError.localizedDescription); });
            return;
        }
        setPrefObject(@"internal.selected_account", name);
        dispatch_async(dispatch_get_main_queue(), ^{
            BaseAuthenticator.current = [BaseAuthenticator loadSavedName:name];
            completion(YES, [NSString stringWithFormat:@"Signed in as %@ (Ely.by)", name]);
        });
    }] resume];
}

+ (BOOL)selectAccount:(NSString *)username error:(NSString **)errorMessage {
    NSString *path = [NSString stringWithFormat:@"%s/accounts/%@.json", getenv("POJAV_HOME"), username];
    if (![NSFileManager.defaultManager fileExistsAtPath:path]) {
        if (errorMessage) *errorMessage = @"Account file not found";
        return NO;
    }
    BaseAuthenticator *auth = [BaseAuthenticator loadSavedName:username];
    if (!auth) {
        if (errorMessage) *errorMessage = @"Cannot load account";
        return NO;
    }
    BaseAuthenticator.current = auth;
    setPrefObject(@"internal.selected_account", username);
    return YES;
}

+ (BOOL)deleteAccount:(NSString *)username error:(NSString **)errorMessage {
    NSString *path = [NSString stringWithFormat:@"%s/accounts/%@.json", getenv("POJAV_HOME"), username];
    NSMutableDictionary *parsedData = parseJSONFromFile(path);
    NSDictionary *data = ([parsedData isKindOfClass:NSDictionary.class] && parsedData[@"NSErrorObject"] == nil) ? parsedData : @{};
    if ([data[@"xuid"] isKindOfClass:NSString.class]) [MicrosoftAuthenticator clearTokenDataOfProfile:data[@"xuid"]];
    NSError *error = nil;
    BOOL ok = [NSFileManager.defaultManager removeItemAtPath:path error:&error];
    if (ok && [[self selectedAccountName] isEqualToString:username]) {
        NSString *next = @"";
        for (NSDictionary *acc in [self accounts]) {
            next = acc[@"username"];
            break;
        }
        setPrefObject(@"internal.selected_account", next);
    }
    if (!ok && errorMessage) *errorMessage = error.localizedDescription ?: @"Delete failed";
    return ok;
}

@end

// MARK: - Launch
static MinecraftResourceDownloadTask *gMVLaunchTask;
static NSTimer *gMVProgressTimer;

@implementation MVLaunchManager

+ (void)invokeAfterJITEnabled:(void (^)(void))handler {
    BOOL hasTrollStoreJIT = getEntitlementValue(@"jb.pmap_cs.custom_trust");
    if (isJITEnabled(false)) {
        handler();
        return;
    } else if (hasTrollStoreJIT) {
        NSURL *jitURL = [NSURL URLWithString:[NSString stringWithFormat:@"apple-magnifier://enable-jit?bundle-id=%@", NSBundle.mainBundle.bundleIdentifier]];
        [UIApplication.sharedApplication openURL:jitURL options:@{} completionHandler:nil];
    } else if (getPrefBool(@"debug.debug_skip_wait_jit")) {
        handler();
        return;
    } else if (@available(iOS 17.4, *)) {
        NSString *scriptDataString = @"";
        if (DeviceNeedsDebugJITMapping()) {
            NSData *scriptData = [NSData dataWithContentsOfFile:[NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"UniversalJIT26.js"]];
            scriptDataString = [@"&script-data=" stringByAppendingString:[scriptData base64EncodedStringWithOptions:0]];
        }
        [UIApplication.sharedApplication openURL:[NSURL URLWithString:[NSString stringWithFormat:@"stikjit://enable-jit?bundle-id=%@&pid=%d%@", NSBundle.mainBundle.bundleIdentifier, getpid(), scriptDataString]] options:@{} completionHandler:nil];
    } else {
        [UIApplication.sharedApplication openURL:[NSURL URLWithString:[NSString stringWithFormat:@"sidestore://sidejit-enable?pid=%d", getpid()]] options:@{} completionHandler:nil];
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:localize(@"launcher.wait_jit.title", nil)
        message:hasTrollStoreJIT ? localize(@"launcher.wait_jit_trollstore.message", nil) : localize(@"launcher.wait_jit.message", nil)
        preferredStyle:UIAlertControllerStyleAlert];
    UIWindow *window = UIApplication.sharedApplication.windows.firstObject;
    [window.rootViewController presentViewController:alert animated:YES completion:nil];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        while (!isJITEnabled(false)) usleep(1000 * 200);
        dispatch_async(dispatch_get_main_queue(), ^{
            [alert dismissViewControllerAnimated:YES completion:handler];
        });
    });
}

+ (void)reportProgress:(void (^)(NSString *))progress text:(NSString *)text {
    if (!progress) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        progress(text);
    });
}

// Runs on a background queue. Repairs files once when preflight reports damage.
+ (NSDictionary *)runPreflightWithProgress:(void (^)(NSString *))progress {
    [self reportProgress:progress text:@"Preflight: checking Java, version files, libraries, natives, assets..."];
    NSDictionary *preflight = [MVPreflight runWithProgress:progress];
    if ([preflight[@"needsRepair"] boolValue] && (getPrefBool(@"video.auto_repair") || getPrefBool(@"video.safe_retry"))) {
        [self reportProgress:progress text:@"Repair: missing or corrupt files found, repairing..."];
        NSString *versionId = preflight[@"versionId"] ?: MVVersionIdForProfile();
        __block BOOL repairFinished = NO;
        dispatch_async(dispatch_get_main_queue(), ^{
            [MVVersionsManager repairVersion:versionId completion:^(BOOL ok, NSString *message) {
                (void)ok;
                (void)message;
                repairFinished = YES;
            }];
        });
        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:240];
        while (!repairFinished && deadline.timeIntervalSinceNow > 0) {
            usleep(200 * 1000);
        }
        [self reportProgress:progress text:@"Preflight: verifying files after repair..."];
        preflight = [MVPreflight runWithProgress:progress];
    }
    return preflight;
}

+ (void)launchSelectedProfileFromVC:(UIViewController *)vc progress:(void (^)(NSString *))progress completion:(void (^)(BOOL, NSString *))completion {
    if (BaseAuthenticator.current == nil) {
        NSString *selected = [MVAccountsManager selectedAccountName];
        if (selected.length > 0) {
            NSString *error = nil;
            [MVAccountsManager selectAccount:selected error:&error];
        }
    }
    if (BaseAuthenticator.current == nil) {
        completion(NO, @"Add and select an account first");
        return;
    }
    if (gMVLaunchTask) {
        completion(NO, @"A download or launch is already running");
        return;
    }
    void (^start)(void) = ^{
        dispatch_async(dispatch_get_global_queue(0, 0), ^{
            // Preflight: Java, version.json, client.jar, libraries, natives, assets, permissions, locks, RAM.
            NSDictionary *preflight = @{@"ok": @YES, @"issues": @[]};
            if (getPrefBool(@"video.auto_preflight")) {
                preflight = [self runPreflightWithProgress:progress];
                if (![preflight[@"ok"] boolValue]) {
                    NSArray *issues = preflight[@"issues"];
                    NSString *message = [NSString stringWithFormat:@"Preflight failed: %@", [issues componentsJoinedByString:@"; "] ?: @"unknown error"];
                    dispatch_async(dispatch_get_main_queue(), ^{
                        gMVLaunchTask = nil;
                        if (completion) completion(NO, message);
                    });
                    return;
                }
            }
            [self reportProgress:progress text:@"Launch: starting Minecraft..."];
            dispatch_async(dispatch_get_main_queue(), ^{
                NSString *versionId = MVVersionIdForProfile();
                NSDictionary *version = (NSDictionary *)[MinecraftResourceUtils findVersion:versionId inList:remoteVersionList];
                if (!version) version = @{@"id": versionId, @"type": @"custom"};
                gMVLaunchTask = [MinecraftResourceDownloadTask new];
                __weak MinecraftResourceDownloadTask *weakTask = gMVLaunchTask;
                gMVLaunchTask.handleError = ^{
                    dispatch_async(dispatch_get_main_queue(), ^{
                        [gMVProgressTimer invalidate];
                        gMVProgressTimer = nil;
                        gMVLaunchTask = nil;
                        if (completion) completion(NO, @"Download failed. Check the log and your connection.");
                    });
                };
                dispatch_async(dispatch_get_global_queue(0, 0), ^{
                    [weakTask downloadVersion:version];
                });
                [gMVProgressTimer invalidate];
                gMVProgressTimer = [NSTimer scheduledTimerWithTimeInterval:0.4 repeats:YES block:^(NSTimer *timer) {
                    MinecraftResourceDownloadTask *task = gMVLaunchTask;
                    if (!task) {
                        [timer invalidate];
                        return;
                    }
                    NSProgress *p = task.progress;
                    NSString *text = p.localizedAdditionalDescription ?: @"Preparing...";
                    if (progress) progress([NSString stringWithFormat:@"Download: %@", text]);
                    if (p.finished) {
                        [timer invalidate];
                        gMVProgressTimer = nil;
                        NSDictionary *metadata = task.metadata;
                        gMVLaunchTask = nil;
                        if (!metadata) {
                            if (completion) completion(NO, @"Version files are incomplete");
                            return;
                        }
                        if (progress) progress(@"Launch: starting Minecraft...");
                        [self invokeAfterJITEnabled:^{
                            UIWindow *window = vc.view.window ?: UIApplication.sharedApplication.windows.firstObject;
                            UIKit_launchMinecraftSurfaceVC(window, metadata);
                            if (progress) progress(@"Running");
                            if (completion) completion(YES, @"Minecraft launched");
                        }];
                    }
                }];
            });
        });
    };
    if (remoteVersionList.count > 2) {
        start();
    } else {
        [MVVersionsManager liveVersionList:^(NSArray *versions, NSError *error) {
            if (versions.count == 0) {
                completion(NO, error.localizedDescription ?: @"Cannot reach Mojang servers");
                return;
            }
            start();
        }];
    }
}

@end
