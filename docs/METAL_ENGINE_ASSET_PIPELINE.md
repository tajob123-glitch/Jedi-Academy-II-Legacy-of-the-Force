# Metal engine asset pipeline

## Visual asset policy

The shipped game must use authored or properly licensed production assets. Do not ship visible primitive stand-ins for the player, enemies, weapons, vehicles, props, or architecture. Collision primitives are permitted only as invisible physics data.

## Existing project content

The OpenJK branch remains the reference for mission structure, encounter design, map dimensions, NPC archetypes, saber configuration, and gameplay research. Original proprietary Jedi Academy game data is not copied into this project. Assets from a user's legally obtained copy may be used locally only where the applicable licence permits; they are not committed or redistributed by this repository.

## Native asset formats

The first native asset path targets USDZ/USD and OBJ through Apple's Model I/O framework. GLB assets should be converted to USDZ during the asset preparation step, preserving PBR textures, mesh hierarchy, skeletons, and animation clips. The renderer must support:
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
