# Safe-zone V2 integration

Base: ada7508beb0cbac4366cbb01d60b426482f3d46d.
Branch: integration/safe-zone-v2.
Owner: team map/model work; Dot integration and admin event tab.

- Replaced only safe-zone floor tiles and perimeter: anthracite floor (12 panels), modular graphite walls, wider columns, white lamps, dedicated colliders, removed safe-zone trees. Both SCP field zones remain unchanged.
- Updated five existing Luau source files to match clean map: Admin client/Core/Service, AnomalyService, Server. F4 Events page reuses authoritative event scheduling, validates allowed accounts/type/zone/event ID and supports explicit stop.
- Production AnomalyConfig remains 480–900 seconds. No WallV2Playtest, WallV2Camera or 4-second timer.
- Blender sources, GLB, Roblox models and atlases are provided under assets. Build integrates the perimeter and floor using safe-zone-build.luau.
- Local Studio Play on clean map opened with normal initial game state. Earlier admin-event and wall collision tests were done locally. Mesh/texture IDs render for this account; cross-account asset permissions and live multiplayer/DataStore have not been verified.
- No Roblox publishing.

## Verification
- Clean approved map SHA256: 81FD4F3795BF00C525CF9DDDA74F5AA9D1A805F7493682209E1CA29117FD2953.
- Rojo build, Lune build, build validation (50 embedded source files, exact SCP-049, SCP-096 retained), safeZone, admin, adminEvents (58), anomaly (133), eventWeights, quality, cameraShop, daily, evasion, exposure, cinematic, cycle, progression, mannequin, profiles, six, captureRig, mastery, pen and place passed.
- evasionFocus, print and locationFX fail in the current Lune runtime on both the base and candidate with the same i32 conversion error (line-ending normalized baseline for evasionFocus). No unrelated repairs included. The exact Studio-tested clean .rbxl was restored after rebuilding.
- Studio Play: reproduced normal start, no immediate event; event tab remained available. Full multiplayer/DataStore and cross-account assets are pending.