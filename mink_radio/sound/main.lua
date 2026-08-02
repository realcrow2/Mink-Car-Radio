globalOptionsCache = {}
soundInfo = soundInfo or {}
localVolumeMax = 100
isPlayerCloseToMusic = false
disableMusic = false
soundMaxTimestampTemp = {}
KilledTimersForNUI = false

-- Temporary "fix" so the main browser doesnt crash but instead of only the isolated one
-- This is temporary fix for https://github.com/Xogy/xsound/issues/70#issuecomment-3568264013
GlobalSoundDui = nil
local pingCount = 6
local MAX_PING = 6
local haveCrashed = false
local DUI_URL = ('nui://%s/html/index2.html'):format(GetCurrentResourceName())

function GetPlayerSpeed()
    local ped = PlayerPedId()
    local vel = GetEntityVelocity(ped)
    return math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z) * 3.6
end

function ShowNotification(msg, style)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(tostring(msg or ''))
    EndTextCommandThefeedPostTicker(false, false)

    SendNUIMessage({
        type = 'notif',
        msg = msg,
        style = style or 'info',
    })
end

local function safeCreateDui()
    local ok, dui = pcall(CreateDui, DUI_URL, 1920, 1080)
    if not ok or not dui then
        print('^1[mink_radio]^7 Failed to create sound DUI:', tostring(dui))
        return nil
    end
    if CreateDuiText then
        pcall(CreateDuiText, dui)
    end
    return dui
end

CreateThread(function()
    Wait(1000)
    GlobalSoundDui = safeCreateDui()

    while true do
        Wait(2100)
        pingCount = pingCount - 1
        if pingCount == 0 then
            pingCount = MAX_PING

            if not haveCrashed then
                for k, v in pairs(soundInfo or {}) do
                    v.wasSilented = false
                    if DestroySilent then
                        DestroySilent(v.id)
                    end
                end
            end
            haveCrashed = true

            if GlobalSoundDui then
                pcall(DestroyDui, GlobalSoundDui)
                GlobalSoundDui = nil
            end

            Wait(1000)
            GlobalSoundDui = safeCreateDui()
        end
    end
end)

RegisterNUICallback("ping", function(data, cb)
    if pingCount ~= MAX_PING then
        pingCount = pingCount + 1
    end

    if cb then
        cb(true)
    end
end)

RegisterNUICallback("sound_init", function(data, cb)
    pingCount = MAX_PING

    SendDUIMessage({
        type = "sound_init",
        refreshTime = Config.RefreshTime,
        debug = Config.SoundDebug,
    })

    SendDUIMessage({
        type = "lowpass_intensity",
        intensity = Config.LowpassIntensity,
    })

    if haveCrashed then
        haveCrashed = false

        local playerPos = GetEntityCoords(PlayerPedId())
        for k, v in pairs(soundInfo) do
            if not v.isDynamic then
                if not isPaused(v.id) then
                    v.wasSilented = true
                    PlayMusicFromCache(v)
                end
            elseif v.position ~= nil and v.isDynamic then
                if #(v.position - playerPos) < (v.distance + Config.distanceBeforeUpdatingPos) then
                    if not isPaused(v.id) then
                        v.wasSilented = true
                        PlayMusicFromCache(v)
                    end
                end
            end
        end

        UpdatePlayerPositionInNUI()
        SendDUIMessage({ status = "unmuteAll" })
    end

    if cb then
        cb(true)
    end
end)

function SendDUIMessage(data)
    if GlobalSoundDui and IsDuiAvailable(GlobalSoundDui) then
        SendDuiMessage(GlobalSoundDui, json.encode(data))
    end
end
-- This is a temporary fix for https://github.com/Xogy/xsound/issues/70#issuecomment-3568264013

CreateThread(function()
    local kvpValue = GetResourceKvpInt("max_volume")
    if kvpValue == 0 then
        SetResourceKvpInt("max_volume", 100)
    else
        localVolumeMax = kvpValue
    end

    for k, v in pairs(soundInfo) do
        setVolumeMax(v.id, getVolume(v.id))
    end
end)

RegisterCommand("minkradiovolume", function(source, args, rawCommand)
    local vol = tonumber(args[1])
    if vol ~= nil then
        if vol >= 0 and vol <= 100 then
            localVolumeMax = vol
            ShowNotification(_U("updated_pref_volume", vol), "info")

            for k, v in pairs(soundInfo) do
                setVolumeMax(v.id, getVolume(v.id))
            end
            SetResourceKvpInt("max_volume", vol)
        else
            ShowNotification(_U("pref_vol_argument"), "danger")
        end
    else
        ShowNotification(_U("correct_usage_pref_vol"), "danger")
    end
end, false)

function getDefaultInfo()
    return {
        volume = 1.0,
        url = "",
        id = "",
        position = nil,
        distance = 8,
        playing = false,
        paused = false,
        loop = false,
        isDynamic = false,
        timeStamp = 0,
        maxDuration = 0,
        destroyOnFinish = true,
    }
end

function UpdatePlayerPositionInNUI(force)
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)

    if not KilledTimersForNUI or force then
        SendDUIMessage({
            type = "position",
            x = pos.x,
            y = pos.y,
            z = pos.z
        })
    end
end

function GetDistanceForUpdateCoordsInNUI()
    -- Keep listener position tight while driving; large thresholds make music
    -- fade out as the car moves away from a stale listener position.
    if IsPedInAnyVehicle(PlayerPedId(), false) then
        return 0.15
    end
    return 0.1
end

function PlayMusicFromCache(data)
    local musicCache = soundInfo[data.id]
    if musicCache then
        PlayUrlPos(data.id, data.url, data.volume, data.position, data.loop)
        onPlayStart(data.id, function()
            if getInfo(data.id).maxDuration then
                setTimeStamp(data.id, data.timeStamp or 0)
            end
            Distance(data.id, data.distance)
            SetLowpassSound(data.id, data.lowpassStatus)
        end)
    end
end

-- highsound needs only number from the identifier for entities and this
-- resource is sending net ID of the entity so we will just simply strip all chars and convert it to
-- number
function ConvertIdentifierToNumber(name)
    name = name:gsub("%D", "")
    return tonumber(name)
end

if not Config.UseExternalxSound then
    -- updating position on html side so we can count how much volume the sound needs.
    CreateThread(function()
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)
        local lastPos = pos
        local changedPosition = false
        while true do
            local inVehicle = IsPedInAnyVehicle(PlayerPedId(), false)
            local refresh = Config.RefreshTime
            if isPlayerCloseToMusic then
                refresh = inVehicle and 50 or math.min(Config.RefreshTime, 100)
            end
            Wait(refresh)

            if not disableMusic and isPlayerCloseToMusic then
                ped = PlayerPedId()
                pos = GetEntityCoords(ped)
                inVehicle = IsPedInAnyVehicle(ped, false)

                -- Always refresh while in a vehicle so volume does not pump with speed
                if inVehicle or #(lastPos - pos) >= GetDistanceForUpdateCoordsInNUI() then
                    lastPos = pos
                    UpdatePlayerPositionInNUI(true)
                end

                if changedPosition then
                    UpdatePlayerPositionInNUI(true)
                    SendDUIMessage({ type = "unmuteAll" })
                end
                changedPosition = false
            else
                if not KilledTimersForNUI then
                    if not changedPosition then
                        changedPosition = true
                        SendDUIMessage({ type = "position", x = -900000, y = -900000, z = -900000 })
                        SendDUIMessage({ type = "muteAll" })
                    end
                    Wait(1000)
                end
            end
        end
    end)

    -- checking if player is close to sound so we can switch bool value to true.
    CreateThread(function()
        local ped = PlayerPedId()
        local playerPos = GetEntityCoords(ped)
        while true do
            Wait(500)
            ped = PlayerPedId()
            playerPos = GetEntityCoords(ped)
            isPlayerCloseToMusic = false
            for k, v in pairs(soundInfo) do
                if v.position ~= nil and v.isDynamic then
                    if #(v.position - playerPos) < v.distance + Config.distanceBeforeUpdatingPos then
                        isPlayerCloseToMusic = true
                        break
                    end
                end
            end
        end
    end)

    -- updating timeStamp
    CreateThread(function()
        Wait(1100)

        while true do
            Wait(1000)
            for k, v in pairs(soundInfo) do
                if v.playing or v.wasSilented then
                    if getInfo(v.id).timeStamp ~= nil and getInfo(v.id).maxDuration ~= nil then
                        if getInfo(v.id).timeStamp < getInfo(v.id).maxDuration then
                            getInfo(v.id).timeStamp = getInfo(v.id).timeStamp + 1
                        end
                    end
                end
            end
        end
    end)

    CreateThread(function()
        local ped = PlayerPedId()
        local playerPos = GetEntityCoords(ped)
        local brokenOne = {}
        local allowedToPlay = {}

        if not Config.MaxPlayingSounds then
            Config.MaxPlayingSounds = 6
        end

        while true do
            Wait(500)
            ped = PlayerPedId()
            playerPos = GetEntityCoords(ped)

            local closestMusic = {}
            for k, mData in pairs(soundInfo) do
                table.insert(closestMusic, {
                    id = mData.id,
                    distance = #(playerPos - mData.position),
                })

                allowedToPlay[mData.id] = true
            end
            table.sort(closestMusic, function(a, b)
                return a.distance < b.distance
            end)

            for i = #closestMusic, Config.MaxPlayingSounds + 1, -1 do
                allowedToPlay[closestMusic[i].id] = nil
                closestMusic[i] = nil
            end

            for k, mData in pairs(soundInfo) do
                if mData.position ~= nil and mData.isDynamic then
                    if #(mData.position - playerPos) < (mData.distance + Config.distanceBeforeUpdatingPos) and allowedToPlay[mData.id] then
                        if brokenOne[mData.id] then
                            brokenOne[mData.id] = nil
                            mData.wasSilented = true
                            PlayMusicFromCache(mData)
                        end
                    else
                        if not brokenOne[mData.id] then
                            mData.wasSilented = true
                            brokenOne[mData.id] = true
                            DestroySilent(mData.id)
                        end

                        allowedToPlay[mData.id] = nil
                    end
                end
            end
        end
    end)

    CreateThread(function()
        Wait(5000)
        local disableMusic = false
        if GetResourceState(Config.xSoundName) == "missing" or GetResourceState(Config.xSoundName) == "unknown" then
            TriggerEvent('chat:addSuggestion', "/streamermode", "Will enable streamer mode")

            RegisterCommand("streamermode", function(source, args, rawCommand)
                disableMusic = not disableMusic

                if disableMusic then
                    TriggerEvent('chat:addMessage', { args = { "^1[xSound]", Config.Messages["streamer_on"] } })
                else
                    TriggerEvent('chat:addMessage', { args = { "^1[xSound]", Config.Messages["streamer_off"] } })
                end

                TriggerEvent("xsound:streamerMode", disableMusic)
            end, false)
        end
    end)
end