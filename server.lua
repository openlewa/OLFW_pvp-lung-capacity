local progress = {}
local playerCitizen = {}

local function charId(src)
    local citizenid = exports['nd-pvp-bridge']:GetCharId(src)
    if citizenid then
        playerCitizen[src] = citizenid
        return citizenid
    end
    return playerCitizen[src]
end

local function clampMax(value)
    value = tonumber(value) or Config.StartSeconds
    if value < Config.StartSeconds then return Config.StartSeconds end
    if value > Config.MaxSeconds then return Config.MaxSeconds end
    return math.floor(value)
end

local function maxFromDive(diveSeconds)
    local unlocked = math.floor((tonumber(diveSeconds) or 0) / Config.UnlockEverySeconds)
    return clampMax(Config.StartSeconds + unlocked)
end

local function loadRow(citizenid)
    if progress[citizenid] then return progress[citizenid] end

    local row = MySQL.single.await(
        'SELECT max_seconds, dive_seconds FROM pvp_lung_capacity WHERE citizenid = ?',
        { citizenid }
    )
    progress[citizenid] = {
        maxSeconds = clampMax(row and row.max_seconds or Config.StartSeconds),
        diveSeconds = tonumber(row and row.dive_seconds) or 0,
    }
    return progress[citizenid]
end

local function saveRow(citizenid)
    local row = progress[citizenid]
    if not row then return end

    MySQL.insert.await([[
        INSERT INTO pvp_lung_capacity (citizenid, max_seconds, dive_seconds)
        VALUES (?, ?, ?)
        ON DUPLICATE KEY UPDATE
            max_seconds = VALUES(max_seconds),
            dive_seconds = VALUES(dive_seconds)
    ]], { citizenid, row.maxSeconds, row.diveSeconds })
end

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS pvp_lung_capacity (
            citizenid VARCHAR(50) NOT NULL PRIMARY KEY,
            max_seconds INT NOT NULL DEFAULT 15,
            dive_seconds INT NOT NULL DEFAULT 0,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
    ]])
end)

local function pushCapacity(src)
    local citizenid = charId(src)
    if not citizenid then return end
    local row = loadRow(citizenid)
    TriggerClientEvent('pvp_lung:client:setCapacity', src, row.maxSeconds)
end

AddEventHandler('ND:characterLoaded', function(player)
    if not player or not player.source then return end
    pushCapacity(player.source)
end)

RegisterNetEvent('pvp_lung:server:request', function()
    pushCapacity(source)
end)

RegisterNetEvent('pvp_lung:server:addDive', function(seconds)
    local src = source
    seconds = tonumber(seconds) or 0
    if seconds <= 0 or seconds > (Config.MaxReportSeconds or 4) then return end

    local citizenid = charId(src)
    if not citizenid then return end

    local row = loadRow(citizenid)
    local previousMax = row.maxSeconds
    row.diveSeconds = row.diveSeconds + math.floor(seconds)
    row.maxSeconds = math.max(row.maxSeconds, maxFromDive(row.diveSeconds))
    saveRow(citizenid)

    if row.maxSeconds > previousMax then
        TriggerClientEvent('pvp_lung:client:setCapacity', src, row.maxSeconds)
        exports['nd-pvp-bridge']:Notify(src, ('Lungenvolumen: %d Sekunden'):format(row.maxSeconds), 'success')
    end
end)

AddEventHandler('playerDropped', function()
    local citizenid = charId(source)
    if citizenid then
        saveRow(citizenid)
        progress[citizenid] = nil
    end
    playerCitizen[source] = nil
end)

exports('GetMaxSeconds', function(src)
    local citizenid = charId(src)
    if not citizenid then return Config.StartSeconds end
    return loadRow(citizenid).maxSeconds
end)

exports('AddBonusSecond', function(src)
    local citizenid = charId(src)
    if not citizenid then return Config.StartSeconds end

    local row = loadRow(citizenid)
    if row.maxSeconds >= Config.MaxSeconds then
        return row.maxSeconds
    end

    row.maxSeconds = clampMax(row.maxSeconds + 1)
    saveRow(citizenid)
    TriggerClientEvent('pvp_lung:client:setCapacity', src, row.maxSeconds)
    exports['nd-pvp-bridge']:Notify(src, ('Lungenvolumen: %d Sekunden'):format(row.maxSeconds), 'success')
    return row.maxSeconds
end)
