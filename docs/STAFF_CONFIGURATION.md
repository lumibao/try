# STAFF_CONFIGURATION.md — OPEN LATE: AFTER HOURS

## Roles

Defined in `Config.ROLE_LEVELS` (ordered, least → most privileged):

| Role | Level | Capabilities |
|---|---|---|
| MODERATOR | 1 | Basic moderation, announcements, reporting |
| ADMIN | 2 | Selected events, player management, shift start/pause/resume, weather, spawn customer, bring, kick |
| HEAD_ADMIN | 3 | Limited event management, announcements, blackout, forced events |
| OWNER | 4 | Full control; **only** role that can manage staff |

## Initial state

```
STAFF_USER_IDS = {}
```

`Config.STAFF_USER_IDS` is empty by default. Only the **Owner** may
register additional UserIds.

## Where staff records live

`project/ServerStorage/StaffData.lua` — a ModuleScript returning
`{ [userId] = roleString }`. This is **server-only** (ServerStorage is not
replicated to clients). Live records are loaded by `StaffService` at
startup.

Example:

```lua
local StaffData = {
    [123456789] = "HEAD_ADMIN",
    [987654321] = "ADMIN",
    [555555555] = "MODERATOR",
}
return StaffData
```

## The Owner is always present

The Owner (`2486653722`) is **not** stored in `StaffData`. `StaffService`
injects the Owner at runtime (`getStaffTable` adds `t[OWNER_USER_ID] =
"OWNER"`). This guarantees the Owner role cannot be removed or demoted even
if the data file is corrupted or edited.

## Managing staff

**Owner-only.** Two paths, both server-validated:

1. **In-game** — Admin Control Center → Staff Management panel, via the
   `StaffManage` remote. The server double-checks `Config.isOwner` before
   any mutation.
2. **Direct** — edit `ServerStorage/StaffData.lua` in Studio and re-run.

Operations:

- **Add/set role** — `StaffService:setRole(actor, targetUserId, role, now)`.
  Returns false for non-Owners, invalid roles, or attempts to change the
  Owner.
- **Remove** — `StaffService:removeStaff(actor, targetUserId, now)`.
  Returns false for non-Owners or attempts to remove the Owner.
- **Review** — `StaffService:listStaff()` returns a sanitized, sorted list
  for the dashboard (no internal fields).
- **Logs** — `StaffService:getLog()` records every staff action (actor,
  action, target, time), capped at 200 entries.

## Permission enforcement

Every privileged command is checked against `Config.COMMAND_PERMISSIONS` via
`SecurityService:canRunCommand`, plus rate limiting
(`Config.COMMAND_RATE_LIMIT`). See `ARCHITECTURE.md` §7.

## Admin commands

| Command | Min role |
|---|---|
| `/startshift` `/endshift` `/pause` `/resume` `/settime` `/weather` `/spawncustomer` `/bring` `/kick` | ADMIN |
| `/blackout` `/event` | HEAD_ADMIN |
| `/announce` | MODERATOR |
| `/staff` `/setrole` `/removestaff` | OWNER |

All commands are invoked through the `AdminCommand` remote and validated
server-side. Rate limits, input validation, action logs, and confirmation
flows are implemented in `AdminService`.
