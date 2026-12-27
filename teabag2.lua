api_version = "1.12.0.0"
-- By: Ro@dhog (C) Dec-2026 Works with Halo Combat Evolved or Custom Edition
-- Rotating teabag messages (loads from sapp/tbag.txt; creates it if missing)
-- ==========================================
-- HALO CE SAPP TEABAG MESSAGE ROTATOR
-- ==========================================

-- CONFIGURATION

local REQUIRED_CROUCHES = 2
local DETECTION_RADIUS = 1.5
local COOLDOWN_SECONDS = 5
local CORPSE_LIFETIME = 10

-- File path relative to Halo server root (the //sapp folder)
local MESSAGES_FILE = "sapp/tbag.txt"

-- Set to true for random messages (avoiding immediate repeats),
-- or false to rotate sequentially in order.
local RANDOM_MESSAGES = true

-- Default messages (also written to sapp/tbag.txt if the file is missing)
-- %bagger% = Player doing the teabagging
-- %victim% = Player being teabagged
local DEFAULT_MESSAGES = {
    "%bagger% just gave %victim% a can of whoop ASS!",
    "%victim% just got a teabag delivery from %bagger%!",
    "%bagger% is giving %victim% the royal teabag treatment!",
    "%victim% has officially been TEA BAGGED by %bagger%!",
    "%bagger% is doing the victory teabag dance on %victim%'s head!",
    "%victim% should have stayed home today!",
    "%bagger% says: Enjoy the crotch view, %victim%!",
    "%victim% just received a complimentary teabag! from %bagger%",
    "%bagger% is celebrating over %victim%'s dead body!",
    "%victim% has been served HOT TEA by %bagger%!"
}

local MESSAGES = {}

-- ==========================================
-- INTERNAL VARIABLES
-- ==========================================

local players = {}
local corpses = {}

local message_index = 1
local last_message_index = nil
local tick_count = 0

local TICKS_PER_SECOND = 30
local RADIUS_SQUARED = DETECTION_RADIUS * DETECTION_RADIUS

-- ==========================================
-- FILE HELPERS & MESSAGE LOADING
-- ==========================================

local function write_default_messages_file()
    local file, err = io.open(MESSAGES_FILE, "w")
    if not file then
        cprint("[Teabag] Failed to create " .. MESSAGES_FILE .. ": " .. tostring(err), 12)
        return false
    end

    for i = 1, #DEFAULT_MESSAGES do
        file:write(DEFAULT_MESSAGES[i] .. "\n")
    end

    file:close()
    cprint("[Teabag] Created " .. MESSAGES_FILE .. " with " .. #DEFAULT_MESSAGES .. " default messages.", 10)
    return true
end

local function load_messages()
    MESSAGES = {}

    local file = io.open(MESSAGES_FILE, "r")
    if not file then
        -- File is missing: create it with defaults, then read it back
        if write_default_messages_file() then
            file = io.open(MESSAGES_FILE, "r")
        end
    end

    if file then
        for line in file:lines() do
            -- Strip Windows carriage returns and leading/trailing whitespace
            line = line:gsub("\r", ""):match("^%s*(.-)%s*$")

            -- Skip empty lines and optional comment lines
            if line ~= "" and not line:match("^#") and not line:match("^%-%-") then
                table.insert(MESSAGES, line)
            end
        end
        file:close()
    end

    if #MESSAGES == 0 then
        cprint("[Teabag] " .. MESSAGES_FILE .. " is empty; using in-memory defaults.", 12)
        for i = 1, #DEFAULT_MESSAGES do
            table.insert(MESSAGES, DEFAULT_MESSAGES[i])
        end
    else
        cprint("[Teabag] Loaded " .. #MESSAGES .. " messages from " .. MESSAGES_FILE .. ".", 10)
    end
end

-- ==========================================
-- PLAYER POSITION
-- ==========================================

local function get_position(id)
    local dyn = get_dynamic_player(id)

    if dyn == 0 then
        return nil
    end

    local x, y, z = read_vector3d(dyn + 0x5C)

    return x, y, z, dyn
end

-- ==========================================
-- CROUCH DETECTION
-- ==========================================

local function is_crouching(dyn)
    return read_bit(dyn + 0x208, 0) == 1
end

-- ==========================================
-- MESSAGE SELECTION & ANNOUNCEMENT
-- ==========================================

local function pick_message_index()
    local total = #MESSAGES

    if total <= 1 then
        return 1
    end

    if RANDOM_MESSAGES then
        local idx = math.random(total)

        -- Avoid repeating the exact same message back-to-back
        if idx == last_message_index then
            idx = (idx % total) + 1
        end

        last_message_index = idx
        return idx
    end

    local idx = message_index
    message_index = (message_index % total) + 1
    last_message_index = idx
    return idx
end

local function announce_teabag(bagger, victim)
    if #MESSAGES == 0 then
        return
    end

    local idx = pick_message_index()
    local message = MESSAGES[idx]

    message = message:gsub("%%bagger%%", function() return bagger end)
    message = message:gsub("%%victim%%", function() return victim end)

    say_all(message)
end

-- ==========================================
-- PLAYER STATE
-- ==========================================

local function reset_player(id)
    players[id] = {
        crouching = false,
        count = 0,
        target = nil,
        last_message = -COOLDOWN_SECONDS * TICKS_PER_SECOND
    }
end

-- ==========================================
-- SCRIPT LOAD
-- ==========================================

function OnScriptLoad()
    math.randomseed(os.time() + os.clock() * 1000000)
    math.random(); math.random(); math.random()

    load_messages()

    register_callback(cb.EVENT_JOIN, "OnJoin")
    register_callback(cb.EVENT_LEAVE, "OnLeave")
    register_callback(cb.EVENT_SPAWN, "OnSpawn")
    register_callback(cb.EVENT_DIE, "OnDeath")
    register_callback(cb.EVENT_TICK, "OnTick")
    register_callback(cb.EVENT_GAME_START, "OnGameStart")

    for i = 1, 16 do
        if player_present(i) then
            reset_player(i)
        end
    end
end

-- ==========================================
-- PLAYER EVENTS
-- ==========================================

function OnJoin(id)
    reset_player(id)
end

function OnLeave(id)
    players[id] = nil
    corpses[id] = nil
end

function OnSpawn(id)
    reset_player(id)
end

function OnGameStart()
    corpses = {}
    tick_count = 0
    message_index = 1
    last_message_index = nil

    -- Recreate if deleted, or reload if edited between matches
    load_messages()

    for i = 1, 16 do
        if player_present(i) then
            reset_player(i)
        end
    end
end

-- ==========================================
-- RECORD DEATH POSITION
-- ==========================================

function OnDeath(id)
    local x, y, z = get_position(id)

    if x then
        corpses[id] = {
            x = x,
            y = y,
            z = z,
            name = get_var(id, "$name"),
            expires = tick_count + CORPSE_LIFETIME * TICKS_PER_SECOND,
            claimed = false
        }
    end
end

-- ==========================================
-- MAIN DETECTION
-- ==========================================

function OnTick()
    tick_count = tick_count + 1

    -- Remove expired death locations
    for id, corpse in pairs(corpses) do
        if tick_count >= corpse.expires then
            corpses[id] = nil
        end
    end

    -- Check living players
    for id = 1, 16 do
        if player_alive(id) and players[id] then
            local state = players[id]
            local x, y, z, dyn = get_position(id)

            if x then
                local crouched = is_crouching(dyn)

                local nearest_id = nil
                local nearest_dist = RADIUS_SQUARED

                -- Find nearby death location
                for victim_id, corpse in pairs(corpses) do
                    if victim_id ~= id and not corpse.claimed then
                        local dx = x - corpse.x
                        local dy = y - corpse.y
                        local dz = z - corpse.z

                        local dist = dx * dx + dy * dy + dz * dz

                        if dist <= nearest_dist then
                            nearest_dist = dist
                            nearest_id = victim_id
                        end
                    end
                end

                -- Reset count if target changes
                if state.target ~= nearest_id then
                    state.target = nearest_id
                    state.count = 0
                end

                -- Count completed crouch presses
                if nearest_id and crouched and not state.crouching then
                    state.count = state.count + 1

                    if state.count >= REQUIRED_CROUCHES then
                        local elapsed = tick_count - state.last_message

                        if elapsed >= COOLDOWN_SECONDS * TICKS_PER_SECOND then
                            local corpse = corpses[nearest_id]

                            if corpse then
                                announce_teabag(get_var(id, "$name"), corpse.name)
                                corpse.claimed = true
                                state.last_message = tick_count
                            end
                        end

                        state.count = 0
                    end
                end

                state.crouching = crouched
            end
        elseif players[id] then
            players[id].crouching = false
            players[id].count = 0
            players[id].target = nil
        end
    end
end

function OnScriptUnload()
end