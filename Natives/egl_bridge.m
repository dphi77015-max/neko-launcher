#import "SurfaceViewController.h"
#import "PLProfiles.h"

#include "jni.h"
#include <assert.h>
#include <dlfcn.h>

#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/types.h>

#include "EGL/egl.h"
#include "EGL/eglext.h"
#include "GL/osmesa.h"

#include "glfw_keycodes.h"
#include "ctxbridges/bridge_tbl.h"
#include "ctxbridges/osmesa_internal.h"
#include "utils.h"
#include "ZinkConfig.h"
#include "MobileGLConfig.h"
#include "TGLMTConfig.h"

int clientAPI;

void JNI_LWJGL_changeRenderer(const char* value_c) {
    if (!runtimeJavaVMPtr || !*runtimeJavaVMPtr) return;
    JNIEnv *env;
    (*runtimeJavaVMPtr)->GetEnv(runtimeJavaVMPtr, (void **)&env, JNI_VERSION_1_4);
    if (!env) return;
    jstring key = (*env)->NewStringUTF(env, "org.lwjgl.opengl.libname");
    jstring value = (*env)->NewStringUTF(env, value_c);
    jclass clazz = (*env)->FindClass(env, "java/lang/System");
    jmethodID method = (*env)->GetStaticMethodID(env, clazz, "setProperty", "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;");
    (*env)->CallStaticObjectMethod(env, clazz, method, key, value);
}

void pojavTerminate() {
    CallbackBridge_nativeSetInputReady(NO);
    if (!br_terminate) return;
    br_terminate();
}

void* pojavGetCurrentContext() {
    return br_get_current();
}

int pojavInit(BOOL useStackQueue) {
    clientAPI = GLFW_OPENGL_API;
    isInputReady = 1;
    isUseStackQueueCall = useStackQueue;
    return JNI_TRUE;
}

// Preload renderer backends before JLI_Launch. MC 26.x resolves GL libraries
// during JVM startup, before pojavInitOpenGL runs.
void PLPreloadRendererBackend(void) {
    static BOOL loaded = NO;
    if (loaded) return;
    loaded = YES;
    NSString *renderer = [PLProfiles resolveKeyForCurrentProfile:@"renderer"];
    NSString *fw = NSBundle.mainBundle.privateFrameworksPath;
    if ([renderer isEqualToString:@ RENDERER_NAME_MOBILEGLUES] ||
        [renderer isEqualToString:@ RENDERER_NAME_VULKAN] ||
        [renderer isEqualToString:@ RENDERER_NAME_MOBILEGL]) {
        dlopen([fw stringByAppendingPathComponent:@"libEGL.framework/libEGL"].UTF8String,
               RTLD_LAZY | RTLD_GLOBAL);
        dlopen([fw stringByAppendingPathComponent:@"libGLESv2.framework/libGLESv2"].UTF8String,
               RTLD_LAZY | RTLD_GLOBAL);
    }
    if ([renderer isEqualToString:@ RENDERER_NAME_MOBILEGL]) {
        dlopen([fw stringByAppendingPathComponent:@"libMoltenVK.dylib"].UTF8String,
               RTLD_LAZY | RTLD_GLOBAL);
        dlopen([fw stringByAppendingPathComponent:@"libvulkan.1.dylib"].UTF8String,
               RTLD_LAZY | RTLD_GLOBAL);
    } else if ([renderer isEqualToString:@ RENDERER_NAME_LTW] ||
               [renderer isEqualToString:@ RENDERER_NAME_MTL_ANGLE] ||
               [renderer isEqualToString:@ RENDERER_NAME_GL4ES]) {
        dlopen([fw stringByAppendingPathComponent:@"libtinygl4angle.dylib"].UTF8String,
               RTLD_LAZY | RTLD_GLOBAL);
    }
}

int pojavInitOpenGL() {
    NSString *renderer = NSProcessInfo.processInfo.environment[@"AMETHYST_RENDERER"];
    NSString *fw = NSBundle.mainBundle.privateFrameworksPath;
    BOOL isTGLMT = [renderer isEqualToString:@ RENDERER_NAME_TGLMT] ||
                   [renderer isEqualToString:@ RENDERER_NAME_GL4METAL];
    BOOL isDirectMetal = [renderer isEqualToString:@ RENDERER_NAME_METAL] ||
                         [renderer isEqualToString:@ RENDERER_NAME_METAL_MACOS];

    if (isDirectMetal) {
        // Metal mod owns the CAMetalLayer directly. libtglmt only provides the
        // GL symbol table LWJGL requires at startup; no EGL context is created.
        JNI_LWJGL_changeRenderer(RENDERER_NAME_TGLMT);
        dlopen([fw stringByAppendingPathComponent:@ RENDERER_NAME_TGLMT].UTF8String,
               RTLD_LAZY | RTLD_GLOBAL);
        return JNI_TRUE;
    }

    if (isTGLMT) {
        setenv("AMETHYST_RENDERER", renderer.UTF8String, 1);
        set_tglmt_bridge_tbl();
        JNI_LWJGL_changeRenderer(RENDERER_NAME_TGLMT);
        dlopen([fw stringByAppendingPathComponent:@ RENDERER_NAME_TGLMT].UTF8String,
               RTLD_LAZY | RTLD_GLOBAL);
        return !br_init();
    }

    if ([renderer isEqualToString:@ RENDERER_NAME_MOBILEGL]) {
        [MobileGLConfig applyEnvironmentFromPreferences];
        dlopen([fw stringByAppendingPathComponent:@"libMoltenVK.dylib"].UTF8String,
               RTLD_LAZY | RTLD_GLOBAL);
        dlopen([fw stringByAppendingPathComponent:@"libvulkan.1.dylib"].UTF8String,
               RTLD_LAZY | RTLD_GLOBAL);
        if (!dlopen([fw stringByAppendingPathComponent:@ RENDERER_NAME_MOBILEGL].UTF8String,
                    RTLD_LAZY | RTLD_GLOBAL)) {
            NSLog(@"[EGLBridge] FATAL: libMobileGL.dylib could not be loaded: %s", dlerror());
        }
        set_gl_bridge_tbl();
        JNI_LWJGL_changeRenderer(RENDERER_NAME_MOBILEGL);
        return !br_init();
    }

    if ([renderer isEqualToString:@"auto"]) {
        // Keep auto deterministic and identical to JavaLauncher.
        renderer = @ RENDERER_NAME_MTL_ANGLE;
        setenv("AMETHYST_RENDERER", renderer.UTF8String, 1);
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_GL4ES]) {
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_MOBILEGLUES]) {
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_MTL_ANGLE]) {
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_LTW]) {
        // Pre-load ANGLE as host EGL before LTW, so LTW's constructor
        // finds eglGetProcAddress via RTLD_DEFAULT.
        dlopen("@rpath/libtinygl4angle.dylib", RTLD_GLOBAL);
        set_gl_bridge_tbl();
    } else if ([renderer hasPrefix:@"libOSMesa"]) {
        setenv("GALLIUM_DRIVER","zink",1);
        [ZinkConfig applyZinkEnvironmentFromPreferences];
        // Pre-load Vulkan loader for Zink before Mesa initializes
        NSString *vkPath = [NSBundle.mainBundle.privateFrameworksPath stringByAppendingPathComponent:@"libvulkan.1.dylib"];
        dlopen(vkPath.UTF8String, RTLD_LAZY | RTLD_GLOBAL);
        set_osm_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_VULKAN]) {
        set_vk_bridge_tbl();
    }
    JNI_LWJGL_changeRenderer(renderer.UTF8String);
    // Preload renderer library
    dlopen([NSString stringWithFormat:@"@rpath/%@", renderer].UTF8String, RTLD_GLOBAL);

    return !br_init();
}

void pojavSetWindowHint(int hint, int value) {
    if (hint == GLFW_CLIENT_API) {
        clientAPI = value;
    } else if (strcmp(getenv("AMETHYST_RENDERER"), "auto")==0 && hint == GLFW_CONTEXT_VERSION_MAJOR) {
        switch (value) {
            case 1:
            case 2:
                setenv("AMETHYST_RENDERER", RENDERER_NAME_GL4ES, 1);
                JNI_LWJGL_changeRenderer(RENDERER_NAME_GL4ES);
                break;
            default:
                setenv("AMETHYST_RENDERER", RENDERER_NAME_MTL_ANGLE, 1);
                JNI_LWJGL_changeRenderer(RENDERER_NAME_MTL_ANGLE);
                break;
        }
    }
}

void pojavSwapBuffers() {
    if (!br_swap_buffers) return;
    br_swap_buffers();
}

void pojavMakeCurrent(basic_render_window_t* window) {
    if (!br_make_current) return;
    br_make_current(window);
}

void* pojavCreateContext(basic_render_window_t* contextSrc) {
    if (clientAPI == GLFW_NO_API) {
        // Game has selected Vulkan API to render
        return (__bridge void *)SurfaceViewController.surface.layer;
    }

    static BOOL inited = NO;
    if (!inited) {
        inited = YES;
        pojavInitOpenGL();
    }

    NSString *renderer = NSProcessInfo.processInfo.environment[@"AMETHYST_RENDERER"];
    if ([renderer isEqualToString:@ RENDERER_NAME_METAL] ||
        [renderer isEqualToString:@ RENDERER_NAME_METAL_MACOS]) {
        return (__bridge void *)SurfaceViewController.surface.layer;
    }

    basic_render_window_t* ctx = br_init_context(contextSrc);
    if (ctx) {
        pojavMakeCurrent(ctx);
    }
    return ctx;
}

void pojavSwapInterval(int interval) {
    if (!br_swap_interval) return;
    br_swap_interval(interval);
}
