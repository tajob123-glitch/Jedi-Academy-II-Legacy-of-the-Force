# Metal engine asset pipeline

## Visual asset policy

The shipped game must use authored or properly licensed production assets. Do not ship visible primitive stand-ins for the player, enemies, weapons, vehicles, props, or architecture. Collision primitives are permitted only as invisible physics data.

## Existing project content

The OpenJK branch remains the reference for mission structure, encounter design, map dimensions, NPC archetypes, saber configuration, and gameplay research. Original proprietary Jedi Academy game data is not copied into this project. Assets from a user's legally obtained copy may be used locally only where the applicable licence permits; they are not committed or redistributed by this repository.

## Native asset formats

The iOS import picker accepts GLB/GLTF, USDZ/USD, OBJ, DAE, STL and PLY. GLB/GLTF assets are loaded through GLTFKit2 and converted to a SceneKit scene so the source skeleton and animation clips can be evaluated. Cade currently renders in a transparent SceneKit overlay above the Metal world; it is an interim integration and does not yet share Metal depth or world-space occlusion. USD/USDZ/OBJ-style static assets continue through the Model I/O position-only Metal path. The renderer must support:
- indexed meshes and multiple submeshes;
- vertex positions, normals, tangents, UVs and skin weights;
- physically based base-colour, metallic, roughness and normal textures;
- skeletal animation and animation clip selection;
- LODs and mesh bounds;
- emissive materials for saber blades, consoles and effects.

Do not flatten rigged characters into static geometry. Keep skeletons and animation clips intact.

## First mission asset checklist

- Original player Jedi: complete rig, idle, walk, run, jump, land, attack, block, hit and defeat animations.
- Relay security enemy: rig, idle, patrol, alert, approach, attack, stagger and defeat animations.
- Industrial relay hall: modular wall/floor/ceiling architecture, structural beams, conduits, consoles, doors, lights, decals and collision.
- Lightsaber: hilt mesh, emissive blade geometry, impact sparks and audio.
- Environment: PBR materials, baked or authored lighting, atmospheric effects and ambient audio.

## Runtime readiness

A Metal renderer compiling is not a playable game. The first playable build is not complete until a real rigged character is visible and animated, movement and combat interact with a real enemy, the mission can be completed, and the app has been installed and tested on a physical iPhone.

## Rigged-character runtime implementation

The native renderer now has a dedicated GPU vertex entry point, `skinned_vertex_main`, for four-weight linear-blend skinning. Its vertex contract is position, colour, four 16-bit joint indices and four float weights; its uniform contract carries a 96-matrix joint palette and the active joint count. Vertices with no valid influences fall back to their bind-pose position.

This is the rendering foundation only: it is not yet wired into a character draw call or connected to an asset importer. The current repository contains no GLB, USDZ, FBX or other character model files, so there is no rigged Jedi asset to display yet. The CPU animation foundation now includes keyframe sampling, authored local rest transforms, inverse-bind palette generation, and a semantic state controller for idle, walk, run, jump, attack, hit and defeat. The controller advances clip time and cross-fades local joint transforms before building a skinning palette. Source clip names still need mapping to these semantic states. The next character-runtime steps are to import a real skinned mesh, rest transforms, inverse-bind data and clips; validate joint indices and weights; wire the dedicated skinned pipeline and draw call; then switch the player and guard draw calls to this pipeline. The procedural humanoid silhouettes are temporary placeholders and must be removed when those two character assets are integrated.


## Using original Jedi Academy character assets

The repository currently contains open-source game code and NPC definitions, but it does not contain the proprietary model archives or character meshes. The Metal renderer cannot load the game's native .pk3/.glm formats directly. Do not copy those copyrighted assets into this repository.

For a character from a user's own Jedi Academy installation:

1. Locate the game's base/assets*.pk3 archives (PK3 files are ZIP archives).
2. Extract the chosen character's model files and referenced skins/shaders. NPC definitions in base/ext_data/npcs can help identify model and skin names.
3. Convert the model in a desktop asset tool that understands Jedi Academy Ghoul2/GLM. Export a static USDZ first for an initial in-engine appearance check. Preserve the original rig and animation data separately; a static USDZ is not a substitute for the animated source.
4. Place the converted character.usdz in the app's Documents/Characters directory. The Metal asset library can load a USD/USDZ character by name from that folder or the app bundle.

The first static character-rendering path scans Documents/Characters for the newest recognized model file, attempts to decode it with Model I/O, converts its position stream to a Metal mesh, scales it to a standard 1.8 m height, and draws it at the player transform. While that model is loaded, the procedural player silhouette is suppressed; the enemy remains procedural. This first pass uses a flat material tint and does not yet load PBR textures, preserve the source skeleton in the draw call, or play animation clips. The existing GPU skinning shader and CPU pose controller remain foundations only. The next steps are material/texture binding, a real rigged asset conversion, skinning-pipeline integration, and animation-state mapping. Native PK3/GLM import is still unsupported.


## Cade Katarn supplied character

The supplied `export-meshy-ai-2026-12-27-5f3c80-pack.glb` was inspected locally: it is glTF 2.0 binary with one mesh, one skin, 26 nodes and 31 named animation clips. The clips include Idle, Walk, Jog, Sprint, Crouch, Crouch walk, Forward roll, Jump takeoff, Jump airborne, Ninja jump landing, Death, Spell charge, Sword combo A/B/C, Sword dash, Sword full combo, Sword lunge, Sword ready and Sword slash. The source credit requested by its creator is: `Rigged and animated with Marrow by bxzex (marrowrig.com)`. The binary asset is intentionally not committed to this repository; import it locally through the app. Next implementation work must validate that all 31 clips, the skin and the mesh survive import, then map them to gameplay states and wire the GPU skinning pipeline. Until that is complete, Cade is not yet animated in-game.


## GLB animated character runtime

The current Cade integration uses the GLTFKit2 Swift package to decode glTF 2.0 and its SceneKit bridge to evaluate the imported skin and clips. A transparent SCNView is layered over the Metal gameplay surface. It maps the joystick to Idle/Walk/Jog/Sprint and action pulses to Jump Takeoff, Sword Combo A, Spell Charge and Forward Roll. This bridge is intended to prove the supplied animation set in the running game; the next production renderer task is unified world-space rendering with correct depth and character transforms.
