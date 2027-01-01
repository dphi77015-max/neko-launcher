#include <CommonCrypto/CommonDigest.h>

#import "AFNetworking.h"
#import "LauncherPreferences.h"
#import "ModAutoUpdater.h"
#import "ios_uikit_bridge.h"
#import "utils.h"

static NSString *const kModrinthAPIBase = @"https://api.modrinth.com/v2";
static NSString *const kModrinthUserAgent = @"NekoLauncher-iOS/1.0 (https://github.com/dphi77015-max/neko-launcher)";

@implementation ModAutoUpdater

#pragma mark - Public API

+ (NSString *)targetKeyForVersionId:(NSString *)versionId {
    NSString *loader = nil;
    NSString *minecraftVersion = [self minecraftVersionForVersionId:versionId loader:&loader];
    if (minecraftVersion.length == 0 || loader.length == 0) {
        return nil;
    }
    return [NSString stringWithFormat:@"%@|%@", minecraftVersion, loader];
}

+ (void)updateModsForProfile:(NSDictionary *)profile
                   targetKey:(NSString *)targetKey
                  completion:(void (^)(NSUInteger, NSUInteger, NSUInteger))completion {
    NSArray<NSString *> *target = [targetKey componentsSeparatedByString:@"|"];
    if (target.count != 2) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(0, 0, 0);
        });
        return;
    }
    NSString *minecraftVersion = target[0];
    NSString *loader = target[1];
    NSDictionary *profileCopy = [profile copy];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSUInteger updated = 0, unchanged = 0, unavailable = 0;
        NSString *modsPath = [[self resolvedGameDirForProfile:profileCopy] stringByAppendingPathComponent:@"mods"];
        NSArray<NSString *> *files = [NSFileManager.defaultManager contentsOfDirectoryAtPath:modsPath error:nil];
        for (NSString *fileName in files) {
            if (![fileName.pathExtension.lowercaseString isEqualToString:@"jar"]) {
                continue;
            }
            NSString *jarPath = [modsPath stringByAppendingPathComponent:fileName];
            NSData *jarData = [NSData dataWithContentsOfFile:jarPath];
            if (!jarData) {
                unavailable++;
                continue;
            }
            NSString *sha1 = [self sha1OfData:jarData];
            NSDictionary *versionInfo = [self getJSONFromURL:
                [NSString stringWithFormat:@"%@/version_file/%@", kModrinthAPIBase, sha1]
                params:@{@"algorithm": @"sha1"}];
            if (![versionInfo isKindOfClass:NSDictionary.class]) {
                unavailable++;
                continue;
            }

            NSArray *gameVersions = [versionInfo[@"game_versions"] isKindOfClass:NSArray.class] ? versionInfo[@"game_versions"] : @[];
            NSArray *loaders = [versionInfo[@"loaders"] isKindOfClass:NSArray.class] ? versionInfo[@"loaders"] : @[];
            if ([gameVersions containsObject:minecraftVersion] && [loaders containsObject:loader]) {
                unchanged++;
                continue;
            }

            NSString *projectId = versionInfo[@"project_id"];
            if (![projectId isKindOfClass:NSString.class] || projectId.length == 0) {
                unavailable++;
                continue;
            }

            NSDictionary *params = @{
                @"game_versions": [self jsonArrayString:@[minecraftVersion]],
                @"loaders": [self jsonArrayString:@[loader]]
            };
            id versions = [self getJSONFromURL:
                [NSString stringWithFormat:@"%@/project/%@/version", kModrinthAPIBase, projectId]
                params:params];
            if (![versions isKindOfClass:NSArray.class]) {
                unavailable++;
                continue;
            }

            NSDictionary *targetVersion = nil;
            for (NSDictionary *candidate in versions) {
                if (![candidate isKindOfClass:NSDictionary.class]) continue;
                if (![candidate[@"game_versions"] isKindOfClass:NSArray.class] ||
                    ![candidate[@"game_versions"] containsObject:minecraftVersion]) continue;
                if (![candidate[@"loaders"] isKindOfClass:NSArray.class] ||
                    ![candidate[@"loaders"] containsObject:loader]) continue;
                if (![candidate[@"files"] isKindOfClass:NSArray.class] ||
                    [candidate[@"files"] count] == 0) continue;
                targetVersion = candidate;
                break;
            }
            if (!targetVersion) {
                unavailable++;
                continue;
            }

            NSArray *versionFiles = targetVersion[@"files"];
            NSDictionary *primaryFile = nil;
            for (NSDictionary *file in versionFiles) {
                if (![file isKindOfClass:NSDictionary.class]) continue;
                if ([file[@"primary"] boolValue]) {
                    primaryFile = file;
                    break;
                }
            }
            if (!primaryFile) {
                primaryFile = versionFiles.firstObject;
            }
            NSString *url = primaryFile[@"url"];
            NSString *newName = primaryFile[@"filename"];
            NSString *newSha1 = primaryFile[@"hashes"][@"sha1"];
            if (![url isKindOfClass:NSString.class] || url.length == 0 ||
                ![newName isKindOfClass:NSString.class] || newName.length == 0) {
                unavailable++;
                continue;
            }
            if ([newSha1 isKindOfClass:NSString.class] && [newSha1 isEqualToString:sha1]) {
                unchanged++;
                continue;
            }

            NSData *newData = [self downloadDataFromURL:url expectedSHA1:newSha1];
            if (!newData) {
                unavailable++;
                continue;
            }

            NSString *tempPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
                [NSString stringWithFormat:@"nekoupdate-%@", newName]];
            NSError *writeError = nil;
            if (![newData writeToFile:tempPath options:NSDataWritingAtomic error:&writeError]) {
                NSLog(@"[ModAutoUpdater] Failed to write %@: %@", newName, writeError.localizedDescription);
                unavailable++;
                continue;
            }

            NSString *destPath = [modsPath stringByAppendingPathComponent:newName];
            NSError *fileError = nil;
            if (![NSFileManager.defaultManager removeItemAtPath:jarPath error:&fileError]) {
                NSLog(@"[ModAutoUpdater] Failed to remove %@: %@", fileName, fileError.localizedDescription);
                [NSFileManager.defaultManager removeItemAtPath:tempPath error:nil];
                unavailable++;
                continue;
            }
            if (![destPath isEqualToString:jarPath] && [NSFileManager.defaultManager fileExistsAtPath:destPath]) {
                [NSFileManager.defaultManager removeItemAtPath:destPath error:nil];
            }
            fileError = nil;
            if (![NSFileManager.defaultManager moveItemAtPath:tempPath toPath:destPath error:&fileError]) {
                NSLog(@"[ModAutoUpdater] Failed to install %@: %@", newName, fileError.localizedDescription);
                // Put the old mod back so the player does not lose it
                [jarData writeToFile:jarPath options:NSDataWritingAtomic error:nil];
                [NSFileManager.defaultManager removeItemAtPath:tempPath error:nil];
                unavailable++;
                continue;
            }

            NSLog(@"[ModAutoUpdater] Updated %@ -> %@ for Minecraft %@ (%@)",
                fileName, newName, minecraftVersion, loader);
            updated++;
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(updated, unchanged, unavailable);
        });
    });
}

#pragma mark - Profile helpers

+ (NSString *)resolvedGameDirForProfile:(NSDictionary *)profile {
    NSString *gameDir = profile[@"gameDir"];
    if (![gameDir isKindOfClass:NSString.class] || gameDir.length == 0) {
        gameDir = @".";
    }
    NSString *instancesDir = [NSString stringWithFormat:@"%s/instances/%@",
        getenv("POJAV_HOME"), getPrefObject(@"general.game_directory")];
    return [[instancesDir stringByAppendingPathComponent:gameDir] stringByStandardizingPath];
}

#pragma mark - Version resolution

+ (NSDictionary *)versionJsonForId:(NSString *)versionId {
    if (versionId.length == 0) return nil;
    NSString *path = [NSString stringWithFormat:@"%1$s/versions/%2$@/%2$@.json",
        getenv("POJAV_GAME_DIR"), versionId];
    NSMutableDictionary *json = parseJSONFromFile(path);
    if (json[@"NSErrorObject"]) return nil;
    return json;
}

+ (NSDictionary *)manifestEntryForLatest:(NSString *)which {
    id manifest = [self getJSONFromURL:@"https://piston-meta.mojang.com/mc/game/version_manifest_v2.json" params:nil];
    if (![manifest isKindOfClass:NSDictionary.class]) return nil;
    NSString *latestId = manifest[@"latest"][which];
    if (![latestId isKindOfClass:NSString.class] || latestId.length == 0) return nil;
    for (NSDictionary *entry in manifest[@"versions"]) {
        if ([entry[@"id"] isEqualToString:latestId]) {
            return entry;
        }
    }
    return @{@"id": latestId};
}

+ (NSString *)minecraftVersionForVersionId:(NSString *)versionId loader:(NSString **)outLoader {
    if (![versionId isKindOfClass:NSString.class] || versionId.length == 0) return nil;

    NSString *resolvedId = versionId;
    NSDictionary *json = [self versionJsonForId:resolvedId];
    BOOL isLatestRelease = [versionId isEqualToString:@"latest-release"];
    BOOL isLatestSnapshot = [versionId isEqualToString:@"latest-snapshot"];
    if (!json && (isLatestRelease || isLatestSnapshot)) {
        NSString *which = isLatestRelease ? @"release" : @"snapshot";
        NSString *cached = getPrefObject([@"internal.latest_version." stringByAppendingString:which]);
        NSDictionary *manifestEntry = nil;
        if ([cached isKindOfClass:NSString.class] && cached.length > 0) {
            resolvedId = cached;
            json = [self versionJsonForId:resolvedId];
        }
        if (!json) {
            manifestEntry = [self manifestEntryForLatest:which];
            if ([manifestEntry[@"id"] isKindOfClass:NSString.class]) {
                resolvedId = manifestEntry[@"id"];
                json = [self versionJsonForId:resolvedId];
            }
        }
        if (!json && [manifestEntry[@"url"] isKindOfClass:NSString.class]) {
            id remoteJson = [self getJSONFromURL:manifestEntry[@"url"] params:nil];
            if ([remoteJson isKindOfClass:NSDictionary.class]) {
                json = remoteJson;
            }
        }
    }

    NSString *minecraftVersion = nil;
    if ([json isKindOfClass:NSDictionary.class]) {
        NSString *inheritsFrom = json[@"inheritsFrom"];
        if ([inheritsFrom isKindOfClass:NSString.class] && inheritsFrom.length > 0) {
            minecraftVersion = inheritsFrom;
        } else if ([json[@"id"] isKindOfClass:NSString.class] && [json[@"id"] length] > 0) {
            minecraftVersion = json[@"id"];
        }
    }
    if (minecraftVersion.length == 0) {
        minecraftVersion = [self guessMinecraftVersionFromId:resolvedId];
    }
    if (outLoader) {
        *outLoader = [self loaderFromJson:json fallbackId:resolvedId];
    }
    return minecraftVersion;
}

+ (NSString *)loaderFromJson:(NSDictionary *)json fallbackId:(NSString *)versionId {
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    if ([versionId isKindOfClass:NSString.class]) {
        [parts addObject:versionId];
    }
    if ([json[@"libraries"] isKindOfClass:NSArray.class]) {
        for (NSDictionary *library in json[@"libraries"]) {
            if ([library isKindOfClass:NSDictionary.class] && [library[@"name"] isKindOfClass:NSString.class]) {
                [parts addObject:library[@"name"]];
            }
        }
    }
    NSString *joined = [parts componentsJoinedByString:@" "].lowercaseString;
    if ([joined containsString:@"neoforge"]) return @"neoforge";
    if ([joined containsString:@"quilt"]) return @"quilt";
    if ([joined containsString:@"fabric"]) return @"fabric";
    if ([joined containsString:@"forge"]) return @"forge";
    return nil;
}

+ (NSString *)guessMinecraftVersionFromId:(NSString *)versionId {
    if (![versionId isKindOfClass:NSString.class] || versionId.length == 0) return nil;
    NSRegularExpression *versionRegex = [NSRegularExpression regularExpressionWithPattern:@"^\\d+\\.\\d+(\\.\\d+)?$|^\\d{2}w\\d{2}[a-z]$"
        options:0 error:nil];
    NSMutableArray<NSString *> *versionParts = [NSMutableArray array];
    for (NSString *part in [versionId componentsSeparatedByString:@"-"]) {
        if ([versionRegex firstMatchInString:part options:0 range:NSMakeRange(0, part.length)]) {
            [versionParts addObject:part];
        }
    }
    if (versionParts.count == 0) {
        return versionId;
    }
    // Forge ids look like "<mc>-forge-<forgeVersion>", loader ids look like
    // "fabric-loader-<loaderVersion>-<mc>".
    NSString *lower = versionId.lowercaseString;
    if ([lower containsString:@"forge"]) {
        return versionParts.firstObject;
    }
    return versionParts.lastObject;
}

#pragma mark - Modrinth requests

+ (NSString *)jsonArrayString:(NSArray<NSString *> *)array {
    NSData *data = [NSJSONSerialization dataWithJSONObject:array options:0 error:nil];
    if (!data) return @"[]";
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"[]";
}

+ (id)getJSONFromURL:(NSString *)urlString params:(NSDictionary *)params {
    __block id result = nil;
    dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
    AFHTTPSessionManager *manager = [AFHTTPSessionManager manager];
    manager.responseSerializer = [AFJSONResponseSerializer serializer];
    [manager.requestSerializer setValue:kModrinthUserAgent forHTTPHeaderField:@"User-Agent"];
    [manager GET:urlString parameters:params headers:nil progress:nil
    success:^(NSURLSessionDataTask *task, id responseObject) {
        result = responseObject;
        dispatch_semaphore_signal(semaphore);
    } failure:^(NSURLSessionDataTask *task, NSError *error) {
        NSInteger status = [task.response isKindOfClass:NSHTTPURLResponse.class]
            ? [(NSHTTPURLResponse *)task.response statusCode] : -1;
        if (status != 404) {
            NSLog(@"[ModAutoUpdater] Request failed (%ld): %@", (long)status, error.localizedDescription);
        }
        dispatch_semaphore_signal(semaphore);
    }];
    if (dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, 30 * NSEC_PER_SEC)) != 0) {
        NSLog(@"[ModAutoUpdater] Request timed out: %@", urlString);
    }
    return result;
}

+ (NSData *)downloadDataFromURL:(NSString *)urlString expectedSHA1:(NSString *)expectedSHA1 {
    __block NSData *result = nil;
    dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlString]];
    [request setValue:kModrinthUserAgent forHTTPHeaderField:@"User-Agent"];
    NSURLSessionDataTask *task = [NSURLSession.sharedSession dataTaskWithRequest:request
    completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (!error) {
            result = data;
        } else {
            NSLog(@"[ModAutoUpdater] Download failed: %@", error.localizedDescription);
        }
        dispatch_semaphore_signal(semaphore);
    }];
    [task resume];
    if (dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, 60 * NSEC_PER_SEC)) != 0) {
        [task cancel];
        return nil;
    }
    if (!result) return nil;
    if ([expectedSHA1 isKindOfClass:NSString.class] && expectedSHA1.length > 0 &&
        ![expectedSHA1 isEqualToString:[self sha1OfData:result]]) {
        NSLog(@"[ModAutoUpdater] SHA1 mismatch for %@", urlString.lastPathComponent);
        return nil;
    }
    return result;
}

+ (NSString *)sha1OfData:(NSData *)data {
    unsigned char digest[CC_SHA1_DIGEST_LENGTH];
    CC_SHA1(data.bytes, (CC_LONG)data.length, digest);
    NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA1_DIGEST_LENGTH * 2];
    for (int i = 0; i < CC_SHA1_DIGEST_LENGTH; i++) {
        [hex appendFormat:@"%02x", digest[i]];
    }
    return hex;
}

@end
