# Cade Katarn character integration

## Supplied source asset

Local source file: `export-meshy-ai-2026-12-27-5f3c80-pack.glb`

The uploaded GLB was inspected as glTF 2.0 binary. It contains:
- 1 mesh
- 1 skin
- 26 nodes
- 31 animation clips

Clip names include Idle, Walk, Jog, Sprint, Crouch, Crouch walk, Forward roll, Jump takeoff, Jump airborne, Ninja jump landing, Death, Spell charge, Sword combo A, Sword combo A recovery, Sword combo B, Sword combo B recovery, Sword combo C, Sword dash, Sword full combo, Sword lunge, Sword ready, Sword slash and Jump spin kick.

Creator credit requested in the accompanying text file:
`Rigged and animated with Marrow by bxzex (marrowrig.com)`

## Current implementation status

- The iOS character picker now accepts the .glb and .gltf extensions.
- The automatic Documents/Characters scan recognizes GLB/GLTF file extensions.
- The current loader still uses Model I/O. Extension recognition does not prove that Model I/O can decode this GLB, preserve its skin, or expose its animation clips.
- The current Metal draw path is static position-only geometry. It does not yet animate Cade.
- The existing skinning shader and CPU pose-controller foundations must be connected to a real glTF importer and GPU draw call.

## Required next steps

1. Run the iOS simulator and device builds.
2. Import the supplied GLB on an iPhone and confirm whether Model I/O accepts it.
3. If decoding or skin/animation preservation fails, add a dedicated glTF 2.0 importer.
4. Upload vertex positions, normals, UVs, joint indices and weights to Metal.
5. Build inverse-bind matrices and sample the 31 animation clips.
6. Map clips to gameplay states: idle, walk, jog, sprint, jump, roll/dodge, Force charge, saber ready, attacks, hit and death.
7. Add the player-facing saber model/effects, enemy rig and first combat encounter.
8. Verify animation transitions, movement, combat and mission completion on a physical iPhone.

Do not call Cade integration complete until the actual supplied model is visibly skinned and animated in the running game.


## Current playable character integration

The GLB path uses GLTFKit2 (MIT-licensed, pinned to the 0.5.17-compatible Swift package range) and its SceneKit conversion. SceneKit evaluates the source skin and animation clips. This is an interim bridge over the existing Metal world: Cade is drawn in a transparent SceneKit view above the Metal scene, with a matching third-person camera framing. It allows real rigged animation to be tested without replacing the existing combat simulation, but character/environment occlusion and exact world-space synchronization are not yet implemented. The next renderer milestone is to move Cade into the Metal scene with GPU skinning, or migrate the complete scene renderer to a unified SceneKit/Metal path.
