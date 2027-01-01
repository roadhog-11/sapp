-- Anti-Cheater Ammo Punishment By: Ro@dhog (C) Dec 2026 works with sapp halo Combat Evolved and Custom Edition
-- Halo CE / SAPP 10.2.1
api_version = "1.12.0.0"

local CONFIG = {
    ADMIN_LEVEL = 4,
    CHECK_INTERVAL = 3, -- ticks
    MESSAGE = ""
}

local restricted = {}
local ticks = 0

function OnScriptLoad()
    register_callback(cb.EVENT_COMMAND, "OnCommand")
    register_callback(cb.EVENT_TICK, "OnTick")
    register_callback(cb.EVENT_LEAVE, "OnLeave")
    register_callback(cb.EVENT_GAME_START, "OnGameStart")
end

function OnScriptUnload()
end

local function RemoveAmmo(player)
    if not player_present(player) or not player_alive(player) then
        return
    end

    local biped = get_dynamic_player(player)

    if not biped or biped == 0 then
        return
    end

    -- Check all four weapon slots.
    for slot = 0, 3 do
        local weapon_id = read_dword(biped + 0x2F8 + slot * 4)

        if weapon_id ~= 0xFFFFFFFF then
            local weapon = get_object_memory(weapon_id)

            if weapon and weapon ~= 0 then

                -- Empty reserve ammunition.
                write_word(weapon + 0x2B6, 0)

                -- Empty loaded magazine.
                write_word(weapon + 0x2B8, 0)

                -- Synchronize ammunition.
                update_ammo(weapon_id)
            end
        end
    end
end

function OnTick()
    ticks = ticks + 1

    if ticks < CONFIG.CHECK_INTERVAL then
        return
    end

    ticks = 0

    for player = 1, 16 do
        if restricted[player] then
            RemoveAmmo(player)
        end
    end
end

function OnCommand(player, command, environment)
    local args = {}

    for word in command:lower():gmatch("%S+") do
        args[#args + 1] = word
    end

    local cmd = args[1]

    if cmd ~= "noammo"
        and cmd ~= "ammooff"
        and cmd ~= "ammoon" then
        return true
    end

    -- Console is allowed; players need admin privileges.
    if player ~= 0 then
        local level = tonumber(get_var(player, "$lvl")) or -1

        if level < CONFIG.ADMIN_LEVEL then
            rprint(player, "Permission denied.")
            return false
        end
    end

    local target = tonumber(args[2])

    if not target
        or target < 1
        or target > 16
        or target ~= math.floor(target)
        or not player_present(target) then

        if player == 0 then
            cprint("Usage: noammo <player> | ammoon <player>")
        else
            rprint(player, "Usage: noammo <player> | ammoon <player>")
        end

        return false
    end

    if cmd == "ammoon" then
        restricted[target] = nil

        say(target, "Your ammunition restriction has been removed.")

        if player == 0 then
            cprint("Ammo restriction removed from player " .. target)
        else
            rprint(player, "Ammo restriction removed from player " .. target)
        end
    else
        restricted[target] = true

        RemoveAmmo(target)

        say(target, CONFIG.MESSAGE)

        if player == 0 then
            cprint("Ammo disabled for player " .. target)
        else
            rprint(player, "Ammo disabled for player " .. target)
        end
    end

    return false
end

function OnLeave(player)
    restricted[player] = nil
end

function OnGameStart()
    ticks = 0
end
