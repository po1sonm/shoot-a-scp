# SCP-2295 — The Bear with a Heart of Patchwork

Approved original voxel-inspired Roblox character, rank 37 («Безобидные и необычные»). This is a new, editable 3D adaptation of the approved concept, maintaining the friendly plush teddy silhouette, tan/olive/russet canvas patches, raised contrasting stitches, button eyes, ribbon bow, and little anatomical heart badge on the bear's left chest.

## Files
- `concept.png` — approved four-view concept, rendered from the draft sculpture.
- `SCP-2295.blend` — fully editable single skinned mesh and nine-bone rig, packed color atlas, sole action **Walk**, preview camera and lighting in a separate collection. Open in Blender 4.3.2; timeline frames 1–33 at 24 FPS.
- `SCP-2295.fbx` — static bind-pose skinned mesh + skeleton, no animation. Embedded texture and separate PNG.
- `SCP-2295-Walk.fbx` — same skin + skeleton + exactly one animation stack, `SCP_2295_Rig|Walk`.
- `Walk/Walk.fbx` — matching skeleton-only animation FBX for animation import.
- `Textures/SCP2295_Albedo.png` — 1024×1024 baked pixel-albedo texture from the model's original cloth materials. One material/UV atlas. Use as base color; no plastic-gloss metal effect.
- `Renders/` — actual final textured Blender renders (front, side, back, ¾), not Studio screenshots.
- `Walk/Walk.mp4` — silent final Blender Walk playblast, three repetitions of the actual 32-frame period.
- `Validation/WalkPoseSamples.json` — exact pose transforms for all 33 samples; Blender Z-up, -Y forward, both local matrix_basis and armature-local world matrices. Includes bone names, parent hierarchy and rest matrices. Bone-local transforms should be converted with actual Roblox import rest orientation, not blindly used as Roblox axes.
- `Validation/BlenderValidation.json`, `FBXReimport.json`, `FBXSkinUV.json` — actual machine-readable source and clean FBX reimport checks.

## Import
1. In Roblox Studio, use Import 3D for `SCP-2295.fbx` to obtain the skinned MeshPart and hierarchy. Intended size is approximately 1.98 studs high (bind bounding box in Blender: 1.3852 × 0.8797 × 1.9775 units); verify imported size and floor placement.
2. Keep the existing nine bones and exact names: Root, Torso, Head, Arm.R, Leg.R, Foot.R, Arm.L, Leg.L, Foot.L. Root starts at floor level; mesh is Blender Z-up, facing -Y; FBX exported -Z forward, Y up. If texture is missing, use the provided atlas.
3. Import `Walk/Walk.fbx` as animation on the matching rig, or import `SCP-2295-Walk.fbx` as model+animation. Name the animation Walk. Set looping and Movement priority as appropriate. Do not generate any Idle/Run/Attack clips.
4. This Walk is in-place; move the NPC through gameplay at the documented nominal gait speed and adjust speed proportionally if the model is uniformly resized. One cycle is 32 frame intervals / 24 FPS = 1.333333 s; each stance rearward sweep is 0.224 model units across 62.5% of the cycle, equivalent root motion about 0.2688 units/s within model scale. Blend locomotion playback rate and world motion consistently to prevent planted-feet sliding.
5. The asset contains no gameplay, server, economy, AI, capture, or map scripts and does not change any existing characters.

## Blender quality gates
- 9,034 triangles, 6,320 vertices; 1 material and 1 UV atlas; 0 degenerate faces, 0 loose edges, 0 zero UV area faces; UV extents [0,1].
- Every vertex assigned skin weights (max 2 influences; max sum-to-one error 2.98e-8).
- FBX clean-import round trip: static and combined preserve full geometry, UV/material, and all 9 exact bones. Static has no actions. Combined and animation-only each return one moving action `SCP_2295_Rig|Walk`, duration 1.333333 s, exact endpoint poses.
- Reimported combined evaluated mesh: minimum floor z -1.224e-7 across every sampled frame (floating-point tolerance), first/last mesh position max difference **0**. Source Walk raised swing and alternating grounded stance, compatible torso lean without translated connected torso.
- Separate actual Studio import/playback is documented below. Game integration remains outside this model package.

## Roblox Studio — actual local validation (2026-12-31)

- Static FBX imported using Studio's 3D Importer with Upload to Roblox OFF, Keep Zero Influence Bones ON, Add to Workspace ON and Set Pivot to Scene Origin ON. One textured skinned mesh and all 9 bones verified; measured size (X, Y, Z): 1.3852 × 1.9775 × 0.8797 studs.
- Converted all 33 source poses using the actual imported rest axes (Blender coordinates mapped to Roblox as -X, Z, Y). Max rest displacement 2.38e-07 studs, max transformed world-position error 3.05e-07 studs, rotation error 0.0012 rad.
- Local KeyframeSequence registered and loaded through the Animator. Real client Play verified moving bones and 2 loop wraps; duration 1.33333s.
- [Walk.rbxmx](Walk.rbxmx) is the sequence extracted from the actual saved local Studio place, with 33 keyframes, named Walk, Loop on, Movement priority; it contains no scripts. Import as an animation sequence for the matching rig. [Studio evidence](StudioViews.jpg), [actual silent Studio Walk capture](Walk-Studio.mp4), [machine-readable validation](StudioValidation.json). Studio assets were tested locally, not publicly uploaded.
- Standalone visual/animation QA only; integration into the live map/catalog, mobile hardware and published game are not claimed. No existing game code, map, economy, GUI or other models changed.

## Attribution
SCP-2295, **The Bear with a Heart of Patchwork**, original article by **K Mota**: https://scp-wiki.wikidot.com/scp-2295. This original concept, Blender model, texture, animation, and render adaptation are contributed to the SCP project under **Creative Commons Attribution-ShareAlike 3.0 Unported**: https://creativecommons.org/licenses/by-sa/3.0/. SCP Foundation licensing guide: https://scp-wiki.wikidot.com/licensing-guide. The model contains original procedural geometry/materials and no copied third-party 3D model/texture.
