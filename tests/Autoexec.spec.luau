-- run is the bootstrap wrapped as function(game, readfile, getgenv, loadstring, warn).
return function(run)
    local function scenario(options)
        local calls, env, warnings = 0, {}, 0
        local player = {PlayerGui={FindFirstChild=function()return options.existing end}}
        local fake = {GameId=options.otherGame and 1 or 994732206,PlaceId=123}
        function fake:IsLoaded()return true end
        function fake:GetService(name)
            if name=="Players"then return {LocalPlayer=player}end
            assert(name=="HttpService");return game.HttpService
        end
        function fake:HttpGet(url)
            assert(url=="https://raw.githubusercontent.com/minztung24-pixel/blox-catalog/main/client.lua")
            calls+=1;if options.failure then error("Fixture network failure")end
            return "fixture"
        end
        run(fake,function(path)
            assert(path=="BloxCatalog_Visualizer_123.json")
            if options.settings then return options.settings end
            error("No saved settings")
        end,function()return env end,function(source)
            assert(source=="fixture");return function()env.executed=true end
        end,function()warnings+=1 end)
        return calls,env,warnings
    end
    for _,options in ipairs({{otherGame=true},{settings='{"autoExecute":false}'},{settings="bad json"},{existing=true}})do
        local calls,env=scenario(options);assert(calls==0 and not env.executed,"Bootstrap must fail closed")
    end
    local calls,env=scenario({});assert(calls==1 and env.executed and not env.__BloxCatalogAutoStarting)
    local failed,after,warnings=scenario({failure=true})
    assert(failed==1 and not after.__BloxCatalogAutoStarting and not after.__BloxCatalogVisualizerAutoStarted and warnings==1)
    return "Game/settings/duplicate gates, execution and failed-load guard cleanup passed"
end
