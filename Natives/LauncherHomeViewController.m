#import "LauncherHomeViewController.h"
#import "LauncherMenuViewController.h"
#import "LauncherNavigationController.h"
#import "PLProfiles.h"
#import "utils.h"

@interface LauncherHomeViewController ()
@property(nonatomic) CAGradientLayer *backgroundGradient;
@property(nonatomic) UILabel *profileNameLabel;
@property(nonatomic) UILabel *profileVersionLabel;
@end

@implementation LauncherHomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = localize(@"Home", nil);
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    self.backgroundGradient = [CAGradientLayer layer];
    self.backgroundGradient.colors = @[
        (__bridge id)[UIColor colorWithRed:0.11 green:0.08 blue:0.19 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.06 green:0.07 blue:0.12 alpha:1.0].CGColor
    ];
    self.backgroundGradient.startPoint = CGPointMake(0.0, 0.0);
    self.backgroundGradient.endPoint = CGPointMake(1.0, 1.0);
    [self.view.layer insertSublayer:self.backgroundGradient atIndex:0];

    UIScrollView *scrollView = [UIScrollView new];
    scrollView.alwaysBounceVertical = YES;
    scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scrollView];

    UIView *contentView = [UIView new];
    contentView.translatesAutoresizingMaskIntoConstraints = NO;
    [scrollView addSubview:contentView];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 22;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [contentView addSubview:stack];

    UILabel *brandLabel = [UILabel new];
    brandLabel.text = @"NEKO  /  LAUNCHER";
    brandLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
    brandLabel.textColor = UIColor.whiteColor;
    brandLabel.adjustsFontForContentSizeCategory = YES;

    UILabel *subtitleLabel = [UILabel new];
    subtitleLabel.text = localize(@"Minecraft Java Edition", nil);
    subtitleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    subtitleLabel.textColor = [UIColor.secondaryLabelColor colorWithAlphaComponent:0.9];
    subtitleLabel.adjustsFontForContentSizeCategory = YES;

    UIImageView *logoView = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"NekoLauncherLogo.jpeg"]];
    logoView.contentMode = UIViewContentModeScaleAspectFit;
    logoView.layer.cornerRadius = 11;
    logoView.layer.masksToBounds = YES;
    logoView.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [logoView.widthAnchor constraintEqualToConstant:40],
        [logoView.heightAnchor constraintEqualToConstant:40]
    ]];

    UIStackView *brandStack = [[UIStackView alloc] initWithArrangedSubviews:@[brandLabel, subtitleLabel]];
    brandStack.axis = UILayoutConstraintAxisVertical;
    brandStack.spacing = 4;
    UIStackView *brandRow = [[UIStackView alloc] initWithArrangedSubviews:@[logoView, brandStack]];
    brandRow.axis = UILayoutConstraintAxisHorizontal;
    brandRow.alignment = UIStackViewAlignmentCenter;
    brandRow.spacing = 12;
    [stack addArrangedSubview:brandRow];

    UIVisualEffectView *profileCard = [self glassCard];
    UIStackView *profileStack = [[UIStackView alloc] init];
    profileStack.axis = UILayoutConstraintAxisVertical;
    profileStack.spacing = 10;
    profileStack.translatesAutoresizingMaskIntoConstraints = NO;
    [profileCard.contentView addSubview:profileStack];
    [NSLayoutConstraint activateConstraints:@[
        [profileStack.leadingAnchor constraintEqualToAnchor:profileCard.contentView.leadingAnchor constant:20],
        [profileStack.trailingAnchor constraintEqualToAnchor:profileCard.contentView.trailingAnchor constant:-20],
        [profileStack.topAnchor constraintEqualToAnchor:profileCard.contentView.topAnchor constant:20],
        [profileStack.bottomAnchor constraintEqualToAnchor:profileCard.contentView.bottomAnchor constant:-20]
    ]];

    UILabel *eyebrow = [UILabel new];
    eyebrow.text = localize(@"Selected profile", nil).uppercaseString;
    eyebrow.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    eyebrow.textColor = [UIColor.whiteColor colorWithAlphaComponent:0.68];

    self.profileNameLabel = [UILabel new];
    self.profileNameLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleLargeTitle];
    self.profileNameLabel.adjustsFontForContentSizeCategory = YES;
    self.profileNameLabel.textColor = UIColor.whiteColor;
    self.profileNameLabel.numberOfLines = 2;

    self.profileVersionLabel = [UILabel new];
    self.profileVersionLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    self.profileVersionLabel.textColor = [UIColor.whiteColor colorWithAlphaComponent:0.76];
    self.profileVersionLabel.numberOfLines = 2;
    self.profileVersionLabel.adjustsFontForContentSizeCategory = YES;

    UIButton *changeProfileButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [changeProfileButton setTitle:localize(@"Change profile", nil) forState:UIControlStateNormal];
    [changeProfileButton setImage:[UIImage systemImageNamed:@"chevron.down"] forState:UIControlStateNormal];
    changeProfileButton.tintColor = UIColor.whiteColor;
    changeProfileButton.backgroundColor = [UIColor.whiteColor colorWithAlphaComponent:0.12];
    changeProfileButton.layer.cornerRadius = 14;
    changeProfileButton.contentEdgeInsets = UIEdgeInsetsMake(10, 14, 10, 14);
    [changeProfileButton addTarget:self action:@selector(changeProfile:) forControlEvents:UIControlEventPrimaryActionTriggered];

    [profileStack addArrangedSubview:eyebrow];
    [profileStack addArrangedSubview:self.profileNameLabel];
    [profileStack addArrangedSubview:self.profileVersionLabel];
    [profileStack addArrangedSubview:changeProfileButton];
    [stack addArrangedSubview:profileCard];

    UIButton *playButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [playButton setTitle:localize(@"Play", nil) forState:UIControlStateNormal];
    [playButton setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
    playButton.tintColor = UIColor.whiteColor;
    playButton.titleLabel.font = [UIFont systemFontOfSize:21 weight:UIFontWeightBold];
    playButton.backgroundColor = [UIColor colorWithRed:0.42 green:0.20 blue:0.91 alpha:1.0];
    playButton.layer.cornerRadius = 22;
    playButton.contentEdgeInsets = UIEdgeInsetsMake(18, 24, 18, 24);
    playButton.accessibilityHint = localize(@"Launch the selected Minecraft profile", nil);
    [playButton addTarget:self action:@selector(launchGame:) forControlEvents:UIControlEventPrimaryActionTriggered];
    [stack addArrangedSubview:playButton];

    UILabel *shortcutsLabel = [UILabel new];
    shortcutsLabel.text = localize(@"Quick access", nil);
    shortcutsLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
    shortcutsLabel.textColor = UIColor.whiteColor;
    [stack addArrangedSubview:shortcutsLabel];

    UIStackView *firstRow = [self shortcutRowWithTitles:@[
        localize(@"Profiles", nil), localize(@"Settings", nil)
    ] symbols:@[@"square.stack.3d.up", @"gearshape"] tags:@[@1, @2]];
    UIStackView *secondRow = [self shortcutRowWithTitles:@[
        localize(@"Controls", nil), localize(@"Install JAR", nil)
    ] symbols:@[@"gamecontroller", @"shippingbox"] tags:@[@3, @4]];
    [stack addArrangedSubview:firstRow];
    [stack addArrangedSubview:secondRow];

    [NSLayoutConstraint activateConstraints:@[
        [scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scrollView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [contentView.leadingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.leadingAnchor],
        [contentView.trailingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.trailingAnchor],
        [contentView.topAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.topAnchor],
        [contentView.bottomAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.bottomAnchor],
        [contentView.widthAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.widthAnchor],
        [stack.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [stack.widthAnchor constraintLessThanOrEqualToConstant:680],
        [stack.leadingAnchor constraintGreaterThanOrEqualToAnchor:contentView.leadingAnchor constant:24],
        [stack.trailingAnchor constraintLessThanOrEqualToAnchor:contentView.trailingAnchor constant:-24],
        [stack.topAnchor constraintEqualToAnchor:contentView.topAnchor constant:28],
        [stack.bottomAnchor constraintEqualToAnchor:contentView.bottomAnchor constant:-28]
    ]];

    [NSNotificationCenter.defaultCenter addObserver:self
        selector:@selector(profileDidChange:)
        name:@"LauncherProfileDidChange"
        object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.navigationController.toolbarHidden = YES;
    self.navigationItem.rightBarButtonItem = [sidebarViewController drawAccountButton];
    [self refreshProfileSummary];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.backgroundGradient.frame = self.view.bounds;
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (UIVisualEffectView *)glassCard {
    UIVisualEffectView *effectView = [[UIVisualEffectView alloc] initWithEffect:
        [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    effectView.layer.cornerRadius = 26;
    effectView.layer.masksToBounds = YES;
    return effectView;
}

- (void)profileDidChange:(NSNotification *)notification {
    [self refreshProfileSummary];
}

- (UIStackView *)shortcutRowWithTitles:(NSArray<NSString *> *)titles
                               symbols:(NSArray<NSString *> *)symbols
                                  tags:(NSArray<NSNumber *> *)tags {
    NSMutableArray<UIButton *> *buttons = [NSMutableArray arrayWithCapacity:titles.count];
    for (NSUInteger index = 0; index < titles.count; index++) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        [button setTitle:titles[index] forState:UIControlStateNormal];
        [button setImage:[UIImage systemImageNamed:symbols[index]] forState:UIControlStateNormal];
        button.tintColor = UIColor.whiteColor;
        button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        button.backgroundColor = [UIColor.whiteColor colorWithAlphaComponent:0.10];
        button.layer.cornerRadius = 18;
        button.contentEdgeInsets = UIEdgeInsetsMake(16, 12, 16, 12);
        button.tag = tags[index].integerValue;
        button.accessibilityTraits = UIAccessibilityTraitButton;
        [button addTarget:self action:@selector(openShortcut:) forControlEvents:UIControlEventPrimaryActionTriggered];
        [buttons addObject:button];
    }

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:buttons];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.spacing = 14;
    row.distribution = UIStackViewDistributionFillEqually;
    return row;
}

- (void)refreshProfileSummary {
    NSString *profileName = PLProfiles.current.selectedProfileName;
    NSDictionary *profile = profileName.length > 0 ? PLProfiles.current.profiles[profileName] : nil;
    self.profileNameLabel.text = profileName.length > 0 ? profileName : localize(@"No profile selected", nil);

    NSString *version = profile[@"lastVersionId"];
    NSString *javaVersion = profile[@"javaVersion"];
    NSMutableArray<NSString *> *details = [NSMutableArray array];
    if (version.length > 0) [details addObject:version];
    if (javaVersion.length > 0) [details addObject:[NSString stringWithFormat:@"Java %@", javaVersion]];
    self.profileVersionLabel.text = details.count > 0
        ? [details componentsJoinedByString:@"  ·  "]
        : localize(@"Select a profile to get started", nil);
}

- (void)changeProfile:(UIButton *)sender {
    [(LauncherNavigationController *)self.navigationController showProfilePicker];
}

- (void)launchGame:(UIButton *)sender {
    [(LauncherNavigationController *)self.navigationController launchOrShowProgressFromSender:sender];
}

- (void)openShortcut:(UIButton *)sender {
    LauncherMenuViewController *menu = sidebarViewController;
    switch (sender.tag) {
        case 1:
            [menu selectMenuItemWithImageName:@"MenuProfiles"];
            break;
        case 2:
            [menu selectMenuItemWithImageName:@"MenuSettings"];
            break;
        case 3:
            [menu selectMenuItemWithImageName:@"MenuCustomControls"];
            break;
        case 4:
            [menu selectMenuItemWithImageName:@"MenuInstallJar"];
            break;
        default:
            break;
    }
}

@end
