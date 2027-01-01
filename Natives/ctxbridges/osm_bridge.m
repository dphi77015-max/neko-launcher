#import <Foundation/Foundation.h>
#import "SurfaceViewController.h"

#include <dlfcn.h>
#include <stdatomic.h>
#include "environ.h"
#include "utils.h"

#include "bridge_tbl.h"
#include "osm_bridge.h"
#include "osmesa_internal.h"

static osmesa_library handle;
// Last bound OSMesa window. The game thread binds it in osm_make_current();
// the main queue reads it when presenting a frame.
static _Atomic(osm_render_window_t *) g_activeOSM = NULL;
static atomic_bool g_presentInFlight = false;
// Old buffers are kept alive on resize until a later resize or terminate,
// so CoreAnimation never reads freed memory.
static void *g_retiredBuffer = NULL;

static CGColorSpaceRef osm_color_space(void) {
    static CGColorSpaceRef colorSpace = NULL;
    if (!colorSpace) {
        colorSpace = CGColorSpaceCreateDeviceRGB();
    }
    return colorSpace;
}

void dlsym_OSMesa() {
    void* dl_handle = dlopen([NSString stringWithFormat:@"@rpath/%s", getenv("AMETHYST_RENDERER")].UTF8String, RTLD_GLOBAL);
    if (!dl_handle) {
        NSLog(@"OSMesaBridge: Failed to load renderer library: %s", dlerror());
        return;
    }
    handle.OSMesaMakeCurrent = dlsym(dl_handle,"OSMesaMakeCurrent");
    handle.OSMesaGetCurrentContext = dlsym(dl_handle,"OSMesaGetCurrentContext");
    handle.OSMesaCreateContext = dlsym(dl_handle, "OSMesaCreateContext");
    handle.OSMesaDestroyContext = dlsym(dl_handle, "OSMesaDestroyContext");
    handle.OSMesaPixelStore = dlsym(dl_handle,"OSMesaPixelStore");
    handle.glGetString = dlsym(dl_handle,"glGetString");
    handle.glClearColor = dlsym(dl_handle, "glClearColor");
    handle.glClear = dlsym(dl_handle,"glClear");
    handle.glFinish = dlsym(dl_handle,"glFinish");
}

bool osm_init() {
    dlsym_OSMesa();
    return true; // no more specific initialization required
}

osm_render_window_t* osm_init_context(osm_render_window_t* share) {
    osm_render_window_t* render_window = calloc(1, sizeof(osm_render_window_t));
    OSMesaContext context = handle.OSMesaCreateContext(GL_RGBA, share ? share->context : NULL);
    if(!context) {
        NSLog(@"OSMBridge: FAILED to create context");
        free(render_window);
        return NULL;
    }
    render_window->context = context;
    return render_window;
}

void osm_apply_current_ll() {
    if (!currentBundle) return;
    if (windowWidth <= 0 || windowHeight <= 0) return;
    if (currentBundle->osm.width == (uint32_t)windowWidth &&
        currentBundle->osm.height == (uint32_t)windowHeight &&
        currentBundle->osm.buffer) {
        return;
    }

    size_t bufferSize = (size_t)windowWidth * (size_t)windowHeight * 4;
    void *newBuffer = calloc(1, bufferSize);
    if (!newBuffer) {
        NSLog(@"OSMBridge: Failed to allocate %zu bytes for %dx%d",
            bufferSize, windowWidth, windowHeight);
        return;
    }
    if (currentBundle->osm.buffer) {
        if (g_retiredBuffer) free(g_retiredBuffer);
        g_retiredBuffer = currentBundle->osm.buffer;
    }
    currentBundle->osm.width = windowWidth;
    currentBundle->osm.height = windowHeight;
    currentBundle->osm.buffer = newBuffer;

    handle.OSMesaMakeCurrent(currentBundle->osm.context, newBuffer, GL_UNSIGNED_BYTE, currentBundle->osm.width, currentBundle->osm.height);
    handle.OSMesaPixelStore(OSMESA_ROW_LENGTH, currentBundle->osm.width);
    handle.OSMesaPixelStore(OSMESA_Y_UP, 0);
}

void osm_make_current(osm_render_window_t* bundle) {
    if(!bundle) {
        if (currentBundle) {
            if (currentBundle->osm.buffer) {
                if (g_retiredBuffer) free(g_retiredBuffer);
                g_retiredBuffer = currentBundle->osm.buffer;
            }
            currentBundle->osm.buffer = NULL;
            currentBundle->osm.color_space = NULL;
            currentBundle->osm.width = currentBundle->osm.height = 0;
        }
        currentBundle = NULL;
        atomic_store(&g_activeOSM, NULL);
        //technically this does nothing as its not possible to unbind a context in OSMesa
        handle.OSMesaMakeCurrent(NULL, NULL, 0, 0, 0);
        return;
    }

    currentBundle = (basic_render_window_t *)bundle;
    currentBundle->osm.color_space = osm_color_space();
    atomic_store(&g_activeOSM, &currentBundle->osm);
    osm_apply_current_ll();
}

void osm_swap_buffers() {
    if (!currentBundle || !currentBundle->osm.buffer) return;
    osm_apply_current_ll();
    if (!currentBundle || !currentBundle->osm.buffer) return;
    handle.glFinish(); // this will force osmesa to write the last rendered image into the buffer
    // Coalesce frame presentation: if the main thread still has a pending
    // present, skip queueing another one. The pending block presents the
    // latest buffer, so the queue cannot pile up and stall touch input.
    if (atomic_exchange(&g_presentInFlight, true)) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        osm_render_window_t *active = atomic_load(&g_activeOSM);
        if (active && active->buffer && windowWidth > 0 && windowHeight > 0 &&
            active->width == (uint32_t)windowWidth && active->height == (uint32_t)windowHeight) {
            CGColorSpaceRef colorSpace = active->color_space ?: osm_color_space();
            CGDataProviderRef bitmapProvider = CGDataProviderCreateWithData(NULL, active->buffer,
                (size_t)active->width * active->height * 4, NULL);
            if (bitmapProvider) {
                CGImageRef bitmap = CGImageCreate(active->width, active->height, 8, 32, 4 * active->width,
                    colorSpace, kCGImageAlphaNoneSkipLast | kCGBitmapByteOrderDefault,
                    bitmapProvider, NULL, FALSE, kCGRenderingIntentDefault);
                if (bitmap) {
                    SurfaceViewController.surface.layer.contents = (__bridge id)bitmap;
                    CGImageRelease(bitmap);
                }
                CGDataProviderRelease(bitmapProvider);
            }
        }
        atomic_store(&g_presentInFlight, false);
    });
}

void osm_swap_interval(int swapInterval) {
    // Nothing to do here
}

void osm_terminate() {
    if (g_retiredBuffer) {
        free(g_retiredBuffer);
        g_retiredBuffer = NULL;
    }
}

void set_osm_bridge_tbl() {
    br_init = osm_init;
    br_init_context = (br_init_context_t) osm_init_context;
    br_make_current = (br_make_current_t) osm_make_current;
    br_swap_buffers = osm_swap_buffers;
    br_swap_interval = osm_swap_interval;
    br_terminate = osm_terminate;
}
