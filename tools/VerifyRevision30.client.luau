-- Reversible local previews only. Never purchases, Drop, Eat or native weapon activation.
assert(game.GameId==994732206)
local p=game.Players.LocalPlayer
local out="blox-catalog-revision30-check.json"
local report={version="12.30",complete=false,checks={},weapons={}}
local function save()writefile(out,game.HttpService:JSONEncode(report))end
save()
local function click(button,root)
    assert(button:IsDescendantOf(root))
    for _,signal in ipairs({button.Activated,button.MouseButton1Click})do
        local cs=getconnections(signal)
        if #cs==1 and type(cs[1].Function)=="function"then cs[1].Function();task.wait(.15);return end
    end
    error("Own UI callback unavailable")
end
local state,gui
local ok,why=xpcall(function()
    gui=assert(loadstring(readfile("blox-catalog-sim-v12.30.lua")))()
    local env=type(getgenv)=="function"and getgenv()or _G
    local deadline=os.clock()+12
    repeat task.wait(.1);state=env.__bloxCatalogVisualWeaponPicker until state or os.clock()>deadline
    assert(state and state.alive and gui:GetAttribute("Version")=="12.30")
    click(gui.Panel.Navigation.Avatar,gui)
    assert(gui.Panel.Visible and gui.Panel.AvatarHost.Visible and state.panel:IsDescendantOf(gui.Panel.AvatarHost))
    assert(not p.PlayerGui:FindFirstChild("BloxCatalogVisualizer")and not state.panel.Header.Visible)
    report.checks.embeddedAvatar=true
    assert(state.gui:FindFirstChild("WeaponEnabled",true),"Weapon ON/OFF missing")
    local baseline={}
    local animate=p.Character:FindFirstChild("Animate")
    local animations={}
    if animate then for _,node in ipairs(animate:GetDescendants())do
        if node:IsA("Animation")then animations[node]=node.AnimationId end
    end end
    for _,node in ipairs(p.Character:GetDescendants())do
        if node:IsA("Motor6D")then baseline[node]={c0=node.C0,c1=node.C1}
        elseif node:IsA("BasePart")and node.Parent==p.Character then baseline[node]={size=node.Size}end
    end
    deadline=os.clock()+25
    repeat task.wait(.1)until not state.avatarBusy or os.clock()>deadline
    local username=state.panel:FindFirstChild("AvatarUsername",true).Text
    assert(username~="","An existing avatar username is required for the cosmetic regression")
    local previous=state.originalAppearance
    state.ApplyAvatar(username)
    deadline=os.clock()+25
    repeat task.wait(.1)until not state.avatarBusy or os.clock()>deadline
    assert(state.originalAppearance and state.originalAppearance~=previous,"Avatar Apply did not complete")
    if state.originalAppearance then assert(not state.originalAppearance.bodyDisplay,"Blox avatar must retain native body")end
    for node,value in pairs(baseline)do
        if value.c0 then assert(node.C0==value.c0 and node.C1==value.c1,"Apply replaced Blox joints")
        else assert(node.Size==value.size,"Apply changed Blox body proportions")end
    end
    for node,id in pairs(animations)do assert(node.Parent and node.AnimationId==id,"Apply replaced native locomotion clips")end
    report.checks.nativeAnimationIds=true
    report.checks.nativeBodyAndJoints=true
    state.Weapon:Scan(nil,nil,true)
    local definitions=state.Weapon:GetDefinitions()
    report.discovered=#definitions
    local wanted={Hammer=true,HammerArcsteel=true,Cannon=true,CannonArcsteel=true}
    local ids={}
    for _,d in ipairs(definitions)do
        local lower=d.name:lower():gsub("[^%w]","")
        assert(lower~="dragontalon"and lower~="rengoku","Personal base Tools must not appear in the picker")
        if wanted[d.name]then ids[d.name]=d.id end
    end
    for _,name in ipairs({"Hammer","HammerArcsteel","Cannon","CannonArcsteel"})do
        local id=assert(ids[name],"Missing requested weapon "..name)
        state.Weapon:SetMode(id)
        deadline=os.clock()+7
        repeat task.wait(.1)until state.Weapon.mode==id and state.Weapon.host or os.clock()>deadline
        assert(state.Weapon.mode==id and state.Weapon.host,"Could not equip "..name..": "..tostring(state.Weapon.lastError))
        local prepared=state.Weapon.prepared
        local _,size=prepared.model:GetBoundingBox()
        assert(math.max(size.X,size.Y,size.Z)<=4.51,"Weapon still exceeds held scale")
        assert(state.Weapon.host.Parent==p.Character)
        state.Weapon:ApplyIcon(state.Weapon.host)
        assert(state.Weapon.directHotbar and state.Weapon.directHotbar.Parent,"Native hotbar model thumbnail missing")
        if name=="Hammer"then
            local shoulder
            for _,node in ipairs(p.Character:GetDescendants())do
                if node:IsA("Motor6D")and (node.Name=="RightShoulder"or node.Name=="Right Shoulder")then shoulder=node;break end
            end
            assert(shoulder,"Right shoulder unavailable")
            local rest=shoulder.C0
            state.Weapon:Attack();task.wait(.18);local first=shoulder.C0
            assert(not first:FuzzyEq(rest,.001),"Swing did not move the shoulder")
            task.wait(.45);assert(shoulder.C0:FuzzyEq(rest,.001),"Swing did not restore the shoulder")
            state.Weapon:Attack();task.wait(.18)
            assert(not shoulder.C0:FuzzyEq(first,.001)and not shoulder.C0:FuzzyEq(rest,.001),"Second swing did not alternate")
            task.wait(.45);assert(shoulder.C0:FuzzyEq(rest,.001))
            report.checks.alternatingArmSwing=true
        end
        table.insert(report.weapons,{name=name,id=id,scale=prepared.displayScale,size={size.X,size.Y,size.Z},parts=#prepared.parts,hotbar=true})
        save()
    end
    local host=state.Weapon.host
    state.Weapon:Disable()
    assert(not host.Parent and not state.Weapon.directHotbar)
    report.checks.weaponOffCleanup=true
    deadline=os.clock()+15
    repeat
        local read,raw=pcall(readfile,"blox-catalog-weapon-archive-v1.json")
        if read then
            local decoded,data=pcall(game.HttpService.JSONDecode,game.HttpService,raw)
            if decoded and data.entries then
                local count=0;for _ in pairs(data.entries)do count+=1 end;report.retained=count
                local all=true;for _,id in pairs(ids)do if not data.entries[id]then all=false end end
                if all then report.checks.savedFourModels=true;break end
            end
        end
        task.wait(.2)
    until os.clock()>deadline
    assert(report.checks.savedFourModels,"Weapon archive not complete")
    report.checks.pickerFiltering=true
end,debug.traceback)
if state and state.Weapon then pcall(state.Weapon.Disable,state.Weapon)end
report.complete=true;report.passed=ok;if not ok then report.error=tostring(why)end
save();print("Revision30 | passed="..tostring(ok))
