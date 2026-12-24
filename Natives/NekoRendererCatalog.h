#pragma once
#import <Foundation/Foundation.h>
#import "NekoRendererNames.h"

static inline NSArray<NSArray<NSString *> *> *NekoRendererChoices(void) {
    return @[
        @[@"auto", @"preference.title.renderer.debug.auto"],
        @[@ RENDERER_NAME_GL4ES, @"preference.title.renderer.debug.gl4es"],
        @[@ RENDERER_NAME_GL4ES_ZL2, @"preference.title.renderer.gl4es_zl2"],
        @[@ RENDERER_NAME_MTL_ANGLE, @"preference.title.renderer.debug.angle"],
        @[@ RENDERER_NAME_ANGLE_METAL, @"preference.title.renderer.angle_metal"],
        @[@ RENDERER_NAME_MOBILEGLUES, @"preference.title.renderer.debug.mg"],
        @[@ RENDERER_NAME_LTW, @"preference.title.renderer.debug.ltw"],
        @[@ RENDERER_NAME_VK_ZINK, @"preference.title.renderer.debug.zink"],
        @[@ RENDERER_NAME_ZINK26, @"preference.title.renderer.zink26"],
        @[@ RENDERER_NAME_GL4METAL, @"preference.title.renderer.gl4metal"],
        @[@ RENDERER_NAME_MOBILEGL, @"preference.title.renderer.mobilegl"],
        @[@ RENDERER_NAME_TGLMT, @"preference.title.renderer.tglmt"],
        @[@ RENDERER_NAME_VULKAN, @"preference.title.renderer.debug.vulkan"],
    ];
}
