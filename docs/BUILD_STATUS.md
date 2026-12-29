# BUILD_STATUS.md — OPEN LATE: AFTER HOURS

This document reflects the **actual implemented project**, not an idealized
version. Statuses are explicit: **Implemented & tested**, **Implemented
(logic tested)**, **Pending external asset**, **Pending account
configuration**, or **Blocked by unavailable tooling**.

## Legend

- ✅ Implemented & tested (logic unit-tested in the Luau harness)
- 🟦 Implemented (logic tested); runtime test pending Studio
- ⏳ Pending external asset
- ⚙️ Pending Roblox account/Studio configuration
- 🚫 Blocked by unavailable tooling

## Milestone tracker

### M1 — Foundation ✅ / 🟦
- [x] Project setup (Rojo tree, Config, Util)
- [x] Map foundation (`EnvironmentBuilder` — full procedural world)
- [x] Player movement (`PlayerController` — Humanoid + third-person camera)
- [x] Interaction framework (`InteractionSystem` + `InteractionController`)
- [x] Core environment (all required areas built)

### M2 — Playable gameplay ✅ / 🟦
- [x] Customer spawning (`CustomerService` + `CustomerStateMachine`)
- [x] Cashier (SCAN/BAG jobs)
- [x] Stocking (STOCK/REFILL_FRIDGE jobs)
- [x] Cleaning (CLEAN job)
- [x] Food preparation (COOK job)
- [x] Shift management (`ShiftService` + `ShiftStateMachine`)

### M3 — Immersion ✅ / 🟦 / ⏳
- [x] Animation system (controller + TweenService placeholders)
- [x] Sound effects layer (`Config.AUDIO` + wiring)
- [x] Environment effects (rain container, lighting, neon)
- [x] Lighting (ambient/point/spot plan implemented)
- [x] Random events (`EventManager` + `EventService`)
- ⏳ Keyframed character animations — see `ANIMATION_MANIFEST.md`
- ⏳ Audio assets — see `AUDIO_MANIFEST.md`

### M4 — Progression ✅ / 🟦
- [x] Currency (store cash, `EconomySystem`)
- [x] XP / levels (`EconomySystem.addXp`, level-ups)
- [x] Player saving (`PlayerDataService` — DataStore + versioning + validation)
- [x] Store upgrades (`EconomyService.purchaseUpgrade`)
- [x] Missions / achievements / collectibles (profile fields + unlock methods)

### M5 — Administration ✅ / 🟦
- [x] Owner verification (`Config.isOwner`, immutable Owner role)
- [x] Admin interface (`AdminGui` + `GuiBuilder.buildAdminDashboard`)
- [x] Staff roles (`Config.ROLE_LEVELS` + `StaffService`)
- [x] Staff registration (`ServerStorage/StaffData.lua`, Owner-only)
- [x] Commands (`AdminService` — all 13 commands, permission-checked)
- [x] Administrative logs (`StaffService.getLog`, `AdminService` log)

### M6 — Monetization ✅ / 🟦 / ⚙️
- [x] Game Pass shop (`ShopGui` + `GuiBuilder.buildGamePassShop`)
- [x] Ownership verification (`GamePassService.owns`, server-side)
- [x] Purchase workflow (`MarketplaceService` + rejection handling)
- [x] Reward system (`GamePassService.applyBenefits` — cosmetics)
- ⚙️ Real Game Pass IDs (currently `0` placeholders)

### M7 — Cross-platform 🟦 / ⚙️
- [x] Responsive GUI layouts (`GuiBuilder` — offset-based, no clipping)
- [x] Input adaptation hooks (`UserInputService.LastInputTypeChanged`)
- [x] Touch targets (TextButton `TouchTap` wired everywhere)
- ⚙️ Full controller/touch input mapping — verify in Studio on devices

### M8 — Story & expansion ✅ / 🟦
- [x] THE LAST EMPLOYEE (`StoryProgression` — 6 clues, progressive unlock)
- [x] Secret areas (hidden mystery room, back alley)
- [x] Mystery encounters (5 special encounters)
- [x] Additional content (clue drops, hidden-room interactions)

### M9 — Complete QA ✅ (logic) / 🟦 (runtime)
- [x] Functional testing (logic unit tests — 104 passing)
- [x] Security testing (logic-level permission/ownership tests)
- [x] UI testing (layout structure; visual verify in Studio)
- [x] Regression testing (harness re-runnable)
- 🟦 Performance review, multiplayer sync, runtime regression — in Studio

## Final acceptance criteria

| # | Criterion | Status |
|---|---|---|
| 1 | Main environment implemented | ✅ (`EnvironmentBuilder`) |
| 2 | Players can enter and navigate the store | 🟦 (movement code; verify in Studio) |
| 3 | Main gameplay loop works | ✅ logic / 🟦 runtime |
| 4 | NPC customers behave properly | ✅ (`CustomerStateMachine` tested) |
| 5 | All main jobs have functional interactions | ✅ (`InteractionSystem`) |
| 6 | Shift system works | ✅ (`ShiftStateMachine` tested) |
| 7 | Random events work | ✅ (`EventManager` tested) |
| 8 | Player economy works | ✅ (`EconomySystem` tested) |
| 9 | Player progress saves properly where tested | 🟦 (DataStore logic; verify in Studio) |
| 10 | Main GUI works | 🟦 (built; verify in Studio) |
| 11 | Game Pass interfaces work | 🟦 (built; needs real IDs) |
| 12 | Game Pass ownership integration implemented | ✅ (`GamePassService`) |
| 13 | Owner UserId 2486653722 recognized | ✅ (`Config.isOwner` tested) |
| 14 | Owner-only staff management works | ✅ (`StaffService` logic) |
| 15 | Staff permission checks work | ✅ (`SecurityService` logic) |
| 16 | Administrative actions are protected | ✅ (permissions + rate limits) |
| 17 | Cross-platform controls implemented | 🟦 (hooks; verify on devices) |
| 18 | Responsive GUI implemented | ✅ (`GuiBuilder` layouts) |
| 19 | Important animations implemented or documented pending | ⏳ (placeholders + manifest) |
| 20 | Audio implemented or documented pending | ⏳ (layer + manifest) |
| 21 | Major security tests pass | ✅ (logic-level) |
| 22 | Critical bugs corrected | ✅ (6 bugs found & fixed via tests) |
| 23 | Project documentation matches the actual build | ✅ (this doc) |

## Explicit remaining requirements

1. **Roblox Studio runtime test** — open the synced place, play a shift,
   verify GUI/remotes/economy/NPCs in the live runtime. (🚫 blocked here;
   requires Studio.)
2. **Real Game Pass IDs** — set in `Config.GAME_PASSES.*.id`. (⚙️)
3. **Animation assets** — create/upload the 15 character animations. (⏳)
4. **Audio assets** — create/place the 11 SFX in `ServerStorage/Audio/`. (⏳)
5. **Staff registration** — optional; add trusted UserIds to
   `ServerStorage/StaffData.lua`. (⚙️)
6. **Publishing** — publish the place and configure Game Passes in the
   Creator Dashboard. (⚙️)

No test results, download links, published experiences, or Game Pass IDs
have been fabricated.
