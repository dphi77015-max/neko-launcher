#import "Minevex.h"
#import "utils.h"

@implementation MVTheme

+ (UIColor *)bg { return [UIColor colorWithRed:0x1C/255.0 green:0x11/255.0 blue:0x0E/255.0 alpha:1.0]; }
+ (UIColor *)panel { return [UIColor colorWithRed:0x29/255.0 green:0x1D/255.0 blue:0x19/255.0 alpha:0.96]; }
+ (UIColor *)panelLight { return [UIColor colorWithRed:0x34/255.0 green:0x27/255.0 blue:0x23/255.0 alpha:1.0]; }
+ (UIColor *)border { return [UIColor colorWithRed:0x58/255.0 green:0x42/255.0 blue:0x3B/255.0 alpha:0.70]; }
+ (UIColor *)purple { return [UIColor colorWithRed:0xC4/255.0 green:0x50/255.0 blue:0x2B/255.0 alpha:1.0]; }
+ (UIColor *)green { return [UIColor colorWithRed:0x8E/255.0 green:0xD8/255.0 blue:0x8E/255.0 alpha:1.0]; }
+ (UIColor *)dim { return [UIColor colorWithRed:0xDF/255.0 green:0xC0/255.0 blue:0xB7/255.0 alpha:0.80]; }

+ (UIFont *)font:(CGFloat)size weight:(UIFontWeight)weight {
    return [UIFont systemFontOfSize:size weight:weight];
}

+ (UIView *)card {
    UIView *view = [UIView new];
    view.backgroundColor = [self panel];
    view.layer.cornerRadius = 24;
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
    button.backgroundColor = [UIColor colorWithRed:0x34/255.0 green:0x27/255.0 blue:0x23/255.0 alpha:1.0];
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
        [[UIColor colorWithRed:0x1C/255.0 green:0x11/255.0 blue:0x0E/255.0 alpha:1.0] setFill];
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
            1.0, 0.71, 0.62, 1.0,
            0.77, 0.31, 0.17, 1.0,
            0.45, 0.82, 0.98, 1.0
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
        [[UIColor colorWithRed:0x1C/255.0 green:0x11/255.0 blue:0x0E/255.0 alpha:1.0] setFill];
        [cut fill];
    }];
}

@end
