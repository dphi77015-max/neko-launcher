#import "Minevex.h"
#import "utils.h"

@implementation MVTheme

+ (UIColor *)bg { return [UIColor colorWithRed:0.039 green:0.039 blue:0.047 alpha:1.0]; }
+ (UIColor *)panel { return [UIColor colorWithWhite:0.09 alpha:0.82]; }
+ (UIColor *)panelLight { return [UIColor colorWithWhite:0.16 alpha:0.90]; }
+ (UIColor *)border { return [UIColor colorWithWhite:1.0 alpha:0.10]; }
+ (UIColor *)purple { return [UIColor colorWithRed:0x7C/255.0 green:0x3A/255.0 blue:0xED/255.0 alpha:1.0]; }
+ (UIColor *)green { return [UIColor colorWithRed:0x10/255.0 green:0xB9/255.0 blue:0x81/255.0 alpha:1.0]; }
+ (UIColor *)dim { return [UIColor colorWithWhite:1.0 alpha:0.62]; }

+ (UIFont *)font:(CGFloat)size weight:(UIFontWeight)weight {
    return [UIFont systemFontOfSize:size weight:weight];
}

+ (UIView *)card {
    UIView *view = [UIView new];
    view.backgroundColor = [self panel];
    view.layer.cornerRadius = 18;
    view.layer.borderWidth = 1.0;
    view.layer.borderColor = [self border].CGColor;
    view.layer.masksToBounds = YES;
    return view;
}

+ (UILabel *)label:(NSString *)text font:(UIFont *)font color:(UIColor *)color {
    UILabel *label = [UILabel new];
    label.text = text.length ? localize(text, nil) : text;
    label.font = font;
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

+ (UIButton *)button:(NSString *)title color:(UIColor *)color {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:title.length ? localize(title, nil) : title forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [self font:15 weight:UIFontWeightSemibold];
    button.backgroundColor = color;
    button.layer.cornerRadius = 14;
    button.contentEdgeInsets = UIEdgeInsetsMake(12, 18, 12, 18);
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    return button;
}

+ (UIButton *)glassButton:(NSString *)title symbol:(NSString *)symbol {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    if (title.length > 0) {
        [button setTitle:localize(title, nil) forState:UIControlStateNormal];
    }
    if (symbol.length > 0) {
        [button setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
    }
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [self font:13 weight:UIFontWeightMedium];
    button.tintColor = UIColor.whiteColor;
    button.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    button.layer.cornerRadius = 12;
    button.layer.borderWidth = 1.0;
    button.layer.borderColor = [self border].CGColor;
    button.contentEdgeInsets = UIEdgeInsetsMake(11, 12, 11, 12);
    button.imageEdgeInsets = UIEdgeInsetsMake(0, 0, 0, 6);
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    return button;
}

+ (void)toast:(NSString *)text inView:(UIView *)view {
    if (!view || text.length == 0) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *host = view.window ?: view;
        UILabel *toast = [UILabel new];
        toast.text = text;
        toast.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        toast.textColor = UIColor.whiteColor;
        toast.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.94];
        toast.layer.cornerRadius = 14;
        toast.layer.masksToBounds = YES;
        toast.textAlignment = NSTextAlignmentCenter;
        toast.numberOfLines = 0;
        toast.translatesAutoresizingMaskIntoConstraints = NO;
        toast.alpha = 0;
        [host addSubview:toast];
        UIView *guide = host.safeAreaLayoutGuide;
        [NSLayoutConstraint activateConstraints:@[
            [toast.centerXAnchor constraintEqualToAnchor:host.centerXAnchor],
            [toast.bottomAnchor constraintEqualToAnchor:guide.bottomAnchor constant:-90],
            [toast.leadingAnchor constraintGreaterThanOrEqualToAnchor:host.leadingAnchor constant:24],
            [toast.trailingAnchor constraintLessThanOrEqualToAnchor:host.trailingAnchor constant:-24]
        ]];
        toast.layoutMargins = UIEdgeInsetsMake(10, 16, 10, 16);
        // Add padding via a container is overkill; approximate with text length.
        toast.text = [NSString stringWithFormat:@"  %@  ", text];
        [UIView animateWithDuration:0.2 animations:^{
            toast.alpha = 1.0;
        } completion:^(BOOL finished) {
            [UIView animateWithDuration:0.3 delay:2.4 options:0 animations:^{
                toast.alpha = 0.0;
            } completion:^(BOOL done) {
                [toast removeFromSuperview];
            }];
        }];
    });
}

+ (UIImage *)logoImage:(CGFloat)size {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size) format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext * _Nonnull ctx) {
        CGFloat s = size;
        CGRect bounds = CGRectMake(0, 0, s, s);
        UIBezierPath *squircle = [UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:s * 0.225];
        [[UIColor colorWithRed:0.039 green:0.039 blue:0.047 alpha:1.0] setFill];
        [squircle fill];
        [[UIColor colorWithWhite:1.0 alpha:0.08] setStroke];
        squircle.lineWidth = MAX(1.0, s * 0.012);
        [squircle stroke];

        CGFloat cx = s * 0.5, cy = s * 0.5;
        CGFloat rx = s * 0.335, ry = s * 0.36;
        UIBezierPath *cube = [UIBezierPath bezierPath];
        CGPoint pts[6] = {
            CGPointMake(cx, cy - ry),
            CGPointMake(cx + rx, cy - ry * 0.5),
            CGPointMake(cx + rx, cy + ry * 0.5),
            CGPointMake(cx, cy + ry),
            CGPointMake(cx - rx, cy + ry * 0.5),
            CGPointMake(cx - rx, cy - ry * 0.5)
        };
        [cube moveToPoint:pts[0]];
        for (int i = 1; i < 6; i++) [cube addLineToPoint:pts[i]];
        [cube closePath];
        cube.lineJoinStyle = kCGLineJoinRound;
        cube.lineWidth = s * 0.045;

        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGFloat colors[] = {
            1.0, 1.0, 1.0, 1.0,
            0.72, 0.83, 1.0, 1.0,
            1.0, 0.80, 0.90, 1.0
        };
        CGFloat locations[] = {0.0, 0.55, 1.0};
        CGGradientRef gradient = CGGradientCreateWithColorComponents(space, colors, locations, 3);
        CGContextRef c = ctx.CGContext;
        CGContextSaveGState(c);
        [cube addClip];
        CGContextDrawLinearGradient(c, gradient, CGPointMake(cx - rx, cy - ry), CGPointMake(cx + rx, cy + ry),
                                    kCGGradientDrawsBeforeStartLocation | kCGGradientDrawsAfterEndLocation);
        CGContextRestoreGState(c);
        CGGradientRelease(gradient);
        CGColorSpaceRelease(space);

        // Cut-out left face
        UIBezierPath *cut = [UIBezierPath bezierPath];
        [cut moveToPoint:CGPointMake(cx - rx * 0.86, cy - ry * 0.28)];
        [cut addLineToPoint:CGPointMake(cx - rx * 0.20, cy - ry * 0.02)];
        [cut addLineToPoint:CGPointMake(cx - rx * 0.20, cy + ry * 0.34)];
        [cut addLineToPoint:CGPointMake(cx - rx * 0.34, cy + ry * 0.30)];
        [cut addLineToPoint:CGPointMake(cx - rx * 0.86, cy + ry * 0.04)];
        [cut closePath];
        cut.lineJoinStyle = kCGLineJoinRound;
        [[UIColor colorWithRed:0.039 green:0.039 blue:0.047 alpha:1.0] setFill];
        [cut fill];
    }];
}

@end
