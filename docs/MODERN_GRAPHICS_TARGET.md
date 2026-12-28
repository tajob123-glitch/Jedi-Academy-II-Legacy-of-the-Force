# Modern graphics target — Legacy of the Force

Status: engineering target and implementation plan. This document does not claim that modern rendering features are implemented.

## Visual target

The goal is a modern, cinematic presentation inspired by the visual quality of selected PS4-era action-adventure environments. This is a target for the finished project, not a claim that the current OpenJK renderer already provides that quality.

Priorities:
- High-quality environment materials with albedo, normal, roughness/specular and emissive maps where supported.
- Detailed character materials and higher-quality character assets while preserving the original gameplay and animation systems where practical.
- Dynamic lights for lightsabers, blaster fire, explosions and important environmental sources.
- Shadowing, atmospheric fog, particles, decals, water and reflective surfaces.
- Better post-processing: tone mapping, colour grading, bloom and anti-aliasing.
- Dense but carefully budgeted vegetation and environment geometry.
- Consistent art direction: believable Star Wars locations, readable combat silhouettes and cinematic lighting rather than indiscriminate effects.

## Engine-specific reality

The pinned OpenJK source is the gameplay and engine foundation. The single-player vanilla renderer has a desktop OpenGL path and, in the pinned iOS fork, an `OPENJK_GLES` compatibility path using GL4ES. The iOS build configuration uses that renderer module route; it is not a native Metal renderer and does not provide hardware ray tracing by default. See `docs/PINNED_RENDERER_AUDIT.md` for the source-level findings.

Do not describe the game as PS4-quality, ray-traced or visually upgraded until those features have been implemented and demonstrated in a running build.

## Renderer strategy

Keep the existing renderer as the compatibility/reference path while modernising in controlled stages.

### Stage 1 — establish a reproducible baseline
- Build the pinned OpenJK single-player targets on desktop.
- Run the same test map and capture baseline performance and screenshots.
- Record renderer capabilities and existing material/shader behaviour before changing them.

### Stage 2 — improve the existing desktop path
- Audit the renderer's shader/material pipeline and texture upload limits.
- Add modern material support incrementally, retaining fallback materials for legacy assets.
- Improve dynamic lighting, light falloff, emissive surfaces and particle presentation.
- Add post-processing only behind renderer capability checks and quality settings.
- Preserve a low-cost path for older hardware.

### Stage 3 — renderer abstraction and mobile path
- Keep gameplay, world data, animation and semantic input independent of the graphics API.
- Define a renderer boundary so the original desktop OpenGL backend remains a reference implementation.
- First validate and optimise the existing iOS `OPENJK_GLES`/GL4ES route on a real device. Consider a native Metal backend only as a separately scoped future option if measured limitations justify it.
- Prove geometry, textures, depth, blending, animated Ghoul2 characters, lightsaber transparency and dynamic lights before porting large maps.
- Use device-specific quality tiers, texture streaming/budgets and scalable shadow/effect settings.

### Stage 4 — advanced lighting
- First deliver reliable dynamic lights, shadow maps and emissive lighting.
- Evaluate screen-space reflections and ambient-occlusion techniques where the chosen backend supports them.
- Treat hardware ray tracing as an optional future desktop experiment, not a baseline requirement. It would need a new rendering path and compatible hardware; it is not a realistic shared requirement for Mac and iPhone.

## Asset pipeline

Create and validate assets in formats and resolutions that fit the runtime:
- Environment texture sets: albedo/base colour, normal, roughness or specular, emissive and optional occlusion.
- Multiple texture resolutions and mipmaps; use 2K/4K selectively rather than making every asset 4K.
- Character models must be tested against the actual Ghoul2/skeletal animation pipeline. A model file existing in the repository is not proof that it renders or animates in-game.
- Keep licensed retail game data separate from original project assets and do not commit proprietary archives.

## Performance targets and quality tiers

The game should scale instead of forcing every device to render the same scene:
- Desktop high: higher texture resolution, denser effects, better shadows and optional advanced post-processing.
- Desktop balanced: controlled shadow distance, texture budgets and effects.
- iPhone: validated GL4ES/GLES compatibility path initially, reduced render resolution where needed, conservative shadow and particle budgets, thermal-aware frame pacing. A native Metal backend remains a future option, not an existing capability.

Exact frame-rate and memory targets must be set after profiling on the actual Mac and iPhone hardware. Do not invent performance claims before measurement.

## First graphics test scene

Build a compact renderer test scene before attempting a large open world. It should contain:
1. A textured stone/metal environment with normal detail.
2. An animated Ghoul2 character.
3. A transparent emissive lightsaber blade that casts or contributes light.
4. At least one dynamic light and a shadow.
5. Particles and a simple reflective surface.
6. A repeatable camera path for screenshot and performance comparison.

A graphics stage is complete only when the scene builds, runs and is visually reviewed on the target platform. A compile-only result is not visual validation.

## Non-negotiable project rules

- Preserve the pinned original OpenJK foundation and existing gameplay behaviour.
- Do not replace the engine with a standalone browser, Unity, Godot or Swift/Metal prototype.
- Do not rewrite the whole renderer before establishing the baseline and a test scene.
- Keep desktop and mobile backends isolated so mobile work cannot silently break the desktop build.
- Record implemented, compiled, runtime-tested and visually-verified status separately.
