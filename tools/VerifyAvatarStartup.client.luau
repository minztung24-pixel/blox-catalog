-- Run with the standalone Catalog source in an executor; settings/files stay in memory.
return function(source)
    local results={}
    for _,case in ipairs({{name="fresh"},{name="saved-collapsed",collapsed=true},{name="standalone-collapsed",collapsed=true,standalone=true}})do
        local isolated={};local writes={}
        local settings=case.collapsed and game.HttpService:JSONEncode({version=1,collapsed=true,page="avatar",hideRoom=false,autoExecute=false})
        local globals=setmetatable({getgenv=function()return isolated end,
            readfile=function(path)
                if settings and path=="BloxCatalog_Visualizer_"..game.PlaceId..".json"then return settings end
                error("No local file: "..path)
            end,
            writefile=function(path,value)writes[path]=value end,
            isfile=function()return false end,getcustomasset=false,getsynasset=false}, {__index=getfenv()})
        local chunk=assert(loadstring(source:gsub('return UI%.start%(%)%s*$','return {AvatarVisualizer=AvatarVisualizer,CharacterStates=CharacterStates}')))
        setfenv(chunk,globals)
        local modules=chunk()
        local gui=Instance.new("ScreenGui",game.Players.LocalPlayer.PlayerGui);gui.Name="CatalogAvatarStartupCheck";gui.Enabled=false
        local host=Instance.new("ScrollingFrame",gui);host.Size=UDim2.fromOffset(380,500)
        local controller=modules.CharacterStates.new(game.Players.LocalPlayer)
        local visual
        local ok,message=xpcall(function()
            visual=assert(modules.AvatarVisualizer.start(case.standalone and {}or {host=host,states=controller}))
            local body=assert((case.standalone and visual.panel or host):FindFirstChild("MenuBody",true))
            local row={name=case.name,visible=body.Visible,height=body.Parent.Size.Y.Offset,
                username=body:FindFirstChild("AvatarUsername",true)~=nil,tabs=0,pages=0}
            for _,id in ipairs({"avatar","weapons","effects","clone","states"})do
                if body:FindFirstChild("Tab_"..id)then row.tabs+=1 end
                if body:FindFirstChild("Page_"..id)then row.pages+=1 end
            end
            results[#results+1]=row
        end,debug.traceback)
        if visual and visual.stop then visual.stop(false)end
        controller:close();gui:Destroy()
        assert(ok,message)
    end
    for _,row in ipairs(results)do
        assert(row.username and row.tabs==5 and row.pages==5,"Avatar controls did not initialize")
        if row.name=="standalone-collapsed"then assert(not row.visible and row.height==44,"Standalone collapse stopped working")
        else assert(row.visible and row.height==504,"Embedded Avatar stayed collapsed")end
    end
    return results
end
