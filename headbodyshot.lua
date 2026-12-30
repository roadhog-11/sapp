api_version = "1.12.0.0"

--[[
    Headshot, Body Shot & Camouflage Damage Modifiers

    By: Ro@dhog
    (C) December 2026

    Halo Combat Evolved PC / Custom Edition
    SAPP Lua Script

    Combines headshot/bodyshot damage modification
    with active camouflage damage protection.

    All damage calculations are handled through
    one EVENT_DAMAGE_APPLICATION callback.
]]

-- ==========================================
-- CONFIGURATION
-- ==========================================

-- Headshot damage multiplier
-- 1.00 = Normal damage
-- 0.75 = 75% damage
-- 0.50 = 50% damage
-- 0.25 = 25% damage
-- 0.00 = No damage

local HEADSHOT_MULTIPLIER = 1.00

-- Body shot damage multiplier

local BODYSHOT_MULTIPLIER = 1.00

-- ==========================================
-- CAMOUFLAGE PROTECTION
-- ==========================================

local CAMO_PROTECTION = true

-- Percentage of normal damage received
-- while camouflage is active.
--
-- 0   = No damage
-- 25  = 25% damage
-- 50  = Half damage
-- 75  = 75% damage
-- 100 = Normal damage

local CAMO_DAMAGE_PERCENT = 35

-- Camouflage memory settings

local CAMO_OFFSET = 0x37C
local CAMO_THRESHOLD = 0.05

-- ==========================================
-- DEBUGGING
-- ==========================================

local DEBUG_MODE = false

-- ==========================================
-- CALLBACKS
-- ==========================================

function OnScriptLoad()

    register_callback(
        cb["EVENT_DAMAGE_APPLICATION"],
        "OnDamageApplication"
    )

end

function OnScriptUnload()
end

-- ==========================================
-- PLAYER VALIDATION
-- ==========================================

local function IsPlayerValid(player_index)

    local idx = tonumber(player_index)

    if not idx then
        return false
    end

    if idx < 1 or idx > 16 then
        return false
    end

    if not player_present(idx) then
        return false
    end

    return true

end

-- ==========================================
-- CAMOUFLAGE DETECTION
-- ==========================================

local function IsCamoActive(player_index)

    local idx = tonumber(player_index)

    if not IsPlayerValid(idx) then
        return false
    end

    local dyn = get_dynamic_player(idx)

    if not dyn or dyn == 0 then
        return false
    end

    local ok, camo_value = pcall(
        read_float,
        dyn + CAMO_OFFSET
    )

    if not ok or type(camo_value) ~= "number" then
        return false
    end

    -- Reject invalid values

    if camo_value ~= camo_value
        or camo_value < 0
        or camo_value > 1.5 then

        return false

    end

    return camo_value > CAMO_THRESHOLD

end

-- ==========================================
-- DAMAGE HANDLING
-- ==========================================

function OnDamageApplication(
    VictimIndex,
    CauserIndex,
    MetaID,
    Damage,
    HitString,
    Backtap
)

    local original_damage = tonumber(Damage)

    if not original_damage then
        return true
    end

    local victim = tonumber(VictimIndex)

    if not IsPlayerValid(victim) then
        return true
    end

    local multiplier = 1.00

    local hit = HitString and
        string.lower(tostring(HitString)) or ""

    -- ======================================
    -- HEADSHOT / BODYSHOT MODIFIERS
    -- ======================================

    local causer = tonumber(CauserIndex)

    if causer and causer > 0 then

        if hit == "head" then

            multiplier = HEADSHOT_MULTIPLIER

        elseif hit == "body" then

            multiplier = BODYSHOT_MULTIPLIER

        end

    end

    -- ======================================
    -- CAMOUFLAGE PROTECTION
    -- ======================================

    local camo_active = false

    if CAMO_PROTECTION then

        camo_active = IsCamoActive(victim)

        if camo_active then

            local percent = tonumber(
                CAMO_DAMAGE_PERCENT
            ) or 100

            percent = math.max(
                0,
                math.min(100, percent)
            )

            multiplier = multiplier * (percent / 100)

        end

    end

    -- ======================================
    -- FINAL DAMAGE CALCULATION
    -- ======================================

    local modified_damage =
        original_damage * multiplier

    -- ======================================
    -- DEBUG OUTPUT
    -- ======================================

    if DEBUG_MODE then

        cprint(string.format(
            "[DAMAGE] Victim: %d | Hit: %s | Camo: %s",
            victim,
            hit,
            tostring(camo_active)
        ))

        cprint(string.format(
            "[DAMAGE] Original: %.6f | Modified: %.6f | Multiplier: %.2f",
            original_damage,
            modified_damage,
            multiplier
        ))

    end

    -- Block damage completely

    if multiplier <= 0 then
        return false
    end

    -- Apply modified damage

    if multiplier ~= 1.00 then
        return true, modified_damage
    end

    -- Normal damage

    return true

end