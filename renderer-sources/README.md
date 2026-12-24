# Renderer provenance

- Amethyst-iOS-25 provides the original GL4ES, TinyGL4ANGLE, MobileGlues, LTW, Zink and Vulkan integration.
- HynisJE commit be4996735395955bd58cacea74c59d0a1806e5cb supplies the GL4Metal bridge design. The macOS build builds the library from https://github.com/congcq/gl4metal at 895ba96d5fb0a8929a369e8df1afc58a208e9b30 with upstream-pinned submodules. The Linux build uses HynisJE’s committed arm64 dylib at be4996735395955bd58cacea74c59d0a1806e5cb, guarded by its pinned SHA-256, because Theos 16.5 does not provide Metal 4 headers.
- Witch Launcher pre-release c5ffaaf0e06649709b010529b9c45100e0b95d80 supplies MobileGL Direct Vulkan and its dependencies. The staging script verifies their SHA-256 values against the pinned git tree before applying install-name changes. MobileGL source points to https://github.com/Witch-Launcher/MobileGL-fix at 45ed7594049973830ae8f7a16086217b55dba562 and MoltenVK to https://github.com/Witch-Launcher/MoltenVK-iOS-edit at 157c0b2f67a6f9800c5c12cc366000b682f42c3b. Exact source and build flags for Witch's renamed C++ runtimes remain to be confirmed before a public release.
- Prisma provides the Zink 26 package and the OSMesa backport for https://archive.mesa3d.org/mesa-26.3.1.tar.xz, kept beside the package. It has its own install name so it can coexist on disk with the original Zink library.

These renderer options are selected before each game launch. Switching between different native libraries inside an already-running JVM is not supported.
