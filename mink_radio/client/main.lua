local uiOpen = false

local function notify(msg, style)
    if ShowNotification then
        ShowNotification(msg, style)
    else
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(tostring(msg or ''))
        EndTextCommandThefeedPostTicker(false, false)
    end
end

local function isModelWhitelisted(model)
    for _, hash in ipairs(Config.whitelistedCars) do
        if hash == model then
            return true
        end
    end
    return false
end

local function isModelBlacklisted(model)
    for _, hash in ipairs(Config.blacklistedCars) do
        if hash == model then
            return true
        end
    end
    return false
end

function CanUseRadioInVehicle(vehicle)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return false
    end

    local model = GetEntityModel(vehicle)

    if isModelWhitelisted(model) then
        return true
    end

    if isModelBlacklisted(model) then
        return false
    end

    local class = GetVehicleClass(vehicle)

    if IsThisModelAHeli(model) or class == 15 then
        return Config.allowedCategories.anyHeli
    end

    if IsThisModelAPlane(model) or class == 16 then
        return Config.allowedCategories.anyPlane
    end

    if IsThisModelABoat(model) or class == 14 then
        return Config.allowedCategories.anyBoat
    end

    if class == 21 then
        return Config.allowedCategories.anyTrain
    end

    if class == 18 then
        return Config.allowedCategories.anyCopCar
    end

    if class == 19 then -- military / sub-ish
        return Config.allowedCategories.anySub
    end

    if class == 17 then -- service / taxi-ish
        return Config.allowedCategories.anyTaxi
    end

    return Config.allowedCategories.anyVehicle
end

function GetPlayerVehicleSeat(vehicle)
    local ped = PlayerPedId()
    for seat = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        if GetPedInVehicleSeat(vehicle, seat) == ped then
            return seat
        end
    end
    return nil
end

function GetRadioStyleForVehicle(vehicle)
    local model = GetEntityModel(vehicle)
    if Config.RadioStyleSpecificModel[model] then
        return Config.RadioStyleSpecificModel[model]
    end
    if Config.RadioStyle == 0 then
        return (model % 2) + 1
    end
    return Config.RadioStyle
end

function GetPlayingDistance(vehicle)
    local model = GetEntityModel(vehicle)
    if Config.CustomDistanceForVehicles[model] then
        return Config.CustomDistanceForVehicles[model]
    end

    local open = false
    for door = 0, 5 do
        if GetVehicleDoorAngleRatio(vehicle, door) > 0.1 then
            open = true
            break
        end
    end

    for window = 0, 3 do
        if not IsVehicleWindowIntact(vehicle, window) then
            open = true
            break
        end
    end

    if open then
        return Config.DistancePlayingWindowsOpen
    end

    return Config.DistancePlaying
end

function GetCurrentPlate()
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if vehicle == 0 then
        return nil
    end
    return Trim(GetVehicleNumberPlateText(vehicle))
end

function IsRadioUiOpen()
    return uiOpen
end

function SetRadioUiOpen(state)
    uiOpen = state
end

local function tryOpenRadio()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle == 0 then
        notify(_U('not_in_vehicle'), 'danger')
        return
    end

    if not CanUseRadioInVehicle(vehicle) then
        notify(_U('vehicle_not_allowed'), 'danger')
        return
    end

    local seat = GetPlayerVehicleSeat(vehicle)
    if seat == nil or not Config.AllowedSeats[seat] then
        notify(_U('seat_not_allowed'), 'danger')
        return
    end

    if type(OpenRadioUI) ~= 'function' then
        notify('Radio UI failed to load. Check F8 for errors.', 'danger')
        print('^1[mink_radio]^7 OpenRadioUI missing - client/nui.lua did not load')
        return
    end

    OpenRadioUI(vehicle)
end

AddEventHandler('mink_radio:toggle', function()
    if uiOpen then
        if type(CloseRadioUI) == 'function' then
            CloseRadioUI()
        end
        return
    end
    tryOpenRadio()
end)

exports('OpenPlayerUI', function()
    tryOpenRadio()
end)

CreateThread(function()
    while true do
        Wait(500)
        if uiOpen then
            local ped = PlayerPedId()
            if not IsPedInAnyVehicle(ped, false) then
                CloseRadioUI()
            end
        end
    end
end)

CreateThread(function()
    while true do
        local wait = 1000
        if uiOpen then
            wait = 1000
            local hours = GetClockHours()
            local minutes = GetClockMinutes()
            SendNUIMessage({
                type = 'timeWorld',
                timeWorld = ('%02d:%02d'):format(hours, minutes),
            })
        end
        Wait(wait)
    end
end)
