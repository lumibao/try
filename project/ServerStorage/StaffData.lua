--!strict
--[[
    StaffData.lua (ModuleScript)
    Persisted staff records. Lives in ServerStorage (server-only, never
    replicated to clients). The Owner (2486653722) is always OWNER and is
    NOT stored here — StaffService injects the Owner at runtime, so the
    Owner role cannot be removed or demoted even if this file is corrupted.

    Format: { [userId] = roleString }

    The Owner edits this file in Studio to register trusted staff before
    granting them access. Initially empty per the project spec.
--]]

local StaffData = {
    -- Example (commented out): register a Head Admin.
    -- [123456789] = "HEAD_ADMIN",
    -- [987654321] = "ADMIN",
    -- [555555555] = "MODERATOR",
}

return StaffData
