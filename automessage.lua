-- Auto Messages Script for SAPP (Halo: CE)
-- Reads messages from a text file in the //sapp folder.
-- By: Ro@dhog (C) Dec 2026 for Halo Combat Evolved and Custom Edition
api_version = "1.12.0.0"

-- === CONFIGURATION ===
local FILE_NAME = "sapp\\auto_messages.txt" -- Path relative to the Halo CE server root
local INTERVAL = 60                        -- Time in seconds between messages
local RANDOM_ORDER = false                 -- Set to true for random messages, false for sequential
local PREFIX = "[Server] "                 -- Text added before every message (leave "" for none)
-- =====================

local messages = {}
local current_index = 1

function OnScriptLoad()
    LoadMessages()
    -- Start the repeating timer (time is in milliseconds)
    if #messages > 0 then
        timer(INTERVAL * 1000, "BroadcastMessage")
        cprint("[AutoMsg] Loaded " .. #messages .. " messages. Timer set to " .. INTERVAL .. "s.", 2)
    else
        cprint("[AutoMsg] Warning: No messages loaded! Check " .. FILE_NAME, 4)
    end
end

function OnScriptUnload()
    -- Cleanup if needed
end

function LoadMessages()
    messages = {}
    local file = io.open(FILE_NAME, "r")
    
    if not file then
        -- Automatically create a template file if it doesn't exist
        cprint("[AutoMsg] " .. FILE_NAME .. " not found. Creating a default one...", 3)
        local new_file = io.open(FILE_NAME, "w")
        if new_file then
            new_file:write("Welcome to the server! Please follow the rules.\n")
            new_file:write("# Lines starting with # are ignored (comments).\n")
            new_file:write("Need help? Ask an admin or join our Discord.\n")
            new_file:close()
            -- Re-open for reading
            file = io.open(FILE_NAME, "r")
        else
            cprint("[AutoMsg] Error: Could not create " .. FILE_NAME, 4)
            return
        end
    end

    for line in file:lines() do
        -- Trim leading/trailing whitespace and Windows carriage returns (\r)
        line = line:gsub("^%s*(.-)%s*$", "%1")
        
        -- Ignore empty lines and comment lines starting with #
        if line ~= "" and line:sub(1, 1) ~= "#" then
            table.insert(messages, line)
        end
    end
    
    file:close()
end

function BroadcastMessage()
    if #messages == 0 then return false end

    local msg = ""
    if RANDOM_ORDER then
        msg = messages[rand(1, #messages + 1)]
    else
        msg = messages[current_index]
        current_index = current_index + 1
        if current_index > #messages then
            current_index = 1
        end
    end

    -- Send the message to all players
    say_all(PREFIX .. msg)
    
    -- Return true to keep the timer repeating
    return true
end