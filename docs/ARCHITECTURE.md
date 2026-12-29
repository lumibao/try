# ARCHITECTURE.md — OPEN LATE: AFTER HOURS

## 1. Design principles

1. **Server-authoritative.** Every gameplay-affecting action is validated
   on the server. Clients request; servers decide. No client message grants
   currency, XP, permissions, or ownership.
2. **Pure-logic modules.** State machines, economy, events, and story are
   written with zero Roblox-service calls so they are deterministic and
   unit-testable in the standalone Luau harness. Service scripts are thin
   adapters that drive these modules and handle the network.
3. **Single responsibility.** Each service owns one domain (shift, customers,
   economy, events, staff, passes, persistence, admin, security, world).
4. **No circular dependencies.** Config and Util have no dependencies.
   Modules depend on Config/Util. Services depend on modules + Security.
   GameManager depends on all services. The dependency graph is acyclic.
5. **Private data stays server-side.** Staff records and the Owner identity
   live only on the server (`ServerStorage`). Clients receive only
   sanitized, read-only views for the dashboard.

## 2. Instance hierarchy

```
ReplicatedStorage
├── Config/Config.lua          Single source of truth (identity, art, balance)
├── Shared/Util.lua            Pure utilities
├── Modules/                   Pure-logic systems (replicated, read-only for clients)
│   ├── ShiftStateMachine.lua
│   ├── InteractionSystem.lua
│   ├── CustomerStateMachine.lua
│   ├── EconomySystem.lua
│   ├── EventManager.lua
│   ├── StoryProgression.lua
│   └── GuiBuilder.lua
└── Remotes/Remotes.lua        Remote declarations

ServerScriptService
├── RemoteRegistry.lua         Creates remotes idempotently; returns name->remote
├── SecurityService.lua        Permissions, rate limits, input validation
├── StaffService.lua           Staff records (Owner-only mutation)
├── AdminService.lua           Admin command dispatch
├── PlayerDataService.lua      DataStore persistence + versioning + validation
├── EconomyService.lua         Store economy + player progression
├── GamePassService.lua        MarketplaceService + server-side ownership
├── ShiftService.lua           Shift lifecycle (drives ShiftStateMachine)
├── EventService.lua           Random events + special encounters
├── CustomerService.lua        NPC AI framework (drives CustomerStateMachine)
├── EnvironmentBuilder.lua     Procedural 3D world
├── BuildEnvironment.lua       Script: builds world at startup
└── GameManager.lua            Script: wires services, remotes, game loop

ServerStorage
└── StaffData.lua              Persisted staff records (server-only)

StarterPlayer/StarterPlayerScripts
├── PlayerController.lua       Movement + third-person camera
└── InteractionController.lua  Interaction prompts + job requests

StarterGui
├── MainGui.lua                HUD + screens + profile wiring
├── AdminGui.lua               Admin control center
├── ShopGui.lua                Game Pass shop
└── SettingsGui.lua            Settings
```

## 3. Dependency graph

```
Config, Util  (no deps)
   │
   ▼
Modules (ShiftStateMachine, InteractionSystem, CustomerStateMachine,
         EconomySystem, EventManager, StoryProgression, GuiBuilder)
   │
   ▼
SecurityService ──► StaffService
   │
   ▼
PlayerDataService ──► EconomyService
                      GamePassService
                      ShiftService ──► (ShiftStateMachine)
                      EventService ──► (EventManager)
                      CustomerService ──► (CustomerStateMachine)
                      AdminService ──► (SecurityService)
   │
   ▼
GameManager (Script) — wires all services + remotes + loop
   │
   ▼
EnvironmentBuilder (Script: BuildEnvironment) — builds world
```

## 4. Server vs client responsibilities

### Server
- Owns shift state, customer AI, economy, events, story progression.
- Validates every remote invocation (permissions, rate limits, input types).
- Verifies Game Pass ownership via `MarketplaceService` + `UserRecords`.
- Persists profiles and store data via `DataStoreService`.
- Spawns and advances NPCs; broadcasts spawn/despawn/state to clients.
- Builds the 3D world via `EnvironmentBuilder`.

### Client
- Reads input, drives the character and third-person camera.
- Detects nearby interactables and shows prompts.
- Renders NPCs and plays their local animations.
- Displays HUD, menus, shop, settings, admin dashboard.
- Sends requests to the server; never authorizes anything itself.

## 5. Remote communication

All remotes are declared in `Remotes.lua` and created by `RemoteRegistry`.
Gameplay-affecting remotes are invoked client→server and handled with
server-side validation.

| Remote | Direction | Purpose |
|---|---|---|
| `ShiftStateChanged` | S→C | Broadcast shift stage/state |
| `RequestStartShift` | C→S | Request to start the shift |
| `InteractionRequest` | C↔S | Start/complete a job (server grants XP) |
| `RequestShiftSnapshot` | C↔S | HUD fetches shift snapshot |
| `SpawnCustomer` / `RemoveCustomer` | S→C | NPC visual lifecycle |
| `RequestServeCustomer` | C↔S | Complete a customer transaction |
| `TriggerEvent` | S→C | Random event / env effect broadcast |
| `EconomyRequest` | C↔S | Store economy queries |
| `PurchasePass` | C↔S | Game Pass purchase (server-verified) |
| `RequestProfile` | C↔S | Profile + permissions snapshot |
| `ProgressReport` | C→S | XP / settings progress |
| `AdminCommand` | C↔S | Privileged commands (validated) |
| `StaffManage` | C↔S | Owner-only staff management |
| `Announcement` | S→C | Server announcements |
| `TeleportRequest` | C↔S | Admin "bring" |
| `NPCStateSync` | S→C | NPC served/state sync |
| `CCTVAnomaly` | S→C | CCTV anomaly broadcast |

## 6. Data persistence

`PlayerDataService` wraps `DataStoreService` with:
- **Versioning** (`Config.DATA.dataVersion`) stamped on every save.
- **Validation** on load: unknown fields dropped, bad types coerced, ranges
  clamped. Protects against corrupted or tampered data.
- **Retry handling** (`maxRetries`, `retryDelay`).
- **Autosaving** every `autosaveInterval` seconds + save-on-exit.
- **Two stores:** per-player profiles (`profilePrefix + userId`) and a
  shared store economy (`storeKey`).

## 7. Security model

- **Owner** (`2486653722`) is immutable — always OWNER level, cannot be
  removed or demoted. Enforced in `StaffService` and `Config`.
- **Staff** records live only on the server; clients get a sanitized list.
- **Command permissions** (`Config.COMMAND_PERMISSIONS`) map each command to
  a minimum role; `SecurityService.canRunCommand` enforces it.
- **Rate limiting** per user+command (`COMMAND_RATE_LIMIT`).
- **Input validation** (`SecurityService.validateNumber/String/Role`) for all
  privileged inputs.
- **Game Pass ownership** verified server-side before any benefit is granted.
- **Economy** mutations only via `EconomyService` methods, never from client
  state.

## 8. Game loop

`GameManager._tick(dt)` (on `RunService.Heartbeat`) advances:
1. `ShiftService.tick(dt)` — shift stage timing.
2. `EventService.tick(dt)` — active event expiry + cooldowns.
3. `CustomerService.tick(dt)` — NPC state machines + spawn pacing.

Shift stage transitions and event activate/expire fire listeners that
broadcast to clients. Shift completion grants XP to all players and
computes the payout via `EconomyService`.
