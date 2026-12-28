// Adapted from congcq/HynisJE's GL4Metal bridge (be499673).
static bool (*metalInit)(void);
static void (*metalMakeCurrent)(void *);
static void (*metalSwap)(void);

static bool nekoMetalInit(void) {
    NSString *path = [NSBundle.mainBundle.privateFrameworksPath
                      stringByAppendingPathComponent:@ RENDERER_NAME_GL4METAL];
    void *library = dlopen(path.UTF8String, RTLD_NOW | RTLD_LOCAL);
    if (library == NULL) return false;
    metalInit = dlsym(library, "gl4metalInit");
    metalMakeCurrent = dlsym(library, "glMakeCurrent");
    metalSwap = dlsym(library, "glSwapBuffers");
    return metalInit && metalMakeCurrent && metalSwap && metalInit();
}

static basic_render_window_t *nekoMetalContext(basic_render_window_t *share) {
    CALayer *layer = SurfaceViewController.surface.layer;
    if (![layer isKindOfClass:CAMetalLayer.class]) return NULL;
    basic_render_window_t *window = calloc(1, sizeof(*window));
    if (window) window->metalLayer = (__bridge void *)layer;
    return window;
}

static void nekoMetalCurrent(basic_render_window_t *window) {
    currentBundle = NULL;
    if (!metalMakeCurrent) return;
    if (window && metalInit && metalInit()) {
        metalMakeCurrent(window->metalLayer);
        currentBundle = window;
    } else {
        metalMakeCurrent(NULL);
    }
}

static void nekoMetalSwap(void) {
    if (currentBundle) metalSwap();
}

static void setNekoMetalBridge(void) {
    br_init = nekoMetalInit;
    br_init_context = nekoMetalContext;
    br_make_current = nekoMetalCurrent;
    br_swap_buffers = nekoMetalSwap;
    br_swap_interval = NULL;
    br_terminate = NULL;
}
