api_version = "1.12.0.0"

-- By: Ro@dhog aka Outlaw aka Mr. EH
-- CONFIGURATION
local BLOCK_COMPLETELY = false
local DAMAGE_MULTIPLIER = 0.75

-- Set to true to print hit info to the SAPP console for testing (set false once working)
local DEBUG_MODE = true

function OnScriptLoad()
    register_callback(cb['EVENT_DAMAGE_APPLICATION'], "OnDamageApplication")
end

function OnScriptUnload()
end

function OnDamageApplication(VictimIndex, CauserIndex, MetaID, Damage, HitString, Backtap)
    if CauserIndex > 0 then
        local hit = HitString and string.lower(HitString) or ""

        if DEBUG_MODE then
            cprint("Damage: " .. tostring(Damage) .. " | HitString: '" .. hit .. "' | MetaID: " .. tostring(MetaID))
        end

        if hit == "head" then
            if BLOCK_COMPLETELY then
                return false
            else
                -- Check victim's current shield (offset 0xE4 in player object)
                local player_dyn = get_dynamic_player(VictimIndex)
                if player_dyn ~= 0 then
                    local shield = read_float(player_dyn + 0xE4)
                    -- If shields are depleted (<= 0), Halo's instant-kill headshot flag will still kill
                    -- even with reduced damage unless blocked or bypassed.
                    if shield <= 0 then
                        return false -- Blocks the instant-kill when unshielded; remove if you only want shield reduction
                    end
                end

                return true, Damage * DAMAGE_MULTIPLIER
            end
        end
    end
    return true
end