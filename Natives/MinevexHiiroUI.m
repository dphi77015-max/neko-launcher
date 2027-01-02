#import "Minevex.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
#import "utils.h"
#import "LauncherPreferencesViewController.h"
#import "LauncherPrefManageJREViewController.h"

static UIScrollView *MVHRScroll(UIView *host, UIStackView **outStack) {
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
    stack.spacing = 10;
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

static UILabel *MVHRSection(NSString *text) {
    UILabel *label = [MVTheme label:text font:[MVTheme font:12 weight:UIFontWeightBold] color:[MVTheme dim]];
    return label;
}

static UIStackView *MVHRRow(UIView *left, UIView *right) {
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[left, right]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 10;
    return row;
}

@interface MVHiiroTextViewController : UIViewController
@property(nonatomic) NSString *bodyText;
- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text;
@end

@implementation MVHiiroTextViewController
- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text {
    self = [super init];
    if (self) {
        self.title = title;
        self.bodyText = text;
    }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [MVTheme bg];
    UITextView *textView = [UITextView new];
    textView.backgroundColor = [MVTheme panel];
    textView.textColor = UIColor.whiteColor;
    textView.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    textView.text = self.bodyText;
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
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
@end

static void MVHRPresentText(UIViewController *host, NSString *title, NSString *text) {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[MVHiiroTextViewController alloc] initWithTitle:title text:text]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [host presentViewController:nav animated:YES completion:nil];
}

static NSString *MVHRFormatValue(NSString *key, double value) {
    if ([key isEqualToString:@"fpsCap"]) {
        return value <= 0 ? @"Unlimited" : [NSString stringWithFormat:@"%ld FPS", (long)value];
    }
    if ([key isEqualToString:@"uploadBudgetMB"]) return [NSString stringWithFormat:@"%.1f MB/frame", value];
    if ([key isEqualToString:@"stagingRingMB"]) return [NSString stringWithFormat:@"%ld MB", (long)value];
    if ([key isEqualToString:@"renderDistance"]) return [NSString stringWithFormat:@"%ld chunks", (long)value];
    if ([key isEqualToString:@"resolutionPercent"]) return [NSString stringWithFormat:@"%ld%%", (long)value];
    if ([key isEqualToString:@"shadowCascades"]) return [NSString stringWithFormat:@"%ld", (long)value];
    if ([key isEqualToString:@"shadowScale"]) return [NSString stringWithFormat:@"%.2fx", value];
    return [NSString stringWithFormat:@"%.2f", value];
}

// MARK: - Hiiro MC Render screen

@interface MinevexRendererViewController ()
@property(nonatomic) NSMutableDictionary *config;
@property(nonatomic) NSMutableDictionary<NSString *, UILabel *> *valueLabels;
@property(nonatomic) NSMutableDictionary<NSString *, UISlider *> *sliders;
@property(nonatomic) UILabel *capsLabel, *probeLabel, *fpsLabel, *lowLabel, *frameLabel, *telemetryNote, *cacheLabel;
@end

@implementation MinevexRendererViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Hiiro MC Render";
    self.view.backgroundColor = [MVTheme bg];
    self.config = [[MVHiiroRender loadConfig] mutableCopy];
    self.valueLabels = [NSMutableDictionary new];
    self.sliders = [NSMutableDictionary new];
    UIStackView *stack = nil;
    MVHRScroll(self.view, &stack);

    [stack addArrangedSubview:[MVTheme label:@"HIIRO MC RENDER" font:[MVTheme font:22 weight:UIFontWeightHeavy] color:UIColor.whiteColor]];
    [stack addArrangedSubview:[MVTheme label:@"Single renderer for every version (MobileGlues GL core). Settings persist in hiiro_render.json."
                                        font:[MVTheme font:12 weight:UIFontWeightRegular] color:[MVTheme dim]]];

    NSDictionary *caps = [MVHiiroRender capabilities];
    self.capsLabel = [MVTheme label:[NSString stringWithFormat:@"GPU %@ · UBO %@ · SSBO %@ · Indirect %@ · Depth/Shadow %@ · Compute %@ · RT %@",
        caps[@"gpu"], [caps[@"ubo"] boolValue] ? @"yes" : @"no", [caps[@"ssbo"] boolValue] ? @"yes" : @"no",
        [caps[@"indirectDraw"] boolValue] ? @"yes" : @"no", [caps[@"depthShadowSampler"] boolValue] ? @"yes" : @"no",
        [caps[@"computeShaders"] boolValue] ? @"yes" : @"no", [caps[@"rayTracing"] boolValue] ? @"yes" : @"no"]
        font:[MVTheme font:12 weight:UIFontWeightMedium] color:UIColor.whiteColor];
    [stack addArrangedSubview:self.capsLabel];
    self.probeLabel = [MVTheme label:caps[@"note"] ?: @"" font:[MVTheme font:11 weight:UIFontWeightRegular] color:[MVTheme dim]];
    [stack addArrangedSubview:self.probeLabel];

    [stack addArrangedSubview:MVHRSection(@"TELEMETRY (render.log)")];
    UIView *telemetryCard = [MVTheme card];
    UIStackView *telemetryStack = [UIStackView new];
    telemetryStack.axis = UILayoutConstraintAxisVertical;
    telemetryStack.spacing = 4;
    telemetryStack.translatesAutoresizingMaskIntoConstraints = NO;
    [telemetryCard addSubview:telemetryStack];
    [NSLayoutConstraint activateConstraints:@[
        [telemetryStack.topAnchor constraintEqualToAnchor:telemetryCard.topAnchor constant:12],
        [telemetryStack.leadingAnchor constraintEqualToAnchor:telemetryCard.leadingAnchor constant:14],
        [telemetryStack.trailingAnchor constraintEqualToAnchor:telemetryCard.trailingAnchor constant:-14],
        [telemetryStack.bottomAnchor constraintEqualToAnchor:telemetryCard.bottomAnchor constant:-12]
    ]];
    self.fpsLabel = [MVTheme label:@"FPS: —" font:[MVTheme font:15 weight:UIFontWeightBold] color:[MVTheme green]];
    self.lowLabel = [MVTheme label:@"1% low FPS: —" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor];
    self.frameLabel = [MVTheme label:@"Frametime: — ms" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor];
    self.telemetryNote = [MVTheme label:@"" font:[MVTheme font:11 weight:UIFontWeightRegular] color:[MVTheme dim]];
    [telemetryStack addArrangedSubview:self.fpsLabel];
    [telemetryStack addArrangedSubview:self.lowLabel];
    [telemetryStack addArrangedSubview:self.frameLabel];
    [telemetryStack addArrangedSubview:self.telemetryNote];
    UIButton *refreshTelemetry = [MVTheme glassButton:@"Refresh telemetry" symbol:@"arrow.clockwise"];
    [refreshTelemetry addTarget:self action:@selector(reloadData) forControlEvents:UIControlEventTouchUpInside];
    [telemetryStack addArrangedSubview:refreshTelemetry];
    UIButton *viewLog = [MVTheme glassButton:@"View render.log" symbol:@"doc.text"];
    [viewLog addTarget:self action:@selector(viewRenderLog) forControlEvents:UIControlEventTouchUpInside];
    [telemetryStack addArrangedSubview:viewLog];
    [stack addArrangedSubview:telemetryCard];

    [stack addArrangedSubview:MVHRSection(@"FRAME PACER · NO FPS LOCK")];
    UISegmentedControl *present = [[UISegmentedControl alloc] initWithItems:@[@"Mailbox", @"Immediate", @"FIFO"]];
    present.selectedSegmentIndex = [@[@"mailbox", @"immediate", @"fifo"] indexOfObject:self.config[@"presentMode"] ?: @"mailbox"];
    present.selectedSegmentTintColor = [MVTheme purple];
    [present setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor} forState:UIControlStateNormal];
    present.accessibilityIdentifier = @"presentMode";
    [present addTarget:self action:@selector(segmentChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:MVHRRow([MVTheme label:@"Present Mode" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], present)];
    [self addSwitchRow:@"VSync" key:@"vsync" to:stack];
    [self addSwitchRow:@"Triple Buffering" key:@"tripleBuffering" to:stack];
    [self addSliderRow:@"FPS Cap" key:@"fpsCap" min:0 max:240 step:5 to:stack];
    [self addSliderRow:@"Resolution" key:@"resolutionPercent" min:25 max:100 step:5 to:stack];

    [stack addArrangedSubview:MVHRSection(@"UPLOAD & BATCHING")];
    [self addSliderRow:@"Upload Budget" key:@"uploadBudgetMB" min:0.5 max:16 step:0.5 to:stack];
    [self addSliderRow:@"Staging Ring" key:@"stagingRingMB" min:4 max:128 step:4 to:stack];
    [self addSwitchRow:@"Draw Batching" key:@"batching" to:stack];
    [self addSwitchRow:@"Indirect Draw" key:@"indirectDraw" to:stack];

    [stack addArrangedSubview:MVHRSection(@"DESKTOP PARITY SHIM")];
    [self addSwitchRow:@"UBO" key:@"ubo" to:stack];
    [self addSwitchRow:@"SSBO" key:@"ssbo" to:stack];
    [self addSwitchRow:@"Depth / Shadow Sampler" key:@"depthShadowSampler" to:stack];
    [self addSwitchRow:@"Compute Shaders" key:@"computeShaders" to:stack];
    [stack addArrangedSubview:MVHRRow([MVTheme label:@"Ray Tracing (unsupported on GL path)" font:[MVTheme font:13 weight:UIFontWeightMedium] color:[MVTheme dim]],
                                      [MVTheme label:@"Off" font:[MVTheme font:13 weight:UIFontWeightSemibold] color:[MVTheme dim]])];
    [self addSwitchRow:@"Safe Probe" key:@"safeProbe" to:stack];

    [stack addArrangedSubview:MVHRSection(@"LIGHTING & GUARDS")];
    [self addSliderRow:@"Shadow Cascades" key:@"shadowCascades" min:1 max:4 step:1 to:stack];
    [self addSliderRow:@"Shadow Scale" key:@"shadowScale" min:0.25 max:2.0 step:0.05 to:stack];
    [self addSliderRow:@"Render Distance" key:@"renderDistance" min:2 max:32 step:1 to:stack];
    [self addSliderRow:@"Brightness" key:@"brightness" min:-1.0 max:1.0 step:0.05 to:stack];
    [self addSliderRow:@"Contrast" key:@"contrast" min:0.5 max:2.0 step:0.05 to:stack];
    [self addSliderRow:@"Gamma" key:@"gamma" min:0.5 max:2.5 step:0.05 to:stack];
    [self addSwitchRow:@"VRAM Guard" key:@"vramGuard" to:stack];
    [self addSwitchRow:@"Thermal Guard" key:@"thermalGuard" to:stack];

    [stack addArrangedSubview:MVHRSection(@"SHADER CACHE")];
    [self addSwitchRow:@"Shader Cache Enabled" key:@"shaderCache" to:stack];
    self.cacheLabel = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightRegular] color:[MVTheme dim]];
    [stack addArrangedSubview:self.cacheLabel];
    UIStackView *cacheRow = [[UIStackView alloc] initWithArrangedSubviews:@[
        [MVTheme glassButton:@"Clear Cache" symbol:@"trash"],
        [MVTheme glassButton:@"Rebuild Cache" symbol:@"arrow.triangle.2.circlepath"]
    ]];
    cacheRow.axis = UILayoutConstraintAxisHorizontal;
    cacheRow.spacing = 8;
    cacheRow.distribution = UIStackViewDistributionFillEqually;
    [[cacheRow.arrangedSubviews objectAtIndex:0] addTarget:self action:@selector(clearCache) forControlEvents:UIControlEventTouchUpInside];
    [[cacheRow.arrangedSubviews objectAtIndex:1] addTarget:self action:@selector(rebuildCache) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:cacheRow];

    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[
        [MVTheme button:@"Save & Apply" color:[MVTheme green]],
        [MVTheme glassButton:@"Reset Default" symbol:@"arrow.counterclockwise"],
        [MVTheme glassButton:@"Copy Diagnostic" symbol:@"doc.on.doc"]
    ]];
    actions.axis = UILayoutConstraintAxisVertical;
    actions.spacing = 8;
    [[actions.arrangedSubviews objectAtIndex:0] addTarget:self action:@selector(saveAndApply) forControlEvents:UIControlEventTouchUpInside];
    [[actions.arrangedSubviews objectAtIndex:1] addTarget:self action:@selector(resetDefault) forControlEvents:UIControlEventTouchUpInside];
    [[actions.arrangedSubviews objectAtIndex:2] addTarget:self action:@selector(copyDiagnostic) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:actions];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Done" style:UIBarButtonItemStyleDone target:self action:@selector(close)];
    [self reloadData];
}

- (void)close {
    [self saveAndApply];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)addSwitchRow:(NSString *)title key:(NSString *)key to:(UIStackView *)stack {
    UISwitch *toggle = [UISwitch new];
    toggle.on = [self.config[key] boolValue];
    toggle.accessibilityIdentifier = key;
    toggle.onTintColor = [MVTheme purple];
    [toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:MVHRRow([MVTheme label:title font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], toggle)];
}

- (void)addSliderRow:(NSString *)title key:(NSString *)key min:(double)min max:(double)max step:(double)step to:(UIStackView *)stack {
    double value = [self.config[key] doubleValue];
    UILabel *valueLabel = [MVTheme label:MVHRFormatValue(key, value) font:[MVTheme font:12 weight:UIFontWeightSemibold] color:[MVTheme green]];
    valueLabel.textAlignment = NSTextAlignmentRight;
    [stack addArrangedSubview:MVHRRow([MVTheme label:title font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], valueLabel)];
    UISlider *slider = [UISlider new];
    slider.minimumValue = min;
    slider.maximumValue = max;
    slider.value = value;
    slider.minimumTrackTintColor = [MVTheme purple];
    slider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.2];
    slider.accessibilityIdentifier = key;
    slider.accessibilityLabel = title;
    [slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [slider addTarget:self action:@selector(sliderCommitted:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [stack addArrangedSubview:slider];
    self.valueLabels[key] = valueLabel;
    self.sliders[key] = slider;
}

- (double)snappedValueForSlider:(UISlider *)slider step:(double)step {
    if (step <= 0) return slider.value;
    double snapped = round(slider.value / step) * step;
    slider.value = (float)snapped;
    return snapped;
}

- (double)stepForKey:(NSString *)key {
    if ([key isEqualToString:@"uploadBudgetMB"]) return 0.5;
    if ([key isEqualToString:@"stagingRingMB"]) return 4;
    if ([key isEqualToString:@"shadowCascades"] || [key isEqualToString:@"renderDistance"] || [key isEqualToString:@"resolutionPercent"]) return 1;
    if ([key isEqualToString:@"fpsCap"]) return 5;
    if ([key isEqualToString:@"shadowScale"]) return 0.05;
    return 0.05;
}

- (void)sliderChanged:(UISlider *)slider {
    NSString *key = slider.accessibilityIdentifier;
    double value = [self snappedValueForSlider:slider step:[self stepForKey:key]];
    self.config[key] = [key isEqualToString:@"uploadBudgetMB"] || [key isEqualToString:@"shadowScale"] || [key isEqualToString:@"brightness"] || [key isEqualToString:@"contrast"] || [key isEqualToString:@"gamma"] ? @(value) : @((NSInteger)llround(value));
    self.valueLabels[key].text = MVHRFormatValue(key, value);
}

- (void)sliderCommitted:(UISlider *)slider {
    [self commit];
}

- (void)switchChanged:(UISwitch *)sender {
    self.config[sender.accessibilityIdentifier] = @(sender.on);
    [self commit];
}

- (void)segmentChanged:(UISegmentedControl *)sender {
    self.config[@"presentMode"] = @[@"mailbox", @"immediate", @"fifo"][sender.selectedSegmentIndex];
    [self commit];
}

- (void)commit {
    [MVHiiroRender saveConfig:self.config];
    [MVHiiroRender applyToEnvironment];
    NSDictionary *effective = [MVHiiroRender effectiveConfig];
    NSString *note = effective[@"_guardNote"];
    if ([note length] > 0) {
        [MVTheme toast:note inView:self.view];
    }
}

- (void)saveAndApply {
    [self commit];
    [MVTheme toast:@"Hiiro MC Render settings saved to hiiro_render.json" inView:self.view];
    [self reloadData];
}

- (void)resetDefault {
    [MVHiiroRender resetDefaults];
    self.config = [[MVHiiroRender loadConfig] mutableCopy];
    [self reloadWithConfig];
    [MVTheme toast:@"Hiiro MC Render reset to defaults" inView:self.view];
}

- (void)reloadWithConfig {
    for (NSString *key in self.sliders) {
        UISlider *slider = self.sliders[key];
        double value = [self.config[key] doubleValue];
        slider.value = (float)value;
        self.valueLabels[key].text = MVHRFormatValue(key, value);
    }
    for (UIView *view in self.view.subviews) {
        if ([view isKindOfClass:UIScrollView.class]) {
            [self updateSwitchesInView:view];
        }
    }
    [self reloadData];
}

- (void)updateSwitchesInView:(UIView *)view {
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:UISwitch.class]) {
            NSString *key = sub.accessibilityIdentifier;
            if (self.config[key]) ((UISwitch *)sub).on = [self.config[key] boolValue];
        } else if ([sub isKindOfClass:UISegmentedControl.class] && [sub.accessibilityIdentifier isEqualToString:@"presentMode"]) {
            ((UISegmentedControl *)sub).selectedSegmentIndex = [@[@"mailbox", @"immediate", @"fifo"] indexOfObject:self.config[@"presentMode"] ?: @"mailbox"];
        }
        [self updateSwitchesInView:sub];
    }
}

- (void)clearCache {
    NSInteger removed = [MVHiiroRender clearShaderCache];
    [MVTheme toast:[NSString stringWithFormat:@"Shader cache cleared (%ld files)", (long)removed] inView:self.view];
    [self reloadData];
}

- (void)rebuildCache {
    NSInteger entries = [MVHiiroRender rebuildShaderCache];
    [MVTheme toast:[NSString stringWithFormat:@"Shader cache rebuilt (%ld entries)", (long)entries] inView:self.view];
    [self reloadData];
}

- (void)viewRenderLog {
    NSString *path = [MVHiiroRender renderLogPath];
    NSString *log = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] ?: @"render.log does not exist yet. Launch the game to create it.";
    MVHRPresentText(self, @"render.log", [MVCrashParser maskedText:log]);
}

- (void)copyDiagnostic {
    UIPasteboard.generalPasteboard.string = [MVCrashParser diagnosticReportWithExitCode:0];
    [MVTheme toast:@"Diagnostic copied (tokens masked)" inView:self.view];
}

- (void)reloadData {
    NSDictionary *telemetry = [MVHiiroRender telemetry];
    if ([telemetry[@"available"] boolValue]) {
        self.fpsLabel.text = [NSString stringWithFormat:@"FPS: %@", telemetry[@"fps"]];
        self.lowLabel.text = [NSString stringWithFormat:@"1%% low FPS: %@", telemetry[@"low1"]];
        self.frameLabel.text = [NSString stringWithFormat:@"Frametime: %@ ms", telemetry[@"frametime"]];
        NSString *err = telemetry[@"lastError"];
        self.telemetryNote.text = [err length] > 0 ? [NSString stringWithFormat:@"Last issue: %@", [MVCrashParser maskedText:err]] : @"Live samples from the last launch.";
    } else {
        self.fpsLabel.text = @"FPS: —";
        self.lowLabel.text = @"1% low FPS: —";
        self.frameLabel.text = @"Frametime: — ms";
        self.telemetryNote.text = telemetry[@"reason"] ?: @"No telemetry yet.";
    }
    NSDictionary *effective = [MVHiiroRender effectiveConfig];
    NSString *fallbacks = [effective[@"_fallbacks"] isKindOfClass:NSArray.class] && [effective[@"_fallbacks"] count] > 0
        ? [NSString stringWithFormat:@" · Safe Probe disabled: %@", [effective[@"_fallbacks"] componentsJoinedByString:@", "]] : @"";
    self.probeLabel.text = [NSString stringWithFormat:@"%@%@", [MVHiiroRender capabilities][@"note"] ?: @"", fallbacks];
    self.cacheLabel.text = [NSString stringWithFormat:@"Shader cache: %ld entries at %@", (long)[MVHiiroRender shaderCacheEntries], [MVHiiroRender shaderCachePath].lastPathComponent];
}

@end

// MARK: - Settings screen

@interface MinevexSettingsViewController ()
@property(nonatomic) UILabel *javaLabel, *ramLabel, *renderSummary, *crashLabel;
@property(nonatomic) UISlider *ramSlider;
@end

@implementation MinevexSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    UIStackView *stack = nil;
    MVHRScroll(self.view, &stack);
    [stack addArrangedSubview:[MVTheme label:@"SETTINGS" font:[MVTheme font:22 weight:UIFontWeightHeavy] color:UIColor.whiteColor]];

    [stack addArrangedSubview:MVHRSection(@"PREFLIGHT & RECOVERY")];
    [self addPrefSwitch:@"Auto-Preflight (check Java + files before Play)" key:@"video.auto_preflight" to:stack];
    [self addPrefSwitch:@"Auto-Repair missing files" key:@"video.auto_repair" to:stack];
    [self addPrefSwitch:@"Safe Retry (repair + verify once)" key:@"video.safe_retry" to:stack];
    UISwitch *safeMode = [UISwitch new];
    safeMode.on = [MVHiiroRender isSafeMode];
    safeMode.onTintColor = [UIColor colorWithRed:1.0 green:0.75 blue:0.2 alpha:1.0];
    [safeMode addTarget:self action:@selector(safeModeChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:MVHRRow([MVTheme label:@"Safe Mode (isolate mods + shaders)" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], safeMode)];

    [stack addArrangedSubview:MVHRSection(@"RENDERER")];
    [stack addArrangedSubview:[MVTheme label:@"Hiiro MC Render is the only renderer. The renderer selector is locked to it."
                                        font:[MVTheme font:12 weight:UIFontWeightRegular] color:[MVTheme dim]]];
    self.renderSummary = [MVTheme label:@"" font:[MVTheme font:11 weight:UIFontWeightRegular] color:[MVTheme dim]];
    [stack addArrangedSubview:self.renderSummary];
    UIButton *openRenderer = [MVTheme button:@"Open Hiiro MC Render settings" color:[MVTheme purple]];
    [openRenderer addTarget:self action:@selector(openRenderer) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:openRenderer];

    [stack addArrangedSubview:MVHRSection(@"JAVA & MEMORY")];
    self.javaLabel = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightMedium] color:UIColor.whiteColor];
    [stack addArrangedSubview:self.javaLabel];
    UISwitch *autoRam = [UISwitch new];
    autoRam.on = getPrefBool(@"java.auto_ram");
    autoRam.onTintColor = [MVTheme purple];
    [autoRam addTarget:self action:@selector(autoRamChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:MVHRRow([MVTheme label:@"Automatic RAM" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], autoRam)];
    self.ramLabel = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightSemibold] color:[MVTheme green]];
    [stack addArrangedSubview:self.ramLabel];
    self.ramSlider = [UISlider new];
    long long physicalMB = (long long)(NSProcessInfo.processInfo.physicalMemory >> 20);
    self.ramSlider.minimumValue = 256;
    self.ramSlider.maximumValue = (float)MAX(512, physicalMB * 45 / 100);
    self.ramSlider.value = (float)MAX(256, MIN((NSInteger)self.ramSlider.maximumValue, getPrefInt(@"java.allocated_memory")));
    self.ramSlider.minimumTrackTintColor = [MVTheme purple];
    self.ramSlider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.2];
    [self.ramSlider addTarget:self action:@selector(ramChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:self.ramSlider];
    UIStackView *javaButtons = [[UIStackView alloc] initWithArrangedSubviews:@[
        [MVTheme glassButton:@"Install / Reinstall Java" symbol:@"arrow.down.circle"],
        [MVTheme glassButton:@"Reset JVM Args" symbol:@"arrow.counterclockwise"]
    ]];
    javaButtons.axis = UILayoutConstraintAxisVertical;
    javaButtons.spacing = 8;
    [[javaButtons.arrangedSubviews objectAtIndex:0] addTarget:self action:@selector(openJREManager) forControlEvents:UIControlEventTouchUpInside];
    [[javaButtons.arrangedSubviews objectAtIndex:1] addTarget:self action:@selector(resetJVMArgs) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:javaButtons];
    UIButton *legacy = [MVTheme glassButton:@"Full legacy settings (video, control, debug...)" symbol:@"gearshape"];
    [legacy addTarget:self action:@selector(openLegacySettings) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:legacy];

    [stack addArrangedSubview:MVHRSection(@"DIAGNOSTICS")];
    self.crashLabel = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightRegular] color:[MVTheme dim]];
    [stack addArrangedSubview:self.crashLabel];
    UIStackView *diagButtons = [[UIStackView alloc] initWithArrangedSubviews:@[
        [MVTheme glassButton:@"Copy Diagnostic (tokens masked)" symbol:@"doc.on.doc"],
        [MVTheme glassButton:@"Clear Crash Reports" symbol:@"trash"]
    ]];
    diagButtons.axis = UILayoutConstraintAxisVertical;
    diagButtons.spacing = 8;
    [[diagButtons.arrangedSubviews objectAtIndex:0] addTarget:self action:@selector(copyDiagnostic) forControlEvents:UIControlEventTouchUpInside];
    [[diagButtons.arrangedSubviews objectAtIndex:1] addTarget:self action:@selector(clearCrashReports) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:diagButtons];

    [self reloadData];
}

- (void)addPrefSwitch:(NSString *)title key:(NSString *)key to:(UIStackView *)stack {
    UISwitch *toggle = [UISwitch new];
    toggle.on = getPrefBool(key);
    toggle.onTintColor = [MVTheme purple];
    toggle.accessibilityIdentifier = key;
    [toggle addTarget:self action:@selector(prefSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:MVHRRow([MVTheme label:title font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], toggle)];
}

- (void)prefSwitchChanged:(UISwitch *)sender {
    setPrefBool(sender.accessibilityIdentifier, sender.on);
}

- (void)safeModeChanged:(UISwitch *)sender {
    [MVHiiroRender setSafeMode:sender.on];
    if (!sender.on) {
        NSInteger restored = [MVPreflight restoreSafeModeIsolation];
        [MVTheme toast:restored > 0 ? [NSString stringWithFormat:@"Safe Mode off · restored %ld file(s)", (long)restored] : @"Safe Mode off" inView:self.view];
    } else {
        [MVTheme toast:@"Safe Mode on · mods and shaders will be isolated on next launch" inView:self.view];
    }
    [self reloadData];
}

- (void)openRenderer {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[MinevexRendererViewController new]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)autoRamChanged:(UISwitch *)sender {
    setPrefBool(@"java.auto_ram", sender.on);
    [self reloadData];
}

- (void)ramChanged:(UISlider *)slider {
    NSInteger mb = (NSInteger)(round(slider.value / 64.0) * 64);
    mb = MAX(256, mb);
    slider.value = (float)mb;
    setPrefInt(@"java.allocated_memory", mb);
    self.ramLabel.text = [NSString stringWithFormat:@"RAM: %ld MB%s", (long)mb, getPrefBool(@"java.auto_ram") ? " (auto overrides)" : ""];
}

- (void)openJREManager {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[LauncherPrefManageJREViewController new]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)resetJVMArgs {
    setPrefObject(@"java.java_args", @"");
    [MVTheme toast:@"JVM args reset" inView:self.view];
}

- (void)openLegacySettings {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[LauncherPreferencesViewController new]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)copyDiagnostic {
    UIPasteboard.generalPasteboard.string = [MVCrashParser diagnosticReportWithExitCode:0];
    [MVTheme toast:@"Diagnostic copied (tokens masked)" inView:self.view];
}

- (NSArray<NSString *> *)crashReports {
    NSString *dir = [MVHomeDir() stringByAppendingPathComponent:@"logs"];
    NSMutableArray *result = [NSMutableArray new];
    for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil]) {
        if ([name hasPrefix:@"crash_"] && [name hasSuffix:@".txt"]) {
            [result addObject:[dir stringByAppendingPathComponent:name]];
        }
    }
    return result;
}

- (void)clearCrashReports {
    NSInteger removed = 0;
    for (NSString *path in [self crashReports]) {
        if ([NSFileManager.defaultManager removeItemAtPath:path error:nil]) removed++;
    }
    [MVTheme toast:[NSString stringWithFormat:@"Removed %ld crash report(s)", (long)removed] inView:self.view];
    [self reloadData];
}

- (void)reloadData {
    NSString *versionId = MVVersionIdForProfile();
    int javaMajor = [MVPreflight requiredJavaMajorForVersion:versionId];
    NSString *tag = javaMajor <= 8 ? @"1_16_5_older" : @"1_17_newer";
    NSString *javaHome = getSelectedJavaHome(tag, javaMajor);
    self.javaLabel.text = javaHome.length > 0
        ? [NSString stringWithFormat:@"Required Java %d · selected: %@", javaMajor, javaHome.lastPathComponent]
        : [NSString stringWithFormat:@"Required Java %d · NOT INSTALLED", javaMajor];
    self.javaLabel.textColor = javaHome.length > 0 ? UIColor.whiteColor : [UIColor colorWithRed:1.0 green:0.75 blue:0.2 alpha:1.0];
    NSInteger ram = getPrefBool(@"java.auto_ram") ? (NSInteger)round((NSProcessInfo.processInfo.physicalMemory >> 20) * 0.3) : getPrefInt(@"java.allocated_memory");
    self.ramLabel.text = [NSString stringWithFormat:@"RAM: %ld MB%s", (long)ram, getPrefBool(@"java.auto_ram") ? " (auto)" : ""];
    self.ramSlider.enabled = !getPrefBool(@"java.auto_ram");
    NSDictionary *effective = [MVHiiroRender effectiveConfig];
    self.renderSummary.text = [NSString stringWithFormat:@"%@\n%@", [MVHiiroRender capabilities][@"gpu"] ?: @"", [MVHiiroRender summaryForConfig:effective]];
    self.crashLabel.text = [NSString stringWithFormat:@"%ld crash report(s) saved in logs/", (long)[self crashReports].count];
}

@end
