--!strict
--[[
    Config.lua
    OPEN LATE: AFTER HOURS
    Centralized configuration. Single source of truth for identity, permissions,
    art direction, economy balance, and system tuning.

    NOTE: Owner UserId and Game Pass IDs below are placeholders/defaults. The
    authoritative Owner identity is OWNER_USER_ID. Game Pass IDs default to 0
    because real IDs are supplied by the Owner in the Studio place file before
    publishing. See OWNER_CONFIGURATION.md and GAMEPASS_CONFIGURATION.md.
--]]

local Config = {}

--===============================================================================
-- IDENTITY & OWNERSHIP
--===============================================================================
Config.OWNER_USER_ID = 2486653722
Config.EXPERIENCE_OWNERSHIP = "PERSONAL"
Config.ADMIN_ACCESS_MODE = "OWNER_AND_TRUSTED_STAFF"

--===============================================================================
-- STAFF ROLES
--===============================================================================
-- Ordered from least to most privileged. Permission checks compare against the
-- canonical role hierarchy so a lower role never satisfies a higher requirement.
Config.ROLE_LEVELS = {
    MODERATOR = 1,
    ADMIN = 2,
    HEAD_ADMIN = 3,
    OWNER = 4,
}

Config.ROLE_LABELS = {
    MODERATOR = "Moderator",
    ADMIN = "Admin",
    HEAD_ADMIN = "Head Admin",
    OWNER = "Owner",
}

-- STAFF_USER_IDS is intentionally empty by default. Only the Owner may
-- register additional UserIds via the Owner-only Staff Management interface.
-- Do NOT place private authorization data in replicated client-accessible code
-- beyond the public role definitions above; live staff records are stored on
-- the server (ServerStorage/StaffData) and never replicated to clients.
Config.STAFF_USER_IDS = {} -- { [userid] = "MODERATOR" | "ADMIN" | "HEAD_ADMIN" }

--===============================================================================
-- ADMINISTRATIVE COMMANDS & PERMISSIONS
--===============================================================================
-- Maps command name -> minimum required role level. Enforced server-side in
-- AdminService for every privileged action.
Config.COMMAND_PERMISSIONS = {
    startshift = Config.ROLE_LEVELS.ADMIN,
    endshift = Config.ROLE_LEVELS.ADMIN,
    pause = Config.ROLE_LEVELS.ADMIN,
    resume = Config.ROLE_LEVELS.ADMIN,
    settime = Config.ROLE_LEVELS.ADMIN,
    weather = Config.ROLE_LEVELS.ADMIN,
    blackout = Config.ROLE_LEVELS.HEAD_ADMIN,
    event = Config.ROLE_LEVELS.HEAD_ADMIN,
    spawncustomer = Config.ROLE_LEVELS.ADMIN,
    announce = Config.ROLE_LEVELS.MODERATOR,
    bring = Config.ROLE_LEVELS.ADMIN,
    kick = Config.ROLE_LEVELS.ADMIN,
    staff = Config.ROLE_LEVELS.OWNER,
    setrole = Config.ROLE_LEVELS.OWNER,
    removestaff = Config.ROLE_LEVELS.OWNER,
}

-- Anti-abuse rate limiting (seconds between repeated commands per player).
Config.COMMAND_RATE_LIMIT = 1.5

--===============================================================================
-- GAME PASS SYSTEM  (AFTER HOURS COLLECTION)
--===============================================================================
-- IDs default to 0 = placeholder. Real IDs must be set by the Owner in Studio.
-- Prices are the proposed launch prices.
Config.GAME_PASSES = {
    NIGHT_SHIFT_VIP = {
        id = 0,
        priceRobux = 249,
        title = "Night Shift VIP",
        benefits = {
            "Exclusive VIP uniform",
            "Glow-ring name tag",
            "Victory animation",
            "Cosmetic checkout effect",
        },
    },
    MIDNIGHT_EXECUTIVE = {
        id = 0,
        priceRobux = 399,
        title = "Midnight Executive",
        benefits = {
            "Executive uniform + accessory",
            "Profile frame",
            "Exclusive decoration",
            "Victory animation + checkout effect",
        },
    },
    LUCKY_EMPLOYEE = {
        id = 0,
        priceRobux = 149,
        title = "Lucky Employee",
        benefits = {
            "Lucky sash",
            "Exclusive emote",
            "Name tag",
        },
    },
}

--===============================================================================
-- ART DIRECTION  (HANDCRAFTED MIDNIGHT URBAN NOSTALGIA)
--===============================================================================
Config.COLORS = {
    midnightNavy = Color3.fromRGB(16, 24, 39),   -- #101827
    rainBlue = Color3.fromRGB(36, 59, 83),       -- #243B53
    neonCyan = Color3.fromRGB(77, 208, 225),     -- #4DD0E1
    warmAmber = Color3.fromRGB(255, 196, 107),   -- #FFC46B
    mysteryPurple = Color3.fromRGB(166, 107, 221), -- #A66BDD
    fogSilver = Color3.fromRGB(170, 180, 195),   -- #AAB4C3
}

Config.UI_THEME = {
    background = Color3.fromRGB(16, 24, 39),
    panel = Color3.fromRGB(26, 38, 58),
    accent = Color3.fromRGB(77, 208, 225),
    accentWarm = Color3.fromRGB(255, 196, 107),
    text = Color3.fromRGB(232, 238, 245),
    textMuted = Color3.fromRGB(150, 162, 178),
    danger = Color3.fromRGB(224, 90, 90),
    success = Color3.fromRGB(90, 200, 140),
    font = Enum.Font.Gotham,
    fontSize = 16,
}

--===============================================================================
-- SHIFT SYSTEM
--===============================================================================
Config.SHIFT = {
    totalDurationSeconds = 660,       -- ~11 minutes (10-12 min target)
    stages = {
        PREPARATION = { name = "Preparation", duration = 90 },
        OPERATIONS = { name = "Normal Operations", duration = 300 },
        STRANGE_HOURS = { name = "Strange Hours", duration = 150 },
        FINAL_EVENT = { name = "Final Event", duration = 90 },
        RESULTS = { name = "Shift Results", duration = 30 },
    },
    -- Order in which stages run.
    stageOrder = { "PREPARATION", "OPERATIONS", "STRANGE_HOURS", "FINAL_EVENT", "RESULTS" },
    -- Customer arrival intensity multiplier per stage (0 = none).
    customerRateMultipliers = {
        PREPARATION = 0.4,
        OPERATIONS = 1.2,
        STRANGE_HOURS = 1.0,
        FINAL_EVENT = 0.5,
        RESULTS = 0.0,
    },
}

--===============================================================================
-- ECONOMY & PROGRESSION BALANCE
--===============================================================================
Config.ECONOMY = {
    storeStartCash = 250,
    maxStoreCash = 999999,
    -- Base payout for completing a shift (scaled by player count).
    baseShiftPayout = 120,
    bonusPerAdditionalPlayer = 25,
    -- Employee XP per completed interaction job.
    xpPerInteraction = 10,
    xpPerCustomerServed = 25,
    xpPerShiftCompleted = 200,
    xpForLevel = function(level: number)
        -- Cumulative XP required to reach `level` (starts at level 1).
        return 100 * level * level
    end,
    -- Store reputation is a 0-1000 integer.
    repMin = 0,
    repMax = 1000,
    repPerGoodShift = 15,
    repPerBadShift = -25,
}

--===============================================================================
-- CUSTOMER SYSTEM
--===============================================================================
Config.CUSTOMERS = {
    -- Pool of normal customer archetypes with behavioral tuning.
    archetypes = {
        { name = "Student", patience = 45, speed = 1.1, itemsMin = 1, itemsMax = 2 },
        { name = "OfficeWorker", patience = 40, speed = 1.2, itemsMin = 2, itemsMax = 3 },
        { name = "Family", patience = 70, speed = 0.85, itemsMin = 3, itemsMax = 6 },
        { name = "RegularShopper", patience = 55, speed = 1.0, itemsMin = 2, itemsMax = 4 },
        { name = "Impatient", patience = 18, speed = 1.4, itemsMin = 1, itemsMax = 2 },
        { name = "Mysterious", patience = 90, speed = 0.7, itemsMin = 1, itemsMax = 1 },
    },
    -- Maximum live customers on a server (performance control).
    maxConcurrent = 8,
    -- Radius around the store entrance where customers spawn.
    spawnRadius = 14,
    -- Base spawn interval (seconds), scaled by shift stage multiplier and
    -- inversely by player count (more staff -> manageable pace).
    baseSpawnInterval = 9.0,
    despawnDistance = 60,
    despawnAfterSeconds = 90,
}

-- Special encounter definitions. `weight` is relative likelihood once the
-- encounter is eligible for the current shift stage.
Config.SPECIAL_ENCOUNTERS = {
    SILENT_CUSTOMER = {
        name = "The Silent Customer",
        stage = "STRANGE_HOURS",
        weight = 3,
        behavior = "Does not speak; pays with exact change; leaves an item behind.",
    },
    MIDNIGHT_SHOPPER = {
        name = "The Midnight Shopper",
        stage = "STRANGE_HOURS",
        weight = 2,
        behavior = "Arrives near shift end; buys strange quantities of one item.",
    },
    FORGOTTEN_CUSTOMER = {
        name = "The Forgotten Customer",
        stage = "FINAL_EVENT",
        weight = 3,
        behavior = "Waits motionless at the counter; leaves a story clue on departure.",
    },
    RETURNING_STRANGER = {
        name = "The Returning Stranger",
        stage = "STRANGE_HOURS",
        weight = 2,
        behavior = "Appears repeatedly across shifts; each visit drops a new clue.",
    },
    WRONG_CUSTOMER = {
        name = "The Wrong Customer",
        stage = "FINAL_EVENT",
        weight = 2,
        behavior = "Behave as if the store is a different place entirely.",
    },
}

--===============================================================================
-- RANDOM EVENTS
--===============================================================================
Config.RANDOM_EVENTS = {
    BLACKOUT = { name = "Blackout", stage = "STRANGE_HOURS", weight = 2, duration = 20 },
    MISSING_DELIVERY = { name = "Missing Delivery", stage = "OPERATIONS", weight = 3, duration = 60 },
    BROKEN_FRIDGE = { name = "Broken Refrigerator", stage = "OPERATIONS", weight = 2, duration = 45 },
    CCTV_ANOMALY = { name = "CCTV Anomaly", stage = "STRANGE_HOURS", weight = 3, duration = 30 },
    UNUSUAL_PHONE_CALL = { name = "Unusual Phone Call", stage = "STRANGE_HOURS", weight = 2, duration = 15 },
    UNEXPECTED_INSPECTION = { name = "Unexpected Inspection", stage = "OPERATIONS", weight = 1, duration = 40 },
    STRANGE_ENVIRONMENT = { name = "Strange Environment", stage = "STRANGE_HOURS", weight = 2, duration = 25 },
}

--===============================================================================
-- MYSTERY STORYLINE: THE LAST EMPLOYEE
--===============================================================================
Config.STORY = {
    id = "THE_LAST_EMPLOYEE",
    title = "The Last Employee",
    -- Collectible clue IDs. Unlocked progressively across shifts.
    clues = {
        "receipt_001",
        "note_locker",
        "recording_office",
        "alley_message",
        "hidden_room_key",
        "final_log",
    },
    -- Minimum cumulative shifts before each clue becomes eligible to spawn.
    clueUnlockShifts = {
        receipt_001 = 1,
        note_locker = 1,
        recording_office = 2,
        alley_message = 3,
        hidden_room_key = 3,
        final_log = 4,
    },
}

--===============================================================================
-- PERSISTENCE
--===============================================================================
Config.DATA = {
    storeKey = "openlate_store",
    profilePrefix = "openlate_profile_",
    autosaveInterval = 120,        -- seconds
    saveOnExit = true,
    dataVersion = 1,
    maxRetries = 3,
    retryDelay = 2,                -- seconds
}

--===============================================================================
-- PERFORMANCE
--===============================================================================
Config.PERF = {
    maxParticles = 200,
    streamingEnabled = true,
    maxAnimatedParts = 240,
    rainUpdateInterval = 0.05,
}

--===============================================================================
-- AUDIO (documented; assets pending external creation)
--===============================================================================
Config.AUDIO = {
    masterVolume = 0.8,
    sfxVolume = 0.9,
    musicVolume = 0.5,
    -- Logical sound keys mapped to asset paths in ServerStorage/Audio.
    sounds = {
        scan = "scan",
        beep = "beep",
        register = "register",
        door = "door",
        fridge = "fridge",
        footstep = "footstep",
        cook = "cook",
        notification = "notification",
        mystery = "mystery",
        rain = "rain",
        ambience = "ambience",
    },
}

--===============================================================================
-- INTERACTION TIMING (seconds)
--===============================================================================
Config.INTERACTIONS = {
    scanTime = 0.8,
    bagTime = 0.6,
    cookTime = 3.0,
    stockTime = 1.4,
    cleanTime = 2.5,
    repairTime = 4.0,
    fridgeRestockTime = 1.2,
}

--===============================================================================
-- VALIDATION HELPERS
--===============================================================================

--- Returns true if `userId` is the Owner.
function Config.isOwner(userId: number): boolean
    return userId == Config.OWNER_USER_ID
end

--- Returns the role level for a userId, or nil if not staff.
--- This reads the *live* server staff table when called with it; the static
--- Config.STAFF_USER_IDS is only the default seed.
function Config.roleLevel(userId: number, staffTable: any?): number?
    if Config.isOwner(userId) then
        return Config.ROLE_LEVELS.OWNER
    end
    if not staffTable then
        staffTable = Config.STAFF_USER_IDS
    end
    local role = staffTable[userId]
    if not role then
        return nil
    end
    return Config.ROLE_LEVELS[role]
end

--- Returns true if the userId has at least `requiredLevel` permission.
function Config.hasPermission(userId: number, requiredLevel: number, staffTable: any?): boolean
    local level = Config.roleLevel(userId, staffTable)
    return level ~= nil and level >= requiredLevel
end

return Config
