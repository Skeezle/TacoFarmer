-- Local panes follow nearby players, including the cashier seen by a customer.
-- The map carries separate permanent pedestrian guards at the two hatches.
local model = GetHashKey('nerp_tf_slider')
local center = vector3(13.0, -1603.0, 29.4)
local cos, sin = 0.7660444431, 0.6427876097
local street = { x = -2.12, y = -6.788, z = 29.998, travel = 0.55, amount = 0 }
local drive = { x = -2.50, y = 6.468, z = 29.948, travel = -0.55, amount = 0 }
local panes = { street, drive }
local coords, timer = GetEntityCoords, GetGameTimer

local function clearPanes()
    for _, pane in ipairs(panes) do
        if pane.object and DoesEntityExist(pane.object) then
            DeleteObject(pane.object)
        end
        pane.object, pane.amount, pane.untilTime = nil, 0, nil
    end
    SetModelAsNoLongerNeeded(model)
end

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then clearPanes() end
end)

CreateThread(function()
    local active, nextCheck, previous = false, 0, 0
    while true do
        local distance = #(coords(PlayerPedId()) - center)
        if distance > (active and 55 or 48) then
            if active then
                clearPanes()
                active = false
            end
            Wait(1250)
        elseif not active then
            RequestModel(model)
            local deadline = timer() + 4000
            while not HasModelLoaded(model) and timer() < deadline do Wait(50) end
            if not HasModelLoaded(model) then
                SetModelAsNoLongerNeeded(model)
                Wait(3000)
            else
                active = true
                nextCheck = 0
                previous = timer()
            end
        else
            local now = timer()
            if now >= nextCheck then
                nextCheck = now + 200
                for _, player in ipairs(GetActivePlayers()) do
                    local ped = GetPlayerPed(player)
                    if ped ~= 0 then
                        local delta = coords(ped) - center
                        local x = cos * delta.x - sin * delta.y
                        local y = sin * delta.x + cos * delta.y
                        if x > -3.6 and x < -0.75 and math.abs(y) > 4.8 and math.abs(delta.z) < 1.25 and not IsPedInAnyVehicle(ped, false) then
                            if x > -3.15 and y > -6.65 and y < -4.85 then
                                street.untilTime = now + 950
                            elseif x < -1.35 and y > 4.8 and y < 6.36 then
                                drive.untilTime = now + 950
                            end
                        end
                    end
                end
            end

            local step = math.min(80, now - previous) / 480
            previous = now
            local moving = false
            for _, pane in ipairs(panes) do
                local target = pane.untilTime and pane.untilTime > now and 1 or 0
                local missing = not pane.object or not DoesEntityExist(pane.object)
                if missing or pane.amount ~= target then
                    local t = pane.amount + math.max(-step, math.min(step, target - pane.amount))
                    pane.amount = t
                    if t ~= target then moving = true end
                    local x = pane.x + pane.travel * t * t * (3 - 2 * t)
                    local wx = center.x + cos * x + sin * pane.y
                    local wy = center.y - sin * x + cos * pane.y
                    if missing then
                        local object = CreateObjectNoOffset(model, wx, wy, pane.z, false, false, false)
                        if object ~= 0 then
                            pane.object = object
                            SetEntityHeading(object, 320.0)
                            FreezeEntityPosition(object, true)
                        end
                    else
                        SetEntityCoordsNoOffset(pane.object, wx, wy, pane.z, false, false, false)
                    end
                end
            end
            Wait(moving and 16 or 200)
        end
    end
end)
