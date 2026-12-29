# ART_DIRECTION.md — Handcrafted Midnight Urban Nostalgia

## Palette

| Name | Hex | RGB | Usage |
|---|---|---|---|
| Midnight Navy | `#101827` | 16,24,39 | Deep backgrounds, night sky |
| Rain Blue | `#243B53` | 36,59,83 | Walls, structural tones |
| Neon Cyan | `#4DD0E1` | 77,208,225 | Accents, strips, interactive highlights |
| Warm Amber | `#FFC46B` | 255,196,107 | Interior warmth, signage, register |
| Mystery Purple | `#A66BDD` | 166,107,221 | Mystery, hidden room, story |
| Fog Silver | `#AAB4C3` | 170,180,195 | Surfaces, floor, neutrals |

Defined in `Config.COLORS` and `Config.UI_THEME`.

## Interior

- **Warm lighting** — amber point lights overhead, warm ambient.
- **Detailed retail objects** — shelves with product boxes in the palette,
  register, fridge, coffee machine.
- **Comfortable color balance** — amber warmth against rain-blue structure.
- **Slightly worn materials** — Concrete floors, Metal shelving, Wood
  accents (break-room table, prep counter).
- **Natural variation** — product palette rotates through accent colors.

## Exterior

- **Rainy atmosphere** — rain particle container (`OpenLateWorld/Rain`).
- **Cool lighting** — midnight-navy ambient, amber streetlights.
- **Wet roads** — parking lot in midnight navy with fog-silver lane lines.
- **Neon reflections** — store sign glow + window glow spilling onto the lot.
- **Quiet urban surroundings** — back alley with mystery-purple message.

## Lighting plan

- **Ambient:** `NightAmbient` (midnight navy, low brightness) on `Lighting`.
- **Interior:** 5 warm amber point lights (overhead grid) + neon strip
  accents front/back.
- **Exterior:** 5 amber streetlight point lights along the lot.
- **Special:** hidden-room purple point light; window-glow amber light.

## Materials

| Material | Where |
|---|---|
| Concrete | Floors, walls, parking lot, alley |
| Metal | Shelves, counter, fridge, register, streetlight poles |
| Wood | Break-room table, prep counter, shelf boards |
| Plastic | Product boxes, coffee machine, register body |
| Neon | Signage, strips, CCTV monitor, streetlight bulbs, alley message |

## UI theme

- **Background:** midnight navy; **Panel:** dark blue (`26,38,58`).
- **Accent:** neon cyan; **Accent warm:** amber.
- **Text:** off-white (`232,238,245`); **Muted:** (`150,162,178`).
- **Font:** Gotham. Consistent spacing; no gradients; no glowing outlines.
- **Status:** success green, danger red.

## Intentional choices (what we avoid)

- No random decorative clutter — every object has a purpose.
- No repetitive identical NPCs — archetypes differ in behavior and the
  palette rotates for products.
- No generic AI-looking UI — built from a single themed `GuiBuilder`.
- No excessive neon — cyan/amber used purposefully as accents.

## Environment builder

`EnvironmentBuilder.lua` constructs the entire world programmatically from
data tables, applying the palette and materials above. Re-runnable: it
clears and rebuilds the `OpenLateWorld` folder.
