// TGLMT's GLFW shim shares one native GL context across launcher windows.
// The renderer is loaded by name so other backends keep their own GL symbols.
static void *(*tglmtCreate)(uint32_t, uint32_t, const char *, int);
static void (*tglmtDestroy)(void *);
static int (*tglmtMakeCurrent)(void *);
static void (*tglmtClearCurrent)(void);
static int (*tglmtPresent)(void *, void *);
static void (*tglmtSwapInterval)(int);
static void (*tglmtResize)(void *, uint32_t, uint32_t);
static int (*tglmtHasRealGPU)(void);

static void *tglmtWindow;
static CGSize tglmtFramebufferSize;

static bool tglmtInit(void) {
    NSString *path = [NSBundle.mainBundle.privateFrameworksPath stringByAppendingPathComponent:@ RENDERER_NAME_TGLMT];
    void *library = dlopen(path.UTF8String, RTLD_NOW | RTLD_LOCAL);
    if (!library) return false;
    tglmtCreate = dlsym(library, "TGLMT_CreateWindow");
    tglmtDestroy = dlsym(library, "TGLMT_DestroyWindow");
    tglmtMakeCurrent = dlsym(library, "TGLMT_MakeCurrent");
    tglmtClearCurrent = dlsym(library, "TGLMT_ClearCurrent");
    tglmtPresent = dlsym(library, "TGLMT_SwapBuffers");
    tglmtSwapInterval = dlsym(library, "TGLMT_SwapInterval");
    tglmtResize = dlsym(library, "TGLMT_ResizeWindow");
    tglmtHasRealGPU = dlsym(library, "TGLMT_HasRealGPU");
    return tglmtCreate && tglmtDestroy && tglmtMakeCurrent && tglmtClearCurrent &&
           tglmtPresent && tglmtSwapInterval && tglmtResize && tglmtHasRealGPU;
}

static basic_render_window_t *tglmtContext(basic_render_window_t *share) {
    (void)share;
    CALayer *layer = SurfaceViewController.surface.layer;
    if (![layer isKindOfClass:CAMetalLayer.class]) return NULL;
    basic_render_window_t *bundle = calloc(1, sizeof(*bundle));
    if (!bundle) return NULL;

    if (!tglmtWindow) {
        tglmtFramebufferSize = CGSizeMake(MAX(2, windowWidth), MAX(2, windowHeight));
        tglmtWindow = tglmtCreate(tglmtFramebufferSize.width, tglmtFramebufferSize.height, "apple", 1);
        if (!tglmtWindow || !tglmtHasRealGPU()) {
            if (tglmtWindow) tglmtDestroy(tglmtWindow);
            tglmtWindow = NULL;
            free(bundle);
            return NULL;
        }
    }
    bundle->metalLayer = tglmtWindow;
    return bundle;
}

static void tglmtCurrent(basic_render_window_t *bundle) {
    tglmtClearCurrent();
    currentBundle = NULL;
    if (bundle && tglmtWindow && tglmtMakeCurrent(tglmtWindow)) currentBundle = bundle;
}

static void tglmtSwap(void) {
    CALayer *layer = SurfaceViewController.surface.layer;
    if (!currentBundle || !tglmtWindow || ![layer isKindOfClass:CAMetalLayer.class]) return;
    CGSize size = CGSizeMake(MAX(2, windowWidth), MAX(2, windowHeight));
    if (!CGSizeEqualToSize(size, tglmtFramebufferSize)) {
        tglmtResize(tglmtWindow, size.width, size.height);
        tglmtFramebufferSize = size;
    }
    CAMetalLayer *metalLayer = (CAMetalLayer *)layer;
    if (!CGSizeEqualToSize(metalLayer.drawableSize, size)) metalLayer.drawableSize = size;
    if (!tglmtPresent(tglmtWindow, (__bridge void *)metalLayer)) {
        static BOOL reported = NO;
        if (!reported) NSLog(@"[Renderer] TGLMT could not present to the Metal layer");
        reported = YES;
    }
}

static void tglmtTerminate(void) {
    tglmtClearCurrent();
    if (tglmtWindow) tglmtDestroy(tglmtWindow);
    tglmtWindow = NULL;
    free(currentBundle);
    currentBundle = NULL;
}

static void setTGLMTBridge(void) {
    br_init = tglmtInit;
    br_init_context = tglmtContext;
    br_make_current = tglmtCurrent;
    br_swap_buffers = tglmtSwap;
    br_swap_interval = tglmtSwapInterval;
    br_terminate = tglmtTerminate;
}
