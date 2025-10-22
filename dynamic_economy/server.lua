RegisterNetEvent("economy_chart:logSale")
AddEventHandler("economy_chart:logSale", function(item, amount)
    amount = tonumber(amount) or 1
    MySQL.insert("INSERT INTO "..Config.DBTableSales.." (item, amount) VALUES (?, ?)", {item, amount})
end)

exports("LogSale", function(item, amount)
    amount = tonumber(amount) or 1
    MySQL.insert("INSERT INTO "..Config.DBTableSales.." (item, amount) VALUES (?, ?)", {item, amount})
end)


local function GetTotalInventory(item)
    local total = 0

    if Config.UseOXInventory then 
        if GetResourceState("ox_inventory") == "started" then
            local rows = MySQL.query.await("SELECT count FROM ox_inventory WHERE name = ?", {item}) or {}
            for _, row in ipairs(rows) do
                total = total + (tonumber(row.count) or 0)
            end
            return total
        end
    else
        -- USE ESX
        local users = MySQL.query.await("SELECT inventory FROM users WHERE inventory IS NOT NULL") or {}
        for _, user in ipairs(users) do
            if user.inventory and user.inventory ~= "" then
                local ok, decoded = pcall(json.decode, user.inventory)
                if ok and type(decoded) == "table" then
                    if decoded[item] ~= nil then
                        total = total + (tonumber(decoded[item]) or 0)
                    end
                end
            end
        end
    end

    return total
end

local function GetSalesLastHour(item)
    local row = MySQL.single.await("SELECT SUM(amount) as total FROM "..Config.DBTableSales.." WHERE item = ? AND timestamp >= (NOW() - INTERVAL " ..Config.Query.. ")", {item})
    return tonumber(row and (row.total or 0) or 0)
end

local function CalculateNewPrice(crop)
    local item = crop.item
    local base = crop.basePrice

    local supply = GetTotalInventory(item)
    if not supply or supply < 1 then supply = 1 end 

    local demand = GetSalesLastHour(item) or 0
    if not demand or demand < 1 then demand = 1 end

    local ratio = demand / supply

    local factor = 1 + (ratio - 1) * 0.5
    factor = math.max(0.1, math.min(factor, 10))

    local price = math.floor(base * factor)

    local variance = math.random(-Config.PredictionVariance, Config.PredictionVariance) / 200
    local prediction = math.floor(price * (1 + variance))

    local minP = math.max(1, math.floor(base * Config.MinPriceMultiplier))
    local maxP = math.floor(base * Config.MaxPriceMultiplier)
    price = math.max(minP, math.min(maxP, price))
    prediction = math.max(minP, math.min(maxP, prediction))

    return price, prediction, demand, supply
end

function RecalculateEconomy()
    local allCropPrices = {}
    for _, crop in ipairs(Config.Crops) do
        local oldData = MySQL.single.await("SELECT price FROM "..Config.DBTableCurrent.." WHERE item = ?", {crop.item})
        local oldPrice = oldData and tonumber(oldData.price) or crop.basePrice

        local price, prediction, demand, supply = CalculateNewPrice(crop)

        print(price, prediction, demand, supply)

        MySQL.insert.await("INSERT INTO "..Config.DBTableHistory.." (item, price, prediction, demand, supply) VALUES (?, ?, ?, ?, ?)", {
            crop.item, price, prediction, demand, supply
        })

        MySQL.query.await("INSERT INTO "..Config.DBTableCurrent.." (item, price, prediction) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE price = VALUES(price), prediction = VALUES(prediction)", {
            crop.item, price, prediction
        })

        table.insert(allCropPrices, {name = crop.name, oldPrice = oldPrice, newPrice = price, prediction = prediction})
        TriggerClientEvent("economy_chart:updatePrice", -1, crop.name, price, prediction)
    end
    SendDiscordWebhookAllCrops(allCropPrices)
end

CreateThread(function()
    while true do
        Wait(Config.RecalcIntervalMs)
        RecalculateEconomy()
    end
end)

exports("GetPrice", function(item)
    local row = MySQL.single.await("SELECT price FROM "..Config.DBTableCurrent.." WHERE item = ?", {item})
    return row and tonumber(row.price) or nil
end)

exports("GetPrediction", function(item)
    local row = MySQL.single.await("SELECT prediction FROM "..Config.DBTableCurrent.." WHERE item = ?", {item})
    return row and tonumber(row.prediction) or nil
end)

exports("GetHistory", function(item, limit)
    limit = limit or 24
    return MySQL.query.await("SELECT * FROM "..Config.DBTableHistory.." WHERE item = ? ORDER BY timestamp DESC LIMIT ?", {item, limit})
end)

-- Client -> History 
RegisterNetEvent("economy_chart:requestData", function(cropName)
    local src = source
    local crop
    for _, c in ipairs(Config.Crops) do
        if c.name == cropName then crop = c end
    end
    if not crop then return end

    local rows = MySQL.query.await("SELECT price, prediction, timestamp FROM "..Config.DBTableHistory.." WHERE item = ? ORDER BY timestamp DESC LIMIT 24", {crop.item}) or {}
    if #rows == 0 then
        local history, timestamps = {}, {}
        for i=12,1,-1 do
            history[#history+1] = crop.basePrice
            local ts = os.date("%Y-%m-%d %H:%M:%S", os.time() - (i*3600))
            timestamps[#timestamps+1] = ts
        end
        TriggerClientEvent("economy_chart:sendHistory", src, crop.name, history, timestamps, crop.basePrice, crop.basePrice)
        return
    end

    local history, timestamps = {}, {}
    for i = #rows, 1, -1 do
        history[#history+1] = tonumber(rows[i].price)

        local timestamp_ms = rows[i].timestamp
        local timestamp_s = timestamp_ms / 1000
        local formatted_time = os.date("%H:%M", timestamp_s)

        timestamps[#timestamps+1] = formatted_time
    end

    local cur = MySQL.single.await("SELECT price, prediction FROM "..Config.DBTableCurrent.." WHERE item = ?", {crop.item})
    local price = cur and tonumber(cur.price) or crop.basePrice
    local prediction = cur and tonumber(cur.prediction) or price

    TriggerClientEvent("economy_chart:sendHistory", src, crop.name, history, timestamps, price, prediction)
end)

local tablesLoaded = false

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    -- History
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS ]]..Config.DBTableHistory..[[ (
            id INT AUTO_INCREMENT PRIMARY KEY,
            item VARCHAR(50),
            price INT,
            prediction INT,
            demand INT,
            supply INT,
            timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ]])

    -- Current Prices
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS ]]..Config.DBTableCurrent..[[ (
            item VARCHAR(50) PRIMARY KEY,
            price INT,
            prediction INT,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
    ]])

    -- Sales Log
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS ]]..Config.DBTableSales..[[ (
            id INT AUTO_INCREMENT PRIMARY KEY,
            item VARCHAR(50),
            amount INT,
            timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ]])

    -- CROP CHECK 
    for _, crop in ipairs(Config.Crops) do
        local row = MySQL.single.await("SELECT price FROM "..Config.DBTableCurrent.." WHERE item = ?", {crop.item})
        if not row then
            local price, prediction, demand, supply = CalculateNewPrice(crop)
            MySQL.insert.await("INSERT INTO "..Config.DBTableHistory.." (item, price, prediction, demand, supply) VALUES (?, ?, ?, ?, ?)", {
                crop.item, price, prediction, demand, supply
            })
            MySQL.insert.await("INSERT INTO "..Config.DBTableCurrent.." (item, price, prediction) VALUES (?, ?, ?)", {
                crop.item, price, prediction
            })
            print(("^2[economy_chart]^7 Initialized crop %s with price %d"):format(crop.item, price))

        end
    end

    print("^2[economy_chart]^7 Tables loaded")
end)


function SendDiscordWebhookAllCrops(prices)
    if not Config.UseDiscordWebhook or Config.Webhook == "" then return end

    local fields = {}
    for _, cropData in ipairs(prices) do
        -- cropData = { name = crop.name, oldPrice = oldPrice, newPrice = newPrice, prediction = prediction }
        table.insert(fields, {
            ["name"] = cropData.name,
            ["value"] = ("~~%d~~ → %d (Prediction: %d)"):format(cropData.oldPrice, cropData.newPrice, cropData.prediction),
            ["inline"] = false
        })
    end

    local embed = {
        {  
            ["author"] = {
                ["name"] = Config.WebhookEmbedMessageConfig.author.name or "Dynamic Economy System",
                ["icon_url"] = Config.WebhookEmbedMessageConfig.author.iconUrl or "",
                ["url"] = Config.WebhookEmbedMessageConfig.author.url or "",
            },
            ["title"] = Config.WebhookEmbedMessageConfig.title or "Economy Update",
            ["color"] = Config.WebhookEmbedMessageConfig.color or 16753920, -- default orange
            ["fields"] = fields,
            ["footer"] = {
                ["text"] = Config.WebhookEmbedMessageConfig.footer or "Dynamic Economy System",
            },
            ["timestamp"] = os.date("!%Y-%m-%dT%H:%M:%SZ")
        }
    }

    PerformHttpRequest(Config.Webhook, function(err, text, headers) end, 'POST', json.encode({embeds = embed}), { ['Content-Type'] = 'application/json' })
end