# Pinned OpenJK renderer audit

Audit target: `Nodman/OpenJK-iOS` commit `16ccbb46f10faa5c5e4b4aac273d199d81853d19`, the exact engine submodule revision pinned by `openjk-mobile`.

This is a source inspection, not a runtime graphics benchmark.

## Confirmed renderer structure

- The single-player renderer is the original `code/rd-vanilla` renderer. Its CMake source list includes the original backend, BSP, image, shader, lighting, Ghoul2 and world-rendering modules.
- The renderer CMake configuration selects a desktop OpenGL dependency when `OPENJK_GLES` is not enabled.
- When `OPENJK_GLES` is enabled, the renderer uses the GL4ES compatibility layer instead of taking the desktop OpenGL dependency path.
- The pinned renderer contains an `OPENJK_GLES` initialization path in `tr_init.cpp`. It includes GL4ES setup, native procedure lookup, extension checks and a configurable `r_gl4esEnv` environment string.
- The renderer CMake target calls `openjk_ios_configure_module` when `OPENJK_IOS` is enabled and exports the renderer entry point for the iOS module.
- The renderer already contains configurable dynamic-glow controls (`r_DynamicGlow`, passes, intensity, softness and dimensions), dynamic-light controls, shadow controls, and anisotropic texture filtering where the hardware reports support.
- The image path applies anisotropic filtering to mipmapped textures when supported and requested.

## What this means

The iOS candidate is not a native Metal renderer. It is the original OpenJK renderer with an iOS/GLES compatibility route using GL4ES. That is materially different from the earlier assumption that the next mobile step should begin by creating an entirely new Metal renderer.

Do not remove or bypass this working compatibility route. First establish its actual runtime behaviour on the target iPhone, including GL4ES provider, extension support, framebuffer lifecycle, texture limits, dynamic glow cost, and Ghoul2 rendering.

## Gaps still requiring proof

- A successful unsigned iOS compile does not prove the renderer launches or renders correctly on an iPhone.
- The source-level presence of glow, dynamic lights, shadows or anisotropic filtering does not prove they are enabled, visually correct, or performant in the target build.
- The classic shader parser and material path need a focused capability audit before adding normal/roughness/PBR material assumptions.
- No Metal backend, hardware ray tracing, or PS4-equivalent visual result has been demonstrated by this audit.

## Next renderer work

1. Capture a real iPhone baseline using the pinned GL4ES path.
2. Record renderer strings, GL/GLSL version, extensions, texture limits, active GL4ES provider and relevant cvar values.
3. Build a small visual test map using existing Jedi Academy assets: textured walls/floor, a Ghoul2 character, transparent lightsaber, dynamic light, shadow and glow.
4. Profile each effect independently before changing defaults.
5. Improve the existing compatible path in small, reversible steps. Treat a native Metal backend as a separate future project only if measurements show the compatibility path cannot meet requirements.

## Source files inspected

- `code/rd-vanilla/CMakeLists.txt`
- `code/rd-vanilla/tr_init.cpp`
- `code/rd-vanilla/tr_image.cpp`
- `code/rd-vanilla/tr_shader.cpp`
- `code/rd-vanilla/tr_local.h`
