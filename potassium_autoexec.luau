-- User-requested Catalog autoexec. Other experiences and the old visualizer are untouched.
if not game:IsLoaded() then game.Loaded:Wait() end
if game.GameId ~= 994732206 then return end
local player = game:GetService("Players").LocalPlayer
if not player then game:GetService("Players"):GetPropertyChangedSignal("LocalPlayer"):Wait(); player = game:GetService("Players").LocalPlayer end
local settingsPath = "BloxCatalog_Visualizer_" .. tostring(game.PlaceId) .. ".json"
local enabled = true
if type(readfile) == "function" then
    local read, raw = pcall(readfile, settingsPath)
    if read then
        local decoded, data = pcall(game:GetService("HttpService").JSONDecode, game:GetService("HttpService"), raw)
        if not decoded or type(data) ~= "table" then warn("[Blox Catalog] Autoexec settings invalid"); return end
        if type(data.autoExecute) == "boolean" then enabled = data.autoExecute end
    end
end
if not enabled then return end
local env = type(getgenv) == "function" and getgenv() or _G
if env.__BloxCatalogAutoStarting or player.PlayerGui:FindFirstChild("BloxCatalogSim") then return end
env.__BloxCatalogAutoStarting = true
env.__BloxCatalogVisualizerAutoStarted = true
local ok, problem = pcall(function()
    assert(loadstring(game:HttpGet("https://raw.githubusercontent.com/minztung24-pixel/blox-catalog/main/client.lua")))()
end)
env.__BloxCatalogAutoStarting = nil
if not ok then env.__BloxCatalogVisualizerAutoStarted = nil; warn("[Blox Catalog] " .. tostring(problem)) end
