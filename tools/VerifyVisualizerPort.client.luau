-- Own ported UI/visual previews only; no purchases, attacks on native Tools, Drop or Eat.
assert(game.GameId==994732206)
local http=game.HttpService
local player=game.Players.LocalPlayer
local report={version="12.29",complete=false,passed=false,checks={}}
local output="blox-catalog-visualizer-port-check-v1.json"
local gui,state
local function save()writefile(output,http:JSONEncode(report))end
save()
local function click(button,root)
    assert(button and button:IsDescendantOf(root),"Only own UI controls")
    for _,signal in ipairs({button.Activated,button.MouseButton1Click})do
        local callbacks=getconnections(signal)
        if #callbacks==1 and type(callbacks[1].Function)=="function"then callbacks[1].Function();task.wait(.2);return end
    end
    error("Own callback unavailable")
end
local ok,message=xpcall(function()
    gui=assert(loadstring(readfile("blox-catalog-sim-v12.29.lua"),"BloxCatalog12.29"))()
    local env=type(getgenv)=="function"and getgenv()or _G
    local deadline=os.clock()+12
    repeat
        state=env.__bloxCatalogVisualWeaponPicker
        if not state then task.wait(.1)end
    until state or os.clock()>=deadline
    assert(state and state.alive and state.gui and state.Weapon,"Port did not initialize")
    assert(gui:GetAttribute("Version")=="12.29"and not state.gui.Enabled)
    click(gui.Panel.Navigation.Avatar,gui)
    assert(state.gui.Enabled and not gui.Panel.Visible,"Avatar navigation did not open the port")
    report.checks.navigation=true
    assert(state.gui:FindFirstChild("MotionBundleId",true),"Custom animation bundle input missing")
    assert(type(state.CloseClone)=="function"and type(state.SetDeveloperCompanionStyle)=="function")
    report.checks.cloneAndTitles=true
    local animate=player.Character and player.Character:FindFirstChild("Animate")
    local none=animate and animate:FindFirstChild("toolnone")
    report.nativeHoldAnimationAvailable=none and none:FindFirstChildWhichIsA("Animation",true)~=nil or false
    state.Weapon:Scan(nil,nil,false)
    local definitions=state.Weapon:GetDefinitions()
    report.weaponDefinitions=#definitions
    assert(#definitions>0,"No loaded weapon candidates found")
    local selected
    for _,definition in ipairs(definitions)do
        if definition.source and #definition.source:GetDescendants()<=128 then
            selected=selected or definition
            if definition.name:lower():gsub("%s","")=="rengoku"then selected=definition;break end
        end
    end
    assert(selected,"No bounded weapon candidate")
    report.selected=selected.name
    local fruitGrips={}
    for _,root in pairs({player.Backpack,player.Character})do for _,tool in ipairs(root:GetChildren())do
        if tool:IsA("Tool")and tool.ToolTip=="Fruits"then fruitGrips[tool]=tool.Grip end
    end end
    state.Weapon:SetMode(selected.id)
    local deadline=os.clock()+8
    repeat task.wait(.1)until state.Weapon.host or os.clock()>=deadline
    local host=assert(state.Weapon.host,"Independent weapon host unavailable")
    assert(host.Parent==player.Character and host:GetAttribute("BloxCatalogVisualWeapon"))
    assert(state.Weapon.handle==host:FindFirstChild("Handle"))
    local backpack=player.PlayerGui:FindFirstChild("Backpack")
    if backpack then
        for _,node in ipairs(backpack:GetDescendants())do
            if node:IsA("GuiButton")then
                for _,connection in ipairs(getconnections(node.Activated))do
                    if type(connection.Function)=="function"then
                        for _,value in pairs(debug.getupvalues(connection.Function))do
                            if type(value)=="table"and type(value.Tools)=="table"and table.find(value.Tools,host)then report.nativeHotbarSlot=value.Slot end
                        end
                    end
                end
            end
        end
    end
    assert(report.nativeHotbarSlot~=nil,"Independent preview did not reach the native hotbar")
    for fruit,grip in pairs(fruitGrips)do assert(fruit.Parent and fruit.Grip==grip,"Fruit Grip was changed")end
    report.checks.independentWeapon=true
    report.checks.fruitGripPreserved=true
    state.Weapon:Disable()
    assert(not state.Weapon.host)
    report.checks.weaponCleanup=true
    local motion=assert(loadstring(readfile("codex-motion-packs-v12.29.lua")))()
    local fixture=Instance.new("Tool");fixture.Name="Codex hold-pose check";fixture.ToolTip="Fruits";fixture.Enabled=false
    fixture:SetAttribute("BloxCatalogOwned",true)
    local handle=Instance.new("Part");handle.Name="Handle";handle.Size=Vector3.new(.2,.2,.2)
    handle.Transparency=1;handle.CanCollide=false;handle.Massless=true;handle.Parent=fixture
    fixture.Parent=player.Backpack
    local grip=fixture.Grip
    local stopHold=motion.holdFruit(player,function()return true end)
    local held,problem=pcall(function()
        player.Character.Humanoid:EquipTool(fixture)
        local deadline=os.clock()+9
        repeat task.wait(.1)until fixture:GetAttribute("BloxCatalogHoldPose")=="NativeToolNone"or fixture:GetAttribute("BloxCatalogHoldPose")=="Failed"or os.clock()>deadline
        report.holdPose=fixture:GetAttribute("BloxCatalogHoldPose")
        assert(report.holdPose=="NativeToolNone","Native hold clip did not load")
        assert(fixture.Grip==grip,"Hold helper changed Fruit Grip")
    end)
    stopHold();fixture:Destroy();assert(held,problem)
    report.checks.nativeHoldPose=true
    if not state.originalAppearance then
        local path="BloxCatalog_Visualizer_"..tostring(game.PlaceId)..".json"
        local saved,raw=pcall(readfile,path)
        local username,avatar=state.Settings.username,state.Settings.avatar
        local originals={}
        for _,node in ipairs(player.Character:GetDescendants())do
            if node:IsA("BasePart")then originals[node]={parent=node.Parent,transparency=node.LocalTransparencyModifier}end
        end
        local restored,why=pcall(function()
            state.ApplyAvatar(player.Name)
            local deadline=os.clock()+25
            repeat task.wait(.1)until not state.avatarBusy or os.clock()>deadline
            assert(not state.avatarBusy and state.originalAppearance,"Self-avatar preview failed")
            for _,button in ipairs(state.gui:GetDescendants())do
                if button:IsA("TextButton")and button.Text=="Khôi phục"then click(button,state.gui);break end
            end
            assert(not state.originalAppearance,"Avatar restore failed")
            for part,entry in pairs(originals)do assert(part.Parent==entry.parent and part.LocalTransparencyModifier==entry.transparency,"Avatar restore changed original parts")end
        end)
        if state.originalAppearance then
            for _,button in ipairs(state.gui:GetDescendants())do
                if button:IsA("TextButton")and button.Text=="Khôi phục"then pcall(click,button,state.gui);break end
            end
        end
        state.Settings.username=username;state.Settings.avatar=avatar
        if saved then writefile(path,raw)end
        assert(restored,why);report.checks.avatarApplyRestore=true
    end
    for _,button in ipairs(state.gui.Controls.Header:GetChildren())do
        if button:IsA("TextButton")and button.Text=="B"then click(button,state.gui);break end
    end
    assert(gui.Panel.Visible and not state.gui.Enabled,"Return-to-Catalog navigation failed")
    report.checks.returnToCatalog=true
end,debug.traceback)
if state and state.Weapon then pcall(state.Weapon.Disable,state.Weapon)end
report.complete=true;report.passed=ok
if not ok then report.error=tostring(message)end
save();print("Visualizer port check saved | passed="..tostring(ok))
