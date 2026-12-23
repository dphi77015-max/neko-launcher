//
//  StikDebugEngine.m
//  Amethyst
//
//  ★ Task291（PocketJ 对标移植 · 内置 JIT 第一阶段）：实现见头文件注释。
//  移植自 EricoEC/PocketJLauncher v1.4 Natives/stikdebug/StikDebugEngine.m
//  （AGPL-3.0，与 LICENSE.md 兼容；上游 StikDebug 同为 AGPL-3.0）。
//  与上游差异：i18n 走本仓 localize 四表；路径语义一致
//  （App Support/Pairing 权威副本 + Documents 用户落地副本）；FFI 隧道
//  主体（idevice.h / libidevice_ffi.a / 进程内附加协议）不入第一阶段，
//  待 appex helper 构建路径落成后随第二阶段回归。
//

#import "StikDebugEngine.h"
#import "utils.h"

#import <arpa/inet.h>
#import <sys/socket.h>
#import <unistd.h>

static NSString *const kAme291StikDebugErrorDomain = @"Prisma.StikDebug";

@implementation StikDebugEngine

+ (instancetype)sharedEngine {
    static StikDebugEngine *engine;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ engine = [StikDebugEngine new]; });
    return engine;
}

- (NSString *)pairingFilePath {
    NSURL *support = [NSFileManager.defaultManager
        URLForDirectory:NSApplicationSupportDirectory
               inDomain:NSUserDomainMask
      appropriateForURL:nil
                 create:YES
                  error:nil];
    NSURL *directory = [support URLByAppendingPathComponent:@"Pairing"
                                                isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:directory
                           withIntermediateDirectories:YES
                                            attributes:nil
                                                 error:nil];
    [directory setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil];
    return [[directory URLByAppendingPathComponent:@"pairingFile.plist"] path];
}

- (NSString *)documentsPairingFilePath {
    NSURL *documents = [NSFileManager.defaultManager
        URLForDirectory:NSDocumentDirectory
               inDomain:NSUserDomainMask
      appropriateForURL:nil
                 create:YES
                  error:nil];
    return [[documents URLByAppendingPathComponent:@"pairingFile.plist"] path];
}

/// 配对数据合法性：非空 + 可解析为 plist 字典（PocketJ 同口径）
- (BOOL)ame291_validatePairingData:(NSData *)data error:(NSError **)error {
    if (data.length == 0) {
        if (error) {
            *error = [NSError errorWithDomain:kAme291StikDebugErrorDomain code:-30
                userInfo:@{NSLocalizedDescriptionKey: localize(@"ame291.jit.pairing_empty", nil)}];
        }
        return NO;
    }
    NSError *plistError = nil;
    id plist = [NSPropertyListSerialization propertyListWithData:data
        options:NSPropertyListImmutable format:nil error:&plistError];
    if (![plist isKindOfClass:NSDictionary.class]) {
        if (error) {
            *error = plistError ?: [NSError errorWithDomain:kAme291StikDebugErrorDomain code:-31
                userInfo:@{NSLocalizedDescriptionKey: localize(@"ame291.jit.pairing_invalid", nil)}];
        }
        return NO;
    }
    return YES;
}

- (BOOL)protectPairingFileAtPath:(NSString *)path error:(NSError **)error {
    if (![NSFileManager.defaultManager setAttributes:@{
        NSFilePosixPermissions: @0600,
        NSFileProtectionKey: NSFileProtectionCompleteUntilFirstUserAuthentication
    } ofItemAtPath:path error:error]) return NO;
    NSURL *url = [NSURL fileURLWithPath:path];
    return [url setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:error];
}

- (BOOL)writePairingData:(NSData *)data toPath:(NSString *)path error:(NSError **)error {
    if (![self ame291_validatePairingData:data error:error]) return NO;
    NSDataWritingOptions options = NSDataWritingAtomic | NSDataWritingFileProtectionCompleteUntilFirstUserAuthentication;
    if (![data writeToFile:path options:options error:error]) return NO;
    return [self protectPairingFileAtPath:path error:error];
}

- (BOOL)synchronizePairingFileFromDocuments:(NSError **)error {
    NSString *source = self.documentsPairingFilePath;
    NSString *privatePath = self.pairingFilePath;
    if (![NSFileManager.defaultManager fileExistsAtPath:source]) {
        return self.hasPairingFile && [self protectPairingFileAtPath:privatePath error:error];
    }
    if (![self protectPairingFileAtPath:source error:error]) return NO;
    NSData *data = [NSData dataWithContentsOfFile:source options:0 error:error];
    if (![self ame291_validatePairingData:data error:error]) return NO;
    NSData *current = [NSData dataWithContentsOfFile:privatePath];
    if ([current isEqualToData:data]) return [self protectPairingFileAtPath:privatePath error:error];
    return [self writePairingData:data toPath:privatePath error:error];
}

- (BOOL)hasPairingFile {
    return [NSFileManager.defaultManager fileExistsAtPath:self.pairingFilePath];
}

- (BOOL)importPairingFileAtURL:(NSURL *)URL error:(NSError **)error {
    BOOL accessing = [URL startAccessingSecurityScopedResource];
    NSData *data = [NSData dataWithContentsOfURL:URL options:0 error:error];
    if (accessing) [URL stopAccessingSecurityScopedResource];
    NSString *legacyPath = self.documentsPairingFilePath;
    // Preserve manual imports already placed in Documents, while new installs
    // use one private application-support file.
    if ([NSFileManager.defaultManager fileExistsAtPath:legacyPath] &&
        ![self writePairingData:data toPath:legacyPath error:error]) return NO;
    return [self writePairingData:data toPath:self.pairingFilePath error:error];
}

- (BOOL)deletePairingFile:(NSError **)error {
    NSFileManager *manager = NSFileManager.defaultManager;
    for (NSString *path in @[self.pairingFilePath, self.documentsPairingFilePath]) {
        if ([manager fileExistsAtPath:path] && ![manager removeItemAtPath:path error:error]) return NO;
    }
    return YES;
}

- (NSURL *)exportablePairingFileURL:(NSError **)error {
    if (![self synchronizePairingFileFromDocuments:error] && !self.hasPairingFile) return nil;
    NSData *data = [NSData dataWithContentsOfFile:self.pairingFilePath options:0 error:error];
    if (![self ame291_validatePairingData:data error:error]) return nil;
    NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
    if (![NSFileManager.defaultManager createDirectoryAtPath:directory
        withIntermediateDirectories:NO attributes:@{NSFilePosixPermissions: @0700} error:error]) return nil;
    NSString *path = [directory stringByAppendingPathComponent:@"pairingFile.plist"];
    if (![self writePairingData:data toPath:path error:error]) {
        [NSFileManager.defaultManager removeItemAtPath:directory error:nil];
        return nil;
    }
    return [NSURL fileURLWithPath:path];
}

- (void)checkLocalDevVPNWithCompletion:(void (^)(BOOL connected))completion {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        int descriptor = socket(AF_INET, SOCK_STREAM, 0);
        BOOL connected = NO;
        if (descriptor >= 0) {
            struct timeval timeout = {.tv_sec = 0, .tv_usec = 600000};
            setsockopt(descriptor, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
            struct sockaddr_in address = {0};
            address.sin_family = AF_INET;
            address.sin_port = htons(49152);
            if (inet_pton(AF_INET, "10.7.0.1", &address.sin_addr) == 1) {
                connected = connect(descriptor, (const struct sockaddr *)&address,
                                    sizeof(address)) == 0;
            }
            close(descriptor);
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(connected);
        });
    });
}

@end
