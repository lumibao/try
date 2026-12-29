# ANIMATION_MANIFEST.md — OPEN LATE: AFTER HOURS

Animation is treated as a core feature. This manifest documents the
required animation library, the implementation status, and exactly which
animations require external asset creation.

## Status summary

- **No uploaded animation assets are available** in this environment.
- **No animation IDs are invented.** Where a AnimationId would be needed,
  the value is left as a documented placeholder.
- **Functional animation placeholders** are implemented via the animation
  controller hooks in `PlayerController` and `InteractionController`, which
  drive state-based visual feedback. Full keyframed animations require the
  assets below to be created in Roblox Studio (or sourced) and their IDs
  assigned.

## Character animation library (required)

| Animation | Purpose | Status |
|---|---|---|
| Idle | Default standing | Pending asset |
| Walk | Locomotion | Pending asset |
| Run | Fast movement | Pending asset |
| Carry | Carrying items | Pending asset |
| Scan | Scanning products | Pending asset |
| Bag | Bagging purchases | Pending asset |
| Stock | Stocking shelves | Pending asset |
| Clean | Cleaning | Pending asset |
| Mop | Mopping floors | Pending asset |
| Cook | Food preparation | Pending asset |
| CameraOp | Operating CCTV | Pending asset |
| OpenDoor | Opening doors | Pending asset |
| Suspicious | Suspicious reaction | Pending asset |
| Fear | Fear reaction | Pending asset |
| Celebrate | Victory/celebration | Pending asset |

Each should use proper timing, anticipation, weight, transitions, and
follow-through, with natural idle variation and animation markers for
synchronized sound/effects.

## Object animations (required)

| Object | Animation | Implementation |
|---|---|---|
| Cash register | Beap/scan motion | TweenService placeholder |
| Refrigerator doors | Open/close | TweenService (rotation) |
| Automatic sliding doors | Open/close | TweenService (translation) |
| Coffee machines | Brew cycle | TweenService + sound marker |
| Product interactions | Pickup/place | TweenService |
| Security cameras | Pan/tilt anomaly | TweenService |
| Lighting | Flicker (blackout) | TweenService (Intensity) |
| Clock | Tick | TweenService |
| Environmental rain | Falling particles | ParticleService container |

Object animations are implemented as **TweenService-driven placeholders** in
`EnvironmentBuilder.lua` and the event system. These work at runtime without
uploaded assets; keyframed versions can replace them.

## Animation controller

- `PlayerController.lua` drives the third-person camera and character
  locomotion (Humanoid walk/run).
- `InteractionController.lua` maps interactables to jobs and triggers
  state-based feedback.
- The animation controller should bind `Humanoid:LoadAnimation` to the
  character's `Animator` and play the library above by job/state. The
  binding code is the integration point once animation IDs are assigned.

## Required action

1. Create the character animations in Studio (or source them).
2. Upload each; record the AnimationId.
3. Assign IDs in a new `Config.ANIMATIONS` table (mirroring
   `Config.GAME_PASSES`), e.g. `Config.ANIMATIONS.SCAN = <id>`.
4. Wire `Animator:LoadAnimation(id)` in the animation controller.
5. Until then, the TweenService placeholders provide functional feedback.
