api_version = "1.11.0.0"
-- camo_invincible - By: Ro@dhog (C) Dec 2026 works with sapp halo Combat Evolved and Custom Edition
-- Gives configurable camo protection against the players that kill camo players at far distances.
-- This has always been a pet peeve of mine, I made this script to thwart one aspect of cheating.
-- this version is no longer supported, use headbodyshot.lua instead.
-- ==========================================
-- CONFIGURATION
-- ==========================================

local CAMO_PROTECTION = true

-- Percentage of normal damage received while camouflaged
-- 0   = No damage
-- 25  = 25% damage
-- 50  = Half damage
-- 75  = 75% damage
-- 100 = Normal damage

local CAMO_DAMAGE_PERCENT = 50

local DEBUG = false

local CAMO_OFFSET = 0x37C
local CAMO_THRESHOLD = 0.05

-- Optional tracking of SAPP camo grants
local camo_until = {}

-- ==========================================
-- CALLBACKS
-- ==========================================

function OnScriptLoad()

    register_callback(cb["EVENT_DAMAGE_APPLICATION"], "OnDamageApplication")
    register_callback(cb["EVENT_GAME_START"], "OnGameStart")
    register_callback(cb["EVENT_SPAWN"], "OnSpawn")
    register_callback(cb["EVENT_DIE"], "OnDie")
    register_callback(cb["EVENT_LEAVE"], "OnLeave")

end

function OnScriptUnload()

    unregister_callback(cb["EVENT_DAMAGE_APPLICATION"])
    unregister_callback(cb["EVENT_GAME_START"])
    unregister_callback(cb["EVENT_SPAWN"])
    unregister_callback(cb["EVENT_DIE"])
    unregister_callback(cb["EVENT_LEAVE"])

end

function OnGameStart()
    camo_until = {}
end

function OnSpawn(player_index)
    camo_until[tonumber(player_index)] = nil
end

function OnDie(player_index)
    camo_until[tonumber(player_index)] = nil
end

function OnLeave(player_index)
    camo_until[tonumber(player_index)] = nil
end

-- ==========================================
-- PLAYER VALIDATION
-- ==========================================

local function is_player_valid(player_index)

    local idx = tonumber(player_index)

    if not idx then
        return false
    end

    if player_present and not player_present(idx) then
        return false
    end

    return true

end

-- ==========================================
-- CAMOUFLAGE DETECTION
-- ==========================================

local function is_camo_active(player_index)

    local idx = tonumber(player_index)

    if not is_player_valid(idx) then
        return false, "invalid"
    end

    local dyn = get_dynamic_player(idx)

    if not dyn or dyn == 0 then
        return false, "no_dyn"
    end

    -- Check tracked camouflage grants
    local expiry = camo_until[idx]

    if expiry then

        if os.clock() < expiry then
            return true, "sapp_timer"
        else
            camo_until[idx] = nil
        end

    end

    -- Read camouflage value
    local ok, camo_val = pcall(read_float, dyn + CAMO_OFFSET)

    if ok and type(camo_val) == "number" then

        if camo_val ~= camo_val
            or camo_val < 0
            or camo_val > 1.5 then

            return false, "nan_or_oob"

        end

        if camo_val > CAMO_THRESHOLD then

            return true, string.format("camo=%.2f", camo_val)

        end

        return false, string.format("camo=%.2f", camo_val)

    end

    return false, "read_fail"

end

-- ==========================================
-- DAMAGE HANDLING
-- ==========================================

function OnDamageApplication(victim_index, causer_index, meta_id, damage, hit_string, backtap)

    -- Protection disabled: normal damage
    if not CAMO_PROTECTION then
        return true
    end

    -- 100% damage means no protection
    if CAMO_DAMAGE_PERCENT >= 100 then
        return true
    end

    local victim = tonumber(victim_index)

    if not victim then
        return true
    end

    local active, reason = is_camo_active(victim)

    if not active then
        return true
    end

    -- Calculate damage multiplier
    local percent = math.max(0, math.min(100, CAMO_DAMAGE_PERCENT))
    local multiplier = percent / 100

    local original_damage = tonumber(damage)

    if not original_damage then
        return true
    end

    -- Complete invincibility
    if multiplier == 0 then

        if DEBUG then
            cprint("[camo] Damage blocked for player " .. victim)
        end

        return false

    end

    -- Apply configured damage percentage
    local new_damage = original_damage * multiplier

    if DEBUG then

        cprint(string.format(
            "[camo] Player %d | %s | Original: %.4f | Modified: %.4f | Damage: %d%%",
            victim,
            tostring(reason),
            original_damage,
            new_damage,
            percent
        ))

    end

    -- Apply modified damage
    return true, new_damage

end
