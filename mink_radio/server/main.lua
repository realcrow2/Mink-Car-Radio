local radios = {} -- [plate] = state

print('^2[mink_radio]^7 Server started')

local function trim(value)
    if not value then
        return ''
    end
    return (string.gsub(value, '^%s*(.-)%s*$', '%1'))
end

local function getVehicleFromNetId(netId)
    if not netId or netId == 0 then
        return 0
    end
    local entity = NetworkGetEntityFromNetworkId(netId)
    if entity == 0 or not DoesEntityExist(entity) then
        return 0
    end
    return entity
end

local function getCoordsForState(state)
    local vehicle = getVehicleFromNetId(state.netId)
    if vehicle ~= 0 then
        local coords = GetEntityCoords(vehicle)
        return { x = coords.x, y = coords.y, z = coords.z }
    end
    return state.coords
end

local function broadcast(eventName, ...)
    TriggerClientEvent(eventName, -1, ...)
end

local function syncState(plate)
    plate = trim(plate)
    local state = radios[plate]
    if not state then
        broadcast('mink_radio:sync', { plate = plate, playing = false })
        return
    end

    state.coords = getCoordsForState(state)
    broadcast('mink_radio:sync', state)
end

local function playerInVehicleWithPlate(source, plate)
    local ped = GetPlayerPed(source)
    if ped == 0 then
        return false, 0
    end
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 then
        return false, 0
    end
    local vehPlate = trim(GetVehicleNumberPlateText(vehicle))
    if vehPlate ~= trim(plate) then
        return false, 0
    end
    return true, vehicle
end

RegisterNetEvent('mink_radio:play', function(data)
    local src = source
    if type(data) ~= 'table' or type(data.url) ~= 'string' then
        return
    end

    local plate = trim(data.plate)
    if plate == '' or not IsMusicWhitelisted(data.url) then
        return
    end

    local ok, vehicle = playerInVehicleWithPlate(src, plate)
    if not ok then
        return
    end

    local netId = data.netId
    if vehicle ~= 0 then
        netId = NetworkGetNetworkIdFromEntity(vehicle)
    end

    local coords = GetEntityCoords(vehicle)
    radios[plate] = {
        plate = plate,
        netId = netId,
        url = data.url,
        volume = tonumber(data.volume) or Config.defaultVolume,
        distance = tonumber(data.distance) or Config.DistancePlaying,
        paused = false,
        playing = true,
        timeStamp = 0,
        owner = src,
        coords = { x = coords.x, y = coords.y, z = coords.z },
    }

    syncState(plate)
end)

RegisterNetEvent('mink_radio:stop', function(plate)
    local src = source
    plate = trim(plate)
    if plate == '' then
        return
    end

    local ok = playerInVehicleWithPlate(src, plate)
    if not ok then
        return
    end

    radios[plate] = nil
    syncState(plate)
end)

RegisterNetEvent('mink_radio:pause', function(plate)
    local src = source
    plate = trim(plate)
    local state = radios[plate]
    if not state then
        return
    end

    local ok = playerInVehicleWithPlate(src, plate)
    if not ok then
        return
    end

    state.paused = not state.paused
    broadcast('mink_radio:updatePause', plate, state.paused)
end)

RegisterNetEvent('mink_radio:volume', function(plate, volume)
    local src = source
    plate = trim(plate)
    local state = radios[plate]
    if not state then
        return
    end

    local ok = playerInVehicleWithPlate(src, plate)
    if not ok then
        return
    end

    volume = math.max(0.0, math.min(1.0, tonumber(volume) or Config.defaultVolume))
    state.volume = volume
    broadcast('mink_radio:updateVolume', plate, volume)
end)

RegisterNetEvent('mink_radio:timestamp', function(plate, timeStamp)
    local src = source
    plate = trim(plate)
    local state = radios[plate]
    if not state then
        return
    end

    local ok = playerInVehicleWithPlate(src, plate)
    if not ok then
        return
    end

    state.timeStamp = math.max(0, tonumber(timeStamp) or 0)
    broadcast('mink_radio:updateTimestamp', plate, state.timeStamp)
end)

RegisterNetEvent('mink_radio:requestState', function(plate)
    local src = source
    plate = trim(plate)
    if radios[plate] then
        local state = radios[plate]
        state.coords = getCoordsForState(state)
        TriggerClientEvent('mink_radio:sync', src, state)
    end
end)

RegisterNetEvent('mink_radio:requestAll', function()
    local src = source
    local payload = {}
    for plate, state in pairs(radios) do
        state.coords = getCoordsForState(state)
        payload[plate] = state
    end
    TriggerClientEvent('mink_radio:syncAll', src, payload)
end)

RegisterNetEvent('mink_radio:vehicleGone', function(plate)
    plate = trim(plate)
    local state = radios[plate]
    if not state then
        return
    end

    -- Only clear if the networked vehicle really no longer exists
    if getVehicleFromNetId(state.netId) == 0 then
        radios[plate] = nil
        syncState(plate)
    end
end)

-- Refresh coords and stop radios whose vehicles were deleted
CreateThread(function()
    while true do
        Wait(1000)
        for plate, state in pairs(radios) do
            if state.playing then
                local vehicle = getVehicleFromNetId(state.netId)
                if vehicle == 0 then
                    radios[plate] = nil
                    syncState(plate)
                else
                    local coords = GetEntityCoords(vehicle)
                    state.coords = { x = coords.x, y = coords.y, z = coords.z }
                end
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then
        return
    end
    radios = {}
end)
