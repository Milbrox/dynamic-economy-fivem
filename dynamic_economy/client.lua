local uiOpen = false

RegisterNUICallback("uiOpened", function(_, cb)
    SetNuiFocus(true, true)
    uiOpen = true
    cb("ok")
end)


RegisterNUICallback("closeUI", function(_, cb)
    SetNuiFocus(false, false)
    uiOpen = false
    cb("ok")
end)

RegisterNUICallback("requestCropData", function(data, cb)
    print("data")
    TriggerServerEvent("economy_chart:requestData", data.crop)
    cb("ok")
end)


RegisterNetEvent("economy_chart:updatePrice", function(cropName, price, prediction)
    if uiOpen then
        TriggerServerEvent("economy_chart:requestData", cropName)
    end
end)

RegisterNetEvent("economy_chart:sendHistory", function(cropName, history, timestamps, price, prediction)
    SendNUIMessage({
        action = "updateChart",
        cropName = cropName,
        history = history,
        timestamps = timestamps,
        currentPrice = price,
        prediction = prediction
    })
end)

RegisterCommand("economy", function()
    local crops = {}
    for _, c in ipairs(Config.Crops) do
        crops[#crops+1] = { name = c.name, icon = c.icon }
    end
    SendNUIMessage({ action = "openUI", crops = crops, language = Config.Language.en.ui })
    SetNuiFocus(true, true)
    uiOpen = true
end, false)