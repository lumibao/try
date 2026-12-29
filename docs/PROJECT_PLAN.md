# PROJECT_PLAN.md — OPEN LATE: AFTER HOURS

## 1. Game vision

A cozy, cooperative night-shift simulation where players run a convenience
store together, gradually uncovering that the store has a mysterious history.
The experience balances three pillars:

- **COMFORT** — a warm, relaxing environment to work in with friends.
- **CHAOS** — funny incidents, busy customers, and cooperative chaos.
- **MYSTERY** — atmospheric, non-graphic unexplained encounters, CCTV
  anomalies, and hidden discoveries (THE LAST EMPLOYEE).

## 2. Target experience & audience

- **Primary audience:** co-op/sim players who enjoy chill multiplayer with
  light mystery; ages 10+ (atmospheric, not graphic).
- **Target experience:** a 10–12 minute shift that feels rewarding alone or
  with up to 6 friends, with replayability from random events and story
  discovery.

## 3. Core gameplay loop

1. Join a shift → **Preparation** (stock, clean, prep).
2. **Normal Operations** — serve customers, scan/bag, cook, restock.
3. **Strange Hours** — random events (blackouts, CCTV anomalies) + special
   encounters.
4. **Final Event** — a climactic encounter/inspection.
5. **Shift Results** — payout, XP, reputation, story progress.

Repeat across shifts to unlock story clues and store upgrades.

## 4. World design

| Area | Purpose |
|---|---|
| Main convenience store | Core gameplay space |
| Checkout counter | Scanning/bagging jobs |
| Grocery shelves | Stocking job |
| Refrigeration area | Restock job |
| Food preparation area | Cooking job |
| Stockroom | Storage + stock job |
| Security office | CCTV monitoring, repair job, story recordings |
| Employee break room | WASH_DISHES job, respite |
| Parking lot | Exterior atmosphere, customer arrivals |
| Back alley | Story clue (alley message) |
| Hidden mystery room | Story climax, hidden discovery |

Every area has a gameplay or storytelling purpose; no filler.

## 5. Character & NPC design

- **Players** are store employees with cosmetic unlocks from Game Passes.
- **Customer archetypes** (Student, OfficeWorker, Family, RegularShopper,
  Impatient, Mysterious) have distinct patience/speed/item-count behavior.
- **Special encounters:** The Silent Customer, The Midnight Shopper, The
  Forgotten Customer, The Returning Stranger, The Wrong Customer — each with
  unique behavior and story clue drops.

## 6. Animation direction

Character animations are a core feature. See `ANIMATION_MANIFEST.md`.
Because uploaded animation assets are unavailable in this environment,
functional animation placeholders are implemented via the animation controller
and the exact required animations are documented as pending external assets.
No animation IDs are invented.

## 7. Interface design

- Loading screen, main menu, HUD (shift clock, cash, XP bar, prompts),
  inventory, store management, missions, profiles, collection journal,
  Game Pass shop, settings, shift results, admin dashboard, staff management.
- Built with `GuiBuilder` using a consistent theme (typography, spacing,
  color) and responsive layouts. See `ART_DIRECTION.md`.

## 8. Audio direction

SFX and ambience for footsteps, scanning, register, doors, fridge, cooking,
rain, store ambience, notifications, mystery stings. Assets pending external
creation; see `AUDIO_MANIFEST.md`. Volume is adjustable and persisted.

## 9. Technical architecture

See `ARCHITECTURE.md` for the full service breakdown, dependency graph,
remote table, persistence, and security model.

## 10. Development milestones

| Milestone | Scope | Status |
|---|---|---|
| M1 Foundation | Project setup, world builder, movement, interaction framework | Implemented (source); runtime test pending Studio |
| M2 Playable gameplay | Customers, cashier, stocking, cleaning, cooking, shift | Implemented (logic tested) |
| M3 Immersion | Animations, SFX, env effects, lighting, random events | Implemented (logic tested); assets pending |
| M4 Progression | Currency, XP, saving, upgrades, missions, collectibles | Implemented (logic tested) |
| M5 Administration | Owner verification, admin UI, staff roles, commands, logs | Implemented (logic tested) |
| M6 Monetization | Game Pass shop, ownership, purchase workflow | Implemented (logic tested); IDs pending |
| M7 Cross-platform | PC/mobile/tablet/console input + responsive UI | Implemented (UI responsive); input mapping pending Studio |
| M8 Story & expansion | THE LAST EMPLOYEE, secret areas, encounters | Implemented (logic tested) |
| M9 QA | Functional, security, perf, UI, multiplayer, regression | Logic tested; runtime QA pending Studio |

## 11. Risks & mitigation

| Risk | Mitigation |
|---|---|
| No Studio in build env | Deliver complete source + Rojo + manual assembly; logic tested via Luau harness |
| Game Pass IDs unknown | Config placeholders (0); clear rejection until configured |
| Animation assets unavailable | Placeholder controller + manifest of required assets |
| DataStore limits | Retry + validation + autosaving; shared store economy |
| NPC perf | maxConcurrent cap, despawn by distance/time, streaming |
| Client cheating | Server-authoritative economy/permissions/ownership |

## 12. Testing standards

- Pure-logic modules are unit-tested in the standalone Luau harness.
- Every privileged remote is permission-checked server-side.
- No feature is marked verified without test evidence.
- See `TESTING.md`.

## 13. Release criteria

See the acceptance checklist in `BUILD_STATUS.md`. The initial release is
complete when all P0 systems work in Studio, security tests pass, and
documentation matches the build.
