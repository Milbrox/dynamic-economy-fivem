# Dynamic Economy System (econ)

A lightweight FiveM resource that simulates a player-driven market for ESX servers. Prices for configured items react to supply, demand, and recent sales to keep your economy immersive and balanced.

## Features
- Real-time price recalculation with configurable intervals
- Demand and supply tracking via sales logs and player inventories
- Historical price storage for trend analysis
- In-game NUI chart with multilingual labels
- Optional Discord webhook broadcast for economy updates

## Requirements
1. **ESX Legacy** (with `@es_extended/imports.lua`)
2. **oxmysql** for database access
3. Optional: **ox_inventory** (set `Config.UseOXInventory = true` and adjust logic if needed)

## Installation
1. Copy this resource into your `resources` folder and ensure it is started after `es_extended` and `oxmysql`.
2. Import will auto-create the tables `economy_history`, `economy_current`, and `economy_sales` on first run.
3. Adjust `Config.Crops`, price multipliers, and webhook settings in `config.lua`.

## Usage
1. Run the command `/economy` in-game to open the chart UI. (Customizable in client.lua at the bottom)
2. Select a crop to view current price, prediction, and recent trends.
3. Sales should be logged by calling `exports['econ']:LogSale(itemName, amount)` or triggering the `economy_chart:logSale` event.

## Configuration Highlights
- `Config.RecalcIntervalMs`: How often prices recalc (default 1 hour)
- `Config.PredictionVariance`: Random variance applied to price predictions
- `Config.MinPriceMultiplier` / `Config.MaxPriceMultiplier`: Clamp price range
- `Config.Webhook`: Replace with your own Discord webhook URL if you enable notifications

Keep your Discord secrets private and replace the sample webhook before deploying to production.
