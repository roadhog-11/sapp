api_version = "1.12.0.0"

-- ===== Configuration =====
local CONFIG = {
    -- Sent to each player after they join. %s is replaced with their name.
    welcomeMessages = {
        "Welcome to the server, %s!",
        "Type !help to see available commands."
    },
    -- Delay (ms) before welcome messages are sent, so the player can finish loading.
    welcomeDelay = 5000,
    -- Interval (ms) between rotating announcements.
    announcementInterval = 180000,
    announcements = {
        "Please keep chat respectful.",
        "Report cheaters or problems to an admin.",
        "Have fun and good luck!"
    },
    gameStartMessage = "New game starting. Good luck and have fun!",
    helpMessages = {
        "Available commands:",
        "!help - Shows this list.",
        "!rules - Shows the server rules."
    },
    rules = {
        "Server rules:",
        "1. No cheating or exploiting.",
        "2. No harassment or hate speech.",
        "3. Listen to admins."
    }
}

local announcementIndex = 1

function OnScriptLoad()
    register_callback(cb['EVENT_JOIN'], "OnPlayerJoin")
    register_callback(cb['EVENT_GAME_START'], "OnGameStart")
    register_callback(cb['EVENT_CHAT'], "OnChat")

    timer(CONFIG.announcementInterval, "RotateAnnouncements")
    cprint("[Messages] Server message script loaded.")
end

function OnScriptUnload()
    -- Nothing to clean up.
end

-- Called when a player joins. Schedules the welcome messages.
function OnPlayerJoin(PlayerIndex)
    timer(CONFIG.welcomeDelay, "SendWelcome", PlayerIndex)
end

-- Delayed welcome. Returning false stops the timer from repeating.
function SendWelcome(PlayerIndex)
    if player_present(PlayerIndex) then
        local name = get_var(PlayerIndex, "$name")
        for _, msg in ipairs(CONFIG.welcomeMessages) do
            say(PlayerIndex, string.format(msg, name))
        end
    end
    return false
end

-- Sends a new game message to everyone.
function OnGameStart()
    say_all(CONFIG.gameStartMessage)
end

-- Rotates through the announcements. Returning true keeps the timer running.
function RotateAnnouncements()
    if #CONFIG.announcements > 0 then
        say_all("[Announcement] " .. CONFIG.announcements[announcementIndex])
        announcementIndex = announcementIndex + 1
        if announcementIndex > #CONFIG.announcements then
            announcementIndex = 1
        end
    end
    return true
end

-- Handles chat commands. Returning false blocks the command text from showing in chat.
function OnChat(PlayerIndex, Message, Type)
    local msg = string.lower(Message)

    if msg == "!help" then
        for _, line in ipairs(CONFIG.helpMessages) do
            say(PlayerIndex, line)
        end
        return false
    elseif msg == "!rules" then
        for _, line in ipairs(CONFIG.rules) do
            say(PlayerIndex, line)
        end
        return false
    end

    return true
end
