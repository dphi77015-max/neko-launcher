#import "Minevex.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
#import "PLPreferences.h"
#import "utils.h"
#import "LauncherPreferencesViewController.h"
#import "LauncherPrefManageJREViewController.h"

#include <math.h>

// Shared layout helpers for the Settings and Renderer screens.

static UIScrollView *MVSRSroll(UIView *host, UIStackView **outStack) {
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

static UILabel *MVSRSection(NSString *text) {
    return [MVTheme label:text font:[MVTheme font:12 weight:UIFontWeightBold] color:[MVTheme dim]];
}

static UIStackView *MVSRRow(UIView *left, UIView *right) {
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[left, right]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 10;
    return row;
}

static NSString *MVSRCurrentRendererKey(void) {
    NSString *renderer = [PLProfiles resolveKeyForCurrentProfile:@"renderer"];
    if (![renderer isKindOfClass:NSString.class] || renderer.length == 0) {
        return @"auto";
    }
    return renderer;
}

static void MVSRSetRendererKey(NSString *key) {
    [PLProfiles updateCurrent];
    NSDictionary *currentProfile = PLProfiles.current.selectedProfile;
    NSMutableDictionary *profile = [currentProfile isKindOfClass:NSDictionary.class]
        ? [currentProfile mutableCopy] : [NSMutableDictionary dictionary];
    profile[@"renderer"] = key ?: @"auto";
    NSString *name = PLProfiles.current.selectedProfileName;
    if (name.length > 0 && PLProfiles.current.profiles) {
        PLProfiles.current.profiles[name] = profile;
        [PLProfiles.current save];
    } else {
        setPrefObject(@"video.renderer", key ?: @"auto");
    }
    [PLProfiles updateCurrent];
}

static NSString *MVSRRendererDisplayName(NSString *key) {
    NSArray *keys = getRendererKeys(NO);
    NSArray *names = getRendererNames(NO);
    NSUInteger index = [keys indexOfObject:key];
    if (index != NSNotFound && index < names.count) {
        return names[index];
    }
    return key;
}

static void MVSRStyleNav(UINavigationController *nav) {
    UINavigationBarAppearance *appearance = [UINavigationBarAppearance new];
    [appearance configureWithOpaqueBackground];
    appearance.backgroundColor = [MVTheme bg];
    appearance.titleTextAttributes = @{NSForegroundColorAttributeName: UIColor.whiteColor};
    nav.navigationBar.standardAppearance = appearance;
    nav.navigationBar.scrollEdgeAppearance = appearance;
    nav.navigationBar.tintColor = UIColor.whiteColor;
}

#pragma mark - Renderer screen

@interface MinevexRendererViewController ()
@property(nonatomic) NSMutableDictionary<NSString *, UIButton *> *rendererButtons;
@property(nonatomic) NSMutableDictionary<NSString *, UIButton *> *pickButtons;
@property(nonatomic) NSMutableDictionary<NSString *, NSString *> *pickKeys;
@property(nonatomic) NSMutableDictionary<NSString *, NSArray *> *pickValues;
@property(nonatomic) NSMutableDictionary<NSString *, NSArray *> *pickNames;
@property(nonatomic) NSMutableDictionary<NSString *, UISwitch *> *switches;
@property(nonatomic) NSMutableDictionary<NSString *, UISlider *> *sliders;
@property(nonatomic) NSMutableDictionary<NSString *, UILabel *> *valueLabels;
@property(nonatomic) UILabel *summaryLabel;
@end

@implementation MinevexRendererViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = localize(@"Renderer", nil);
    self.view.backgroundColor = [MVTheme bg];
    self.rendererButtons = [NSMutableDictionary new];
    self.pickButtons = [NSMutableDictionary new];
    self.pickKeys = [NSMutableDictionary new];
    self.pickValues = [NSMutableDictionary new];
    self.pickNames = [NSMutableDictionary new];
    self.switches = [NSMutableDictionary new];
    self.sliders = [NSMutableDictionary new];
    self.valueLabels = [NSMutableDictionary new];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:localize(@"Done", nil) style:UIBarButtonItemStyleDone target:self action:@selector(close)];

    UIStackView *stack = nil;
    MVSRSroll(self.view, &stack);

    [stack addArrangedSubview:[MVTheme label:@"RENDERER" font:[MVTheme font:22 weight:UIFontWeightHeavy] color:UIColor.whiteColor]];
    [stack addArrangedSubview:[MVTheme label:@"Choose the graphics backend for the selected profile. Changes apply on the next launch."
                                        font:[MVTheme font:12 weight:UIFontWeightRegular] color:[MVTheme dim]]];
    self.summaryLabel = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightSemibold] color:[MVTheme green]];
    [stack addArrangedSubview:self.summaryLabel];

    [stack addArrangedSubview:MVSRSection(@"BACKEND")];
    NSArray *keys = getRendererKeys(NO);
    for (NSString *key in keys) {
        UIButton *button = [MVTheme glassButton:MVSRRendererDisplayName(key) symbol:nil];
        button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        button.accessibilityIdentifier = key;
        [button addTarget:self action:@selector(rendererTapped:) forControlEvents:UIControlEventTouchUpInside];
        self.rendererButtons[key] = button;
        [stack addArrangedSubview:button];
    }

    [stack addArrangedSubview:MVSRSection(@"DISPLAY")];
    [self addSliderRow:@"Resolution (%)" key:@"video.resolution" min:25 max:150 step:5 to:stack];
    [self addSwitchRow:@"Max refresh rate" key:@"video.max_framerate" to:stack];
    [self addSwitchRow:@"Performance HUD" key:@"video.performance_hud" to:stack];
    [self addSwitchRow:@"Fullscreen AirPlay" key:@"video.fullscreen_airplay" to:stack];
    [self addSwitchRow:@"Silence other audio" key:@"video.silence_other_audio" to:stack];
    [self addSwitchRow:@"Silence with switch" key:@"video.silence_with_switch" to:stack];
    [self addSwitchRow:@"Allow microphone" key:@"video.allow_microphone" to:stack];

    [stack addArrangedSubview:MVSRSection(@"MOBILEGLUES")];
    [self addSwitchRow:@"ANGLE backend" key:@"mobileglues.enable_angle" to:stack];
    [self addPickRow:@"Error checking" key:@"mobileglues.enable_no_error"
              values:@[@"0", @"1", @"2"]
               names:@[@"Off", @"Basic", @"Full"] to:stack];
    [self addSwitchRow:@"EXT timer query" key:@"mobileglues.enable_ext_timer_query" to:stack];
    [self addSwitchRow:@"EXT compute shader" key:@"mobileglues.enable_ext_compute_shader" to:stack];
    [self addSwitchRow:@"EXT direct state access" key:@"mobileglues.enable_ext_direct_state_access" to:stack];
    [self addSliderRow:@"GLSL cache (MB)" key:@"mobileglues.max_glsl_cache_size" min:0 max:256 step:16 to:stack];
    [self addPickRow:@"Multidraw mode" key:@"mobileglues.multidraw_mode"
              values:@[@"0", @"1", @"2"]
               names:@[@"Auto", @"Off", @"On"] to:stack];
    [self addSwitchRow:@"ANGLE depth clear fix" key:@"mobileglues.angle_depth_clear_fix_mode" to:stack];
    [self addPickRow:@"Custom GL version" key:@"mobileglues.custom_gl_version"
              values:@[@"0", @"4.0", @"4.1", @"4.2", @"4.3", @"4.4", @"4.5", @"4.6"]
               names:@[@"Auto", @"4.0", @"4.1", @"4.2", @"4.3", @"4.4", @"4.5", @"4.6"] to:stack];
    [self addPickRow:@"FSR1 upscaling" key:@"mobileglues.fsr1_setting"
              values:@[@"0", @"1", @"2", @"3"]
               names:@[@"Off", @"Quality", @"Balanced", @"Performance"] to:stack];

    [stack addArrangedSubview:MVSRSection(@"MOBILEGL (VULKAN)")];
    [self addPickRow:@"Backend type" key:@"mobilegl.backend_type"
              values:@[@"0", @"1"]
               names:@[@"DirectVulkan (MoltenVK)", @"DirectGLES"] to:stack];
    [self addPickRow:@"GLES backend" key:@"mobilegl.angle_backend"
              values:@[@"0", @"1"]
               names:@[@"Vulkan ANGLE", @"TGLES (Metal)"] to:stack];
    [self addSwitchRow:@"Disable timer query" key:@"mobilegl.disable_timer_query" to:stack];
    [self addSwitchRow:@"Disable subgroup" key:@"mobilegl.disable_subgroup" to:stack];
    [self addSwitchRow:@"Advertise FP64" key:@"mobilegl.advertise_fp64" to:stack];
    [self addPickRow:@"Frames in flight" key:@"mobilegl.frames_in_flight"
              values:@[@"1", @"2", @"3", @"4"] names:@[@"1", @"2", @"3", @"4"] to:stack];
    [self addPickRow:@"Async shader compile" key:@"mobilegl.async_shader_compile"
              values:@[@"0", @"1", @"2"] names:@[@"Auto", @"On", @"Off"] to:stack];
    [self addPickRow:@"Shader cache" key:@"mobilegl.shader_cache"
              values:@[@"0", @"1", @"2"] names:@[@"Auto", @"On", @"Off"] to:stack];
    [self addSwitchRow:@"Coherent as flush" key:@"mobilegl.coherent_as_flush" to:stack];
    [self addSwitchRow:@"R11G11B10F fallback" key:@"mobilegl.r11g11b10f_fallback" to:stack];

    [stack addArrangedSubview:MVSRSection(@"TGLMT / GL4METAL (METAL)")];
    [self addPickRow:@"Frames in flight" key:@"tglmt.frames_in_flight"
              values:@[@"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8"]
               names:@[@"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8"] to:stack];
    [self addPickRow:@"Buffer pool slots" key:@"tglmt.buf_pool_slots"
              values:@[@"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8"]
               names:@[@"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8"] to:stack];
    [self addSliderRow:@"Pool budget (MB)" key:@"tglmt.pool_mb" min:32 max:512 step:32 to:stack];
    [self addSwitchRow:@"Diagnostics" key:@"tglmt.diag" to:stack];

    [stack addArrangedSubview:MVSRSection(@"ZINK (VULKAN)")];
    [self addPickRow:@"Optimization level" key:@"zink.optimization_level"
              values:@[@"-1", @"0", @"1", @"2", @"3", @"4", @"5"]
               names:@[@"Auto", @"Off", @"Safe", @"Low", @"Medium", @"High", @"Ultra"] to:stack];
    [self addPickRow:@"OpenGL override" key:@"zink.gl_override"
              values:@[@"0", @"3.3", @"4.0", @"4.1"]
               names:@[@"Auto", @"3.3", @"4.0", @"4.1"] to:stack];
    [self addSwitchRow:@"GL thread" key:@"zink.enable_gl_thread" to:stack];
    [self addSliderRow:@"Shader cache (MB)" key:@"zink.glsl_cache_size" min:0 max:256 step:16 to:stack];
    [self addPickRow:@"API features" key:@"zink.api_features"
              values:@[@"0", @"1", @"2", @"3", @"4294967295"]
               names:@[@"Minimal", @"Basic", @"Standard", @"Full", @"Full (default)"] to:stack];

    UIButton *resetButton = [MVTheme glassButton:@"Reset renderer defaults" symbol:@"arrow.counterclockwise"];
    [resetButton addTarget:self action:@selector(resetDefaults) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:resetButton];

    [self reloadData];
}

- (void)close {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)addSwitchRow:(NSString *)title key:(NSString *)key to:(UIStackView *)stack {
    UISwitch *toggle = [UISwitch new];
    toggle.onTintColor = [MVTheme purple];
    toggle.accessibilityIdentifier = key;
    [toggle addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    self.switches[key] = toggle;
    [stack addArrangedSubview:MVSRRow([MVTheme label:title font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], toggle)];
}

- (void)addSliderRow:(NSString *)title key:(NSString *)key min:(double)min max:(double)max step:(double)step to:(UIStackView *)stack {
    UILabel *value = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightSemibold] color:[MVTheme green]];
    self.valueLabels[key] = value;
    [stack addArrangedSubview:MVSRRow([MVTheme label:title font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], value)];
    UISlider *slider = [UISlider new];
    slider.minimumValue = (float)min;
    slider.maximumValue = (float)max;
    slider.minimumTrackTintColor = [MVTheme purple];
    slider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.2];
    slider.accessibilityIdentifier = key;
    slider.tag = (NSInteger)MAX(1.0, step * 100.0);
    [slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    self.sliders[key] = slider;
    [stack addArrangedSubview:slider];
}

- (void)addPickRow:(NSString *)title key:(NSString *)key values:(NSArray *)values names:(NSArray *)names to:(UIStackView *)stack {
    UIButton *button = [MVTheme glassButton:@"" symbol:@"chevron.up.chevron.down"];
    button.accessibilityIdentifier = key;
    [button addTarget:self action:@selector(pickTapped:) forControlEvents:UIControlEventTouchUpInside];
    self.pickButtons[key] = button;
    self.pickValues[key] = values;
    self.pickNames[key] = names;
    [stack addArrangedSubview:MVSRRow([MVTheme label:title font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], button)];
}

- (void)rendererTapped:(UIButton *)sender {
    MVSRSetRendererKey(sender.accessibilityIdentifier);
    [self reloadData];
    [MVTheme toast:[NSString stringWithFormat:@"Renderer: %@ (applies on next launch)", MVSRRendererDisplayName(sender.accessibilityIdentifier)] inView:self.view];
}

- (void)switchChanged:(UISwitch *)sender {
    setPrefBool(sender.accessibilityIdentifier, sender.on);
}

- (void)sliderChanged:(UISlider *)sender {
    NSInteger step = MAX(1, sender.tag / 100);
    NSInteger value = (NSInteger)llround(sender.value / step) * step;
    setPrefInt(sender.accessibilityIdentifier, value);
    UILabel *label = self.valueLabels[sender.accessibilityIdentifier];
    label.text = [NSString stringWithFormat:@"%ld", (long)value];
}

- (void)pickTapped:(UIButton *)sender {
    NSString *key = sender.accessibilityIdentifier;
    NSArray *values = self.pickValues[key];
    NSArray *names = self.pickNames[key];
    if (values.count == 0) return;
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:sender.titleLabel.text ?: key message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:localize(@"Cancel", nil) style:UIAlertActionStyleCancel handler:nil]];
    for (NSUInteger i = 0; i < values.count && i < names.count; i++) {
        NSString *value = values[i];
        NSString *name = names[i];
        [sheet addAction:[UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            setPrefObject(key, value);
            [self updatePickButtonForKey:key];
        }]];
    }
    sheet.popoverPresentationController.sourceView = sender;
    sheet.popoverPresentationController.sourceRect = sender.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)updatePickButtonForKey:(NSString *)key {
    UIButton *button = self.pickButtons[key];
    NSArray *values = self.pickValues[key];
    NSArray *names = self.pickNames[key];
    if (!button || values.count == 0) return;
    NSString *current = [getPrefObject(key) description] ?: @"";
    NSUInteger match = [values indexOfObject:current];
    if (match == NSNotFound) match = 0;
    NSString *name = match < names.count ? names[match] : current;
    [button setTitle:name forState:UIControlStateNormal];
}

- (void)resetDefaults {
    NSDictionary<NSString *, NSDictionary *> *defaults = [PLPreferences defaultPrefForGlobal:NO];
    for (NSString *section in @[@"video", @"mobileglues", @"mobilegl", @"tglmt", @"zink"]) {
        NSDictionary *entries = defaults[section];
        for (NSString *key in entries.allKeys) {
            if ([key isEqualToString:@"renderer"]) continue;
            setPrefObject([NSString stringWithFormat:@"%@.%@", section, key], entries[key]);
        }
    }
    MVSRSetRendererKey(@"auto");
    [self reloadData];
    [MVTheme toast:@"Renderer settings reset" inView:self.view];
}

- (void)reloadData {
    NSString *renderer = MVSRCurrentRendererKey();
    for (NSString *key in self.rendererButtons) {
        UIButton *button = self.rendererButtons[key];
        BOOL selected = [key isEqualToString:renderer];
        [button setTitle:[NSString stringWithFormat:@"%@%@", selected ? @"✓ " : @"   ", MVSRRendererDisplayName(key)] forState:UIControlStateNormal];
        button.layer.borderColor = (selected ? [MVTheme purple] : [MVTheme border]).CGColor;
        button.layer.borderWidth = selected ? 2.0 : 1.0;
        button.backgroundColor = selected ? [[MVTheme purple] colorWithAlphaComponent:0.28] : [MVTheme panelLight];
    }
    self.summaryLabel.text = [NSString stringWithFormat:@"Current renderer: %@ · Resolution: %ld%%",
                              MVSRRendererDisplayName(renderer), (long)getPrefInt(@"video.resolution")];

    for (NSString *key in self.switches) {
        self.switches[key].on = getPrefBool(key);
    }
    for (NSString *key in self.sliders) {
        NSInteger value = getPrefInt(key);
        self.sliders[key].value = (float)value;
        self.valueLabels[key].text = [NSString stringWithFormat:@"%ld", (long)value];
    }
    for (NSString *key in self.pickButtons) {
        [self updatePickButtonForKey:key];
    }
}

@end

#pragma mark - Settings screen

@interface MinevexSettingsViewController ()
@property(nonatomic) UILabel *javaLabel, *ramLabel, *renderSummary, *crashLabel;
@property(nonatomic) UISwitch *autoRamSwitch, *safeModeSwitch;
@property(nonatomic) UISlider *ramSlider;
@end

@implementation MinevexSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [MVTheme bg];
    UIStackView *stack = nil;
    MVSRSroll(self.view, &stack);
    [stack addArrangedSubview:[MVTheme label:@"SETTINGS" font:[MVTheme font:22 weight:UIFontWeightHeavy] color:UIColor.whiteColor]];

    [stack addArrangedSubview:MVSRSection(@"PREFLIGHT & RECOVERY")];
    [self addPrefSwitch:@"Auto-Preflight (check Java + files before Play)" key:@"video.auto_preflight" to:stack];
    [self addPrefSwitch:@"Auto-Repair missing files" key:@"video.auto_repair" to:stack];
    [self addPrefSwitch:@"Safe Retry (repair + verify once)" key:@"video.safe_retry" to:stack];
    self.safeModeSwitch = [UISwitch new];
    self.safeModeSwitch.onTintColor = [UIColor colorWithRed:1.0 green:0.75 blue:0.2 alpha:1.0];
    [self.safeModeSwitch addTarget:self action:@selector(safeModeChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:MVSRRow([MVTheme label:@"Safe Mode (isolate mods + shaders)" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], self.safeModeSwitch)];

    [stack addArrangedSubview:MVSRSection(@"RENDERER")];
    self.renderSummary = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightRegular] color:[MVTheme dim]];
    [stack addArrangedSubview:self.renderSummary];
    UIButton *openRenderer = [MVTheme button:@"Open Renderer settings" color:[MVTheme purple]];
    [openRenderer addTarget:self action:@selector(openRenderer) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:openRenderer];

    [stack addArrangedSubview:MVSRSection(@"JAVA & MEMORY")];
    self.javaLabel = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightMedium] color:UIColor.whiteColor];
    [stack addArrangedSubview:self.javaLabel];
    self.autoRamSwitch = [UISwitch new];
    self.autoRamSwitch.onTintColor = [MVTheme purple];
    [self.autoRamSwitch addTarget:self action:@selector(autoRamChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:MVSRRow([MVTheme label:@"Automatic RAM" font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], self.autoRamSwitch)];
    self.ramLabel = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightSemibold] color:[MVTheme green]];
    [stack addArrangedSubview:self.ramLabel];
    self.ramSlider = [UISlider new];
    long long physicalMB = (long long)(NSProcessInfo.processInfo.physicalMemory >> 20);
    self.ramSlider.minimumValue = 256;
    self.ramSlider.maximumValue = (float)MAX(512, physicalMB * 45 / 100);
    self.ramSlider.minimumTrackTintColor = [MVTheme purple];
    self.ramSlider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.2];
    [self.ramSlider addTarget:self action:@selector(ramChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:self.ramSlider];
    UIButton *javaInstall = [MVTheme glassButton:@"Install / Reinstall Java" symbol:@"arrow.down.circle"];
    [javaInstall addTarget:self action:@selector(openJREManager) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:javaInstall];
    UIButton *resetArgs = [MVTheme glassButton:@"Reset JVM Args" symbol:@"arrow.counterclockwise"];
    [resetArgs addTarget:self action:@selector(resetJVMArgs) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:resetArgs];
    UIButton *legacy = [MVTheme glassButton:@"Full legacy settings (video, control, debug...)" symbol:@"gearshape"];
    [legacy addTarget:self action:@selector(openLegacySettings) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:legacy];

    [stack addArrangedSubview:MVSRSection(@"DIAGNOSTICS")];
    self.crashLabel = [MVTheme label:@"" font:[MVTheme font:12 weight:UIFontWeightRegular] color:[MVTheme dim]];
    [stack addArrangedSubview:self.crashLabel];
    UIButton *copyDiag = [MVTheme glassButton:@"Copy Diagnostic (tokens masked)" symbol:@"doc.on.doc"];
    [copyDiag addTarget:self action:@selector(copyDiagnostic) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:copyDiag];
    UIButton *clearCrash = [MVTheme glassButton:@"Clear Crash Reports" symbol:@"trash"];
    [clearCrash addTarget:self action:@selector(clearCrashReports) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:clearCrash];

    [self reloadData];
}

- (void)addPrefSwitch:(NSString *)title key:(NSString *)key to:(UIStackView *)stack {
    UISwitch *toggle = [UISwitch new];
    toggle.on = getPrefBool(key);
    toggle.onTintColor = [MVTheme purple];
    toggle.accessibilityIdentifier = key;
    [toggle addTarget:self action:@selector(prefSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:MVSRRow([MVTheme label:title font:[MVTheme font:13 weight:UIFontWeightMedium] color:UIColor.whiteColor], toggle)];
}

- (void)prefSwitchChanged:(UISwitch *)sender {
    setPrefBool(sender.accessibilityIdentifier, sender.on);
}

- (void)safeModeChanged:(UISwitch *)sender {
    setPrefBool(@"video.safe_mode", sender.on);
    if (sender.on) {
        NSArray<NSString *> *moved = [MVPreflight applySafeModeIsolation];
        [MVTheme toast:[NSString stringWithFormat:@"Safe Mode on · isolated %ld file(s)", (long)moved.count] inView:self.view];
    } else {
        NSInteger restored = [MVPreflight restoreSafeModeIsolation];
        [MVTheme toast:restored > 0 ? [NSString stringWithFormat:@"Safe Mode off · restored %ld file(s)", (long)restored] : @"Safe Mode off" inView:self.view];
    }
    [self reloadData];
}

- (void)openRenderer {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[MinevexRendererViewController new]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    MVSRStyleNav(nav);
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)autoRamChanged:(UISwitch *)sender {
    setPrefBool(@"java.auto_ram", sender.on);
    [self updateRam];
}

- (void)ramChanged:(UISlider *)sender {
    NSInteger mb = ((NSInteger)llround(sender.value / 64.0)) * 64;
    mb = MAX(256, mb);
    setPrefInt(@"java.allocated_memory", mb);
    [self updateRam];
}

- (void)updateRam {
    BOOL autoRam = getPrefBool(@"java.auto_ram");
    NSInteger mb = autoRam ? (NSInteger)round((NSProcessInfo.processInfo.physicalMemory >> 20) * 0.3) : getPrefInt(@"java.allocated_memory");
    self.ramLabel.text = [NSString stringWithFormat:@"RAM: %ld MB%s", (long)mb, autoRam ? " (auto)" : ""];
    self.ramSlider.enabled = !autoRam;
    if (!autoRam) {
        self.ramSlider.value = (float)MAX(256, MIN((NSInteger)self.ramSlider.maximumValue, mb));
    }
}

- (void)openJREManager {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[LauncherPrefManageJREViewController new]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    MVSRStyleNav(nav);
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)resetJVMArgs {
    setPrefObject(@"java.java_args", @"");
    [MVTheme toast:@"JVM args reset" inView:self.view];
}

- (void)openLegacySettings {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[LauncherPreferencesViewController new]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    MVSRStyleNav(nav);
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
    self.safeModeSwitch.on = getPrefBool(@"video.safe_mode");
    self.autoRamSwitch.on = getPrefBool(@"java.auto_ram");
    [self updateRam];

    NSString *versionId = MVVersionIdForProfile();
    int javaMajor = [MVPreflight requiredJavaMajorForVersion:versionId];
    NSString *tag = javaMajor <= 8 ? @"1_16_5_older" : @"1_17_newer";
    NSString *javaHome = getSelectedJavaHome(tag, javaMajor);
    self.javaLabel.text = javaHome.length > 0
        ? [NSString stringWithFormat:@"Required Java %d · selected: %@", javaMajor, javaHome.lastPathComponent]
        : [NSString stringWithFormat:@"Required Java %d · NOT INSTALLED", javaMajor];
    self.javaLabel.textColor = javaHome.length > 0 ? UIColor.whiteColor : [UIColor colorWithRed:1.0 green:0.75 blue:0.2 alpha:1.0];

    NSString *renderer = MVSRCurrentRendererKey();
    self.renderSummary.text = [NSString stringWithFormat:@"Backend: %@ · Resolution: %ld%% · Refresh limit: %@",
                               MVSRRendererDisplayName(renderer), (long)getPrefInt(@"video.resolution"),
                               getPrefBool(@"video.max_framerate") ? @"On" : @"Off"];
    self.crashLabel.text = [NSString stringWithFormat:@"%ld crash report(s) saved in logs/", (long)[self crashReports].count];
}

@end
