# GAMEPASS_CONFIGURATION.md — OPEN LATE: AFTER HOURS

## The AFTER HOURS COLLECTION

Three Game Passes, defined in `Config.GAME_PASSES` (`Config.lua`).

| Pass | Key | Proposed Price | Status |
|---|---|---|---|
| Night Shift VIP | `NIGHT_SHIFT_VIP` | 249 Robux | ID placeholder |
| Midnight Executive | `MIDNIGHT_EXECUTIVE` | 399 Robux | ID placeholder |
| Lucky Employee | `LUCKY_EMPLOYEE` | 149 Robux | ID placeholder |

## Current IDs (placeholders)

```lua
NIGHT_SHIFT_VIP_PASS_ID     = 0
MIDNIGHT_EXECUTIVE_PASS_ID  = 0
LUCKY_EMPLOYEE_PASS_ID      = 0
```

**These zero values are placeholders.** The Owner must supply the real
Game Pass IDs (created in the Roblox Creator Dashboard) before publishing.
**No Game Pass IDs are invented.**

## Benefits

**Night Shift VIP (249):**
- Exclusive VIP uniform
- Glow-ring name tag
- Victory animation
- Cosmetic checkout effect

**Midnight Executive (399):**
- Executive uniform + accessory
- Profile frame
- Exclusive decoration
- Victory animation + checkout effect

**Lucky Employee (149):**
- Lucky sash
- Exclusive emote
- Name tag

All benefits are **cosmetic only** — no pay-to-win advantages.

## Implementation

`GamePassService.lua` (server-authoritative):

- **Purchase** — `MarketplaceService:PromptGamePassPurchase`. The client
  sends a `PurchasePass` request; the server runs the prompt. On `"Success"`,
  the server verifies ownership via `MarketplaceService:GetUserGamePassOwnership`
  (UserRecords) **before** granting anything.
- **Cancellation/failure** — any non-`"Success"` result is returned safely;
  no benefits are granted.
- **OWNED state** — `GamePassService:owns(userId, passKey)` is the
  server-side ownership check. Cosmetics are applied via
  `applyBenefits`, which sets `profile.gamePasses[passKey] = true` and
  unlocks cosmetic flags.
- **Unconfigured IDs** — if `pass.id <= 0`, purchase is rejected with a
  clear "Game Pass ID not configured" message rather than silently failing.

## Centralized configuration

All pass data lives in `Config.GAME_PASSES`. The shop UI
(`ShopGui.lua`) renders from this config; the server
(`GamePassService.getShopList`) returns the same catalog. No pass data is
scattered across scripts.

## What the Owner must do

1. In the Roblox Creator Dashboard, create the three Game Passes for this
   place and note their IDs.
2. Set the IDs in `Config.GAME_PASSES.*.id` (replace the `0` placeholders).
3. Test the shop in Studio — purchases will now succeed and grant cosmetics.
4. Benefits are applied automatically by `GamePassService.applyBenefits`;
   the visual cosmetic assets are created/assigned at publish time.
