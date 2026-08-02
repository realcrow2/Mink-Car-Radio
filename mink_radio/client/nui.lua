local currentPlate = nil
local currentNetId = nil
local currentVolume = Config.defaultVolume

local function sendLocales()
    SendNUIMessage({
        type = 'init',
        locales = Locales[Config.Locale] or BackupLocales,
        whitelist = Config.WhitelistedURL,
    })
end

local function sendPresetSongs()
    SendNUIMessage({ type = 'clear' })
    for _, song in ipairs(Config.defaultList) do
        SendNUIMessage({
            type = 'add',
            label = song.label,
            url = song.url,
        })
    end
end

function OpenRadioUI(vehicle)
    currentPlate = Trim(GetVehicleNumberPlateText(vehicle))
    currentNetId = NetworkGetNetworkIdFromEntity(vehicle)

    local soundId = GetSoundId(currentPlate)
    if soundExists(soundId) then
        currentVolume = getVolume(soundId) or Config.defaultVolume
    else
        currentVolume = Config.defaultVolume
    end

    SetRadioUiOpen(true)
    SetNuiFocus(true, true)

    sendLocales()
    SendNUIMessage({ type = 'FrameWork', frameWork = 0 })
    SendNUIMessage({ type = 'modelRadio', modelRadio = GetRadioStyleForVehicle(vehicle) })
    SendNUIMessage({ type = 'volume', volume = currentVolume })
    sendPresetSongs()

    if soundExists(soundId) and isPlaying(soundId) then
        SendNUIMessage({
            type = 'update',
            url = getLink(soundId),
        })
    else
        SendNUIMessage({ type = 'reset' })
    end

    SendNUIMessage({ type = 'ui', status = true })
    SendNUIMessage({ type = 'refreshColor' })

    TriggerServerEvent('mink_radio:requestState', currentPlate)
end

function CloseRadioUI()
    if not IsRadioUiOpen() then
        return
    end

    SetRadioUiOpen(false)
    SetNuiFocus(false, false)
    SendNUIMessage({ type = 'ui', status = false })
    SendNUIMessage({ type = 'clear' })
    SendNUIMessage({ type = 'resetUserSongs' })
    SendNUIMessage({ type = 'resetQueMusic' })
end

local function getControlVehicle()
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if vehicle == 0 then
        return nil
    end
    return vehicle
end

RegisterNUICallback('init', function(_, cb)
    sendLocales()
    cb('ok')
end)

RegisterNUICallback('exit', function(_, cb)
    CloseRadioUI()
    cb('ok')
end)

RegisterNUICallback('playsound', function(_, cb)
    PlaySoundFrontend(-1, 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
    cb('ok')
end)

RegisterNUICallback('play', function(data, cb)
    local vehicle = getControlVehicle()
    if not vehicle then
        cb('ok')
        return
    end

    local url = data and data.url
    if type(url) ~= 'string' or url == '' or not IsMusicWhitelisted(url) then
        ShowNotification(_U('music_is_not_whitelisted'), 'danger')
        cb('ok')
        return
    end

    local plate = Trim(GetVehicleNumberPlateText(vehicle))
    local netId = NetworkGetNetworkIdFromEntity(vehicle)
    currentPlate = plate
    currentNetId = netId

    TriggerServerEvent('mink_radio:play', {
        plate = plate,
        netId = netId,
        url = url,
        volume = currentVolume,
        distance = GetPlayingDistance(vehicle),
    })

    SendNUIMessage({ type = 'update', url = url })
    cb('ok')
end)

RegisterNUICallback('stop', function(_, cb)
    if currentPlate then
        TriggerServerEvent('mink_radio:stop', currentPlate)
    end
    SendNUIMessage({ type = 'reset' })
    cb('ok')
end)

RegisterNUICallback('pausesong', function(_, cb)
    if currentPlate then
        TriggerServerEvent('mink_radio:pause', currentPlate)
    end
    cb('ok')
end)

RegisterNUICallback('volumeup', function(_, cb)
    currentVolume = math.min(1.0, currentVolume + Config.VolumeAdjust)
    SendNUIMessage({ type = 'volume', volume = currentVolume })
    if currentPlate then
        TriggerServerEvent('mink_radio:volume', currentPlate, currentVolume)
    end
    cb('ok')
end)

RegisterNUICallback('volumedown', function(_, cb)
    currentVolume = math.max(0.0, currentVolume - Config.VolumeAdjust)
    SendNUIMessage({ type = 'volume', volume = currentVolume })
    if currentPlate then
        TriggerServerEvent('mink_radio:volume', currentPlate, currentVolume)
    end
    cb('ok')
end)

RegisterNUICallback('timestamp', function(data, cb)
    if currentPlate and data and data.timeStamp then
        TriggerServerEvent('mink_radio:timestamp', currentPlate, tonumber(data.timeStamp) or 0)
    end
    cb('ok')
end)

-- Stub queue / playlist callbacks so unused UI buttons do not error
local function stub(_, cb)
    cb('ok')
end

RegisterNUICallback('skipMusic', stub)
RegisterNUICallback('shuffle', stub)
RegisterNUICallback('playque', stub)
RegisterNUICallback('stopque', stub)
RegisterNUICallback('removeMusicFromQue', stub)
RegisterNUICallback('addToPlayListCache', stub)
RegisterNUICallback('loadPlaylist', stub)
RegisterNUICallback('editSong', stub)
RegisterNUICallback('removeSong', stub)
RegisterNUICallback('notif', function(data, cb)
    if data and data.msg then
        ShowNotification(data.msg, data.style or 'danger')
    end
    cb('ok')
end)

CreateThread(function()
    while true do
        Wait(1000)
        if IsRadioUiOpen() and currentPlate then
            local soundId = GetSoundId(currentPlate)
            if soundExists(soundId) then
                local info = getInfo(soundId)
                if info and info.maxDuration and info.maxDuration > 0 then
                    local left = math.max(0, (info.maxDuration or 0) - (info.timeStamp or 0))
                    SendNUIMessage({
                        type = 'timeSong',
                        timeSong = left,
                        maxDuration = info.maxDuration,
                    })
                end
            end
        end
    end
end)
