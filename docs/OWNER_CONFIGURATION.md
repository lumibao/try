# OWNER_CONFIGURATION.md — OPEN LATE: AFTER HOURS

## Authoritative Owner identity

```
OWNER_USER_ID = 2486653722
```

Defined in `project/ReplicatedStorage/Config/Config.lua`. This numeric
UserId is the **authoritative Owner identity**. It is checked everywhere
privilege matters.

## Ownership model

```
EXPERIENCE_OWNERSHIP = "PERSONAL"
ADMIN_ACCESS_MODE    = "OWNER_AND_TRUSTED_STAFF"
```

- The experience is a **personal** place owned by UserId `2486653722`.
- Admin access is limited to the **Owner and explicitly registered
  trusted staff**.
- **No passwords, cookies, tokens, or credentials** are used. Authorization
  is by UserId only.

## Owner privileges

The Owner:
- Always holds the **OWNER** role (highest level, `4`).
- Cannot be removed or demoted — enforced in `StaffService.setRole` /
  `removeStaff` and `Config.roleLevel`.
- Is the **only** actor who can manage staff (add/remove/change roles).
- Has full access to every admin command.

## Verification

Owner status is verified **on the server** in every privileged path:

- `Config.isOwner(userId)` — the canonical check.
- `SecurityService:isOwner` / `getLevel` — wraps it for command checks.
- `StaffService:getRole` — returns "OWNER" for the Owner regardless of
  stored records.
- `AdminService` — staff-management commands require OWNER level.
- `GameManager` `StaffManage` remote handler — double-checks
  `Config.isOwner(player.UserId)` before any mutation.

## No impersonation

- Other administrators (Head Admin / Admin / Moderator) **cannot** replace,
  demote, or impersonate the Owner. The Owner role is immutable.
- Client-side messages never grant or change Owner status; only the
  server-side UserId check does.

## What the Owner must do before publishing

1. Set the **real Game Pass IDs** in `Config.GAME_PASSES` (currently `0`
   placeholders). See `GAMEPASS_CONFIGURATION.md`.
2. Register any **trusted staff** in `ServerStorage/StaffData.lua`. See
   `STAFF_CONFIGURATION.md`.
3. (Optional) Create/upload animation and audio assets. See the manifests.
4. Test in Studio, then publish the place and configure Game Passes in the
   Roblox Creator Dashboard.
