# Renderer provenance

- Amethyst-iOS-25 provides the original GL4ES, TinyGL4ANGLE, MobileGlues, LTW, Zink and Vulkan integration.
- HynisJE commit be4996735395955bd58cacea74c59d0a1806e5cb supplies the GL4Metal bridge design. The macOS build builds the library from https://github.com/congcq/gl4metal at 895ba96d5fb0a8929a369e8df1afc58a208e9b30 with upstream-pinned submodules. The Linux build uses HynisJE’s committed arm64 dylib at be4996735395955bd58cacea74c59d0a1806e5cb, guarded by its pinned SHA-256, because Theos 16.5 does not provide Metal 4 headers.
- Witch Launcher pre-release c5ffaaf0e06649709b010529b9c45100e0b95d80 supplies MobileGL Direct Vulkan and its dependencies. The staging script verifies their SHA-256 values against the pinned git tree before applying install-name changes. MobileGL source points to https://github.com/Witch-Launcher/MobileGL-fix at 45ed7594049973830ae8f7a16086217b55dba562 and MoltenVK to https://github.com/Witch-Launcher/MoltenVK-iOS-edit at 157c0b2f67a6f9800c5c12cc366000b682f42c3b. Exact source and build flags for Witch's renamed C++ runtimes remain to be confirmed before a public release.
- Prisma provides the Zink 26 package and the OSMesa backport for https://archive.mesa3d.org/mesa-26.3.1.tar.xz, kept beside the package. It has its own install name so it can coexist on disk with the original Zink library.
- TinyGL4ANGLE Metal and its EGL/GLES companions come from the same Witch pre-release tree as MobileGL. The original Metal install names are retained. The fork's ANGLE source is https://github.com/Witch-Launcher/angle/tree/94c53374cedf27c4b6d08f300d025f1fdc4318b9. The iPhoneOS 16.0 floor is taken from the library headers. The Java 25 launch path excludes the TinyGL4ANGLE options.
- TGLMT builds from https://github.com/Witch-Launcher/TGLMT/tree/6effeb392875b9a9f6990f04322b5f009f8b70b9 with its pinned glslang and SPIRV-Cross submodules. `tglmt-bgra-present.patch` adapts Witch's present pass to the BGRA format supported by `CAMetalLayer`, while retaining the RGBA render target. The launcher checks Apple GPU family 4 and uses TGLMT's GLFW shim to present the game framebuffer.

These renderer options are selected before each game launch. Switching between different native libraries inside an already-running JVM is not supported.

Classic GL4ES (ZL2) is built from the iOS source snapshot in Neko's Prisma base
(`55b139cf`, `ThirdParty/gl4es_extra_extra`). That snapshot retains the
PojavLauncherTeam/gl4es_extra_extra MIT license and ships the original
ANGLE EGL/GLES integration. The launcher initializes its GL capability probe
after binding a context on the render thread. The option has the upstream
Minecraft 1.21.4 release limit.
