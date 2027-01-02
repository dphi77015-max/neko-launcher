#import <UIKit/UIKit.h>

// MARK: - Paths
NSString *MVHomeDir(void);
NSString *MVGameDir(void);
NSString *MVProfileDir(void);
NSString *MVModsDir(void);
NSString *MVVersionIdForProfile(void);
NSString *MVLoaderForProfile(void);
NSString *MVGameVersionForProfile(void);

// MARK: - Theme
@interface MVTheme : NSObject
+ (UIColor *)bg;
+ (UIColor *)panel;
+ (UIColor *)panelLight;
+ (UIColor *)border;
+ (UIColor *)purple;
+ (UIColor *)green;
+ (UIColor *)dim;
+ (UIFont *)font:(CGFloat)size weight:(UIFontWeight)weight;
+ (UIView *)card;
+ (UILabel *)label:(NSString *)text font:(UIFont *)font color:(UIColor *)color;
+ (UIButton *)button:(NSString *)title color:(UIColor *)color;
+ (UIButton *)glassButton:(NSString *)title symbol:(NSString *)symbol;
+ (void)toast:(NSString *)text inView:(UIView *)view;
+ (UIImage *)logoImage:(CGFloat)size;
@end

// MARK: - Managers
@interface MVModsManager : NSObject
+ (void)search:(NSString *)query type:(NSString *)projectType completion:(void (^)(NSArray *hits, NSError *error))completion;
+ (NSArray<NSDictionary *> *)installedMods;
+ (NSArray<NSDictionary *> *)installedContentType:(NSString *)projectType;
+ (BOOL)isInstalledProject:(NSString *)projectId;
+ (void)search:(NSString *)query type:(NSString *)projectType source:(NSString *)source offset:(NSInteger)offset completion:(void (^)(NSArray *hits, NSError *error))completion;
+ (void)installProject:(NSDictionary *)hit completion:(void (^)(BOOL ok, NSString *message))completion;
+ (void)installProjectId:(NSString *)projectId type:(NSString *)projectType completion:(void (^)(BOOL ok, NSString *message))completion;
+ (BOOL)setMod:(NSString *)fileName enabled:(BOOL)enabled;
+ (BOOL)removeMod:(NSString *)fileName;
+ (NSInteger)cleanMods;
@end

@interface MVImportManager : NSObject
+ (void)importURL:(NSURL *)url kind:(NSString *)kind completion:(void (^)(BOOL ok, NSString *message))completion;
+ (BOOL)extractArchiveAtPath:(NSString *)zipPath toPath:(NSString *)destDir error:(NSError **)error;
@end

@interface MVHudManager : NSObject
+ (NSArray<NSString *> *)widgetNames;
+ (NSArray<NSString *> *)toggleNames;
+ (NSDictionary *)presetNamed:(NSString *)name;
+ (NSDictionary *)loadState;
+ (BOOL)saveState:(NSDictionary *)state;
+ (BOOL)exportGameConfig:(NSDictionary *)state;
+ (NSString *)statePath;
+ (NSString *)exportPath;
@end

@interface MVSkinsManager : NSObject
+ (void)lookupUsername:(NSString *)name completion:(void (^)(NSString *uuid, NSError *error))completion;
+ (void)fetchSkinForUsername:(NSString *)name completion:(void (^)(UIImage *image, NSData *png, NSError *error))completion;
+ (BOOL)validateSkinPNG:(NSData *)data image:(UIImage **)outImage;
+ (NSString *)storeSkinPNG:(NSData *)data username:(NSString *)name;
+ (void)applySkinToProfile:(NSString *)skinPath;
+ (NSString *)currentSkinPath;
@end

@interface MVVersionsManager : NSObject
+ (NSArray<NSDictionary *> *)installedVersions;
+ (NSArray<NSDictionary *> *)javaRuntimes;
+ (BOOL)deleteVersion:(NSString *)versionId error:(NSString **)errorMessage;
+ (void)repairVersion:(NSString *)versionId completion:(void (^)(BOOL ok, NSString *message))completion;
+ (void)installVanillaVersion:(NSString *)versionId completion:(void (^)(BOOL ok, NSString *message))completion;
+ (void)fetchLoaderVersions:(NSString *)loader mcVersion:(NSString *)mcVersion completion:(void (^)(NSArray *versions, NSError *error))completion;
+ (void)installLoaderProfile:(NSDictionary *)entry loader:(NSString *)loader mcVersion:(NSString *)mcVersion completion:(void (^)(BOOL ok, NSString *message))completion;
+ (BOOL)exportSelectedProfileToURL:(NSURL *)url error:(NSString **)errorMessage;
+ (BOOL)importZipAtURL:(NSURL *)url error:(NSString **)errorMessage;
+ (void)liveVersionList:(void (^)(NSArray *versions, NSError *error))completion;
@end

@interface MVAccountsManager : NSObject
+ (NSArray<NSDictionary *> *)accounts;
+ (NSString *)selectedAccountName;
+ (BOOL)addOfflineAccount:(NSString *)username error:(NSString **)errorMessage;
+ (void)addElyByAccount:(NSString *)username password:(NSString *)password completion:(void (^)(BOOL ok, NSString *message))completion;
+ (BOOL)selectAccount:(NSString *)username error:(NSString **)errorMessage;
+ (BOOL)deleteAccount:(NSString *)username error:(NSString **)errorMessage;
@end

@interface MVLaunchManager : NSObject
+ (void)launchSelectedProfileFromVC:(UIViewController *)vc progress:(void (^)(NSString *text))progress completion:(void (^)(BOOL ok, NSString *message))completion;
+ (void)invokeAfterJITEnabled:(void (^)(void))handler;
+ (void)reportProgress:(void (^)(NSString *text))progress text:(NSString *)text;
+ (NSDictionary *)runPreflightWithProgress:(void (^)(NSString *text))progress;
@end

// MARK: - Hiiro MC Render
@interface MVHiiroRender : NSObject
+ (NSString *)configPath;
+ (NSString *)renderLogPath;
+ (NSString *)shaderCachePath;
+ (NSDictionary *)defaults;
+ (NSDictionary *)normalize:(NSDictionary *)raw;
+ (NSDictionary *)loadConfig;
+ (BOOL)saveConfig:(NSDictionary *)config;
+ (void)resetDefaults;
+ (NSDictionary *)capabilities;
+ (NSDictionary *)effectiveConfig;
+ (BOOL)applyToEnvironment;
+ (void)logRender:(NSString *)line;
+ (NSDictionary *)telemetry;
+ (NSInteger)shaderCacheEntries;
+ (NSInteger)clearShaderCache;
+ (NSInteger)rebuildShaderCache;
+ (BOOL)isSafeMode;
+ (void)setSafeMode:(BOOL)enabled;
+ (NSString *)summaryForConfig:(NSDictionary *)config;
@end

@interface MVPreflight : NSObject
+ (NSString *)resolveVersionId:(NSString *)versionId;
+ (NSDictionary *)versionJSONForId:(NSString *)versionId;
+ (int)requiredJavaMajorForVersion:(NSString *)versionId;
+ (NSArray<NSString *> *)issueListForVersion:(NSString *)versionId needsRepair:(BOOL *)outNeedsRepair;
+ (NSDictionary *)runWithProgress:(void (^)(NSString *text))progress;
+ (NSArray<NSString *> *)applySafeModeIsolation;
+ (NSInteger)restoreSafeModeIsolation;
@end

@interface MVCrashParser : NSObject
+ (NSString *)maskedText:(NSString *)text;
+ (NSArray<NSString *> *)errorLinesFromLog:(NSString *)log limit:(NSInteger)limit;
+ (NSDictionary *)classifyLog:(NSString *)log exitCode:(int)code;
+ (NSString *)latestLogText;
+ (NSString *)diagnosticReportWithExitCode:(int)code;
+ (void)presentCrashAlertForCode:(int)code info:(NSDictionary *)info;
+ (void)handleExitCode:(int)code;
@end

// MARK: - Screens
@interface MinevexHomeViewController : UIViewController
- (void)reloadData;
@end
@interface MinevexVersionsViewController : UIViewController
- (void)reloadData;
@end
@interface MinevexModsViewController : UIViewController
- (void)reloadData;
@end
@interface MinevexImportViewController : UIViewController
@end
@interface MinevexHudViewController : UIViewController
- (void)reloadData;
@end
@interface MinevexSkinsViewController : UIViewController
@end
@interface MinevexAccountsViewController : UIViewController
- (void)reloadData;
@end
@interface MinevexSettingsViewController : UIViewController
- (void)reloadData;
@end
@interface MinevexRendererViewController : UIViewController
- (void)reloadData;
@end

@interface MinevexMainViewController : UIViewController
- (void)refreshAll;
@end
