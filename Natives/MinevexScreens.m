#import "Minevex.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
#import "utils.h"
#import "ios_uikit_bridge.h"
#import "LauncherPreferencesViewController.h"
#import "LauncherProfilesViewController.h"
#import "LauncherProfileEditorViewController.h"
#import "LauncherPrefManageJREViewController.h"
#import "CustomControlsViewController.h"
#import "AccountListViewController.h"
#import "installer/ForgeInstallViewController.h"
#import "authenticator/BaseAuthenticator.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static UIScrollView *MVScrollContainer(UIView *host, UIStackView **outStack) {
    UIScrollView *scroll = [UIScrollView new];
    scroll.alwaysBounceVertical = YES;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [host addSubview:scroll];
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:host.safeAreaLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:host.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:host.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:host.bottomAnchor]
    ]];
    UIStackView *stack = [UIStackView new];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:12],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:14],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-14],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-28]
    ]];
    *outStack = stack;
    return scroll;
}

static UILabel *MVBadge(NSString *text, UIColor *color) {
    UILabel *label = [MVTheme label:[NSString stringWithFormat:@" %@ ", text] font:[MVTheme font:11 weight:UIFontWeightSemibold] color:color];
    label.backgroundColor = [color colorWithAlphaComponent:0.16];
    label.layer.cornerRadius = 8;
    label.layer.masksToBounds = YES;
    label.textAlignment = NSTextAlignmentCenter;
    return label;
}

static UIButton *MVActionButton(NSString *title, UIColor *color, id target, SEL action) {
    UIButton *button = [MVTheme button:title color:color];
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

static void MVAlert(UIViewController *vc, NSString *title, NSString *message) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [vc presentViewController:alert animated:YES completion:nil];
}

static void MVPresentModal(UIViewController *vc, UIViewController *present) {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:present];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    UINavigationBarAppearance *appearance = [UINavigationBarAppearance new];
    [appearance configureWithOpaqueBackground];
    appearance.backgroundColor = [MVTheme bg];
    appearance.titleTextAttributes = @{NSForegroundColorAttributeName: UIColor.whiteColor};
    nav.navigationBar.standardAppearance = appearance;
    nav.navigationBar.scrollEdgeAppearance = appearance;
    [vc presentViewController:nav animated:YES completion:nil];
}

// MARK: - Home
@interface MinevexHomeViewController ()
@property(nonatomic) UIImageView *skinView;
@property(nonatomic) UILabel *playerLabel;
@property(nonatomic) UILabel *titleLabel;
@property(nonatomic) UILabel *infoLabel;
@property(nonatomic) UILabel *statusLabel;
@property(nonatomic) UIButton *playButton;
@property(nonatomic) UIButton *versionButton;
@property(nonatomic) UILabel *badgeLabel;
@property(nonatomic) NSString *skinUsername;
@property(nonatomic) UIStackView *columns;
@end

@implementation MinevexHomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;

    CAGradientLayer *glow = [CAGradientLayer layer];
    glow.colors = @[(__bridge id)[MVTheme purple].CGColor, (__bridge id)[MVTheme green].CGColor];
    glow.startPoint = CGPointMake(0, 0);
    glow.endPoint = CGPointMake(1, 1);
    glow.cornerRadius = 24;
    glow.opacity = 0.20;
    [self.view.layer insertSublayer:glow atIndex:0];
    self.view.layer.cornerRadius = 24;
    self.view.layer.masksToBounds = YES;

    UIStackView *stack = nil;
    MVScrollContainer(self.view, &stack);

    // Two columns in landscape: player card on the left, controls and PLAY on the right.
    self.columns = [UIStackView new];
    self.columns.axis = UILayoutConstraintAxisHorizontal;
    self.columns.spacing = 12;
    self.columns.alignment = UIStackViewAlignmentTop;
    [stack addArrangedSubview:self.columns];

    UIView *hero = [MVTheme card];
    hero.backgroundColor = [UIColor colorWithWhite:0.06 alpha:0.55];
    [self.columns addArrangedSubview:hero];
    NSLayoutConstraint *heroWidth = [hero.widthAnchor constraintEqualToConstant:168];
    heroWidth.priority = UILayoutPriorityDefaultHigh;
    heroWidth.active = YES;
    self.skinView = [[UIImageView alloc] initWithImage:[MVTheme logoImage:110]];
    self.skinView.contentMode = UIViewContentModeScaleAspectFit;
    self.skinView.image = nil;
    self.skinView.layer.cornerRadius = 18;
    self.skinView.layer.masksToBounds = YES;
    self.skinView.backgroundColor = [UIColor colorWithWhite:1 alpha:0.04];
    self.skinView.translatesAutoresizingMaskIntoConstraints = NO;
    [hero addSubview:self.skinView];
    self.playerLabel = [MVTheme label:@"" font:[MVTheme font:16 weight:UIFontWeightBold] color:UIColor.whiteColor];
    self.playerLabel.textAlignment = NSTextAlignmentCenter;
    self.playerLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [hero addSubview:self.playerLabel];
    UILabel *hint = [MVTheme label:@"Minecraft Java Edition" font:[MVTheme font:11 weight:UIFontWeightMedium] color:[MVTheme dim]];
    hint.textAlignment = NSTextAlignmentCenter;
    hint.translatesAutoresizingMaskIntoConstraints = NO;
    [hero addSubview:hint];
    [NSLayoutConstraint activateConstraints:@[
        [self.skinView.topAnchor constraintEqualToAnchor:hero.topAnchor constant:14],
        [self.skinView.centerXAnchor constraintEqualToAnchor:hero.centerXAnchor],
        [self.skinView.widthAnchor constraintEqualToConstant:110],
        [self.skinView.heightAnchor constraintEqualToConstant:110],
        [self.playerLabel.topAnchor constraintEqualToAnchor:self.skinView.bottomAnchor constant:8],
        [self.playerLabel.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:8],
        [self.playerLabel.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-8],
        [hint.topAnchor constraintEqualToAnchor:self.playerLabel.bottomAnchor constant:2],
        [hint.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:8],
        [hint.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-8],
        [hint.bottomAnchor constraintEqualToAnchor:hero.bottomAnchor constant:-12]
    ]];

    UIView *controlCard = [MVTheme card];
    [self.columns addArrangedSubview:controlCard];
    [controlCard setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *controlStack = [UIStackView new];
    controlStack.axis = UILayoutConstraintAxisVertical;
    controlStack.spacing = 10;
    controlStack.translatesAutoresizingMaskIntoConstraints = NO;
    [controlCard addSubview:controlStack];
    [NSLayoutConstraint activateConstraints:@[
        [controlStack.topAnchor constraintEqualToAnchor:controlCard.topAnchor constant:16],
        [controlStack.leadingAnchor constraintEqualToAnchor:controlCard.leadingAnchor constant:16],
        [controlStack.trailingAnchor constraintEqualToAnchor:controlCard.trailingAnchor constant:-16],
        [controlStack.bottomAnchor constraintEqualToAnchor:controlCard.bottomAnchor constant:-16]
    ]];

    self.titleLabel = [MVTheme label:@"NEKO LAUNCHER" font:[MVTheme font:26 weight:UIFontWeightHeavy] color:UIColor.whiteColor];
    [controlStack addArrangedSubview:self.titleLabel];
    self.badgeLabel = MVBadge(@"Hiiro MC Render", [MVTheme green]);
    self.badgeLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.badgeLabel setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *badgeRow = [[UIStackView alloc] initWithArrangedSubviews:@[self.badgeLabel, [UIView new]]];
    badgeRow.axis = UILayoutConstraintAxisHorizontal;
    badgeRow.spacing = 6;
    [controlStack addArrangedSubview:badgeRow];
    self.versionButton = [MVTheme glassButton:@"Change version" symbol:@"chevron.down"];
    [self.versionButton addTarget:self action:@selector(changeVersion) forControlEvents:UIControlEventTouchUpInside];
    [controlStack addArrangedSubview:self.versionButton];
    self.infoLabel = [MVTheme label:@"" font:[MVTheme font:14 weight:UIFontWeightMedium] color:[MVTheme dim]];
    [controlStack addArrangedSubview:self.infoLabel];
    self.playButton = MVActionButton(@"PLAY", [MVTheme purple], self, @selector(play));
    self.playButton.titleLabel.font = [MVTheme font:20 weight:UIFontWeightHeavy];
    self.playButton.contentEdgeInsets = UIEdgeInsetsMake(14, 24, 14, 24);
    self.playButton.layer.cornerRadius = 20;
    [self.playButton.heightAnchor constraintGreaterThanOrEqualToConstant:52].active = YES;
    [controlStack addArrangedSubview:self.playButton];
    self.statusLabel = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightMedium] color:[MVTheme dim]];
    [controlStack addArrangedSubview:self.statusLabel];

    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(reloadData) name:@"LauncherProfileDidChange" object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleLaunchRequested) name:@"MVLaunchRequested" object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleCrashDetected:) name:@"MVCrashDetected" object:nil];
    [self reloadData];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if ([self.view.layer.sublayers.firstObject isKindOfClass:CAGradientLayer.class]) {
        self.view.layer.sublayers.firstObject.frame = self.view.bounds;
    }
    self.columns.axis = self.view.bounds.size.width >= 500 ? UILayoutConstraintAxisHorizontal : UILayoutConstraintAxisVertical;
}

- (void)handleLaunchRequested {
    self.playButton.enabled = YES;
    [self play];
}

- (void)handleCrashDetected:(NSNotification *)notification {
    NSString *category = notification.userInfo[@"category"] ?: @"unknown";
    NSString *reason = notification.userInfo[@"reason"] ?: @"";
    self.playButton.enabled = YES;
    self.playButton.alpha = 1.0;
    self.statusLabel.text = [NSString stringWithFormat:@"Crash detected: %@ — %@", category, reason];
}

- (void)reloadData {
    PLProfiles *profiles = PLProfiles.current;
    [PLProfiles updateCurrent];
    NSString *profileName = PLProfiles.current.selectedProfileName ?: @"";
    NSDictionary *profile = PLProfiles.current.selectedProfile;
    self.playerLabel.text = [MVAccountsManager selectedAccountName].length ? [MVAccountsManager selectedAccountName] : @"Offline";
    NSString *versionId = MVVersionIdForProfile();
    self.titleLabel.text = localize(@"NEKO LAUNCHER", nil);
    NSString *loader = MVLoaderForProfile().capitalizedString;
    int javaMajor = [MVPreflight requiredJavaMajorForVersion:versionId];
    NSString *javaTag = javaMajor <= 8 ? @"1_16_5_older" : @"1_17_newer";
    BOOL javaReady = getSelectedJavaHome(javaTag, javaMajor).length > 0;
    NSString *javaText = javaReady ? [NSString stringWithFormat:@"Java %d", javaMajor] : [NSString stringWithFormat:@"Java %d (missing)", javaMajor];
    NSString *gameVersion = MVGameVersionForProfile();
    self.infoLabel.text = [NSString stringWithFormat:@"%@  |  %@  |  %@  |  Hiiro MC Render",
        gameVersion, loader, javaText];
    self.badgeLabel.text = [MVHiiroRender isSafeMode] ? @" Hiiro MC Render · Safe Mode " : @" Hiiro MC Render ";
    self.badgeLabel.textColor = [MVHiiroRender isSafeMode] ? [UIColor colorWithRed:1.0 green:0.75 blue:0.2 alpha:1.0] : [MVTheme green];
    [self.versionButton setTitle:[NSString stringWithFormat:@"Version: %@  ·  Profile: %@", versionId, profileName.length ? profileName : @"Default"] forState:UIControlStateNormal];
    (void)profiles;

    NSString *skinPath = [MVSkinsManager currentSkinPath];
    NSString *accountName = [MVAccountsManager selectedAccountName];
    if (skinPath.length > 0) {
        self.skinView.contentMode = UIViewContentModeScaleAspectFit;
        self.skinView.image = [UIImage imageWithContentsOfFile:skinPath];
        self.skinUsername = nil;
    } else if (accountName.length > 0 && ![accountName isEqualToString:self.skinUsername ?: @""]) {
        self.skinUsername = accountName;
        __weak typeof(self) weakSelf = self;
        [MVSkinsManager fetchSkinForUsername:accountName completion:^(UIImage *image, NSData *png, NSError *error) {
            if (image) {
                weakSelf.skinView.contentMode = UIViewContentModeScaleAspectFit;
                weakSelf.skinView.image = image;
            } else {
                weakSelf.skinView.image = [MVTheme logoImage:120];
            }
        }];
    } else if (skinPath.length == 0) {
        self.skinView.image = [MVTheme logoImage:120];
    }
}

- (void)changeVersion {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Select profile" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [PLProfiles updateCurrent];
    for (NSString *name in PLProfiles.current.profiles.allKeys) {
        NSString *title = [NSString stringWithFormat:@"%@  (%@)", name, PLProfiles.current.profiles[name][@"lastVersionId"] ?: @"?"];
        [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            PLProfiles.current.selectedProfileName = name;
            [NSNotificationCenter.defaultCenter postNotificationName:@"LauncherProfileDidChange" object:nil];
            [self reloadData];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"New profile..." style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        LauncherProfileEditorViewController *editor = [LauncherProfileEditorViewController new];
        editor.profile = [@{@"name": @"", @"lastVersionId": @"latest-release"} mutableCopy];
        MVPresentModal(self, editor);
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.versionButton;
    sheet.popoverPresentationController.sourceRect = self.versionButton.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)play {
    self.playButton.enabled = NO;
    self.playButton.alpha = 0.6;
    [self.playButton setTitle:@"Preflight..." forState:UIControlStateNormal];
    self.statusLabel.text = @"Preflight: checking Java and files...";
    [MVLaunchManager launchSelectedProfileFromVC:self progress:^(NSString *text) {
        self.statusLabel.text = text;
        if ([text hasPrefix:@"Repair"]) {
            [self.playButton setTitle:@"Repair..." forState:UIControlStateNormal];
        } else if ([text hasPrefix:@"Download"]) {
            [self.playButton setTitle:@"Download..." forState:UIControlStateNormal];
        } else if ([text hasPrefix:@"Launch"]) {
            [self.playButton setTitle:@"Launch..." forState:UIControlStateNormal];
        } else if ([text isEqualToString:@"Running"]) {
            [self.playButton setTitle:@"Running" forState:UIControlStateNormal];
        }
    } completion:^(BOOL ok, NSString *message) {
        [self.playButton setTitle:@"PLAY" forState:UIControlStateNormal];
        self.playButton.enabled = YES;
        self.playButton.alpha = 1.0;
        self.statusLabel.text = message;
        if (!ok) MVAlert(self, @"Launch failed", message);
    }];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

@end

// MARK: - Versions
@interface MinevexVersionsViewController () <UIDocumentPickerDelegate, UITextFieldDelegate>
@property(nonatomic) UIStackView *installedStack;
@property(nonatomic) UIStackView *remoteStack;
@property(nonatomic) UIStackView *runtimeStack;
@property(nonatomic) UIActivityIndicatorView *spinner;
@property(nonatomic) UISegmentedControl *typeFilter;
@property(nonatomic) UITextField *versionSearch;
@property(nonatomic) NSArray *liveVersions;
@end

@implementation MinevexVersionsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    UIStackView *stack = nil;
    MVScrollContainer(self.view, &stack);

    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[
        MVActionButton(@"Import .zip", [MVTheme purple], self, @selector(importZip)),
        MVActionButton(@"+ New Profile", [MVTheme green], self, @selector(newProfile)),
        [MVTheme glassButton:@"Refresh" symbol:@"arrow.clockwise"]
    ]];
    [actions.arrangedSubviews.lastObject addTarget:self action:@selector(reloadData) forControlEvents:UIControlEventTouchUpInside];
    actions.axis = UILayoutConstraintAxisHorizontal;
    actions.spacing = 8;
    actions.distribution = UIStackViewDistributionFillEqually;
    [stack addArrangedSubview:actions];

    self.typeFilter = [[UISegmentedControl alloc] initWithItems:@[@"All", @"Release", @"Snapshot", @"Beta", @"Alpha"]];
    self.typeFilter.selectedSegmentIndex = 0;
    self.typeFilter.selectedSegmentTintColor = [MVTheme purple];
    [self.typeFilter setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateNormal];
    [self.typeFilter addTarget:self action:@selector(reloadData) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:self.typeFilter];

    self.versionSearch = [UITextField new];
    self.versionSearch.placeholder = @"Search versions (example: 1.21.4 or 26.2)";
    self.versionSearch.attributedPlaceholder = [[NSAttributedString alloc] initWithString:self.versionSearch.placeholder attributes:@{NSForegroundColorAttributeName: [UIColor colorWithWhite:1 alpha:0.55]}];
    self.versionSearch.textColor = UIColor.whiteColor;
    self.versionSearch.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    self.versionSearch.layer.cornerRadius = 12;
    self.versionSearch.layer.borderWidth = 1;
    self.versionSearch.layer.borderColor = [MVTheme border].CGColor;
    self.versionSearch.font = [MVTheme font:14 weight:UIFontWeightMedium];
    self.versionSearch.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.versionSearch.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.versionSearch.autocorrectionType = UITextAutocorrectionTypeNo;
    self.versionSearch.returnKeyType = UIReturnKeySearch;
    self.versionSearch.delegate = self;
    self.versionSearch.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 12)];
    self.versionSearch.leftViewMode = UITextFieldViewModeAlways;
    self.versionSearch.rightView = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"magnifyingglass"]];
    self.versionSearch.rightViewMode = UITextFieldViewModeAlways;
    self.versionSearch.rightView.tintColor = [UIColor colorWithWhite:1 alpha:0.7];
    [self.versionSearch.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    [stack addArrangedSubview:self.versionSearch];

    NSArray *loaderNames = @[@"Fabric", @"Quilt", @"Forge", @"NeoForge"];
    NSMutableArray *loaderButtons = [NSMutableArray new];
    for (NSString *loaderName in loaderNames) {
        UIButton *b = [MVTheme glassButton:loaderName symbol:@"square.stack.3d.up"];
        b.accessibilityIdentifier = loaderName;
        b.titleLabel.font = [MVTheme font:12 weight:UIFontWeightSemibold];
        [b addTarget:self action:@selector(loaderTapped:) forControlEvents:UIControlEventTouchUpInside];
        [loaderButtons addObject:b];
    }
    UIStackView *loaderRow = [[UIStackView alloc] initWithArrangedSubviews:loaderButtons];
    loaderRow.axis = UILayoutConstraintAxisHorizontal;
    loaderRow.spacing = 6;
    loaderRow.distribution = UIStackViewDistributionFillEqually;
    [stack addArrangedSubview:loaderRow];

    [stack addArrangedSubview:[MVTheme label:@"INSTALLED VERSIONS" font:[MVTheme font:12 weight:UIFontWeightBold] color:[MVTheme dim]]];
    self.installedStack = [UIStackView new];
    self.installedStack.axis = UILayoutConstraintAxisVertical;
    self.installedStack.spacing = 8;
    [stack addArrangedSubview:self.installedStack];

    [stack addArrangedSubview:[MVTheme label:@"DOWNLOAD VERSIONS" font:[MVTheme font:12 weight:UIFontWeightBold] color:[MVTheme dim]]];
    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.color = UIColor.whiteColor;
    [stack addArrangedSubview:self.spinner];
    self.remoteStack = [UIStackView new];
    self.remoteStack.axis = UILayoutConstraintAxisVertical;
    self.remoteStack.spacing = 8;
    [stack addArrangedSubview:self.remoteStack];

    [stack addArrangedSubview:[MVTheme label:@"JAVA RUNTIMES" font:[MVTheme font:12 weight:UIFontWeightBold] color:[MVTheme dim]]];
    self.runtimeStack = [UIStackView new];
    self.runtimeStack.axis = UILayoutConstraintAxisVertical;
    self.runtimeStack.spacing = 8;
    [stack addArrangedSubview:self.runtimeStack];
    [stack addArrangedSubview:[MVTheme glassButton:@"Install / Reinstall Java (8/17/21/25)" symbol:@"arrow.down.circle"]];
    [[stack.arrangedSubviews lastObject] addTarget:self action:@selector(openJREManager) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:[MVTheme glassButton:@"Set custom Java path" symbol:@"folder"]];
    [[stack.arrangedSubviews lastObject] addTarget:self action:@selector(setCustomJavaPath) forControlEvents:UIControlEventTouchUpInside];

    [self reloadData];
}

- (void)reloadData {
    for (UIView *view in self.installedStack.arrangedSubviews) [view removeFromSuperview];
    for (UIView *view in self.runtimeStack.arrangedSubviews) [view removeFromSuperview];

    NSArray *versions = [MVVersionsManager installedVersions];
    if (versions.count == 0) {
        [self.installedStack addArrangedSubview:[MVTheme label:@"No local versions yet." font:[MVTheme font:14 weight:UIFontWeightRegular] color:[MVTheme dim]]];
    }
    for (NSDictionary *version in versions) {
        UIView *card = [MVTheme card];
        UIStackView *row = [UIStackView new];
        row.axis = UILayoutConstraintAxisVertical;
        row.spacing = 6;
        row.translatesAutoresizingMaskIntoConstraints = NO;
        [card addSubview:row];
        [NSLayoutConstraint activateConstraints:@[
            [row.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
            [row.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12],
            [row.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12],
            [row.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12]
        ]];
        NSString *versionId = version[@"id"];
        BOOL missingFiles = NO;
        NSArray<NSString *> *issues = [MVPreflight issueListForVersion:versionId needsRepair:&missingFiles];
        NSString *stateText = [version[@"active"] boolValue] ? @"Active" : @"Installed";
        UIStackView *titleRow = [[UIStackView alloc] initWithArrangedSubviews:@[
            [MVTheme label:versionId font:[MVTheme font:16 weight:UIFontWeightSemibold] color:UIColor.whiteColor],
            MVBadge(stateText, [version[@"active"] boolValue] ? [MVTheme green] : [MVTheme purple]),
            [UIView new]
        ]];
        titleRow.axis = UILayoutConstraintAxisHorizontal;
        titleRow.spacing = 8;
        titleRow.alignment = UIStackViewAlignmentCenter;
        [row addArrangedSubview:titleRow];
        int javaMajor = [MVPreflight requiredJavaMajorForVersion:versionId];
        NSString *javaTag = javaMajor <= 8 ? @"1_16_5_older" : @"1_17_newer";
        BOOL javaReady = getSelectedJavaHome(javaTag, javaMajor).length > 0;
        NSString *healthText = issues.count == 0
            ? [NSString stringWithFormat:@"Type: %@ • Files OK • Java %d%@ • Hiiro MC Render", version[@"type"], javaMajor, javaReady ? @"" : @" (missing)"]
            : [NSString stringWithFormat:@"Type: %@ • ⚠ %@", version[@"type"], [issues componentsJoinedByString:@"; "]];
        UILabel *detail = [MVTheme label:healthText font:[MVTheme font:12 weight:UIFontWeightRegular]
                                    color:issues.count == 0 ? [MVTheme dim] : [UIColor colorWithRed:1.0 green:0.75 blue:0.2 alpha:1.0]];
        [row addArrangedSubview:detail];
        UIStackView *buttons = [UIStackView new];
        buttons.axis = UILayoutConstraintAxisHorizontal;
        buttons.spacing = 8;
        buttons.distribution = UIStackViewDistributionFillEqually;
        BOOL activeVersion = [version[@"active"] boolValue];
        UIButton *use = activeVersion ? [MVTheme button:localize(@"Selected ✓", nil) color:[MVTheme green]] : MVActionButton(@"Use", [MVTheme purple], self, @selector(useVersion:));
        use.accessibilityIdentifier = version[@"id"];
        use.tag = 1001;
        use.enabled = !activeVersion;
        UIButton *repair = [MVTheme glassButton:activeVersion ? @"Repair" : @"Repair" symbol:@"wrench.and.screwdriver"];
        repair.tag = 1002;
        repair.accessibilityIdentifier = version[@"id"];
        [repair addTarget:self action:@selector(versionAction:) forControlEvents:UIControlEventTouchUpInside];
        UIButton *del = [MVTheme glassButton:@"Delete" symbol:@"trash"];
        del.enabled = !activeVersion;
        del.alpha = activeVersion ? 0.45 : 1.0;
        del.tag = 1003;
        del.accessibilityIdentifier = version[@"id"];
        [del addTarget:self action:@selector(versionAction:) forControlEvents:UIControlEventTouchUpInside];
        [buttons addArrangedSubview:use];
        [buttons addArrangedSubview:repair];
        [buttons addArrangedSubview:del];
        [row addArrangedSubview:buttons];
        [self.installedStack addArrangedSubview:card];
    }

    for (NSDictionary *runtime in [MVVersionsManager javaRuntimes]) {
        UIView *card = [MVTheme card];
        UILabel *label = [MVTheme label:[NSString stringWithFormat:@"%@  —  Java %@%@", runtime[@"name"], runtime[@"version"], [runtime[@"internal"] boolValue] ? @" (built-in)" : @""]
                                    font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor];
        label.translatesAutoresizingMaskIntoConstraints = NO;
        [card addSubview:label];
        [NSLayoutConstraint activateConstraints:@[
            [label.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
            [label.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12],
            [label.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12],
            [label.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12]
        ]];
        [self.runtimeStack addArrangedSubview:card];
    }

    [self.spinner startAnimating];
    __weak typeof(self) weakSelf = self;
    [MVVersionsManager liveVersionList:^(NSArray *versions, NSError *error) {
        [weakSelf.spinner stopAnimating];
        for (UIView *view in weakSelf.remoteStack.arrangedSubviews) [view removeFromSuperview];
        if (error && versions.count == 0) {
            [weakSelf.remoteStack addArrangedSubview:[MVTheme label:error.localizedDescription ?: @"Cannot load version list" font:[MVTheme font:13 weight:UIFontWeightRegular] color:[MVTheme dim]]];
            return;
        }
        weakSelf.liveVersions = versions;
        NSArray *types = @[@"", @"release", @"snapshot", @"old_beta", @"old_alpha"];
        NSInteger typeIndex = MAX(0, MIN((NSInteger)types.count - 1, (NSInteger)weakSelf.typeFilter.selectedSegmentIndex));
        NSString *wantedType = types[(NSUInteger)typeIndex];
        NSString *query = [weakSelf.versionSearch.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet].lowercaseString;
        NSMutableArray *releases = [NSMutableArray new];
        for (NSDictionary *v in versions) {
            NSString *type = v[@"type"];
            NSString *vid = v[@"id"];
            if (![vid isKindOfClass:NSString.class] || ![type isKindOfClass:NSString.class]) continue;
            if ([vid hasPrefix:@"latest-"]) continue;
            if (wantedType.length > 0 && ![type isEqualToString:wantedType]) continue;
            if (query.length > 0 && ![vid.lowercaseString containsString:query]) continue;
            [releases addObject:v];
            if (releases.count >= 80) break;
        }
        if (releases.count == 0) {
            [weakSelf.remoteStack addArrangedSubview:[MVTheme label:@"No versions match this filter." font:[MVTheme font:13 weight:UIFontWeightRegular] color:[MVTheme dim]]];
        }
        for (NSDictionary *version in releases) {
            UIView *card = [MVTheme card];
            UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[
                [MVTheme label:version[@"id"] font:[MVTheme font:14 weight:UIFontWeightSemibold] color:UIColor.whiteColor]
            ]];
            row.axis = UILayoutConstraintAxisHorizontal;
            row.alignment = UIStackViewAlignmentCenter;
            row.spacing = 8;
            row.translatesAutoresizingMaskIntoConstraints = NO;
            UIButton *download = MVActionButton(@"Download", [MVTheme purple], weakSelf, @selector(downloadVersion:));
            download.accessibilityIdentifier = version[@"id"];
            download.titleLabel.font = [MVTheme font:13 weight:UIFontWeightSemibold];
            download.contentEdgeInsets = UIEdgeInsetsMake(8, 12, 8, 12);
            [row addArrangedSubview:download];
            [card addSubview:row];
            [NSLayoutConstraint activateConstraints:@[
                [row.topAnchor constraintEqualToAnchor:card.topAnchor constant:10],
                [row.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12],
                [row.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12],
                [row.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-10]
            ]];
            [weakSelf.remoteStack addArrangedSubview:card];
        }
    }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self reloadData];
    return YES;
}

- (void)useVersion:(UIButton *)sender {
    PLProfiles *profiles = PLProfiles.current;
    NSString *name = profiles.selectedProfileName;
    if (name.length == 0) return;
    NSMutableDictionary *profile = profiles.profiles[name];
    profile[@"lastVersionId"] = sender.accessibilityIdentifier ?: @"latest-release";
    [profiles save];
    [NSNotificationCenter.defaultCenter postNotificationName:@"LauncherProfileDidChange" object:nil];
    [MVTheme toast:[NSString stringWithFormat:@"Profile uses %@", sender.accessibilityIdentifier] inView:self.view];
    [self reloadData];
}

- (void)versionAction:(UIButton *)sender {
    NSString *versionId = sender.accessibilityIdentifier;
    if (sender.tag == 1002) {
        [MVTheme toast:[NSString stringWithFormat:@"Repairing %@...", versionId] inView:self.view];
        [MVVersionsManager repairVersion:versionId completion:^(BOOL ok, NSString *message) {
            [MVTheme toast:message inView:self.view];
            [self reloadData];
        }];
    } else if (sender.tag == 1003) {
        UIAlertController *confirm = [UIAlertController alertControllerWithTitle:@"Delete version?" message:versionId preferredStyle:UIAlertControllerStyleAlert];
        [confirm addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [confirm addAction:[UIAlertAction actionWithTitle:@"Delete" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
            NSString *error = nil;
            if ([MVVersionsManager deleteVersion:versionId error:&error]) {
                [MVTheme toast:@"Version deleted" inView:self.view];
                [self reloadData];
            } else {
                MVAlert(self, @"Delete failed", error);
            }
        }]];
        [self presentViewController:confirm animated:YES completion:nil];
    }
}

- (void)downloadVersion:(UIButton *)sender {
    NSString *versionId = sender.accessibilityIdentifier;
    PLProfiles *profiles = PLProfiles.current;
    NSString *profileName = versionId;
    NSMutableDictionary *profile = [@{@"name": profileName, @"lastVersionId": versionId} mutableCopy];
    profiles.profiles[profileName] = profile;
    profiles.selectedProfileName = profileName;
    [profiles save];
    [NSNotificationCenter.defaultCenter postNotificationName:@"LauncherProfileDidChange" object:nil];
    sender.enabled = NO;
    [sender setTitle:localize(@"Downloading...", nil) forState:UIControlStateNormal];
    [MVTheme toast:[NSString stringWithFormat:@"Downloading %@...", versionId] inView:self.view];
    [MVVersionsManager installVanillaVersion:versionId completion:^(BOOL ok, NSString *message) {
        [MVTheme toast:message inView:self.view];
        if (!ok) MVAlert(self, @"Download failed", message);
        [self reloadData];
    }];
}

- (void)loaderTapped:(UIButton *)sender {
    NSString *loader = sender.accessibilityIdentifier;
    if ([loader isEqualToString:@"Forge"] || [loader isEqualToString:@"NeoForge"]) {
        MVPresentModal(self, [ForgeInstallViewController new]);
        return;
    }
    NSString *mc = MVGameVersionForProfile();
    __weak typeof(self) weakSelf = self;
    [MVTheme toast:[NSString stringWithFormat:@"Loading %@...", loader] inView:self.view];
    [MVVersionsManager fetchLoaderVersions:loader mcVersion:mc completion:^(NSArray *versions, NSError *error) {
        if (!weakSelf) return;
        if (error || versions.count == 0) {
            MVAlert(weakSelf, @"Loader list failed", error.localizedDescription ?: @"No loader version found for this Minecraft version");
            return;
        }
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"%@ for %@", loader, mc] message:@"Choose a loader version" preferredStyle:UIAlertControllerStyleActionSheet];
        NSUInteger limit = MIN(versions.count, 15);
        for (NSUInteger i = 0; i < limit; i++) {
            NSDictionary *entry = versions[i];
            NSString *ver = entry[@"version"] ?: @"?";
            NSString *title = [NSString stringWithFormat:@"%@%@", ver, [entry[@"stable"] boolValue] ? @"  (stable)" : @""];
            [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
                [MVTheme toast:[NSString stringWithFormat:@"Installing %@...", entry[@"name"] ?: ver] inView:weakSelf.view];
                [MVVersionsManager installLoaderProfile:entry loader:loader mcVersion:mc completion:^(BOOL ok, NSString *message) {
                    [MVTheme toast:message inView:weakSelf.view];
                    if (!ok) MVAlert(weakSelf, @"Install failed", message);
                    [weakSelf reloadData];
                }];
            }]];
        }
        [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        sheet.popoverPresentationController.sourceView = sender;
        sheet.popoverPresentationController.sourceRect = sender.bounds;
        [weakSelf presentViewController:sheet animated:YES completion:nil];
    }];
}

- (void)newProfile {
    LauncherProfileEditorViewController *editor = [LauncherProfileEditorViewController new];
    editor.profile = [@{@"name": @"", @"lastVersionId": @"latest-release"} mutableCopy];
    MVPresentModal(self, editor);
}

- (void)importZip {
    self.modalInPresentation = NO;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc]
        initForOpeningContentTypes:@[[UTType typeWithFilenameExtension:@"zip"], [UTType typeWithFilenameExtension:@"mrpack"], [UTType typeWithFilenameExtension:@"zip"]]
        asCopy:YES];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) return;
    [MVTheme toast:@"Importing zip..." inView:self.view];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSString *error = nil;
        BOOL ok = [MVVersionsManager importZipAtURL:url error:&error];
        dispatch_async(dispatch_get_main_queue(), ^{
            MVAlert(self, ok ? @"Import complete" : @"Import failed", ok ? @"Files were extracted into the selected profile." : error);
            [self reloadData];
        });
    });
}

- (void)openJREManager {
    MVPresentModal(self, [LauncherPrefManageJREViewController new]);
}

- (void)setCustomJavaPath {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Custom Java path" message:@"Enter the folder that contains bin/java and release" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"/var/jb/...";
        textField.text = getPrefObject(@"java.custom_java_home") ?: @"";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *path = alert.textFields.firstObject.text;
        if (path.length > 0 && ![NSFileManager.defaultManager fileExistsAtPath:[path stringByAppendingPathComponent:@"release"]]) {
            MVAlert(self, @"Invalid path", @"No release file found in that folder.");
            return;
        }
        setPrefObject(@"java.custom_java_home", path ?: @"");
        [MVTheme toast:path.length ? @"Custom Java path saved" : @"Custom Java path cleared" inView:self.view];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end

// MARK: - Mods
@interface MinevexModsViewController () <UISearchBarDelegate, UIDocumentPickerDelegate>
@property(nonatomic) UISegmentedControl *tabs;
@property(nonatomic) UISearchBar *searchBar;
@property(nonatomic) UIStackView *listStack;
@property(nonatomic) NSArray *hits;
@property(nonatomic) NSString *projectType;
@property(nonatomic) NSString *pendingImportType;
@property(nonatomic) UISegmentedControl *sourceControl;
@property(nonatomic) NSString *source;
@property(nonatomic) NSInteger offset;
@end

@implementation MinevexModsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.projectType = @"mod";
    UIStackView *stack = nil;
    MVScrollContainer(self.view, &stack);

    self.tabs = [[UISegmentedControl alloc] initWithItems:@[@"Browse", @"Installed", @"Packs", @"Textures", @"Shaders"]];
    self.tabs.selectedSegmentIndex = 0;
    self.tabs.backgroundColor = [MVTheme panel];
    self.tabs.selectedSegmentTintColor = [MVTheme purple];
    [self.tabs setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateNormal];
    [self.tabs addTarget:self action:@selector(tabChanged) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:self.tabs];

    self.source = @"modrinth";
    self.sourceControl = [[UISegmentedControl alloc] initWithItems:@[@"Modrinth", @"CurseForge"]];
    self.sourceControl.selectedSegmentIndex = 0;
    self.sourceControl.selectedSegmentTintColor = [MVTheme purple];
    [self.sourceControl setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateNormal];
    [self.sourceControl addTarget:self action:@selector(sourceChanged) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:self.sourceControl];

    self.searchBar = [UISearchBar new];
    self.searchBar.delegate = self;
    self.searchBar.placeholder = localize(@"Search Modrinth", nil);
    self.searchBar.searchBarStyle = UISearchBarStyleMinimal;
    self.searchBar.tintColor = [MVTheme purple];
    self.searchBar.searchTextField.backgroundColor = [UIColor colorWithWhite:1 alpha:0.12];
    self.searchBar.searchTextField.textColor = UIColor.whiteColor;
    self.searchBar.searchTextField.layer.cornerRadius = 12;
    self.searchBar.searchTextField.layer.borderWidth = 1;
    self.searchBar.searchTextField.layer.borderColor = [MVTheme border].CGColor;
    self.searchBar.searchTextField.layer.masksToBounds = YES;
    self.searchBar.searchTextField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:localize(@"Search Modrinth", nil) attributes:@{NSForegroundColorAttributeName: [UIColor colorWithWhite:1 alpha:0.62]}];
    self.searchBar.searchTextField.leftView.tintColor = [UIColor colorWithWhite:1 alpha:0.75];
    [self.searchBar.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    [stack addArrangedSubview:self.searchBar];

    UIButton *keyButton = [MVTheme glassButton:@"CurseForge API key" symbol:@"key"];
    [keyButton addTarget:self action:@selector(askCurseForgeKey) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:keyButton];

    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[
        [MVTheme glassButton:@"Clean" symbol:@"sparkles"],
        [MVTheme glassButton:@"Import" symbol:@"square.and.arrow.down"],
        [MVTheme glassButton:@"Refresh" symbol:@"arrow.clockwise"]
    ]];
    actions.axis = UILayoutConstraintAxisHorizontal;
    actions.spacing = 8;
    actions.distribution = UIStackViewDistributionFillEqually;
    [[actions.arrangedSubviews objectAtIndex:0] addTarget:self action:@selector(clean) forControlEvents:UIControlEventTouchUpInside];
    [[actions.arrangedSubviews objectAtIndex:1] addTarget:self action:@selector(importFile) forControlEvents:UIControlEventTouchUpInside];
    [[actions.arrangedSubviews objectAtIndex:2] addTarget:self action:@selector(reloadData) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:actions];

    self.listStack = [UIStackView new];
    self.listStack.axis = UILayoutConstraintAxisVertical;
    self.listStack.spacing = 10;
    [stack addArrangedSubview:self.listStack];
    [self reloadData];
}

- (void)tabChanged {
    NSInteger index = self.tabs.selectedSegmentIndex;
    self.projectType = @[@"mod", @"mod", @"modpack", @"resourcepack", @"shader"][index];
    [self reloadData];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    [self reloadData];
}

- (void)sourceChanged {
    self.source = self.sourceControl.selectedSegmentIndex == 1 ? @"curseforge" : @"modrinth";
    [self reloadData];
}

- (void)askCurseForgeKey {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"CurseForge API key" message:@"Paste your own CurseForge API key. It is stored only on this device." preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"API key";
        textField.secureTextEntry = YES;
        textField.autocapitalizationType = UITextAutocapitalizationTypeNone;
        textField.text = getPrefObject(@"mods.curseforge_api_key") ?: @"";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *key = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        setPrefObject(@"mods.curseforge_api_key", key ?: @"");
        [MVTheme toast:key.length ? @"CurseForge API key saved" : @"CurseForge API key cleared" inView:self.view];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)reloadData {
    for (UIView *view in self.listStack.arrangedSubviews) [view removeFromSuperview];
    if (self.tabs.selectedSegmentIndex == 1) {
        NSArray *installed = [MVModsManager installedContentType:self.projectType];
        if (installed.count == 0) {
            [self.listStack addArrangedSubview:[MVTheme label:@"No installed mods yet." font:[MVTheme font:14 weight:UIFontWeightRegular] color:[MVTheme dim]]];
        }
        for (NSDictionary *item in installed) {
            [self.listStack addArrangedSubview:[self cardForInstalled:item]];
        }
        return;
    }
    UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    spinner.color = UIColor.whiteColor;
    [self.listStack addArrangedSubview:spinner];
    [spinner startAnimating];
    __weak typeof(self) weakSelf = self;
    NSString *source = self.source ?: @"modrinth";
    self.offset = 0;
    [MVModsManager search:self.searchBar.text ?: @"" type:self.projectType source:source offset:0 completion:^(NSArray *hits, NSError *error) {
        [spinner stopAnimating];
        [spinner removeFromSuperview];
        if (!weakSelf) return;
        if (error) {
            [weakSelf.listStack addArrangedSubview:[MVTheme label:error.localizedDescription ?: @"Search failed" font:[MVTheme font:13 weight:UIFontWeightRegular] color:[MVTheme dim]]];
            return;
        }
        weakSelf.hits = hits;
        weakSelf.offset = hits.count;
        if (hits.count == 0) {
            [weakSelf.listStack addArrangedSubview:[MVTheme label:@"No results." font:[MVTheme font:13 weight:UIFontWeightRegular] color:[MVTheme dim]]];
        }
        for (NSDictionary *hit in hits) {
            [weakSelf.listStack addArrangedSubview:[weakSelf cardForHit:hit]];
        }
        if (hits.count >= 20) {
            UIButton *more = [MVTheme glassButton:@"Load more" symbol:@"arrow.down.circle"];
            [more addTarget:weakSelf action:@selector(loadMore) forControlEvents:UIControlEventTouchUpInside];
            [weakSelf.listStack addArrangedSubview:more];
        }
    }];
}

- (void)loadMore {
    UIView *sender = self.listStack.arrangedSubviews.lastObject;
    if ([sender isKindOfClass:UIButton.class]) [sender removeFromSuperview];
    UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    spinner.color = UIColor.whiteColor;
    [self.listStack addArrangedSubview:spinner];
    [spinner startAnimating];
    __weak typeof(self) weakSelf = self;
    NSString *source = self.source ?: @"modrinth";
    NSInteger nextOffset = self.offset;
    [MVModsManager search:self.searchBar.text ?: @"" type:self.projectType source:source offset:nextOffset completion:^(NSArray *hits, NSError *error) {
        [spinner stopAnimating];
        [spinner removeFromSuperview];
        if (!weakSelf) return;
        if (error) {
            [weakSelf.listStack addArrangedSubview:[MVTheme label:error.localizedDescription ?: @"Search failed" font:[MVTheme font:13 weight:UIFontWeightRegular] color:[MVTheme dim]]];
            return;
        }
        weakSelf.hits = [(weakSelf.hits ?: @[]) arrayByAddingObjectsFromArray:hits];
        weakSelf.offset = nextOffset + hits.count;
        for (NSDictionary *hit in hits) {
            [weakSelf.listStack addArrangedSubview:[weakSelf cardForHit:hit]];
        }
        if (hits.count < 20) {
            [weakSelf.listStack addArrangedSubview:[MVTheme label:@"End of results." font:[MVTheme font:13 weight:UIFontWeightRegular] color:[MVTheme dim]]];
        } else {
            UIButton *more = [MVTheme glassButton:@"Load more" symbol:@"arrow.down.circle"];
            [more addTarget:weakSelf action:@selector(loadMore) forControlEvents:UIControlEventTouchUpInside];
            [weakSelf.listStack addArrangedSubview:more];
        }
    }];
}

- (UIView *)cardForHit:(NSDictionary *)hit {
    UIView *card = [MVTheme card];
    UIStackView *stack = [UIStackView new];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 6;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12]
    ]];
    UILabel *title = [MVTheme label:hit[@"title"] ?: @"Unknown" font:[MVTheme font:16 weight:UIFontWeightBold] color:UIColor.whiteColor];
    [stack addArrangedSubview:title];
    NSString *gameVersion = MVGameVersionForProfile();
    NSArray *compatVersions = hit[@"versions"];
    BOOL compatible = ![compatVersions isKindOfClass:NSArray.class] || compatVersions.count == 0 || [compatVersions containsObject:gameVersion];
    UILabel *compatBadge = MVBadge([NSString stringWithFormat:@"%@ %@", compatible ? @"Compatible" : @"Check compatibility", gameVersion],
                                   compatible ? [MVTheme green] : [UIColor colorWithRed:1.0 green:0.75 blue:0.2 alpha:1.0]);
    UIStackView *badgeRow = [[UIStackView alloc] initWithArrangedSubviews:@[compatBadge, [UIView new]]];
    badgeRow.axis = UILayoutConstraintAxisHorizontal;
    [stack addArrangedSubview:badgeRow];
    NSString *author = hit[@"author"] ?: @"unknown";
    NSNumber *downloads = hit[@"downloads"] ?: @0;
    UILabel *meta = [MVTheme label:[NSString stringWithFormat:@"by %@  •  %@ downloads", author, downloads]
                                font:[MVTheme font:12 weight:UIFontWeightRegular] color:[MVTheme dim]];
    [stack addArrangedSubview:meta];
    UILabel *desc = [MVTheme label:hit[@"description"] ?: @"" font:[MVTheme font:13 weight:UIFontWeightRegular] color:[UIColor colorWithWhite:1 alpha:0.78]];
    desc.numberOfLines = 3;
    [stack addArrangedSubview:desc];
    NSString *projectId = hit[@"project_id"] ?: hit[@"id"] ?: @"";
    BOOL installed = [MVModsManager isInstalledProject:projectId];
    UIButton *button = installed ? [MVTheme button:@"Installed ✓" color:[MVTheme green]] : MVActionButton(@"Install", [MVTheme purple], self, @selector(installHit:));
    button.enabled = !installed;
    button.accessibilityIdentifier = projectId;
    button.tag = 2001;
    button.titleLabel.font = [MVTheme font:13 weight:UIFontWeightSemibold];
    button.contentEdgeInsets = UIEdgeInsetsMake(8, 14, 8, 14);
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[button]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.distribution = UIStackViewDistributionFill;
    [stack addArrangedSubview:row];
    return card;
}

- (UIView *)cardForInstalled:(NSDictionary *)item {
    UIView *card = [MVTheme card];
    UIStackView *stack = [UIStackView new];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 8;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12]
    ]];
    UILabel *title = [MVTheme label:item[@"title"] ?: item[@"file"] font:[MVTheme font:14 weight:UIFontWeightSemibold] color:UIColor.whiteColor];
    [stack addArrangedSubview:title];
    UILabel *state = [MVTheme label:([item[@"enabled"] boolValue] ? @"Enabled" : @"Disabled (isolated)")
                                     font:[MVTheme font:12 weight:UIFontWeightRegular] color:([item[@"enabled"] boolValue] ? [MVTheme green] : [MVTheme dim])];
    [stack addArrangedSubview:state];
    UILabel *compat = MVBadge([NSString stringWithFormat:@"Target %@ • %@", MVGameVersionForProfile(), MVLoaderForProfile().capitalizedString], [MVTheme purple]);
    UIStackView *compatRow = [[UIStackView alloc] initWithArrangedSubviews:@[compat, [UIView new]]];
    compatRow.axis = UILayoutConstraintAxisHorizontal;
    [stack addArrangedSubview:compatRow];
    UIButton *toggle = [MVTheme glassButton:[item[@"enabled"] boolValue] ? @"Disable / Isolate" : @"Enable" symbol:@"power"];
    toggle.accessibilityIdentifier = item[@"file"];
    [toggle addTarget:self action:@selector(toggleInstalled:) forControlEvents:UIControlEventTouchUpInside];
    UIButton *remove = [MVTheme glassButton:@"Remove" symbol:@"trash"];
    remove.accessibilityIdentifier = item[@"file"];
    [remove addTarget:self action:@selector(removeInstalled:) forControlEvents:UIControlEventTouchUpInside];
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[toggle, remove]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.spacing = 8;
    row.distribution = UIStackViewDistributionFillEqually;
    [stack addArrangedSubview:row];
    return card;
}

- (void)installHit:(UIButton *)sender {
    NSDictionary *hit = nil;
    for (NSDictionary *candidate in self.hits) {
        if ([candidate[@"project_id"] isEqualToString:sender.accessibilityIdentifier] || [candidate[@"id"] isEqualToString:sender.accessibilityIdentifier]) {
            hit = candidate;
            break;
        }
    }
    if (!hit) hit = @{@"project_id": sender.accessibilityIdentifier ?: @"", @"project_type": self.projectType, @"source": self.source ?: @"modrinth"};
    sender.enabled = NO;
    [sender setTitle:@"Installing..." forState:UIControlStateNormal];
    [MVModsManager installProject:hit completion:^(BOOL ok, NSString *message) {
        [MVTheme toast:message inView:self.view];
        if (ok) {
            self.tabs.selectedSegmentIndex = 1;
            [self reloadData];
        } else {
            sender.enabled = YES;
            [sender setTitle:@"Install" forState:UIControlStateNormal];
        }
    }];
}

- (void)toggleInstalled:(UIButton *)sender {
    NSString *file = sender.accessibilityIdentifier;
    BOOL enabled = [[file pathExtension] isEqualToString:@"disabled"];
    if ([MVModsManager setMod:file enabled:enabled]) {
        [self reloadData];
    } else {
        MVAlert(self, @"Error", @"Cannot change mod state");
    }
}

- (void)removeInstalled:(UIButton *)sender {
    if ([MVModsManager removeMod:sender.accessibilityIdentifier]) {
        [MVTheme toast:@"Removed" inView:self.view];
        [self reloadData];
    } else {
        MVAlert(self, @"Error", @"Cannot remove file");
    }
}

- (void)clean {
    NSInteger removed = [MVModsManager cleanMods];
    [MVTheme toast:[NSString stringWithFormat:@"Cleaned %ld files", (long)removed] inView:self.view];
    [self reloadData];
}

- (void)importFile {
    self.pendingImportType = [self.projectType isEqualToString:@"resourcepack"] ? @"resourcepack" : ([self.projectType isEqualToString:@"shader"] ? @"shader" : ([self.projectType isEqualToString:@"modpack"] ? @"modpack" : @"mod"));
    NSArray *types = @[[UTType typeWithFilenameExtension:@"jar"], [UTType typeWithFilenameExtension:@"zip"], [UTType typeWithFilenameExtension:@"mrpack"], [UTType typeWithFilenameExtension:@"zip"]];
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types asCopy:YES];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) return;
    [MVTheme toast:@"Importing..." inView:self.view];
    [MVImportManager importURL:url kind:self.pendingImportType ?: @"mod" completion:^(BOOL ok, NSString *message) {
        [MVTheme toast:message inView:self.view];
        [self reloadData];
    }];
}

@end

// MARK: - Import Hub
@interface MinevexImportViewController () <UIDocumentPickerDelegate>
@property(nonatomic) NSString *pendingKind;
@end

@implementation MinevexImportViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    UIStackView *stack = nil;
    MVScrollContainer(self.view, &stack);
    [stack addArrangedSubview:[MVTheme label:@"IMPORT HUB" font:[MVTheme font:22 weight:UIFontWeightHeavy] color:UIColor.whiteColor]];
    [stack addArrangedSubview:[MVTheme label:@"Choose a category, then pick a file. Files are extracted and copied to the right profile folder."
                                        font:[MVTheme font:13 weight:UIFontWeightRegular] color:[MVTheme dim]]];
    NSArray *cards = @[
        @[@"Worlds", @"Import a world .zip", @"globe", @"world", @"zip"],
        @[@"Shaders", @"Import a shader pack .zip", @"sparkles", @"shader", @"zip"],
        @[@"Texture Packs", @"Import a resource pack .zip", @"photo.on.rectangle", @"resourcepack", @"zip"],
        @[@"Litematica / Schematics", @"Import .litematic, .schematic or .nbt", @"square.stack.3d.up", @"schematic", @"litematic"],
        @[@"Mods / Modpacks (JAR/ZIP)", @"Import a mod .jar or modpack .mrpack/.zip", @"shippingbox", @"modpack", @"mrpack"],
        @[@"Touch Controls", @"Import a control layout .json", @"gamecontroller", @"touch", @"json"]
    ];
    for (NSArray *info in cards) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.backgroundColor = [MVTheme panel];
        button.layer.cornerRadius = 18;
        button.layer.borderWidth = 1;
        button.layer.borderColor = [MVTheme border].CGColor;
        button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        button.contentEdgeInsets = UIEdgeInsetsMake(14, 16, 14, 16);
        [button setTitle:[NSString stringWithFormat:@"%@\n%@", info[0], info[1]] forState:UIControlStateNormal];
        button.titleLabel.numberOfLines = 2;
        button.titleLabel.font = [MVTheme font:14 weight:UIFontWeightSemibold];
        [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        [button setImage:[UIImage systemImageNamed:info[2]] forState:UIControlStateNormal];
        button.tintColor = [MVTheme purple];
        button.imageEdgeInsets = UIEdgeInsetsMake(0, 0, 0, 12);
        button.accessibilityIdentifier = [NSString stringWithFormat:@"%@|%@", info[3], info[4]];
        [button addTarget:self action:@selector(openPicker:) forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:button];
    }
}

- (void)openPicker:(UIButton *)sender {
    NSArray *parts = [sender.accessibilityIdentifier componentsSeparatedByString:@"|"];
    self.pendingKind = parts.firstObject;
    NSMutableArray *types = [NSMutableArray new];
    if ([parts.lastObject isEqualToString:@"zip"]) {
        [types addObject:[UTType typeWithFilenameExtension:@"zip"]];
        [types addObject:[UTType typeWithFilenameExtension:@"zip"]];
    } else if ([parts.lastObject isEqualToString:@"mrpack"]) {
        [types addObject:[UTType typeWithFilenameExtension:@"mrpack"]];
        [types addObject:[UTType typeWithFilenameExtension:@"jar"]];
        [types addObject:[UTType typeWithFilenameExtension:@"zip"]];
    } else {
        [types addObject:[UTType typeWithFilenameExtension:parts.lastObject]];
    }
    if ([self.pendingKind isEqualToString:@"modpack"]) {
        [types addObject:[UTType typeWithFilenameExtension:@"jar"]];
        [types addObject:[UTType typeWithFilenameExtension:@"zip"]];
        [types addObject:[UTType typeWithFilenameExtension:@"mrpack"]];
    }
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types asCopy:YES];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) return;
    NSString *kind = self.pendingKind;
    if ([kind isEqualToString:@"modpack"] && [url.pathExtension.lowercaseString isEqualToString:@"jar"]) kind = @"mod";
    [MVTheme toast:@"Importing..." inView:self.view];
    [MVImportManager importURL:url kind:kind completion:^(BOOL ok, NSString *message) {
        [MVTheme toast:message inView:self.view];
        if (!ok) MVAlert(self, @"Import failed", message);
    }];
}

@end

// MARK: - HUD Studio
@interface MinevexHudViewController ()
@property(nonatomic) NSMutableDictionary *state;
@property(nonatomic) UIView *canvas;
@property(nonatomic) UILabel *selectedLabel;
@property(nonatomic) UISlider *scaleSlider;
@property(nonatomic) UISlider *opacitySlider;
@property(nonatomic) UISegmentedControl *colorControl;
@property(nonatomic) UISwitch *darkSwitch;
@property(nonatomic) UIButton *selectedButton;
@property(nonatomic) NSString *selectedWidget;
@property(nonatomic) BOOL grid;
@property(nonatomic) BOOL snap;
@end

@implementation MinevexHudViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.state = [[MVHudManager loadState] mutableCopy];
    self.grid = [self.state[@"grid"] boolValue];
    self.snap = [self.state[@"snap"] boolValue];
    UIStackView *stack = nil;
    MVScrollContainer(self.view, &stack);
    [stack addArrangedSubview:[MVTheme label:@"HUD STUDIO" font:[MVTheme font:22 weight:UIFontWeightHeavy] color:UIColor.whiteColor]];

    UISegmentedControl *studioTabs = [[UISegmentedControl alloc] initWithItems:@[@"HUD", @"Touch Controls", @"Renderer"]];
    studioTabs.selectedSegmentIndex = 0;
    studioTabs.selectedSegmentTintColor = [MVTheme purple];
    [studioTabs setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateNormal];
    [studioTabs addTarget:self action:@selector(studioTabChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:studioTabs];

    UISegmentedControl *presets = [[UISegmentedControl alloc] initWithItems:@[@"Minimal", @"Competitive", @"Clean"]];
    NSString *preset = self.state[@"preset"];
    presets.selectedSegmentIndex = [@[@"Minimal", @"Competitive", @"Clean"] indexOfObject:preset ?: @"Clean"];
    presets.selectedSegmentTintColor = [MVTheme purple];
    [presets setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateNormal];
    [presets addTarget:self action:@selector(applyPreset:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:presets];

    UISwitch *gridSwitch = [UISwitch new];
    gridSwitch.on = self.grid;
    [gridSwitch addTarget:self action:@selector(toggleGrid:) forControlEvents:UIControlEventValueChanged];
    UISwitch *snapSwitch = [UISwitch new];
    snapSwitch.on = self.snap;
    [snapSwitch addTarget:self action:@selector(toggleSnap:) forControlEvents:UIControlEventValueChanged];
    UIStackView *switches = [[UIStackView alloc] initWithArrangedSubviews:@[
        [MVTheme label:@"Grid" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], gridSwitch,
        [MVTheme label:@"Snap" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], snapSwitch
    ]];
    switches.axis = UILayoutConstraintAxisHorizontal;
    switches.spacing = 8;
    switches.alignment = UIStackViewAlignmentCenter;
    [stack addArrangedSubview:switches];

    self.canvas = [MVTheme card];
    self.canvas.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
    NSLayoutConstraint *canvasHeight = [self.canvas.heightAnchor constraintEqualToConstant:330];
    canvasHeight.active = YES;
    self.canvas.clipsToBounds = YES;
    self.canvas.translatesAutoresizingMaskIntoConstraints = NO;
    [stack addArrangedSubview:self.canvas];

    self.selectedLabel = [MVTheme label:@"Tap a widget to edit it" font:[MVTheme font:12 weight:UIFontWeightMedium] color:[MVTheme dim]];
    [stack addArrangedSubview:self.selectedLabel];

    UIView *controlCard = [MVTheme card];
    UIStackView *controls = [UIStackView new];
    controls.axis = UILayoutConstraintAxisVertical;
    controls.spacing = 8;
    controls.translatesAutoresizingMaskIntoConstraints = NO;
    [controlCard addSubview:controls];
    [NSLayoutConstraint activateConstraints:@[
        [controls.topAnchor constraintEqualToAnchor:controlCard.topAnchor constant:12],
        [controls.leadingAnchor constraintEqualToAnchor:controlCard.leadingAnchor constant:14],
        [controls.trailingAnchor constraintEqualToAnchor:controlCard.trailingAnchor constant:-14],
        [controls.bottomAnchor constraintEqualToAnchor:controlCard.bottomAnchor constant:-12]
    ]];
    [controls addArrangedSubview:[MVTheme label:@"Scale" font:[MVTheme font:12 weight:UIFontWeightSemibold] color:[MVTheme dim]]];
    self.scaleSlider = [UISlider new];
    self.scaleSlider.minimumValue = 0.5;
    self.scaleSlider.maximumValue = 2.0;
    self.scaleSlider.value = 1.0;
    self.scaleSlider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.2];
    self.scaleSlider.minimumTrackTintColor = [MVTheme purple];
    [self.scaleSlider addTarget:self action:@selector(sliderChanged) forControlEvents:UIControlEventValueChanged];
    [controls addArrangedSubview:self.scaleSlider];
    [controls addArrangedSubview:[MVTheme label:@"Opacity" font:[MVTheme font:12 weight:UIFontWeightSemibold] color:[MVTheme dim]]];
    self.opacitySlider = [UISlider new];
    self.opacitySlider.minimumValue = 0.2;
    self.opacitySlider.maximumValue = 1.0;
    self.opacitySlider.value = 0.9;
    self.opacitySlider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.2];
    self.opacitySlider.minimumTrackTintColor = [MVTheme purple];
    [self.opacitySlider addTarget:self action:@selector(sliderChanged) forControlEvents:UIControlEventValueChanged];
    [controls addArrangedSubview:self.opacitySlider];
    self.colorControl = [[UISegmentedControl alloc] initWithItems:@[@"White", @"Purple", @"Green", @"Pink"]];
    self.colorControl.selectedSegmentTintColor = [MVTheme purple];
    [self.colorControl setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateNormal];
    [self.colorControl setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateSelected];
    [self.colorControl addTarget:self action:@selector(colorChanged) forControlEvents:UIControlEventValueChanged];
    [controls addArrangedSubview:self.colorControl];
    self.darkSwitch = [UISwitch new];
    [self.darkSwitch addTarget:self action:@selector(darkChanged) forControlEvents:UIControlEventValueChanged];
    UIStackView *darkRow = [[UIStackView alloc] initWithArrangedSubviews:@[
        [MVTheme label:@"Dark Box" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], self.darkSwitch
    ]];
    darkRow.axis = UILayoutConstraintAxisHorizontal;
    darkRow.spacing = 10;
    [controls addArrangedSubview:darkRow];
    [stack addArrangedSubview:controlCard];

    [stack addArrangedSubview:[MVTheme label:@"PVP / PERFORMANCE TOGGLES" font:[MVTheme font:12 weight:UIFontWeightBold] color:[MVTheme dim]]];
    for (NSString *name in [MVHudManager toggleNames]) {
        UISwitch *toggle = [UISwitch new];
        toggle.on = [self.state[@"toggles"][name] boolValue];
        toggle.accessibilityIdentifier = name;
        [toggle addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
        UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[
            [MVTheme label:name font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], toggle
        ]];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.alignment = UIStackViewAlignmentCenter;
        row.distribution = UIStackViewDistributionEqualSpacing;
        [stack addArrangedSubview:row];
    }

    UIStackView *buttons = [[UIStackView alloc] initWithArrangedSubviews:@[
        MVActionButton(@"Save HUD", [MVTheme green], self, @selector(saveHUD)),
        [MVTheme glassButton:@"Touch Controls" symbol:@"gamecontroller"],
        [MVTheme glassButton:@"Renderer" symbol:@"cpu"]
    ]];
    buttons.axis = UILayoutConstraintAxisVertical;
    buttons.spacing = 8;
    [[buttons.arrangedSubviews objectAtIndex:1] addTarget:self action:@selector(openTouchControls) forControlEvents:UIControlEventTouchUpInside];
    [[buttons.arrangedSubviews objectAtIndex:2] addTarget:self action:@selector(openRenderer) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:buttons];
    [stack addArrangedSubview:[MVTheme label:@"Tip: connect a keyboard and press Shift+Space to save the HUD. Saved to config/neko_hud.json and config/neko-hud.json."
                                        font:[MVTheme font:11 weight:UIFontWeightRegular] color:[MVTheme dim]]];

    [self rebuildWidgets];
}

- (NSArray<UIKeyCommand *> *)keyCommands {
    UIKeyCommand *save = [UIKeyCommand keyCommandWithInput:@" " modifierFlags:UIKeyModifierShift action:@selector(saveHUD) discoverabilityTitle:@"Save HUD"];
    return @[save];
}

- (BOOL)canBecomeFirstResponder { return YES; }
- (void)viewDidAppear:(BOOL)animated { [super viewDidAppear:animated]; [self becomeFirstResponder]; }

- (void)rebuildWidgets {
    for (UIView *view in self.canvas.subviews) [view removeFromSuperview];
    if (self.grid) {
        for (int i = 1; i < 10; i++) {
            UIView *line = [[UIView alloc] initWithFrame:CGRectMake(self.canvas.bounds.size.width * i / 10.0, 0, 1, self.canvas.bounds.size.height)];
            line.backgroundColor = [UIColor colorWithWhite:1 alpha:0.05];
            line.autoresizingMask = UIViewAutoresizingFlexibleHeight;
            [self.canvas addSubview:line];
            UIView *hline = [[UIView alloc] initWithFrame:CGRectMake(0, self.canvas.bounds.size.height * i / 10.0, self.canvas.bounds.size.width, 1)];
            hline.backgroundColor = [UIColor colorWithWhite:1 alpha:0.05];
            hline.autoresizingMask = UIViewAutoresizingFlexibleWidth;
            [self.canvas addSubview:hline];
        }
    }
    NSDictionary *widgets = self.state[@"widgets"];
    for (NSString *name in [MVHudManager widgetNames]) {
        NSDictionary *info = widgets[name];
        if (![info[@"enabled"] boolValue]) continue;
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        [button setTitle:name forState:UIControlStateNormal];
        [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        button.titleLabel.font = [MVTheme font:11.5 * [info[@"scale"] floatValue] weight:UIFontWeightSemibold];
        button.backgroundColor = [self colorForName:info[@"color"] ?: @"white"];
        button.alpha = [info[@"opacity"] floatValue];
        button.layer.cornerRadius = 7;
        button.layer.borderWidth = [info[@"darkBox"] boolValue] ? 1.5 : 0;
        button.layer.borderColor = [UIColor colorWithWhite:0 alpha:0.8].CGColor;
        button.contentEdgeInsets = UIEdgeInsetsMake(3, 6, 3, 6);
        [button sizeToFit];
        button.tag = [[MVHudManager widgetNames] indexOfObject:name];
        CGRect frame = button.frame;
        CGFloat maxX = MAX(0, self.canvas.bounds.size.width - frame.size.width);
        CGFloat maxY = MAX(0, self.canvas.bounds.size.height - frame.size.height);
        frame.origin.x = MIN(MAX(0, [info[@"x"] doubleValue] * self.canvas.bounds.size.width), maxX);
        frame.origin.y = MIN(MAX(0, [info[@"y"] doubleValue] * self.canvas.bounds.size.height), maxY);
        button.frame = frame;
        [button addTarget:self action:@selector(selectWidget:) forControlEvents:UIControlEventTouchDown];
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragWidget:)];
        [button addGestureRecognizer:pan];
        [self.canvas addSubview:button];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self rebuildWidgets];
}

- (UIColor *)colorForName:(NSString *)name {
    if ([name isEqualToString:@"purple"]) return MVTheme.purple;
    if ([name isEqualToString:@"green"]) return MVTheme.green;
    if ([name isEqualToString:@"pink"]) return [UIColor colorWithRed:1.0 green:0.45 blue:0.72 alpha:1.0];
    return [UIColor colorWithWhite:1 alpha:0.18];
}

- (NSString *)colorNameForIndex:(NSInteger)index {
    return @[@"white", @"purple", @"green", @"pink"][MAX(0, MIN(3, index))];
}

- (void)applyPreset:(UISegmentedControl *)sender {
    NSString *name = @[@"Minimal", @"Competitive", @"Clean"][sender.selectedSegmentIndex];
    self.state = [[MVHudManager presetNamed:name] mutableCopy];
    self.grid = [self.state[@"grid"] boolValue];
    self.snap = [self.state[@"snap"] boolValue];
    [self rebuildWidgets];
    [MVTheme toast:[NSString stringWithFormat:@"Preset: %@", name] inView:self.view];
}

- (void)toggleGrid:(UISwitch *)sender {
    self.grid = sender.on;
    self.state[@"grid"] = @(sender.on);
    [self rebuildWidgets];
}

- (void)toggleSnap:(UISwitch *)sender {
    self.snap = sender.on;
    self.state[@"snap"] = @(sender.on);
}

- (void)selectWidget:(UIButton *)sender {
    NSArray *names = [MVHudManager widgetNames];
    NSString *name = names[sender.tag];
    self.selectedWidget = name;
    self.selectedButton = sender;
    NSDictionary *info = self.state[@"widgets"][name];
    self.selectedLabel.text = [NSString stringWithFormat:@"Editing: %@", name];
    self.scaleSlider.value = [info[@"scale"] floatValue];
    self.opacitySlider.value = [info[@"opacity"] floatValue];
    NSArray *colors = @[@"white", @"purple", @"green", @"pink"];
    self.colorControl.selectedSegmentIndex = [colors indexOfObject:info[@"color"] ?: @"white"];
    self.darkSwitch.on = [info[@"darkBox"] boolValue];
}

- (void)dragWidget:(UIPanGestureRecognizer *)pan {
    UIView *widget = pan.view;
    CGPoint translation = [pan translationInView:self.canvas];
    CGPoint center = CGPointMake(widget.center.x + translation.x, widget.center.y + translation.y);
    [pan setTranslation:CGPointZero inView:self.canvas];
    CGFloat halfW = widget.bounds.size.width / 2, halfH = widget.bounds.size.height / 2;
    center.x = MAX(halfW, MIN(self.canvas.bounds.size.width - halfW, center.x));
    center.y = MAX(halfH, MIN(self.canvas.bounds.size.height - halfH, center.y));
    widget.center = center;
    CGFloat nx = (center.x - halfW) / MAX(1.0, self.canvas.bounds.size.width);
    CGFloat ny = (center.y - halfH) / MAX(1.0, self.canvas.bounds.size.height);
    if (self.snap) {
        nx = round(nx * 100.0) / 100.0;
        ny = round(ny * 100.0) / 100.0;
    }
    NSString *name = [MVHudManager widgetNames][widget.tag];
    NSMutableDictionary *info = [self.state[@"widgets"][name] mutableCopy];
    info[@"x"] = @(nx);
    info[@"y"] = @(ny);
    self.state[@"widgets"][name] = info;
}

- (void)sliderChanged {
    if (self.selectedWidget.length == 0) return;
    NSMutableDictionary *info = [self.state[@"widgets"][self.selectedWidget] mutableCopy];
    info[@"scale"] = @(self.scaleSlider.value);
    info[@"opacity"] = @(self.opacitySlider.value);
    self.state[@"widgets"][self.selectedWidget] = info;
    [self rebuildWidgets];
}

- (void)colorChanged {
    if (self.selectedWidget.length == 0) return;
    NSMutableDictionary *info = [self.state[@"widgets"][self.selectedWidget] mutableCopy];
    info[@"color"] = [self colorNameForIndex:self.colorControl.selectedSegmentIndex];
    self.state[@"widgets"][self.selectedWidget] = info;
    [self rebuildWidgets];
}

- (void)darkChanged {
    if (self.selectedWidget.length == 0) return;
    NSMutableDictionary *info = [self.state[@"widgets"][self.selectedWidget] mutableCopy];
    info[@"darkBox"] = @(self.darkSwitch.on);
    self.state[@"widgets"][self.selectedWidget] = info;
    [self rebuildWidgets];
}

- (void)toggleChanged:(UISwitch *)sender {
    self.state[@"toggles"][sender.accessibilityIdentifier] = @(sender.on);
}

- (void)saveHUD {
    if (!self.selectedWidget.length) {
        self.state[@"preset"] = self.state[@"preset"] ?: @"Custom";
    }
    BOOL ok = [MVHudManager saveState:self.state] && [MVHudManager exportGameConfig:self.state];
    [MVTheme toast:ok ? @"HUD saved and exported" : @"Cannot save HUD" inView:self.view];
}

- (void)openTouchControls {
    CustomControlsViewController *vc = [CustomControlsViewController new];
    vc.modalPresentationStyle = UIModalPresentationOverFullScreen;
    vc.setDefaultCtrl = ^(NSString *name) {
        setPrefObject(@"control.default_ctrl", name);
    };
    vc.getDefaultCtrl = ^{
        return getPrefObject(@"control.default_ctrl");
    };
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)studioTabChanged:(UISegmentedControl *)sender {
    if (sender.selectedSegmentIndex == 1) {
        sender.selectedSegmentIndex = 0;
        [self openTouchControls];
    } else if (sender.selectedSegmentIndex == 2) {
        sender.selectedSegmentIndex = 0;
        [self openRenderer];
    }
}

- (void)openRenderer {
    MVPresentModal(self, [MinevexRendererViewController new]);
}

- (void)reloadData {
    self.state = [[MVHudManager loadState] mutableCopy];
    [self rebuildWidgets];
}

@end

// MARK: - Skins
@interface MinevexSkinsViewController () <UIDocumentPickerDelegate, UITextFieldDelegate>
@property(nonatomic) UIImageView *preview;
@property(nonatomic) UITextField *searchField;
@property(nonatomic) UIScrollView *suggestionScroll;
@property(nonatomic) UIStackView *suggestionRow;
@property(nonatomic) UIImage *currentImage;
@property(nonatomic) NSData *currentData;
@property(nonatomic) NSString *currentName;
@end

@implementation MinevexSkinsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    UIStackView *stack = nil;
    MVScrollContainer(self.view, &stack);
    [stack addArrangedSubview:[MVTheme label:@"SKINS" font:[MVTheme font:22 weight:UIFontWeightHeavy] color:UIColor.whiteColor]];

    self.preview = [[UIImageView alloc] init];
    self.preview.contentMode = UIViewContentModeScaleAspectFit;
    self.preview.backgroundColor = [MVTheme panel];
    self.preview.layer.cornerRadius = 18;
    self.preview.layer.masksToBounds = YES;
    self.preview.layer.magnificationFilter = kCAFilterNearest;
    self.preview.translatesAutoresizingMaskIntoConstraints = NO;
    [stack addArrangedSubview:self.preview];
    [NSLayoutConstraint activateConstraints:@[
        [self.preview.heightAnchor constraintEqualToConstant:260]
    ]];

    UIStackView *buttons = [[UIStackView alloc] initWithArrangedSubviews:@[
        MVActionButton(@"Use Skin", [MVTheme green], self, @selector(useSkin)),
        [MVTheme glassButton:@"Upload .png" symbol:@"square.and.arrow.up"]
    ]];
    buttons.axis = UILayoutConstraintAxisHorizontal;
    buttons.spacing = 8;
    buttons.distribution = UIStackViewDistributionFillEqually;
    [[buttons.arrangedSubviews objectAtIndex:1] addTarget:self action:@selector(uploadSkin) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:buttons];

    self.searchField = [UITextField new];
    self.searchField.placeholder = @"Minecraft username";
    self.searchField.backgroundColor = [MVTheme panel];
    self.searchField.textColor = UIColor.whiteColor;
    self.searchField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Minecraft username" attributes:@{NSForegroundColorAttributeName: [MVTheme dim]}];
    self.searchField.layer.cornerRadius = 12;
    self.searchField.layer.borderWidth = 1;
    self.searchField.layer.borderColor = [MVTheme border].CGColor;
    self.searchField.delegate = self;
    self.searchField.returnKeyType = UIReturnKeySearch;
    self.searchField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 10)];
    self.searchField.leftViewMode = UITextFieldViewModeAlways;
    self.searchField.translatesAutoresizingMaskIntoConstraints = NO;
    [stack addArrangedSubview:self.searchField];
    NSLayoutConstraint *searchHeight = [self.searchField.heightAnchor constraintEqualToConstant:42];
    searchHeight.active = YES;
    [stack addArrangedSubview:MVActionButton(@"Search & Preview", [MVTheme purple], self, @selector(searchSkin))];

    [stack addArrangedSubview:[MVTheme label:@"SUGGESTED SKINS" font:[MVTheme font:12 weight:UIFontWeightBold] color:[MVTheme dim]]];
    self.suggestionScroll = [UIScrollView new];
    self.suggestionScroll.showsHorizontalScrollIndicator = NO;
    [stack addArrangedSubview:self.suggestionScroll];
    self.suggestionRow = [UIStackView new];
    self.suggestionRow.axis = UILayoutConstraintAxisHorizontal;
    self.suggestionRow.spacing = 8;
    self.suggestionRow.translatesAutoresizingMaskIntoConstraints = NO;
    [self.suggestionScroll addSubview:self.suggestionRow];
    [NSLayoutConstraint activateConstraints:@[
        [self.suggestionRow.topAnchor constraintEqualToAnchor:self.suggestionScroll.contentLayoutGuide.topAnchor],
        [self.suggestionRow.bottomAnchor constraintEqualToAnchor:self.suggestionScroll.contentLayoutGuide.bottomAnchor],
        [self.suggestionRow.leadingAnchor constraintEqualToAnchor:self.suggestionScroll.contentLayoutGuide.leadingAnchor],
        [self.suggestionRow.trailingAnchor constraintEqualToAnchor:self.suggestionScroll.contentLayoutGuide.trailingAnchor],
        [self.suggestionRow.heightAnchor constraintEqualToAnchor:self.suggestionScroll.frameLayoutGuide.heightAnchor],
        [self.suggestionScroll.heightAnchor constraintEqualToConstant:42]
    ]];
    for (NSString *name in @[@"Notch", @"jeb_", @"Dinnerbone", @"Dream", @"Technoblade", @"GeorgeNotFound", @"Skeppy", @"BadBoyHalo"]) {
        UIButton *chip = [MVTheme glassButton:name symbol:nil];
        chip.accessibilityIdentifier = name;
        [chip addTarget:self action:@selector(loadSuggestion:) forControlEvents:UIControlEventTouchUpInside];
        [self.suggestionRow addArrangedSubview:chip];
    }

    NSString *existing = [MVSkinsManager currentSkinPath];
    if (existing.length > 0) {
        self.currentImage = [UIImage imageWithContentsOfFile:existing];
        self.currentData = [NSData dataWithContentsOfFile:existing];
        self.preview.image = self.currentImage;
    } else {
        self.preview.image = [MVTheme logoImage:120];
    }
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self searchSkin];
    return YES;
}

- (void)loadSuggestion:(UIButton *)sender {
    self.searchField.text = sender.accessibilityIdentifier;
    [self searchSkin];
}

- (void)searchSkin {
    [self.view endEditing:YES];
    NSString *name = [self.searchField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    if (name.length == 0) {
        MVAlert(self, @"Username required", @"Type a Minecraft username first.");
        return;
    }
    [MVTheme toast:@"Loading skin..." inView:self.view];
    [MVSkinsManager fetchSkinForUsername:name completion:^(UIImage *image, NSData *png, NSError *error) {
        if (!image) {
            MVAlert(self, @"Skin not found", error.localizedDescription ?: @"Cannot load skin");
            return;
        }
        self.currentImage = image;
        self.currentData = png;
        self.currentName = name;
        self.preview.image = image;
        [MVTheme toast:[NSString stringWithFormat:@"Loaded skin: %@", name] inView:self.view];
    }];
}

- (void)useSkin {
    if (!self.currentData.length) {
        MVAlert(self, @"No skin", @"Search a username or upload a PNG first.");
        return;
    }
    NSString *name = self.currentName ?: [MVAccountsManager selectedAccountName] ?: @"custom";
    NSString *path = [MVSkinsManager storeSkinPNG:self.currentData username:name];
    NSString *dir = [MVHomeDir() stringByAppendingPathComponent:@"skins"];
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *current = [dir stringByAppendingPathComponent:@"current.png"];
    [NSFileManager.defaultManager removeItemAtPath:current error:nil];
    [NSFileManager.defaultManager copyItemAtPath:path toPath:current error:nil];
    [MVSkinsManager applySkinToProfile:current];
    [NSNotificationCenter.defaultCenter postNotificationName:@"LauncherProfileDidChange" object:nil];
    [MVTheme toast:@"Skin applied to selected profile" inView:self.view];
}

- (void)uploadSkin {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[[UTType typeWithFilenameExtension:@"png"]] asCopy:YES];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) return;
    [url startAccessingSecurityScopedResource];
    NSData *data = [NSData dataWithContentsOfURL:url];
    [url stopAccessingSecurityScopedResource];
    UIImage *image = nil;
    if (![MVSkinsManager validateSkinPNG:data image:&image]) {
        MVAlert(self, @"Invalid skin", @"PNG must be exactly 64x64 pixels.");
        return;
    }
    self.currentData = data;
    self.currentImage = image;
    self.currentName = url.lastPathComponent.stringByDeletingPathExtension;
    self.preview.image = image;
    [MVSkinsManager storeSkinPNG:data username:self.currentName];
    [MVTheme toast:@"Skin PNG loaded. Tap Use Skin to apply." inView:self.view];
}

@end

// MARK: - Accounts
@interface MinevexAccountsViewController ()
@property(nonatomic) UIStackView *listStack;
@end

@implementation MinevexAccountsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    UIStackView *stack = nil;
    MVScrollContainer(self.view, &stack);
    [stack addArrangedSubview:[MVTheme label:@"ACCOUNTS" font:[MVTheme font:22 weight:UIFontWeightHeavy] color:UIColor.whiteColor]];
    UIStackView *buttons = [[UIStackView alloc] initWithArrangedSubviews:@[
        MVActionButton(@"Offline", [MVTheme green], self, @selector(addOffline)),
        MVActionButton(@"Ely.by", [MVTheme purple], self, @selector(addElyBy)),
        [MVTheme glassButton:@"Microsoft" symbol:@"person.badge.key"]
    ]];
    buttons.axis = UILayoutConstraintAxisHorizontal;
    buttons.spacing = 8;
    buttons.distribution = UIStackViewDistributionFillEqually;
    [[buttons.arrangedSubviews objectAtIndex:2] addTarget:self action:@selector(addMicrosoft) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:buttons];
    self.listStack = [UIStackView new];
    self.listStack.axis = UILayoutConstraintAxisVertical;
    self.listStack.spacing = 8;
    [stack addArrangedSubview:self.listStack];
    [self reloadData];
}

- (void)reloadData {
    for (UIView *view in self.listStack.arrangedSubviews) [view removeFromSuperview];
    NSArray *accounts = [MVAccountsManager accounts];
    if (accounts.count == 0) {
        [self.listStack addArrangedSubview:[MVTheme label:@"No accounts yet." font:[MVTheme font:14 weight:UIFontWeightRegular] color:[MVTheme dim]]];
    }
    for (NSDictionary *account in accounts) {
        UIView *card = [MVTheme card];
        UIStackView *stack = [UIStackView new];
        stack.axis = UILayoutConstraintAxisVertical;
        stack.spacing = 8;
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        [card addSubview:stack];
        [NSLayoutConstraint activateConstraints:@[
            [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
            [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
            [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
            [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12]
        ]];
        NSString *username = account[@"username"];
        [stack addArrangedSubview:[MVTheme label:username font:[MVTheme font:16 weight:UIFontWeightBold] color:UIColor.whiteColor]];
        [stack addArrangedSubview:[MVTheme label:[NSString stringWithFormat:@"%@%@", account[@"type"], [account[@"selected"] boolValue] ? @"  • Active" : @""]
                                             font:[MVTheme font:12 weight:UIFontWeightRegular] color:[MVTheme dim]]];
        UIButton *select = MVActionButton([account[@"selected"] boolValue] ? @"Selected ✓" : @"Use", [MVTheme purple], self, @selector(selectAccount:));
        select.accessibilityIdentifier = username;
        select.enabled = ![account[@"selected"] boolValue];
        UIButton *del = [MVTheme glassButton:@"Delete" symbol:@"trash"];
        del.accessibilityIdentifier = username;
        [del addTarget:self action:@selector(deleteAccount:) forControlEvents:UIControlEventTouchUpInside];
        UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[select, del]];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.spacing = 8;
        row.distribution = UIStackViewDistributionFillEqually;
        [stack addArrangedSubview:row];
        [self.listStack addArrangedSubview:card];
    }
}

- (void)addOffline {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Offline account" message:@"Enter a username (3-16 characters)" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"Username";
        textField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Add" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *error = nil;
        if ([MVAccountsManager addOfflineAccount:alert.textFields.firstObject.text error:&error]) {
            [MVTheme toast:@"Offline account added" inView:self.view];
            [self reloadData];
            [NSNotificationCenter.defaultCenter postNotificationName:@"LauncherProfileDidChange" object:nil];
        } else {
            MVAlert(self, @"Cannot add account", error);
        }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)addElyBy {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Ely.by account" message:@"Enter email and password" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"Email or username";
        textField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"Password";
        textField.secureTextEntry = YES;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Sign in" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *user = alert.textFields.firstObject.text;
        NSString *pass = alert.textFields.lastObject.text;
        [MVTheme toast:@"Signing in to Ely.by..." inView:self.view];
        [MVAccountsManager addElyByAccount:user password:pass completion:^(BOOL ok, NSString *message) {
            [MVTheme toast:message inView:self.view];
            if (ok) {
                [self reloadData];
                [NSNotificationCenter.defaultCenter postNotificationName:@"LauncherProfileDidChange" object:nil];
            } else {
                MVAlert(self, @"Ely.by sign in failed", message);
            }
        }];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)addMicrosoft {
    AccountListViewController *list = [AccountListViewController new];
    __weak typeof(self) weakSelf = self;
    list.whenItemSelected = ^{ 
        if (!weakSelf) return;
        NSString *username = BaseAuthenticator.current.authData[@"username"];
        if (![username isKindOfClass:NSString.class] || username.length == 0) {
            username = [MVAccountsManager selectedAccountName];
        }
        if (username.length > 0) {
            NSString *error = nil;
            if ([MVAccountsManager selectAccount:username error:&error]) {
                [MVTheme toast:[NSString stringWithFormat:@"Using %@", username] inView:weakSelf.view];
            } else {
                MVAlert(weakSelf, @"Cannot select account", error ?: @"Unknown error");
            }
        }
        [weakSelf reloadData];
        [NSNotificationCenter.defaultCenter postNotificationName:@"LauncherProfileDidChange" object:nil];
    };
    MVPresentModal(self, list);
}

- (void)selectAccount:(UIButton *)sender {
    NSString *error = nil;
    if ([MVAccountsManager selectAccount:sender.accessibilityIdentifier error:&error]) {
        [MVTheme toast:[NSString stringWithFormat:@"Using %@", sender.accessibilityIdentifier] inView:self.view];
        [self reloadData];
        [NSNotificationCenter.defaultCenter postNotificationName:@"LauncherProfileDidChange" object:nil];
    } else {
        MVAlert(self, @"Cannot select account", error);
    }
}

- (void)deleteAccount:(UIButton *)sender {
    NSString *username = sender.accessibilityIdentifier;
    UIAlertController *confirm = [UIAlertController alertControllerWithTitle:@"Delete account?" message:username preferredStyle:UIAlertControllerStyleAlert];
    [confirm addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [confirm addAction:[UIAlertAction actionWithTitle:@"Delete" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSString *error = nil;
        if ([MVAccountsManager deleteAccount:username error:&error]) {
            [self reloadData];
        } else {
            MVAlert(self, @"Delete failed", error);
        }
    }]];
    [self presentViewController:confirm animated:YES completion:nil];
}

@end
