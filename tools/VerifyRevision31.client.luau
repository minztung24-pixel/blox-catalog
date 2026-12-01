-- Reversible previews only; no purchases, remote combat, fruit use or inventory actions.
assert(game.GameId==994732206)
local p=game.Players.LocalPlayer
local report={version="12.31",complete=false,checks={},weapons={}}
local function save()writefile("blox-catalog-revision31-check.json",game.HttpService:JSONEncode(report))end
local state
local ok,why=xpcall(function()
    local gui=assert(loadstring(readfile("blox-catalog-sim-v12.31.lua")))()
    local env=type(getgenv)=="function"and getgenv()or _G
    local deadline=os.clock()+15
    repeat task.wait(.1);state=env.__bloxCatalogVisualWeaponPicker until state or os.clock()>deadline
    assert(state and state.alive and gui:GetAttribute("Version")=="12.31")
    local baseline={}
    for _,node in ipairs(p.Character:GetDescendants())do
        if node:IsA("Motor6D")then baseline[node]={c0=node.C0,c1=node.C1}
        elseif node:IsA("BasePart")and node.Parent==p.Character then baseline[node]={size=node.Size}end
    end
    task.wait(2.5)
    deadline=os.clock()+30
    repeat task.wait(.1)until not state.avatarBusy or os.clock()>deadline
    local username=state.panel:FindFirstChild("AvatarUsername",true).Text
    assert(username~="","Enter an avatar username for the live appearance regression")
    local old=state.originalAppearance
    state.ApplyAvatar(username)
    deadline=os.clock()+30
    repeat task.wait(.1)until not state.avatarBusy or os.clock()>deadline
    local snapshot=assert(state.originalAppearance,"Avatar Apply did not complete")
    assert(snapshot~=old and snapshot.bodyDisplay,"Full avatar body/head display is required")
    local body=snapshot.bodyDisplay.model
    assert(body:FindFirstChild("Head")and body:FindFirstChildOfClass("Humanoid"))
    for node,value in pairs(baseline)do
        if value.c0 then assert(node.C0==value.c0 and node.C1==value.c1,"Apply changed native Blox joints")
        else assert(node.Size==value.size,"Apply changed native Blox body geometry")end
    end
    report.checks.fullAvatarAndNativeRig=true;save()
    state.Weapon:Scan(nil,nil,true)
    local definitions=state.Weapon:GetDefinitions()
    report.discovered=#definitions
    for _,def in ipairs(definitions)do
        state.Weapon:SetMode(def.id)
        deadline=os.clock()+8
        repeat task.wait(.1)until not state.Weapon.pendingToken or os.clock()>deadline
        assert(state.Weapon.mode==def.id and state.Weapon.host,"Equip failed: "..def.name.." / "..tostring(state.Weapon.lastError))
        local host,prepared=state.Weapon.host,state.Weapon.prepared
        assert(host.Parent==p.Character,"Host not held: "..def.name.." / "..tostring(host.Parent).." / "..host.ToolTip)
        local owned=0
        for _,root in ipairs({p.Character,p.Backpack})do for _,tool in ipairs(root:GetChildren())do
            if tool:IsA("Tool")and tool:GetAttribute("BloxCatalogVisualWeapon")then owned+=1 end
        end end
        assert(owned==1,"Switching weapons left a previous preview Tool")
        state.Weapon:ApplyIcon(host)
        assert(state.Weapon.directHotbar and state.Weapon.directHotbar.Parent,"Native hotbar thumbnail unavailable: "..def.name)
        for _,entry in ipairs(state.Weapon.directIcons or {})do assert(entry.image.ImageTransparency==1,"Old hotbar icon is still visible")end
        local binds={}
        for _,node in ipairs(p.Character:GetDescendants())do if node:IsA("Motor6D")then binds[node]=node.C0 end end
        state.Weapon:Attack();task.wait(.15)
        for node,rest in pairs(binds)do assert(node.C0==rest,"Swing changed native joint bind pose")end
        local playing=false
        for _,track in ipairs(p.Character.Humanoid.Animator:GetPlayingAnimationTracks())do
            if track.Priority==Enum.AnimationPriority.Action and track.IsPlaying then playing=true end
        end
        table.insert(report.weapons,{name=def.name,scale=prepared.displayScale,effects=#prepared.effects,
            source=prepared.sourcePath,sourceAnimations=#prepared.animations,playing=playing,oldIconsHidden=#(state.Weapon.directIcons or {})})
        save()
    end
    local host=state.Weapon.host
    state.Weapon:Disable()
    assert(not host.Parent and not state.Weapon.directHotbar)
    report.checks.weaponCleanup=true
end,debug.traceback)
if state and state.Weapon then pcall(state.Weapon.Disable,state.Weapon)end
report.complete=true;report.passed=ok;if not ok then report.error=tostring(why)end
save();print("Revision31 | passed="..tostring(ok))
