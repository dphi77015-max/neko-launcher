#import <UIKit/UIKit.h>

NSMutableArray<NSDictionary *> *localVersionList, *remoteVersionList;

@interface LauncherNavigationController : UINavigationController

@property(nonatomic) UIProgressView *progressViewMain, *progressViewSub;
@property(nonatomic) UILabel* progressText;

- (void)enterModInstallerWithPath:(NSString *)path hitEnterAfterWindowShown:(BOOL)hitEnter;
- (void)enterModInstaller;
- (void)fetchLocalVersionList;
- (void)showProfilePicker;
- (void)launchOrShowProgressFromSender:(id)sender;
- (void)setInteractionEnabled:(BOOL)enable forDownloading:(BOOL)downloading;

@end
