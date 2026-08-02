local activeRadios = {} -- [plate] = state

local function ensureNetworkVehicle(netId)
    if not netId or netId == 0 then
        return 0
    end
    if not NetworkDoesNetworkIdExist(netId) then
        return 0
    end
    local entity = NetworkGetEntityFromNetworkId(netId)
    if entity == 0 or not DoesEntityExist(entity) then
        return 0
    end
    return entity
end

local function stopLocal(plate)
    local soundId = GetSoundId(plate)
    if soundExists(soundId) then
        Destroy(soundId)
    end
    activeRadios[plate] = nil
end

local function applyPlay(state)
    local plate = Trim(state.plate)
    local soundId = GetSoundId(plate)
    local vehicle = ensureNetworkVehicle(state.netId)
    local pos

    if vehicle ~= 0 then
        pos = GetEntityCoords(vehicle)
    elseif state.coords then
        pos = vector3(state.coords.x, state.coords.y, state.coords.z)
    else
        return
    end

    local distance = state.distance or Config.DistancePlaying

    if soundExists(soundId) then
        local existing = getInfo(soundId)
        if existing and existing.url == state.url then
            Distance(soundId, distance)
            Position(soundId, pos)
            setVolume(soundId, state.volume or Config.defaultVolume)
            if state.paused then
                if not isPaused(soundId) then
                    Pause(soundId)
                end
            else
                if isPaused(soundId) then
                    Resume(soundId)
                end
            end
            activeRadios[plate] = state
            return
        end
        Destroy(soundId)
    end

    PlayUrlPos(soundId, state.url, state.volume or Config.defaultVolume, pos, false)
    Distance(soundId, distance)
    UpdatePlayerPositionInNUI(true)

    if state.timeStamp and state.timeStamp > 0 then
        onPlayStart(soundId, function()
            setTimeStamp(soundId, state.timeStamp)
        end)
    end

    if state.paused then
        CreateThread(function()
            Wait(400)
            if soundExists(soundId) then
                Pause(soundId)
            end
        end)
    end

    activeRadios[plate] = state
end

RegisterNetEvent('mink_radio:sync', function(state)
    if type(state) ~= 'table' or not state.plate then
        return
    end

    local plate = Trim(state.plate)

    if not state.playing then
        stopLocal(plate)
        if IsRadioUiOpen() and GetCurrentPlate() == plate then
            SendNUIMessage({ type = 'reset' })
        end
        return
    end

    applyPlay(state)

    if IsRadioUiOpen() and GetCurrentPlate() == plate then
        SendNUIMessage({ type = 'update', url = state.url })
        SendNUIMessage({ type = 'volume', volume = state.volume or Config.defaultVolume })
    end
end)

RegisterNetEvent('mink_radio:syncAll', function(list)
    if type(list) ~= 'table' then
        return
    end

    local seen = {}
    for plate, state in pairs(list) do
        plate = Trim(plate)
        seen[plate] = true
        if state.playing then
            state.plate = plate
            applyPlay(state)
        else
            stopLocal(plate)
        end
    end

    for plate, _ in pairs(activeRadios) do
        if not seen[plate] then
            stopLocal(plate)
        end
    end
end)

RegisterNetEvent('mink_radio:updateVolume', function(plate, volume)
    plate = Trim(plate)
    local soundId = GetSoundId(plate)
    if soundExists(soundId) then
        setVolume(soundId, volume)
    end
    if activeRadios[plate] then
        activeRadios[plate].volume = volume
    end
    if IsRadioUiOpen() and GetCurrentPlate() == plate then
        SendNUIMessage({ type = 'volume', volume = volume })
    end
end)

RegisterNetEvent('mink_radio:updatePause', function(plate, paused)
    plate = Trim(plate)
    local soundId = GetSoundId(plate)
    if not soundExists(soundId) then
        return
    end

    if paused then
        Pause(soundId)
    else
        Resume(soundId)
    end

    if activeRadios[plate] then
        activeRadios[plate].paused = paused
    end
end)

RegisterNetEvent('mink_radio:updateTimestamp', function(plate, timeStamp)
    plate = Trim(plate)
    local soundId = GetSoundId(plate)
    if soundExists(soundId) then
        setTimeStamp(soundId, timeStamp)
    end
    if activeRadios[plate] then
        activeRadios[plate].timeStamp = timeStamp
    end
end)

-- Keep sound + listener positions glued while driving.
-- If the vehicle entity disappears, mute locally; server clears deleted cars.
CreateThread(function()
    while true do
        local wait = 500
        local ped = PlayerPedId()
        local pedCoords = GetEntityCoords(ped)
        local anyNear = false
        local ridingRadioCar = false

        for plate, state in pairs(activeRadios) do
            if state.playing then
                local vehicle = ensureNetworkVehicle(state.netId)
                local soundId = GetSoundId(plate)

                if vehicle ~= 0 then
                    state._reportedGone = false
                    local pos = GetEntityCoords(vehicle)
                    local dist = #(pedCoords - pos)
                    local hearDist = (state.distance or Config.DistancePlaying) + Config.distanceBeforeUpdatingPos
                    local inVehicle = IsPedInVehicle(ped, vehicle, false)

                    if inVehicle or dist < hearDist then
                        anyNear = true
                        if inVehicle then
                            ridingRadioCar = true
                            wait = 50
                        else
                            wait = math.min(wait, 100)
                        end

                        if soundExists(soundId) then
                            -- While sitting in the radio car, pin emitter to the ped
                            -- so 3D distance stays ~0 at any speed.
                            if inVehicle then
                                Position(soundId, pedCoords)
                            else
                                Position(soundId, pos)
                            end
                            Distance(soundId, GetPlayingDistance(vehicle))
                        else
                            state.coords = { x = pos.x, y = pos.y, z = pos.z }
                            applyPlay(state)
                        end
                    elseif soundExists(soundId) then
                        -- Still exists but too far to hear
                        Destroy(soundId)
                    end
                else
                    -- Not streamed / deleted: never keep playing at old coords
                    if soundExists(soundId) then
                        Destroy(soundId)
                    end
                    if not state._reportedGone then
                        state._reportedGone = true
                        TriggerServerEvent('mink_radio:vehicleGone', plate)
                    end
                end
            end
        end

        if ridingRadioCar or anyNear then
            UpdatePlayerPositionInNUI(true)
        end

        if not anyNear then
            wait = 750
        end

        Wait(wait)
    end
end)

CreateThread(function()
    Wait(1500)
    TriggerServerEvent('mink_radio:requestAll')
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then
        return
    end
    for plate, _ in pairs(activeRadios) do
        stopLocal(plate)
    end
    SetNuiFocus(false, false)
end)
