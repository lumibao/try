# ASSET_MANIFEST.md — OPEN LATE: AFTER HOURS

## Overview

The project is intentionally built with **procedural, code-generated
geometry** (`EnvironmentBuilder.lua`) so the world is fully functional
without any uploaded mesh/image/audio assets. The only assets that require
external creation are animations, sound effects, and (optionally) decals/
textures for polish.

## Included / code-generated (no external asset needed)

| Asset | Source | Status |
|---|---|---|
| Store interior (floor, ceiling, walls, counter) | `EnvironmentBuilder.lua` | Implemented |
| Grocery shelves + product boxes | `EnvironmentBuilder.lua` | Implemented |
| Refrigeration unit + door | `EnvironmentBuilder.lua` | Implemented |
| Food-prep counter + coffee machine | `EnvironmentBuilder.lua` | Implemented |
| Stockroom + shelf | `EnvironmentBuilder.lua` | Implemented |
| Security office + desk + CCTV monitor | `EnvironmentBuilder.lua` | Implemented |
| Break room + table | `EnvironmentBuilder.lua` | Implemented |
| Parking lot + lane lines | `EnvironmentBuilder.lua` | Implemented |
| Back alley + walls + message | `EnvironmentBuilder.lua` | Implemented |
| Hidden mystery room | `EnvironmentBuilder.lua` | Implemented |
| Streetlights + lamps | `EnvironmentBuilder.lua` | Implemented |
| Store signage (neon) | `EnvironmentBuilder.lua` | Implemented |
| Lighting (ambient, point, spot) | `EnvironmentBuilder.lua` | Implemented |
| Rain particle container | `EnvironmentBuilder.lua` | Implemented (empty; particles added at runtime) |
| All GUI screens | `GuiBuilder.lua` | Implemented |

## Pending external assets

| Asset | Location | Status | Required for |
|---|---|---|---|
| Character animations (15) | Roblox Animator | Pending | Animation quality (functional placeholders exist) |
| SFX (11) | `ServerStorage/Audio/` | Pending | Audio (logical layer complete) |
| Textures/decals (optional polish) | — | Pending | Visual polish only |
| 3D models (optional polish) | — | Pending | Visual polish only |

## Game Pass cosmetics (assets created on publish)

Cosmetic benefits (uniforms, accessories, name tags, decorations, profile
frames, victory animations, checkout effects) are granted via
`GamePassService.applyBenefits` and tracked in the profile. The actual
visual assets are created/assigned when the Owner publishes the passes.

## Environment note

Because the world is built from `Instance.new("Part")` calls with the
configured palette and materials, it is fully editable in Studio after
sync. Artists can replace primitives with meshes/decals without changing
the scripts.
