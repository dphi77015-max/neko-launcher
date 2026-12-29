#import "SurfaceViewController.h"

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
#import <QuartzCore/CAMetalLayer.h>
#include "ctxbridges/neko_metal_bridge.inc"
#include "ctxbridges/neko_tglmt_bridge.inc"

int clientAPI;

void JNI_LWJGL_changeRenderer(const char* value_c) {
    JNIEnv *env;
    (*runtimeJavaVMPtr)->GetEnv(runtimeJavaVMPtr, (void **)&env, JNI_VERSION_1_4);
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

int pojavInitOpenGL() {
    const char *selectedRenderer = getenv("AMETHYST_RENDERER");
    NSString *renderer = selectedRenderer ? @(selectedRenderer) : @"auto";
    BOOL isAuto = [renderer isEqualToString:@"auto"];
    if (isAuto || [renderer isEqualToString:@ RENDERER_NAME_GL4ES]) {
        // At this point, if renderer is still auto (unspecified major version), pick gl4es
        renderer = @ RENDERER_NAME_GL4ES;
        setenv("AMETHYST_RENDERER", renderer.UTF8String, 1);
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_GL4ES_ZL2]) {
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_MOBILEGL]) {
        setenv("MOBILEGL_BACKEND_TYPE", "DirectVulkan", 1);
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_GL4METAL]) {
        setNekoMetalBridge();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_TGLMT]) {
        setTGLMTBridge();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_MOBILEGLUES]) {
        renderer = @ RENDERER_NAME_MOBILEGLUES;
        setenv("AMETHYST_RENDERER", renderer.UTF8String, 1);
        set_gl_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_MTL_ANGLE] ||
               [renderer isEqualToString:@ RENDERER_NAME_ANGLE_METAL]) {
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
        if (!dlopen(vkPath.UTF8String, RTLD_NOW | RTLD_GLOBAL)) {
            NSLog(@"[Renderer] Vulkan loader unavailable: %s", dlerror());
            return 1;
        }
        set_osm_bridge_tbl();
    } else if ([renderer isEqualToString:@ RENDERER_NAME_VULKAN]) {
        set_vk_bridge_tbl();
    }
    JNI_LWJGL_changeRenderer(renderer.UTF8String);
    // Preload renderer library
    NSString *libraryPath = [NSBundle.mainBundle.privateFrameworksPath stringByAppendingPathComponent:renderer];
    if (dlopen(libraryPath.UTF8String, RTLD_NOW | RTLD_GLOBAL) == NULL) {
        NSLog(@"[Renderer] Failed to load %@: %s", renderer, dlerror());
        return 1;
    }
    return br_init == NULL || !br_init();
    //return 0;
}

void pojavSetWindowHint(int hint, int value) {
    const char *renderer = getenv("AMETHYST_RENDERER");
    if (hint == GLFW_CLIENT_API) {
        clientAPI = value;
    } else if (renderer != NULL && strcmp(renderer, "auto") == 0 && hint == GLFW_CONTEXT_VERSION_MAJOR) {
        switch (value) {
            case 1:
            case 2:
                setenv("AMETHYST_RENDERER", RENDERER_NAME_GL4ES, 1);
                JNI_LWJGL_changeRenderer(RENDERER_NAME_GL4ES);
                break;
            // case 4: use Zink?
            default:
                setenv("AMETHYST_RENDERER", RENDERER_NAME_MOBILEGLUES, 1);
                JNI_LWJGL_changeRenderer(RENDERER_NAME_MOBILEGLUES);
                break;
        }
    }
}

void pojavSwapBuffers() {
    if (!br_swap_buffers) return;
    br_swap_buffers();
    static unsigned long frames;
    if (++frames == 1 || frames % 600 == 0) NSLog(@"[Display] GL frames swapped: %lu", frames);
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

    static BOOL attempted = NO;
    static BOOL initialized = NO;
    if (!attempted) {
        attempted = YES;
        initialized = pojavInitOpenGL() == 0;
    }
    if (!initialized || br_init_context == NULL) return NULL;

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
