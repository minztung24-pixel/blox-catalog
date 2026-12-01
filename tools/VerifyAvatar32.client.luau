-- Compare Apply output with the native body policy; restore the initial avatar afterwards.
assert(game.GameId==994732206)
local p=game.Players.LocalPlayer
local character=assert(p.Character)
local humanoid=assert(character:FindFirstChildOfClass("Humanoid"))
local report={version="12.32",complete=false,checks={}}
local function save()writefile("blox-catalog-avatar32-check.json",game.HttpService:JSONEncode(report))end
local env=type(getgenv)=="function"and getgenv()or _G
local old=env.__bloxCatalogVisualWeaponPicker
assert(not old or not old.originalAppearance,"Capture the native body before Apply")
local previousGui=p.PlayerGui:FindFirstChild("BloxCatalogSim")
local input=previousGui and previousGui:FindFirstChild("AvatarUsername",true)
local username=(...)or input and input.Text
local baseline={}
for _,node in ipairs(character:GetDescendants())do
    if node:IsA("Motor6D")then baseline[node]={c0=node.C0,c1=node.C1}
    elseif node:IsA("BasePart")and node.Parent==character then baseline[node]={size=node.Size}end
end
local state
local function click(button)
    local connections=getconnections(button.MouseButton1Click)
    assert(#connections==1 and type(connections[1].Function)=="function")
    connections[1].Function()
end
local function restore()
    for _,button in ipairs(state.panel:GetDescendants())do
        if button:IsA("TextButton")and button.Text=="Khôi phục"then click(button);return end
    end
    error("Own Restore Avatar button missing")
end
local ok,why=xpcall(function()
    local gui=assert(loadstring(readfile("blox-catalog-sim-v12.32.lua")))()
    local deadline=os.clock()+15
    repeat task.wait(.1);state=env.__bloxCatalogVisualWeaponPicker until state or os.clock()>deadline
    assert(state and gui:GetAttribute("Version")=="12.32")
    task.wait(2.5)
    local names={{label="currentAccount",name=p.Name}}
    if username and username~=""and username~=p.Name then table.insert(names,{label="inputAccount",name=username})end
    for _,case in ipairs(names)do
        state.ApplyAvatar(case.name)
        deadline=os.clock()+30
        repeat task.wait(.1)until not state.avatarBusy or os.clock()>deadline
        local body=assert(state.originalAppearance and state.originalAppearance.bodyDisplay)
        assert(body.rig==humanoid.RigType.Name,"Display must use the game's rig")
        local row={case=case.label,rig=body.rig,maxPartDifference=0}
        if case.label=="currentAccount"then
            for _,part in ipairs(body.model:GetChildren())do
                local actual=character:FindFirstChild(part.Name)
                if part:IsA("BasePart")and actual and actual:IsA("BasePart")then
                    row.maxPartDifference=math.max(row.maxPartDifference,(part.Size-actual.Size).Magnitude)
                end
            end
            assert(row.maxPartDifference<.001,"Own account display does not match the native body dimensions")
        end
        local applied=body.renderer:GetAppliedDescription()
        local native=humanoid:GetAppliedDescription()
        for _,key in ipairs({"HeightScale","WidthScale","DepthScale","HeadScale","BodyTypeScale","ProportionScale"})do
            assert(math.abs(applied[key]-native[key])<.0001,"Incorrect game body scale "..key)
        end
        applied:Destroy();native:Destroy()
        for node,value in pairs(baseline)do
            if value.c0 then assert(node.C0==value.c0 and node.C1==value.c1,"Changed the real character joints")
            else assert(node.Size==value.size,"Changed the real character size")end
        end
        table.insert(report.checks,row);save()
        restore()
        assert(not state.originalAppearance)
    end
end,debug.traceback)
if state and state.originalAppearance then pcall(restore)end
report.complete=true;report.passed=ok;if not ok then report.error=tostring(why)end
save()
