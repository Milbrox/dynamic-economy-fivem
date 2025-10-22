-- NOTE:
-- IF YOU EXPERIENCE SOME PROBLEMS WITH THE PRICE CALCULATIONS WHEN YOU FIRST START TO USE THE SCRIPT, 
-- SELL SOME CROPS AND THEN WAIT TILL NEW CALCULATIONS

-- WHEN YOU EXPERIENCED AN ERROR IN THE CONSOLE AFTER FIRST STARTING THE SCRIPT, RESTART THE SCRIPT, THE ERROR SHOULD 
-- DISSAPEAR

Config = {}

--- NOTE: 
--- YOU CAN USE OX_INVENTORY BUT BE ADVISED I HAVE NOT TESTED IT, CHANGE THE CODE STARTING AT LINE 16 IN THE SERVER.LUA IF 
--- IT DOES NOT WORK
Config.UseOXInventory = false

-- Items that are tracked in the economy
Config.Crops = {
    { icon = "📈", name = "Cocaine", item = "coke", basePrice = 1500 },
    { icon = "📈", name = "Wheat", item = "wheat", basePrice = 200 },
    { icon = "📈", name = "Meth", item = "meth", basePrice = 1800 },
    { icon = "📈", name = "Cannabis", item = "cannabis", basePrice = 800 },
    { icon = "📈", name = "Opium", item = "opium", basePrice = 1200 },
    { icon = "📈", name = "Coffee", item = "coffee", basePrice = 100 }
}

-- Gambling-Factor +/- %
Config.PredictionVariance = 15

-- Min/Max Multiplicator for price
Config.MinPriceMultiplier = 0.1
Config.MaxPriceMultiplier = 10

-- Tables used by the script
Config.DBTableHistory = "economy_history"
Config.DBTableCurrent = "economy_current"
Config.DBTableSales   = "economy_sales"

-- Calculation interval (ms)
Config.RecalcIntervalMs = 60 * 60 * 1000 -- 1 hour
Config.Query = "1 HOUR" -- This is for the script pulling the data from the database by timestamp, for example now its 1 HOUR because the recalc interval is 1 hour. If you want 1 day then you put "1 DAY"
-- 1 hour is highly recommended because it allows enough sales and inventory data to accumulate,
-- ensuring that price calculations reflect actual player behavior and market trends rather than short-term fluctuations.
-- Shorter intervals may lead to unstable prices due to insufficient data points.

Config.UseDiscordWebhook = true 
Config.Webhook = "" 
Config.WebhookEmbedMessageConfig = {
    title = "ECONOMY UPDATE",
    color = 16753920, -- orange
    footer = "Dynamic Economy System",
    author = {
        name = "Dynamic Economy System",
        url = "",
        icon_url = ""
    }
} -- You can also change the embed in server.lua at the bottom

Config.Language = {
    en = { -- this will always be used just change the texts to your language
        ui = {
            ["CropSelectionTitle"] = "📊 Economy-Chart",
            ["Back"] = "← Back",
            ["CurrentPrice"] = "Current price",
            ["NextPrediction"] = "Next prediction",
            ["24HoursHighLow"] = "24H High/Low"
        }
    }
}