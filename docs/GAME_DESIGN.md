# GAME_DESIGN.md — OPEN LATE: AFTER HOURS

## Shift system

**Duration:** ~11 minutes (configurable in `Config.SHIFT`).

**Stages:**

| Stage | Duration | Focus |
|---|---|---|
| 1. Preparation | 90s | Stock shelves, refill fridge, prep food, clean |
| 2. Normal Operations | 300s | Serve customers, scan/bag, cook, manage store |
| 3. Strange Hours | 150s | Random events + special encounters begin |
| 4. Final Event | 90s | Climactic encounter / inspection |
| 5. Shift Results | 30s | Payout, XP, reputation, story progress |

**Shift state machine** (`ShiftStateMachine.lua`): IDLE → RUNNING →
(PREPARATION → OPERATIONS → STRANGE_HOURS → FINAL_EVENT → RESULTS) →
COMPLETED. Supports pause/resume and admin stage override. Fully unit-tested.

## Interactions / jobs

Defined in `InteractionSystem.lua`. Each has a duration, XP reward, and
shift requirement. The server validates jobs and grants XP; the client
handles feel.

| Job | Duration | XP | Where |
|---|---|---|---|
| SCAN | 0.8s | 10 | Checkout counter / register |
| BAG | 0.6s | 10 | Checkout counter |
| COOK | 3.0s | 20 | Food prep / coffee machine |
| STOCK | 1.4s | 10 | Grocery shelves / stockroom |
| REFILL_FRIDGE | 1.2s | 10 | Refrigeration |
| CLEAN | 2.5s | 10 | Floors / alley / hidden room |
| REPAIR | 4.0s | 20 | CCTV monitor / office desk |
| SERVE_CUSTOMER | 1.4s | 25 | Checkout (complete a transaction) |
| WASH_DISHES | 2.5s | 10 | Break room |

## NPC intelligence

`CustomerStateMachine.lua` implements the lifecycle:

```
SPAWNING → ENTERING → BROWSING ⇄ SHOP → QUEUE → PAYING → LEAVING → DESPAWNED
                                              ↘ TIMEOUT → LEAVING
```

- **Patience decay** while queueing/paying; expires → timeout → leave.
- **Speed** scales lifecycle timing per archetype.
- **Browse wandering** with random shop stops and a max stop count.
- **Special encounters** add unique behavior + clue drops.

`CustomerService.lua` manages spawn pacing (scaled by shift stage
multiplier), max concurrent NPCs, despawn by age/distance, and serve
handling.

### Customer archetypes

| Archetype | Patience | Speed | Items |
|---|---|---|---|
| Student | 45 | 1.1 | 1–2 |
| OfficeWorker | 40 | 1.2 | 2–3 |
| Family | 70 | 0.85 | 3–6 |
| RegularShopper | 55 | 1.0 | 2–4 |
| Impatient | 18 | 1.4 | 1–2 |
| Mysterious | 90 | 0.7 | 1 |

### Special encounters

| Encounter | Stage | Behavior |
|---|---|---|
| The Silent Customer | STRANGE_HOURS | No speech; exact change; leaves an item |
| The Midnight Shopper | STRANGE_HOURS | Buys strange quantities of one item |
| The Forgotten Customer | FINAL_EVENT | Waits motionless; leaves a story clue |
| The Returning Stranger | STRANGE_HOURS | Reappears across shifts; drops clues |
| The Wrong Customer | FINAL_EVENT | Acts as if the store is elsewhere |

## Random events

`EventManager.lua` + `EventService.lua`. Weighted selection by stage, with
activation, duration, expiry, and cooldown.

| Event | Stage | Duration |
|---|---|---|
| Blackout | STRANGE_HOURS | 20s |
| Missing Delivery | OPERATIONS | 60s |
| Broken Refrigerator | OPERATIONS | 45s |
| CCTV Anomaly | STRANGE_HOURS | 30s |
| Unusual Phone Call | STRANGE_HOURS | 15s |
| Unexpected Inspection | OPERATIONS | 40s |
| Strange Environment | STRANGE_HOURS | 25s |

## Mystery: THE LAST EMPLOYEE

`StoryProgression.lua` tracks shifts worked and discovered clues, unlocked
progressively:

| Clue | Unlocks after |
|---|---|
| receipt_001 | 1 shift |
| note_locker | 1 shift |
| recording_office | 2 shifts |
| alley_message | 3 shifts |
| hidden_room_key | 3 shifts |
| final_log | 4 shifts |

Clues drop from special encounters and hidden-room interactions.

## Progression

- **Store Cash** (shared economy) + **Store Reputation** (0–1000).
- **Employee XP / Level** (`EconomySystem`): `xpForLevel(n) = 100·n²`.
- **Store upgrades**, **cosmetics**, **collectibles**, **achievements**,
  **missions** — persisted in the player profile.
- **Game Passes** grant cosmetics only; no pay-to-win.

## Difficulty

Spawn rate scales by shift stage multiplier and is inversely related to
staffing (more players → manageable pace). Solo and multiplayer both work
via the same systems.
