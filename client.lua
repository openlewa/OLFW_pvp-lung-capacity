local maxSeconds = Config.StartSeconds
local pendingDive = 0.0
local lastTick = GetGameTimer()

local function applyCapacity(seconds)
    maxSeconds = tonumber(seconds) or Config.StartSeconds
    SetPedMaxTimeUnderwater(PlayerPedId(), maxSeconds + 0.0)
end

local function drawHud(remaining)
    SetTextFont(4)
    SetTextScale(0.38, 0.38)
    SetTextColour(180, 220, 255, 230)
    SetTextCentre(true)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(('Lungenvolumen~n~Luft: %.0f / %d Sekunden'):format(remaining, maxSeconds))
    EndTextCommandDisplayText(0.5, 0.86)
end

RegisterNetEvent('pvp_lung:client:setCapacity', function(seconds)
    applyCapacity(seconds)
end)

CreateThread(function()
    Wait(1500)
    TriggerServerEvent('pvp_lung:server:request')
    applyCapacity(maxSeconds)

    while true do
        local ped = PlayerPedId()
        local now = GetGameTimer()
        local dt = math.max(0.0, (now - lastTick) / 1000.0)
        lastTick = now

        if IsPedSwimmingUnderWater(ped) and not IsEntityDead(ped) then
            applyCapacity(maxSeconds)
            local remaining = GetPlayerUnderwaterTimeRemaining(PlayerId())
            if remaining < 0.0 then remaining = 0.0 end
            drawHud(remaining)

            pendingDive = pendingDive + dt
            if pendingDive >= (Config.ReportSeconds or 2) then
                local reported = math.min(math.floor(pendingDive), Config.MaxReportSeconds or 4)
                TriggerServerEvent('pvp_lung:server:addDive', reported)
                pendingDive = pendingDive - reported
            end
            Wait(0)
        else
            Wait(250)
        end
    end
end)
