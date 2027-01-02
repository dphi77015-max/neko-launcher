#import "Minevex.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
#import "PLPreferences.h"
#import "utils.h"
#import "ios_uikit_bridge.h"
#import "LauncherPreferencesViewController.h"
#import "LauncherProfilesViewController.h"
#import "authenticator/BaseAuthenticator.h"

@interface MVNavButton : UIControl
@property(nonatomic) UIImageView *iconView;
@property(nonatomic) UILabel *titleLabel;
@property(nonatomic) BOOL active;
- (instancetype)initWithTitle:(NSString *)title symbol:(NSString *)symbol;
@end

@implementation MVNavButton

- (instancetype)initWithTitle:(NSString *)title symbol:(NSString *)symbol {
    self = [super init];
    if (!self) return nil;
    self.layer.cornerRadius = 14;
    self.layer.borderWidth = 1;
    self.iconView = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol]];
    self.iconView.tintColor = UIColor.whiteColor;
    self.iconView.contentMode = UIViewContentModeScaleAspectFit;
    self.titleLabel = [UILabel new];
    self.titleLabel.text = title;
    self.titleLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightMedium];
    self.titleLabel.textColor = UIColor.whiteColor;
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self addSubview:self.iconView];
    [self addSubview:self.titleLabel];
    [self addTarget:self action:@selector(touchDown) forControlEvents:UIControlEventTouchDown];
    [self addTarget:self action:@selector(touchUp) forControlEvents:UIControlEventTouchUpInside];
    [self addTarget:self action:@selector(touchUp) forControlEvents:UIControlEventTouchCancel];
    [self setActive:NO];
    return self;
}

- (void)touchDown {
    self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16];
}
- (void)touchUp {
    self.backgroundColor = self.active ? [[MVTheme purple] colorWithAlphaComponent:0.30] : [UIColor clearColor];
}

- (void)setActive:(BOOL)active {
    _active = active;
    self.backgroundColor = active ? [[MVTheme purple] colorWithAlphaComponent:0.30] : [UIColor clearColor];
    self.layer.borderColor = (active ? [MVTheme purple] : [UIColor colorWithWhite:1 alpha:0.06]).CGColor;
    self.iconView.tintColor = active ? [UIColor colorWithRed:0.80 green:0.65 blue:1.0 alpha:1.0] : [UIColor colorWithWhite:1 alpha:0.86];
    self.titleLabel.textColor = active ? UIColor.whiteColor : [UIColor colorWithWhite:1 alpha:0.78];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    self.iconView.frame = CGRectMake((w - 22) / 2, 10, 22, 22);
    self.titleLabel.frame = CGRectMake(2, h - 22, w - 4, 14);
}

@end

@interface MinevexTextViewerViewController : UIViewController
@property(nonatomic) NSString *text;
@property(nonatomic) NSString *heading;
- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text;
@end

@implementation MinevexTextViewerViewController
- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text {
    self = [super init];
    if (self) {
        self.title = title;
        self.heading = title;
        self.text = text;
    }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [MVTheme bg];
    UITextView *textView = [UITextView new];
    textView.backgroundColor = [MVTheme panel];
    textView.textColor = UIColor.whiteColor;
    textView.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    textView.text = self.text;
    textView.editable = NO;
    textView.layer.cornerRadius = 14;
    textView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:textView];
    [NSLayoutConstraint activateConstraints:@[
        [textView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:12],
        [textView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:12],
        [textView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-12],
        [textView.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-12]
    ]];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Done" style:UIBarButtonItemStyleDone target:self action:@selector(close)];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
@end

@interface MinevexTerminalViewController : UIViewController <UITextFieldDelegate>
@property(nonatomic) UITextView *output;
@property(nonatomic) UITextField *input;
@end

@implementation MinevexTerminalViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Terminal";
    self.view.backgroundColor = [MVTheme bg];
    self.output = [UITextView new];
    self.output.backgroundColor = [UIColor colorWithWhite:0.05 alpha:1];
    self.output.textColor = [MVTheme green];
    self.output.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    self.output.editable = NO;
    self.output.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.output];
    self.input = [UITextField new];
    self.input.backgroundColor = [MVTheme panel];
    self.input.textColor = UIColor.whiteColor;
    self.input.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightRegular];
    self.input.placeholder = @"type a command (help)";
    self.input.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.input.autocorrectionType = UITextAutocorrectionTypeNo;
    self.input.delegate = self;
    self.input.returnKeyType = UIReturnKeyGo;
    self.input.layer.cornerRadius = 10;
    self.input.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
    self.input.leftViewMode = UITextFieldViewModeAlways;
    self.input.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.input];
    [NSLayoutConstraint activateConstraints:@[
        [self.output.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:12],
        [self.output.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:12],
        [self.output.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-12],
        [self.output.bottomAnchor constraintEqualToAnchor:self.input.topAnchor constant:-8],
        [self.input.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:12],
        [self.input.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-12],
        [self.input.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-12],
        [self.input.heightAnchor constraintEqualToConstant:42]
    ]];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Done" style:UIBarButtonItemStyleDone target:self action:@selector(close)];
    [self printLine:@"Minevex Client terminal. Type 'help' for commands."];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)printLine:(NSString *)line {
    self.output.text = [self.output.text stringByAppendingFormat:@"\n> %@", line];
    [self.output scrollRangeToVisible:NSMakeRange(self.output.text.length, 0)];
}
- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    NSString *command = [textField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    textField.text = @"";
    if (command.length == 0) return NO;
    [self runCommand:command];
    return YES;
}
- (void)runCommand:(NSString *)command {
    [self printLine:[NSString stringWithFormat:@"$ %@", command]];
    NSString *lower = command.lowercaseString;
    if ([lower isEqualToString:@"help"]) {
        [self printLine:@"help | versions | mods | accounts | clean | hud | render | crash | safe on|off | export | refresh"];
    } else if ([lower isEqualToString:@"versions"]) {
        for (NSDictionary *v in [MVVersionsManager installedVersions]) {
            [self printLine:[NSString stringWithFormat:@"%@ (%@)%@", v[@"id"], v[@"type"], [v[@"active"] boolValue] ? @" [active]" : @""]];
        }
    } else if ([lower isEqualToString:@"mods"]) {
        NSArray *mods = [MVModsManager installedMods];
        [self printLine:[NSString stringWithFormat:@"%lu installed mod(s)", (unsigned long)mods.count]];
        for (NSDictionary *m in mods) [self printLine:[NSString stringWithFormat:@"%@ %@", m[@"file"], [m[@"enabled"] boolValue] ? @"" : @"(disabled)"]];
    } else if ([lower isEqualToString:@"accounts"]) {
        [self printLine:[NSString stringWithFormat:@"Selected: %@", [MVAccountsManager selectedAccountName]]];
        for (NSDictionary *a in [MVAccountsManager accounts]) [self printLine:[NSString stringWithFormat:@"%@ [%@]", a[@"username"], a[@"type"]]];
    } else if ([lower isEqualToString:@"clean"]) {
        NSInteger removed = [MVModsManager cleanMods];
        [self printLine:[NSString stringWithFormat:@"Cleaned %ld file(s)", (long)removed]];
    } else if ([lower isEqualToString:@"hud"]) {
        [self printLine:[NSString stringWithFormat:@"HUD state: %@", [MVHudManager statePath]]];
    } else if ([lower isEqualToString:@"render"]) {
        [self printLine:[NSString stringWithFormat:@"Hiiro MC Render: %@", [MVHiiroRender summaryForConfig:[MVHiiroRender effectiveConfig]]]];
        NSDictionary *t = [MVHiiroRender telemetry];
        [self printLine:[t[@"available"] boolValue] ? [NSString stringWithFormat:@"FPS %@ | 1%% low %@ | frametime %@ ms", t[@"fps"], t[@"low1"], t[@"frametime"]] : (t[@"reason"] ?: @"No telemetry")];
    } else if ([lower isEqualToString:@"crash"]) {
        NSDictionary *info = [MVCrashParser classifyLog:[MVCrashParser latestLogText] exitCode:-3];
        [self printLine:[NSString stringWithFormat:@"category=%@ reason=%@", info[@"category"], info[@"reason"]]];
        for (NSString *line in info[@"errorLines"]) [self printLine:[MVCrashParser maskedText:line]];
    } else if ([lower isEqualToString:@"safe on"] || [lower isEqualToString:@"safe off"]) {
        BOOL enable = [lower isEqualToString:@"safe on"];
        [MVHiiroRender setSafeMode:enable];
        if (!enable) [MVPreflight restoreSafeModeIsolation];
        [self printLine:[NSString stringWithFormat:@"Safe Mode %@", enable ? @"enabled" : @"disabled"]];
    } else if ([lower isEqualToString:@"export"]) {
        [self printLine:[NSString stringWithFormat:@"Config exported to %@", [self exportConfig]]];
    } else if ([lower isEqualToString:@"refresh"]) {
        [PLProfiles updateCurrent];
        [self printLine:@"Reloaded profiles and preferences."];
    } else {
        [self printLine:[NSString stringWithFormat:@"Unknown command: %@", command]];
    }
}
- (NSString *)exportConfig {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:[@(getenv("POJAV_HOME")) stringByAppendingPathComponent:@"launcher_preferences_v2.plist"]] ?: @{};
    NSDictionary *export = @{
        @"preferences": prefs ?: @{},
        @"profile": PLProfiles.current.selectedProfile ?: @{},
        @"hiiro_render": [MVHiiroRender loadConfig],
        @"hud": [MVHudManager loadState]
    };
    NSString *path = [@(getenv("POJAV_HOME")) stringByAppendingPathComponent:@"minevex_config.json"];
    NSData *data = [NSJSONSerialization dataWithJSONObject:export options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
    NSString *text = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"{}";
    [[MVCrashParser maskedText:text] writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
    return path;
}
@end

@interface MinevexMainViewController ()
@property(nonatomic) UIView *topBar, *leftBar, *rightBar, *content;
@property(nonatomic) UIButton *accountLabel;
@property(nonatomic) UIButton *recButton;
@property(nonatomic) NSString *currentScreen;
@property(nonatomic) UIViewController *currentChild;
@property(nonatomic) NSMutableDictionary<NSString *, UIViewController *> *screens;
@property(nonatomic) NSMutableArray<MVNavButton *> *leftButtons;
@property(nonatomic) BOOL recording;
@end

@implementation MinevexMainViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [MVTheme bg];
    self.screens = [NSMutableDictionary new];
    [self buildBackground];
    [self buildTopBar];
    [self buildSidebars];
    self.content = [UIView new];
    self.content.backgroundColor = UIColor.clearColor;
    [self.view addSubview:self.content];
    if ([getPrefObject(@"control.control_safe_area") length] == 0) {
        setPrefObject(@"control.control_safe_area", NSStringFromUIEdgeInsets(getDefaultSafeArea()));
    }
    [self showScreen:@"Home"];
}

- (void)buildBackground {
    CAGradientLayer *base = [CAGradientLayer layer];
    base.colors = @[
        (__bridge id)[UIColor colorWithRed:0.05 green:0.045 blue:0.08 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.018 green:0.02 blue:0.03 alpha:1.0].CGColor
    ];
    base.startPoint = CGPointMake(0, 0);
    base.endPoint = CGPointMake(1, 1);
    base.frame = self.view.bounds;
    base.name = @"bgBase";
    [self.view.layer addSublayer:base];
    // Soft colored glow to mimic a dark shader background.
    CAGradientLayer *glow = [CAGradientLayer layer];
    glow.colors = @[
        (__bridge id)[[MVTheme green] colorWithAlphaComponent:0.16].CGColor,
        (__bridge id)[[MVTheme purple] colorWithAlphaComponent:0.20].CGColor,
        (__bridge id)UIColor.clearColor.CGColor
    ];
    glow.startPoint = CGPointMake(0.15, 0.2);
    glow.endPoint = CGPointMake(0.9, 0.85);
    glow.frame = self.view.bounds;
    glow.name = @"bgGlow";
    [self.view.layer addSublayer:glow];
}

- (void)buildTopBar {
    self.topBar = [MVTheme card];
    self.topBar.backgroundColor = [UIColor colorWithWhite:0.07 alpha:0.78];
    self.topBar.layer.cornerRadius = 18;
    [self.view addSubview:self.topBar];

    UIImageView *logo = [[UIImageView alloc] initWithImage:[MVTheme logoImage:34]];
    logo.translatesAutoresizingMaskIntoConstraints = NO;
    [self.topBar addSubview:logo];
    UILabel *title = [MVTheme label:@"MINEVEX CLIENT" font:[MVTheme font:15 weight:UIFontWeightHeavy] color:UIColor.whiteColor];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.adjustsFontSizeToFitWidth = YES;
    title.minimumScaleFactor = 0.7;
    [self.topBar addSubview:title];

    UIButton *accountButton = [UIButton buttonWithType:UIButtonTypeSystem];
    accountButton.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    accountButton.layer.cornerRadius = 14;
    accountButton.titleLabel.font = [MVTheme font:12 weight:UIFontWeightMedium];
    [accountButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [accountButton addTarget:self action:@selector(openAccounts) forControlEvents:UIControlEventTouchUpInside];
    accountButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.accountLabel = accountButton;
    [self.topBar addSubview:accountButton];

    self.recButton = [MVTheme glassButton:@"" symbol:@"record.circle"];
    [self.recButton addTarget:self action:@selector(toggleRecording) forControlEvents:UIControlEventTouchUpInside];
    UIButton *logButton = [MVTheme glassButton:@"" symbol:@"doc.text"];
    [logButton addTarget:self action:@selector(showLog) forControlEvents:UIControlEventTouchUpInside];
    UIButton *configButton = [MVTheme glassButton:@"" symbol:@"slider.horizontal.3"];
    [configButton addTarget:self action:@selector(showConfig) forControlEvents:UIControlEventTouchUpInside];
    UIButton *terminalButton = [MVTheme glassButton:@"" symbol:@"terminal"];
    [terminalButton addTarget:self action:@selector(showTerminal) forControlEvents:UIControlEventTouchUpInside];
    UIButton *refreshButton = [MVTheme glassButton:@"" symbol:@"arrow.clockwise"];
    [refreshButton addTarget:self action:@selector(refreshAll) forControlEvents:UIControlEventTouchUpInside];

    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[self.recButton, logButton, configButton, terminalButton, refreshButton]];
    actions.axis = UILayoutConstraintAxisHorizontal;
    actions.spacing = 6;
    actions.translatesAutoresizingMaskIntoConstraints = NO;
    [self.topBar addSubview:actions];
    [NSLayoutConstraint activateConstraints:@[
        [logo.leadingAnchor constraintEqualToAnchor:self.topBar.leadingAnchor constant:12],
        [logo.centerYAnchor constraintEqualToAnchor:self.topBar.centerYAnchor],
        [logo.widthAnchor constraintEqualToConstant:34],
        [logo.heightAnchor constraintEqualToConstant:34],
        [title.leadingAnchor constraintEqualToAnchor:logo.trailingAnchor constant:8],
        [title.centerYAnchor constraintEqualToAnchor:self.topBar.centerYAnchor],
        [title.widthAnchor constraintLessThanOrEqualToConstant:150],
        [accountButton.leadingAnchor constraintEqualToAnchor:title.trailingAnchor constant:10],
        [accountButton.centerYAnchor constraintEqualToAnchor:self.topBar.centerYAnchor],
        [accountButton.heightAnchor constraintEqualToConstant:34],
        [accountButton.widthAnchor constraintGreaterThanOrEqualToConstant:110],
        [actions.trailingAnchor constraintEqualToAnchor:self.topBar.trailingAnchor constant:-8],
        [actions.centerYAnchor constraintEqualToAnchor:self.topBar.centerYAnchor],
        [actions.heightAnchor constraintEqualToConstant:36],
        [accountButton.trailingAnchor constraintLessThanOrEqualToAnchor:actions.leadingAnchor constant:-8]
    ]];
    [self refreshAccountChip];
}

- (void)buildSidebars {
    self.leftBar = [MVTheme card];
    self.leftBar.backgroundColor = [UIColor colorWithWhite:0.07 alpha:0.72];
    self.leftBar.layer.cornerRadius = 26;
    [self.view addSubview:self.leftBar];
    self.leftButtons = [NSMutableArray new];
    NSArray *leftItems = @[
        @[@"Home", @"house", @"home"],
        @[@"Versions", @"square.stack.3d.up", @"versions"],
        @[@"Mods", @"square.grid.2x2", @"mods"],
        @[@"Accounts", @"person.2", @"accounts"],
        @[@"Settings", @"gearshape", @"settings"]
    ];
    UIStackView *leftStack = [UIStackView new];
    leftStack.axis = UILayoutConstraintAxisVertical;
    leftStack.spacing = 4;
    leftStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.leftBar addSubview:leftStack];
    [NSLayoutConstraint activateConstraints:@[
        [leftStack.topAnchor constraintEqualToAnchor:self.leftBar.topAnchor constant:10],
        [leftStack.leadingAnchor constraintEqualToAnchor:self.leftBar.leadingAnchor constant:6],
        [leftStack.trailingAnchor constraintEqualToAnchor:self.leftBar.trailingAnchor constant:-6],
        [leftStack.bottomAnchor constraintEqualToAnchor:self.leftBar.bottomAnchor constant:-10]
    ]];
    for (NSArray *item in leftItems) {
        MVNavButton *button = [[MVNavButton alloc] initWithTitle:item[0] symbol:item[1]];
        button.accessibilityIdentifier = item[2];
        [button addTarget:self action:@selector(leftButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
        NSLayoutConstraint *h = [button.heightAnchor constraintEqualToConstant:56];
        h.active = YES;
        [leftStack addArrangedSubview:button];
        [self.leftButtons addObject:button];
    }

    self.rightBar = [MVTheme card];
    self.rightBar.backgroundColor = [UIColor colorWithWhite:0.07 alpha:0.72];
    self.rightBar.layer.cornerRadius = 26;
    [self.view addSubview:self.rightBar];
    NSArray *rightItems = @[
        @[@"Import", @"square.and.arrow.down", @"import"],
        @[@"HUD", @"slider.horizontal.3", @"hud"],
        @[@"Profiles", @"play.rectangle", @"profiles"],
        @[@"Skins", @"tshirt", @"skins"]
    ];
    UIStackView *rightStack = [UIStackView new];
    rightStack.axis = UILayoutConstraintAxisVertical;
    rightStack.spacing = 4;
    rightStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.rightBar addSubview:rightStack];
    [NSLayoutConstraint activateConstraints:@[
        [rightStack.topAnchor constraintEqualToAnchor:self.rightBar.topAnchor constant:10],
        [rightStack.leadingAnchor constraintEqualToAnchor:self.rightBar.leadingAnchor constant:6],
        [rightStack.trailingAnchor constraintEqualToAnchor:self.rightBar.trailingAnchor constant:-6],
        [rightStack.bottomAnchor constraintEqualToAnchor:self.rightBar.bottomAnchor constant:-10]
    ]];
    for (NSArray *item in rightItems) {
        MVNavButton *button = [[MVNavButton alloc] initWithTitle:item[0] symbol:item[1]];
        button.accessibilityIdentifier = item[2];
        [button addTarget:self action:@selector(rightButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
        NSLayoutConstraint *h = [button.heightAnchor constraintEqualToConstant:56];
        h.active = YES;
        [rightStack addArrangedSubview:button];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect bounds = self.view.bounds;
    for (CALayer *layer in self.view.layer.sublayers) {
        if ([layer.name isEqualToString:@"bgBase"] || [layer.name isEqualToString:@"bgGlow"]) {
            layer.frame = bounds;
        }
    }
    UIEdgeInsets safe = self.view.safeAreaInsets;
    CGFloat margin = 10;
    CGFloat top = safe.top + 8;
    self.topBar.frame = CGRectMake(margin + safe.left, top, bounds.size.width - 2 * margin - safe.left - safe.right, 52);
    CGFloat contentTop = CGRectGetMaxY(self.topBar.frame) + 10;
    CGFloat sideWidth = 70;
    CGFloat sideHeight = 5 * 56 + 4 * 4 + 20;
    self.leftBar.frame = CGRectMake(margin + safe.left, contentTop + 6, sideWidth, sideHeight);
    self.rightBar.frame = CGRectMake(bounds.size.width - margin - safe.right - sideWidth, contentTop + 6, sideWidth, 4 * 56 + 3 * 4 + 20);
    CGFloat contentX = CGRectGetMaxX(self.leftBar.frame) + 8;
    CGFloat contentW = MAX(60, CGRectGetMinX(self.rightBar.frame) - 8 - contentX);
    self.content.frame = CGRectMake(contentX, contentTop, contentW, bounds.size.height - contentTop - safe.bottom - 6);
    self.currentChild.view.frame = self.content.bounds;
}

- (void)refreshAccountChip {
    NSString *name = [MVAccountsManager selectedAccountName];
    if (name.length == 0) name = @"No account";
    NSString *token = BaseAuthenticator.current.authData[@"accessToken"];
    BOOL online = [token isKindOfClass:NSString.class] && token.length > 0;
    NSString *status = online ? @"Online" : @"Offline";
    if ([name isEqualToString:@"No account"]) {
        [self.accountLabel setTitle:@"No account  ·  Offline" forState:UIControlStateNormal];
    } else {
        [self.accountLabel setTitle:[NSString stringWithFormat:@"%@  ·  %@", name, status] forState:UIControlStateNormal];
    }
}

- (UIViewController *)screenForName:(NSString *)name {
    UIViewController *vc = self.screens[name];
    if (vc) return vc;
    if ([name isEqualToString:@"Home"]) vc = [MinevexHomeViewController new];
    else if ([name isEqualToString:@"Versions"]) vc = [MinevexVersionsViewController new];
    else if ([name isEqualToString:@"Mods"]) vc = [MinevexModsViewController new];
    else if ([name isEqualToString:@"Import"]) vc = [MinevexImportViewController new];
    else if ([name isEqualToString:@"HUD"]) vc = [MinevexHudViewController new];
    else if ([name isEqualToString:@"Skins"]) vc = [MinevexSkinsViewController new];
    else if ([name isEqualToString:@"Accounts"]) vc = [MinevexAccountsViewController new];
    else if ([name isEqualToString:@"Settings"]) vc = [MinevexSettingsViewController new];
    if (vc) self.screens[name] = vc;
    return vc;
}

- (void)showScreen:(NSString *)name {
    UIViewController *vc = [self screenForName:name];
    if (!vc) return;
    if (self.currentChild == vc) {
        [self reloadCurrentChild];
        return;
    }
    if (self.currentChild) {
        [self.currentChild willMoveToParentViewController:nil];
        [self.currentChild.view removeFromSuperview];
        [self.currentChild removeFromParentViewController];
    }
    self.currentChild = vc;
    self.currentScreen = name;
    [self addChildViewController:vc];
    vc.view.frame = self.content.bounds;
    vc.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.content addSubview:vc.view];
    [vc didMoveToParentViewController:self];
    for (MVNavButton *button in self.leftButtons) {
        button.active = [button.accessibilityIdentifier isEqualToString:name.lowercaseString];
    }
}

- (void)leftButtonTapped:(MVNavButton *)sender {
    NSString *key = sender.accessibilityIdentifier;
    NSString *name = @{@"home": @"Home", @"versions": @"Versions", @"mods": @"Mods", @"accounts": @"Accounts", @"settings": @"Settings"}[key];
    if (name) [self showScreen:name];
}

- (void)rightButtonTapped:(MVNavButton *)sender {
    NSString *key = sender.accessibilityIdentifier;
    if ([key isEqualToString:@"import"]) {
        [self showScreen:@"Import"];
    } else if ([key isEqualToString:@"hud"]) {
        [self showScreen:@"HUD"];
    } else if ([key isEqualToString:@"skins"]) {
        [self showScreen:@"Skins"];
    } else if ([key isEqualToString:@"profiles"]) {
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[LauncherProfilesViewController new]];
        nav.modalPresentationStyle = UIModalPresentationPageSheet;
        [self presentViewController:nav animated:YES completion:nil];
    }
}

- (void)openAccounts {
    [self showScreen:@"Accounts"];
}

- (void)reloadCurrentChild {
    if ([self.currentChild respondsToSelector:@selector(reloadData)]) {
        [(id)self.currentChild performSelector:@selector(reloadData)];
    }
}

- (void)refreshAll {
    [PLProfiles updateCurrent];
    for (UIViewController *vc in self.screens.allValues) {
        if ([vc isViewLoaded] && [vc respondsToSelector:@selector(reloadData)]) {
            [(id)vc performSelector:@selector(reloadData)];
        }
    }
    [self refreshAccountChip];
    [MVTheme toast:@"Refreshed" inView:self.view];
}

- (void)toggleRecording {
    self.recording = !self.recording;
    self.recButton.tintColor = self.recording ? [UIColor systemRedColor] : UIColor.whiteColor;
    self.recButton.backgroundColor = self.recording ? [[UIColor systemRedColor] colorWithAlphaComponent:0.25] : [UIColor colorWithWhite:1 alpha:0.08];
    NSString *path = [@(getenv("POJAV_HOME")) stringByAppendingPathComponent:@"minevex_recording.log"];
    NSString *line = [NSString stringWithFormat:@"[%@] %@\n", NSDate.date, self.recording ? @"Recording started" : @"Recording stopped"];
    NSFileHandle *handle = [NSFileHandle fileHandleForWritingAtPath:path];
    if (!handle) {
        [line writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
    } else {
        [handle seekToEndOfFile];
        [handle writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
        [handle closeFile];
    }
    [MVTheme toast:self.recording ? @"Session recording started" : [NSString stringWithFormat:@"Recording saved: %@", path.lastPathComponent] inView:self.view];
}

- (void)showLog {
    NSMutableString *log = [NSMutableString string];
    NSArray *candidates = @[
        [@(getenv("POJAV_HOME")) stringByAppendingPathComponent:@"logs/latest.log"],
        [MVProfileDir() stringByAppendingPathComponent:@"logs/latest.log"],
        [@(getenv("POJAV_HOME")) stringByAppendingPathComponent:@"neko_recording.log"],
        [@(getenv("POJAV_HOME")) stringByAppendingPathComponent:@"render.log"]
    ];
    for (NSString *path in candidates) {
        NSString *content = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        if (content.length > 0) {
            [log appendFormat:@"===== %@ =====\n%@\n", path.lastPathComponent, [MVCrashParser maskedText:content]];
        }
    }
    if (log.length == 0) log = [@"No log files found yet. Launch the game once to create a log." mutableCopy];
    NSDictionary *crashInfo = [MVCrashParser classifyLog:log exitCode:-3];
    [log insertString:[NSString stringWithFormat:@"Crash filter: category=%@ | reason=%@\n\n", crashInfo[@"category"], crashInfo[@"reason"]] atIndex:0];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[MinevexTextViewerViewController alloc] initWithTitle:@"Log" text:log]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)exportConfig {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:[@(getenv("POJAV_HOME")) stringByAppendingPathComponent:@"launcher_preferences_v2.plist"]] ?: @{};
    NSDictionary *export = @{
        @"preferences": prefs ?: @{},
        @"profile": PLProfiles.current.selectedProfile ?: @{},
        @"hiiro_render": [MVHiiroRender loadConfig],
        @"hud": [MVHudManager loadState]
    };
    NSString *path = [@(getenv("POJAV_HOME")) stringByAppendingPathComponent:@"minevex_config.json"];
    NSData *data = [NSJSONSerialization dataWithJSONObject:export options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
    NSString *text = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"{}";
    [[MVCrashParser maskedText:text] writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
}

- (void)showConfig {
    [self exportConfig];
    NSString *path = [@(getenv("POJAV_HOME")) stringByAppendingPathComponent:@"minevex_config.json"];
    NSString *text = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] ?: @"{}";
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[MinevexTextViewerViewController alloc] initWithTitle:@"Config" text:text]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)showTerminal {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[MinevexTerminalViewController new]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

@end
