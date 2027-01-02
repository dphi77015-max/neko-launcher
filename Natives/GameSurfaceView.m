#import "GameSurfaceView.h"
#import "LauncherPreferences.h"
#import "PLProfiles.h"
#import "utils.h"
#import <QuartzCore/QuartzCore.h>
#import <Metal/Metal.h>

extern int windowWidth, windowHeight;
extern void tglmt_notify_resize(int width, int height);

@interface GameSurfaceView()
@end

@implementation GameSurfaceView

- (id)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    self.layer.drawsAsynchronously = YES;
    self.layer.opaque = YES;
    [self configureMetalLayerIfNeeded];

    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self configureMetalLayerIfNeeded];
    [self notifyTGLMTResizeIfNeeded];
}

- (void)configureMetalLayerIfNeeded {
    CALayer *layer = self.layer;
    if (![layer isKindOfClass:CAMetalLayer.class]) return;
    CAMetalLayer *ml = (CAMetalLayer *)layer;
    NSString *renderer = [PLProfiles resolveKeyForCurrentProfile:@"renderer"];
    BOOL isTGLMT = [renderer isEqualToString:@ RENDERER_NAME_TGLMT] ||
                   [renderer isEqualToString:@ RENDERER_NAME_GL4METAL];
    MTLPixelFormat wantFormat = isTGLMT ? MTLPixelFormatRGBA8Unorm : MTLPixelFormatBGRA8Unorm;
    if (ml.pixelFormat != wantFormat) {
        ml.pixelFormat = wantFormat;
    }
    ml.framebufferOnly = NO;
    CGFloat scale = ml.contentsScale > 0 ? ml.contentsScale : UIScreen.mainScreen.scale;
    CGSize want = CGSizeMake(MAX(2, ml.bounds.size.width * scale),
                             MAX(2, ml.bounds.size.height * scale));
    if (isTGLMT && windowWidth >= 2 && windowHeight >= 2) {
        want = CGSizeMake(windowWidth, windowHeight);
    }
    if (ml.drawableSize.width != want.width || ml.drawableSize.height != want.height) {
        ml.drawableSize = want;
    }
}

- (void)notifyTGLMTResizeIfNeeded {
    NSString *renderer = NSProcessInfo.processInfo.environment[@"AMETHYST_RENDERER"];
    BOOL active = [renderer isEqualToString:@ RENDERER_NAME_TGLMT] ||
                  [renderer isEqualToString:@ RENDERER_NAME_GL4METAL];
    if (!active) {
        NSString *profileRenderer = [PLProfiles resolveKeyForCurrentProfile:@"renderer"];
        active = [profileRenderer isEqualToString:@ RENDERER_NAME_TGLMT] ||
                 [profileRenderer isEqualToString:@ RENDERER_NAME_GL4METAL];
    }
    if (!active) return;
    CALayer *layer = self.layer;
    if (![layer isKindOfClass:CAMetalLayer.class]) return;
    int w = windowWidth;
    int h = windowHeight;
    if (w < 2 || h < 2) {
        CAMetalLayer *ml = (CAMetalLayer *)layer;
        CGFloat scale = ml.contentsScale > 0 ? ml.contentsScale : UIScreen.mainScreen.scale;
        w = (int)MAX(2, ml.bounds.size.width * scale);
        h = (int)MAX(2, ml.bounds.size.height * scale);
    }
    tglmt_notify_resize(w, h);
}

+ (Class)layerClass {
    if ([[PLProfiles resolveKeyForCurrentProfile:@"renderer"] hasPrefix:@"libOSMesa"]) {
        return CALayer.class;
    } else {
        return CAMetalLayer.class;
    }
}

@end
