#import "config.h"
#import "utils.h"
#import "LauncherPreferences.h"
#import "PLPreferences.h"
#import "UIKit+hook.h"
#import <CoreFoundation/CoreFoundation.h>

static PLPreferences* pref;

void loadPreferences(BOOL reset) {
    if (!getenv("POJAV_HOME")) {
        NSLog(@"FATAL: POJAV_HOME environment variable is not set. Cannot load preferences.");
        return;
    }
    if (reset) {
        [pref reset];
    } else {
        pref = [[PLPreferences alloc] initWithAutomaticMigrator];
    }
}

void toggleIsolatedPref(BOOL forceEnable) {
    if (!pref.instancePath) {
        pref.instancePath = [NSString stringWithFormat:@"%s/launcher_preferences.plist", getenv("POJAV_GAME_DIR")];
    }
    [pref toggleIsolationForced:forceEnable];
}

id getPrefObject(NSString *key) {
    return [pref getObject:key];
}
BOOL getPrefBool(NSString *key) {
    return [getPrefObject(key) boolValue];
}
float getPrefFloat(NSString *key) {
    return [getPrefObject(key) floatValue];
}
NSInteger getPrefInt(NSString *key) {
    return [getPrefObject(key) intValue];
}

void setPrefObject(NSString *key, id value) {
    [pref setObject:key value:value];
}
void setPrefBool(NSString *key, BOOL value) {
    setPrefObject(key, @(value));
}
void setPrefFloat(NSString *key, float value) {
    setPrefObject(key, @(value));
}
void setPrefInt(NSString *key, NSInteger value) {
    setPrefObject(key, @(value));
}

void resetWarnings() {
    for (int i = 0; i < pref.globalPref[@"warnings"].count; i++) {
        NSString *key = pref.globalPref[@"warnings"].allKeys[i];
        pref.globalPref[@"warnings"][key] = @YES;
    }
}

#pragma mark Safe area

CGRect getSafeArea(CGRect screenBounds) {
    UIEdgeInsets safeArea = UIEdgeInsetsFromString(getPrefObject(@"control.control_safe_area"));
    if (screenBounds.size.width < screenBounds.size.height) {
        safeArea = UIEdgeInsetsMake(safeArea.right, safeArea.top, safeArea.left, safeArea.bottom);
    }
    return UIEdgeInsetsInsetRect(screenBounds, safeArea);
}

void setSafeArea(CGSize screenSize, CGRect frame) {
    UIEdgeInsets safeArea;
    // TODO: make safe area consistent across opposite orientations?
    if (screenSize.width < screenSize.height) {
        safeArea = UIEdgeInsetsMake(
            frame.origin.x,
            screenSize.height - CGRectGetMaxY(frame),
            screenSize.width - CGRectGetMaxX(frame),
            frame.origin.y);
    } else {
        safeArea = UIEdgeInsetsMake(
            frame.origin.y,
            frame.origin.x,
            screenSize.height - CGRectGetMaxY(frame),
            screenSize.width - CGRectGetMaxX(frame));
    }
    setPrefObject(@"control.control_safe_area", NSStringFromUIEdgeInsets(safeArea));
}

UIEdgeInsets getDefaultSafeArea() {
    UIEdgeInsets safeArea = UIApplication.sharedApplication.windows.firstObject.safeAreaInsets;
    CGSize screenSize = UIScreen.mainScreen.bounds.size;
    if (screenSize.width < screenSize.height) {
        safeArea.left = safeArea.top;
        safeArea.right = safeArea.bottom;
    }
    safeArea.top = safeArea.bottom = 0;
    return safeArea;
}

#pragma mark Java runtime

NSString* getSelectedJavaHome(NSString* defaultJRETag, int minVersion) {
    NSDictionary *pref = getPrefObject(@"java.java_homes");
    NSDictionary<NSString *, NSString *> *selected = pref[@"0"];
    NSString *selectedVer = selected[defaultJRETag];
    if (minVersion > selectedVer.intValue) {
        NSArray *sortedVersions = [pref.allKeys valueForKeyPath:@"self.integerValue"];
        sortedVersions = [sortedVersions sortedArrayUsingSelector:@selector(compare:)];
        for (NSNumber *version in sortedVersions) {
            if (version.intValue >= minVersion) {
                selectedVer = version.stringValue;
                break;
            }
        }
        if (!selectedVer) {
            NSLog(@"Error: requested Java >= %d was not installed!", minVersion);
            return nil;
        }
    }

    id selectedDir = pref[selectedVer];
    if ([selectedDir isEqualToString:@"internal"]) {
        selectedDir = [NSString stringWithFormat:@"%@/java_runtimes/java-%@-openjdk", NSBundle.mainBundle.bundlePath, selectedVer];
    } else {
        selectedDir = [NSString stringWithFormat:@"%s/java_runtimes/%@", getenv("POJAV_HOME"), selectedDir];
    }

    if ([NSFileManager.defaultManager fileExistsAtPath:selectedDir]) {
        return selectedDir;
    } else {
        NSLog(@"Error: selected runtime for %@ does not exist: %@", defaultJRETag, selectedDir);
        return nil;
    }
}

#import "NekoRendererCatalog.h"
#import <Metal/Metal.h>

#pragma mark Renderer
NSArray* getRendererKeys(BOOL containsDefault) {
    NSMutableArray *keys = [NSMutableArray array];
    if (containsDefault) [keys addObject:@"(default)"];
    for (NSArray<NSString *> *choice in NekoRendererChoices()) [keys addObject:choice[0]];
    return keys;
}

NSArray* getRendererNames(BOOL containsDefault) {
    NSMutableArray *names = [NSMutableArray array];
    if (containsDefault) [names addObject:@"(default)"];
    for (NSArray<NSString *> *choice in NekoRendererChoices()) {
        NSString *name = localize(choice[1], nil);
        if (!isRendererAvailable(choice[0], 0)) {
            name = [NSString stringWithFormat:localize(@"preference.renderer.unavailable", nil), name];
        }
        [names addObject:name];
    }
    return names;
}

BOOL isRendererAvailable(NSString *renderer, int requiredJavaVersion) {
    if ([renderer isEqualToString:@"auto"]) return YES;
    if (![getRendererKeys(NO) containsObject:renderer]) return NO;

    BOOL legacyGL = [renderer isEqualToString:@ RENDERER_NAME_GL4ES];
    BOOL angleMetal = [renderer isEqualToString:@ RENDERER_NAME_ANGLE_METAL];
    BOOL angle = angleMetal || [renderer isEqualToString:@ RENDERER_NAME_MTL_ANGLE];
    if (requiredJavaVersion >= 25 && (legacyGL || angle)) return NO;
    if (legacyGL && requiredJavaVersion >= 17) return NO;
    BOOL classicGL = [renderer isEqualToString:@ RENDERER_NAME_GL4ES_ZL2];
    if (classicGL && requiredJavaVersion >= 25) return NO;
    if (requiredJavaVersion >= 25 && [renderer isEqualToString:@ RENDERER_NAME_GL4METAL]) return NO;

    NSString *frameworks = NSBundle.mainBundle.privateFrameworksPath;
    if (frameworks.length == 0) return NO;
    NSMutableArray<NSString *> *required = [NSMutableArray arrayWithObject:renderer];
    if (classicGL) {
        [required addObjectsFromArray:@[@"libEGL.framework/libEGL", @"libGLESv2.framework/libGLESv2"]];
    } else if ([renderer isEqualToString:@ RENDERER_NAME_LTW]) {
        [required addObject:@ RENDERER_NAME_MTL_ANGLE];
    } else if ([renderer isEqualToString:@ RENDERER_NAME_TGLMT]) {
        if (requiredJavaVersion > 0 && requiredJavaVersion < 16) return NO;
        id<MTLDevice> device = MTLCreateSystemDefaultDevice();
        if (![device supportsFamily:MTLGPUFamilyApple4]) return NO;
    } else if (angleMetal) {
        NSOperatingSystemVersion minimum = {16, 0, 0};
        if (![NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:minimum]) return NO;
        [required addObjectsFromArray:@[@ RENDERER_ANGLE_METAL_EGL, @ RENDERER_ANGLE_METAL_GLES]];
    } else if ([renderer hasPrefix:@"libOSMesa"]) {
        // The bundled Vulkan loader targets iOS 26.2.
        NSOperatingSystemVersion vulkanMinimum = {26, 2, 0};
        if (![NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:vulkanMinimum]) return NO;
        [required addObject:@"libvulkan.1.dylib"];
        [required addObject:@ RENDERER_NAME_VULKAN];
    } else if ([renderer isEqualToString:@ RENDERER_NAME_MOBILEGL]) {
        [required addObjectsFromArray:@[@"libNekoMobileGLMoltenVK.dylib",
                                       @"libc++_cxx23.dylib", @"libc++abi_cxx23.dylib"]];
    } else if ([renderer isEqualToString:@ RENDERER_NAME_VULKAN]) {
        [required addObject:@ RENDERER_NAME_MOBILEGLUES];
    }
    for (NSString *library in required) {
        if (![NSFileManager.defaultManager isReadableFileAtPath:
              [frameworks stringByAppendingPathComponent:library]]) return NO;
    }
    return YES;
}
