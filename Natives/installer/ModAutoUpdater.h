#import <Foundation/Foundation.h>

// Updates the mods of a profile so they match the Minecraft version and
// mod loader of that profile. Mods are identified by SHA-1 through Modrinth.
@interface ModAutoUpdater : NSObject

// Returns "minecraftVersion|loader" for the version id (e.g. "1.21.1|fabric")
// or nil when the version has no supported mod loader.
+ (NSString *)targetKeyForVersionId:(NSString *)versionId;

// Checks every jar in <profile game dir>/mods and replaces Modrinth mods that
// do not support the target version. The completion block runs on the main
// queue. unavailable counts mods with no compatible file on Modrinth.
+ (void)updateModsForProfile:(NSDictionary *)profile
                   targetKey:(NSString *)targetKey
                  completion:(void (^)(NSUInteger updated, NSUInteger unchanged, NSUInteger unavailable))completion;

@end
