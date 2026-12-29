# OPEN LATE: AFTER HOURS

**Tagline:** YOUR SHIFT IS NEVER NORMAL.

A cooperative, multiplayer Roblox convenience-store simulation with light
mystery and atmospheric horror. Players work the night shift together,
serving customers and managing the store, while strange events and clues
reveal the establishment's mysterious history — **THE LAST EMPLOYEE**.

- **Genre:** Cooperative simulation / convenience-store management / mystery / light horror / multiplayer RP
- **Server capacity:** 1–6 players
- **Camera:** Third-person
- **Art direction:** *Handcrafted Midnight Urban Nostalgia*

---

## What is in this repository

This is a **complete, organized Roblox source project** (Rojo-style tree)
with real, runnable Luau scripts for every system, plus a test harness that
actually executes the pure-logic modules outside of Studio.

```
project/
├── ReplicatedStorage/        # Shared, replicated to all clients
│   ├── Config/Config.lua     # Central config: owner, staff, passes, art, balance
│   ├── Shared/Util.lua       # Pure-logic utilities (tested)
│   ├── Modules/              # Pure-logic systems (tested)
│   │   ├── ShiftStateMachine.lua
│   │   ├── InteractionSystem.lua
│   │   ├── CustomerStateMachine.lua
│   │   ├── EconomySystem.lua
│   │   ├── EventManager.lua
│   │   ├── StoryProgression.lua
│   │   └── GuiBuilder.lua
│   └── Remotes/Remotes.lua   # Remote declarations
├── ServerScriptService/      # Server-authoritative services
│   ├── RemoteRegistry.lua    # Idempotent remote creation
│   ├── SecurityService.lua   # Permissions, rate limits, validation
│   ├── StaffService.lua      # Owner-only staff records
│   ├── AdminService.lua      # Admin command dispatch
│   ├── PlayerDataService.lua # DataStore persistence + versioning
│   ├── EconomyService.lua    # Store economy + progression
│   ├── GamePassService.lua   # MarketplaceService purchases + ownership
│   ├── ShiftService.lua      # Shift lifecycle
│   ├── EventService.lua      # Random events + special encounters
│   ├── CustomerService.lua   # NPC AI framework
│   ├── EnvironmentBuilder.lua # Procedural 3D world builder
│   ├── BuildEnvironment.lua  # Script: runs the builder at startup
│   └── GameManager.lua       # Script: wires everything, game loop
├── ServerStorage/
│   └── StaffData.lua         # Persisted staff records (server-only)
├── StarterPlayer/StarterPlayerScripts/
│   ├── PlayerController.lua  # Movement + third-person camera
│   └── InteractionController.lua # Interaction prompts + jobs
└── StarterGui/
    ├── MainGui.lua           # HUD + screens wiring
    ├── AdminGui.lua          # Admin control center
    ├── ShopGui.lua           # Game Pass shop
    └── SettingsGui.lua       # Settings

tools/
├── check.sh                  # Syntax-check all .lua (luau-compile)
├── luatest.py                # Run Luau modules in a mock-Roblox harness
├── mock_roblox/MockRoblox.lua # Roblox API stubs for testing
└── test/                     # Unit test suites

docs/                         # Design + manifests + configuration docs
project.toml                  # Rojo sync file
```

---

## How to get this into Roblox Studio

### Option A — Rojo (recommended for live sync)

1. Install [Rojo](https://rojo.space/).
2. In this repo, run:
   ```bash
   rojo serve
   ```
3. In Roblox Studio, open the **Command Bar** and run:
   ```
   rojo connect
   ```
   Studio builds a `ReplicatedStorage`, `ServerScriptService`, etc. from the
   `project/` tree. Edits sync live.
4. Alternatively, build a place file:
   ```bash
   rojo build place.rbxlx
   ```
   then open it in Studio.

### Option B — Manual assembly (no Rojo)

Mirror the folder tree into Studio's instance hierarchy:

| Folder | Studio container |
|---|---|
| `project/ReplicatedStorage` | `ReplicatedStorage` |
| `project/ServerScriptService` | `ServerScriptService` |
| `project/ServerStorage` | `ServerStorage` |
| `project/StarterPlayer` | `StarterPlayer` |
| `project/StarterGui` | `StarterGui` |

- Files named `*.lua` become **ModuleScripts**; files you intend as entry
  points (`GameManager.lua`, `BuildEnvironment.lua`) become **Scripts**;
  `StarterPlayerScripts/*.lua` and `StarterGui/*.lua` become **LocalScripts**.
- The **BuildEnvironment** Script and **GameManager** Script both run on
  server start. The world is built automatically.

---

## Owner & configuration

- **Owner UserId:** `2486653722` (authoritative, set in `Config.lua`)
- **Game Pass IDs:** placeholder `0` — set real IDs in `Config.lua` before
  publishing (see `GAMEPASS_CONFIGURATION.md`).
- **Staff:** initially empty. The Owner registers staff in
  `ServerStorage/StaffData.lua` (see `STAFF_CONFIGURATION.md`).

---

## Testing

The pure-logic systems are unit-tested **without Roblox Studio** using a
self-built Luau compiler and a mock-Roblox harness:

```bash
tools/check.sh                 # syntax-check every .lua file
bash tools/test/run_all.sh     # run all unit test suites
```

See `docs/TESTING.md` for the full results and what is covered.

---

## Status

See `docs/BUILD_STATUS.md` for the milestone tracker and the explicit
breakdown of what is **implemented & tested**, **implemented but not
runtime-tested**, and **pending external assets/account configuration**.

> **Important:** This environment has no Roblox Studio, so the project is
> delivered as complete editable source + exact assembly instructions. No
> `.rbxlx` place file was runtime-tested here. Runtime testing in Studio is
> the final gate before publishing.
