# Major Visual Fidelity Upgrade — Production Phase

## 1. Current status

The current game is a functional blockout consisting primarily of primitive geometry, simplified characters, basic vehicles, flat materials, and placeholder architecture.

While acceptable for testing gameplay mechanics, the current visual appearance is not acceptable as final production artwork.

The objective is to transform the existing prototype into a polished, semi-realistic, small-scale GTA-inspired graduation game.

Preserve all working gameplay systems, mission logic, controls, transitions, and interactions.

Do not restart the project from scratch.

## 2. Target hardware

The development and execution machine uses Ubuntu and provides:

- NVIDIA GeForce GTX 1650 with Max-Q Design.
- Vulkan API 1.4.312.
- NVIDIA proprietary driver 580.178.04.
- Intel ADL GT2 integrated GPU.
- Mesa llvmpipe software rendering device.

Verify actual available GPU memory using nvidia-smi.

Ensure that Godot uses the dedicated NVIDIA GPU rather than the integrated Intel GPU or software rendering.

Target native desktop execution at 1080p, with a minimum desired sustained frame rate of 30 FPS and a preferred frame rate of 60 FPS.

Do not claim that performance targets have been achieved without measurement.

## 3. Visual direction

The visual target is a semi-realistic third-person indie game with cinematic presentation.

Use:

- GTA IV and GTA V as broad references for proportions, urban environments, camera placement, and gameplay presentation.
- GTA VI as inspiration for cinematic color grading and atmosphere.
- Real Italian architecture and geographic references.

Avoid:

- Primitive humanoid characters.
- Vehicles constructed from basic boxes.
- Flat-colored architecture.
- Uniform untextured roads.
- Excessively saturated colors.
- Toy-like proportions.
- Isometric or excessively elevated camera placement.
- Generic low-poly asset packs as final hero assets.

Prioritize quality over world size.

## 4. Establish a production asset pipeline

Before constructing assets procedurally, investigate available high-quality freely licensed assets.

Use appropriate sources such as:

- Poly Haven.
- ambientCG.
- MakeHuman / MPFB.
- OpenGameArt.
- Other verified CC0 or appropriately licensed asset repositories.

Maintain an asset manifest including:

- Asset name.
- Source URL.
- Author.
- License.
- Attribution requirements.
- Download procedure.
- Modifications.
- Polygon count.
- Texture resolution.
- Intended scene.
- Production readiness.

Do not use extracted GTA assets or unauthorized proprietary assets.

Use Blender for asset preparation, customization, rigging, mesh optimization, UV mapping, texture baking, and GLB export.

Avoid spending development resources recreating generic objects that are already available under appropriate licenses.

## 5. Character production

Replace the existing primitive protagonist with an anatomically plausible rigged humanoid.

Evaluate MPFB as the primary character-generation pipeline.

The protagonist must feature:

- Natural human proportions.
- Recognizable facial features based on the authorized photographic references.
- Red hoodie.
- Custom cat illustration on the hoodie.
- Realistic trousers and shoes.
- Proper hair geometry.
- Skin and clothing materials.
- Skeletal animation.

Implement at least the following animations:

- Idle.
- Walking.
- Running.
- Turning.
- Vehicle entry.
- Vehicle exit.
- Basic interaction.

Keep the existing gameplay controller independent from the visual character mesh.

Develop reusable character prefabs for parents, friends, professors, and pedestrians.

Do not attempt to train large generative AI models locally. Evaluate lightweight alternatives only if compatible with the measured GPU memory.

## 6. Vehicle production

Replace the current primitive vehicle with a properly modeled European-style automobile.

The vehicle must feature:

- Detailed exterior bodywork.
- Windows.
- Wheels and tires.
- Headlights and rear lights.
- Doors.
- Physically plausible materials.
- Reflections.
- Wheel rotation and steering animations.

Preserve the current driving mechanics.

Keep visual vehicle geometry independent from simplified physics and collision geometry.

## 7. Geographic reconstruction

Reconstruct the first environment around:

Sant'Omobono Terme
Latitude: 45.816235
Longitude: 9.519984

Use OpenStreetMap or other appropriately licensed geographical data.

Implement:

- Road geometry.
- Building footprints.
- Terrain elevation.
- Surrounding mountains.
- Building orientation.
- Italian road markings.
- Sidewalks and curbs.
- Roadside barriers.
- Streetlights.
- Vegetation.
- Architectural details.

Use authorized photographic references for landmark reconstruction.

Do not automatically scrape or derive assets from restricted Street View imagery.

Create an approximately 100-200 meter playable core environment, with larger simplified surroundings and mountainous scenery.

Establish three levels of environmental detail:

- Hero zone: highest architectural and material fidelity.
- Gameplay zone: optimized detailed assets.
- Background zone: simplified distant geometry.

Procedural architectural generation is acceptable only if it includes meaningful facade details such as windows, balconies, shutters, roofs, gutters, doors, and material variations.

## 8. Materials and lighting

Migrate the visual production branch to Godot Forward+ and compare performance against the existing renderer.

Use physically based materials throughout.

Configure:

- Albedo textures.
- Normal maps.
- Roughness maps.
- Metallic maps where appropriate.
- Ambient occlusion.
- Correct texture scaling.
- Environment lighting.
- Physically plausible directional sunlight.
- High-quality shadows.
- Cinematic tone mapping.

Prefer baked global illumination using LightmapGI where practical.

Use reflection probes and selective dynamic lighting.

Do not enable expensive rendering effects indiscriminately.

Provide configurable Low, Medium, and High graphics presets.

## 9. Camera and presentation

Redesign the third-person camera to provide a closer, more cinematic perspective.

Implement:

- Adjustable camera distance.
- Smooth movement.
- Shoulder offset.
- Camera collision avoidance.
- Dynamic field of view where appropriate.
- Separate camera behavior for driving.
- Cinematic mission introductions.
- Controlled transitions between gameplay and cutscenes.

Improve character proportions and environmental scale before tuning the final camera.

## 10. Performance optimization

Implement and evaluate:

- Mesh LOD.
- Visibility ranges.
- Occlusion culling.
- MultiMesh instancing for repeated objects.
- Simplified collision meshes.
- Texture compression.
- Efficient material reuse.
- Resolution scaling.
- FSR upscaling if beneficial.

Use Godot profiling tools to measure actual performance.

Record GPU memory consumption, frame rate, frame time, draw calls, and relevant scene complexity indicators.

Treat initial asset budgets as adjustable engineering targets rather than absolute restrictions.

## 11. Multi-agent task allocation

Assign responsibilities to the following agents:

### Agent A — Technical Lead

Maintain integration, interfaces, project architecture, regression tests, and version control.

### Agent B — Character Production

Create the protagonist and reusable humanoid asset pipeline using Blender and MPFB.

### Agent C — Geographic Environment

Acquire licensed geographical data and reconstruct roads, terrain, building footprints, and mountains.

### Agent D — Architectural Production

Develop detailed building facades, roofs, architectural features, and Italian environmental identity.

### Agent E — Vehicle and Props

Acquire, customize, optimize, and integrate vehicles and urban objects.

### Agent F — Materials and Lighting

Implement PBR materials, HDRI environments, lighting, post-processing, and graphics presets.

### Agent G — Animation and Camera

Improve skeletal animations, camera behavior, and cinematic presentation.

### Agent H — Visual QA and Performance

Capture actual gameplay screenshots, run performance measurements, compare visual quality, and identify remaining deficiencies.

Use isolated worktrees or explicit file ownership. Limit concurrent GPU-intensive tasks.

## 12. First production milestone

Do not immediately attempt to upgrade every map.

Create a high-fidelity vertical slice of the existing Mission 1 scene.

The scene must contain:

1. One semi-realistic protagonist with a red hoodie.
2. One detailed automobile.
3. At least one detailed recognizable building.
4. Realistic asphalt and road markings.
5. Sidewalks and roadside objects.
6. Vegetation.
7. Mountainous background.
8. Improved lighting.
9. Improved third-person camera.
10. Fully functional existing mission interactions.

Compare the upgraded scene with the original screenshot.

Produce actual in-engine screenshots and a short gameplay recording where possible.

## 13. Acceptance criteria

The milestone is not complete merely because new scripts compile.

It must demonstrate:

- A significant and visible graphical improvement.
- Elimination of primitive geometry as final hero artwork.
- Correct use of the NVIDIA GPU.
- Functional existing gameplay.
- Appropriate asset licensing.
- Stable execution.
- Measured rendering performance.
- Reproducible asset generation and integration.

Do not classify placeholder assets as production-ready.

Document remaining limitations honestly.

Preserve the current working build and create a dedicated graphics-overhaul branch.

Begin implementation now. Do not stop after producing a plan.
