# SCP-999 — The Tickle Monster / Щекоточный монстр
**Project:** shoot-a-scp · **Tier:** 38 · **Asset phase:** final mesh, rig and Walk; Roblox Studio import and local client playback verified.
Original stylized low-poly game asset from the approved concept, preserving the wide asymmetrical orange jelly silhouette, small friendly face, flowing side lobes and faceted material. No extra limbs were introduced.

## Files
- SCP-999.blend: editable Blender 4.3.2 source with one skinned model, 5-bone rig, a single action Walk, packed diffuse atlas and packed preview-only translucency mask. Studio floor, lights and camera are excluded from FBX.
- SCP-999.fbx: static skinned rig + mesh (no baked animation).
- SCP-999-Walk.fbx: complete skinned rig + mesh + single baked Walk clip.
- Walk.fbx: armature and the same Walk clip alone; bone names match combined FBX.
- SCP-999_Atlas.png: 1024 × 1024 padded single UV atlas (sRGB / diffuse).
- Walk-Poses.json: Blender rest matrices plus 37 samples of local pose basis and armature-world pose matrices; Blender Z-up, front −Y. This is diagnostic/export data, not a directly importable Roblox animation.
- concept.png: original approved concept sheet; renders/: final Blender Cycles stills; ModelViews.jpg: final four-view sheet.
- Walk.mp4: silent review video generated from 36 actual Blender dependency-graph evaluated skin frames, rendered with true UV atlas and repeated three times at 30 FPS. Software-rendered geometry evidence, not Roblox Studio footage.
- Validation.json: machine-readable source + FBX round-trip tests.

## Walk
30 fps, source frame range 1–37 inclusive, duration 1.2 s, 36 playable unique frames (the endpoint is identical to frame 1). In-place gel locomotion: alternating side-lobe reach and upper-mantle recoil with grounded weighted base. **Only Walk**. There is no attack, idle, run or animation-driven translation. Animation uses normalized skin weights and rigid bone pose deltas (no animated scale), compatible in principle with Roblox CFrame bone transformations. Root is at ground and remains still. Game moves root/model along its route; suggested speed is imported mesh width × 0.4 per 1.2-second cycle, tunable to actual in-game proportions.

## Studio workflow
1. Keep repo model files separate from gameplay scripts. Import SCP-999.fbx or SCP-999-Walk.fbx using Roblox Studio 3D Importer in an isolated test place. Expected result is one skinned mesh and named bones Root, Body, Mantle, Lobe_L, Lobe_R. FBX uses −Z forward/Y up for export; the source Blender model faces −Y and is Z-up. Check facing and scale at import.
2. Embedded diffuse atlas should carry the orange pixel texture; if Studio loses the map, import/assign SCP-999_Atlas.png to mesh TextureID or ColorMap. Blender preview has a mild transmission component; FBX uses the single opaque atlas. Prefer smooth plastic/low reflective material for robust orange-jelly fallback. Avoid globally high transparency because it makes the small face and internal/overlapping surfaces unreadable.
3. In Animation Editor, import the single baked Walk FBX using the same rig. Blender FBX reimport identifies the baked clip as SCP-999_Rig|Scene; if the same name appears in Studio, rename it Walk. Imported frame range may shift one frame (Blender clean import 2–38), still 1.2 s. Set loop on playback. Inspect lobe movement, bone deformation and grounded base before publishing an AnimationId.
4. Walk-Poses.json is a backup/check reference. Its local transforms are Blender bone-space; if manually reconstructing poses in Studio, verify the importer's per-bone rest axes before converting rather than assuming an unverified mapping. The actual locally tested Studio KeyframeSequence is supplied as Walk.rbxmx; no published Roblox asset ID is claimed.
5. The final package intentionally does not write or modify other SCPs, map, economy, NPC scripts, or game publishing.

## Validation
Source mesh: 607 vertices, 1,190 triangles, 1 skinned mesh, one material, one UV atlas, max 3 weights/vertex. Zero zero-area triangles, loose edges, boundary edges, non-manifold edges, or unweighted vertices. Source normalized weights error = 0 mathematically; clean FBX reimport max weight error 3.36e-8. All three FBX files independently reimported into empty Blender 4.3.2 scenes. Combined has one mesh, one armature, 5 expected bones, baked clip, packed 1024 atlas. 37 samples: min evaluated Z is numerically ground (−9.44e−16), vertex delta between loop endpoints 0, genuine motion maximum 0.1335 Blender units. See Validation.json. Separate actual Studio importer/playback test follows below.

## Roblox Studio — actual local validation (2026-12-31)

- Static FBX imported using Studio's 3D Importer with Upload to Roblox OFF, Keep Zero Influence Bones ON, Add to Workspace ON and Set Pivot to Scene Origin ON. One textured skinned mesh and all 5 bones verified; measured size (X, Y, Z): 3.1709 × 1.6834 × 2.0441 studs.
- Converted all 37 source poses using the actual imported rest axes (Blender coordinates mapped to Roblox as -X, Z, Y). Max rest displacement 2.2e-07 studs, max transformed world-position error 3.03e-07 studs, rotation error 0.0012 rad.
- Local KeyframeSequence registered and loaded through the Animator. Real client Play verified moving bones and 2 loop wraps; duration 1.2s.
- [Walk.rbxmx](Walk.rbxmx) is the sequence extracted from the actual saved local Studio place, with 37 keyframes, named Walk, Loop on, Movement priority; it contains no scripts. Import as an animation sequence for the matching rig. [Studio evidence](StudioViews.jpg), [actual silent Studio Walk capture](Walk-Studio.mp4), [machine-readable validation](StudioValidation.json). Studio assets were tested locally, not publicly uploaded.
- Standalone visual/animation QA only; integration into the live map/catalog, mobile hardware and published game are not claimed. No existing game code, map, economy, GUI or other models changed.

## Attribution and license
Based on [SCP-999](https://scp-wiki.wikidot.com/scp-999), originally written by **ProfSnider** for the SCP Foundation Wiki, licensed [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). The original stylized concept, mesh, UV atlas, rig and animation in this package are adaptations released under the same CC BY-SA 3.0. No third-party model or texture files are included. Roblox platform publication and animation upload are separate from this license.
