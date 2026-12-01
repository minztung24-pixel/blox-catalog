local MotionPacks = {}
local poses = {"idle", "walk", "run", "jump", "fall", "climb", "swim"}

function MotionPacks.bundle(raw, resolve, services)
    assert(type(raw) == "string" and raw:match("^%d+$"), "Nhập ID bundle chuyển động dạng số")
    local id = tonumber(raw)
    assert(id and id > 0 and id <= 9007199254740991, "ID bundle không hợp lệ")
    local asset = services and services.asset or game:GetService("AssetService")
    local market = services and services.market or game:GetService("MarketplaceService")
    local details = asset:GetBundleDetailsAsync(id)
    assert(type(details) == "table" and type(details.Items) == "table" and #details.Items <= 40, "Bundle không hợp lệ hoặc quá lớn")
    local types = {}
    for _, pose in ipairs(poses) do
        local name = pose:sub(1,1):upper() .. pose:sub(2) .. "Animation"
        types[Enum.AssetType[name].Value] = pose
    end
    local assets = {}
    for _, item in ipairs(details.Items) do
        if item.Type == "Asset" then
            local info = market:GetProductInfoAsync(item.Id, Enum.InfoType.Asset)
            local pose = types[info.AssetTypeId]
            if pose then assert(not assets[pose], "Bundle có nhiều clip " .. pose); assets[pose] = item.Id end
        end
    end
    for _, pose in ipairs(poses) do assert(assets[pose], "Bundle thiếu chuyển động " .. pose) end
    return resolve(assets, poses)
end

function MotionPacks.holdFruit(player, active)
    local currentTool, track, animation, character, started
    local function stop()
        if track then pcall(track.Stop, track, .1); track:Destroy(); track = nil end
        if animation then animation:Destroy(); animation = nil end
        currentTool = nil
    end
    local age = 0
    local connection = game:GetService("RunService").Heartbeat:Connect(function(dt)
        age += dt; if age < .15 then return end; age = 0
        if track and currentTool and currentTool:GetAttribute("BloxCatalogHoldPose") == "Loading" then
            if track.Length > 0 then currentTool:SetAttribute("BloxCatalogHoldPose", "NativeToolNone")
            elseif os.clock() - started > 8 then
                currentTool:SetAttribute("BloxCatalogHoldPose", "Failed")
                track:Stop(.1); track:Destroy(); track = nil
            end
        end
        local model = player.Character
        local tool
        if active() and model then
            for _, child in ipairs(model:GetChildren()) do
                if child:IsA("Tool") and child:GetAttribute("BloxCatalogOwned") and child.ToolTip == "Fruits" then tool = child; break end
            end
        end
        if tool == currentTool and character == model then return end
        stop(); character = model
        if not tool then return end
        currentTool = tool
        local animate = model:FindFirstChild("Animate")
        local group = animate and animate:FindFirstChild("toolnone")
        local source = group and group:FindFirstChildWhichIsA("Animation", true)
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
        if not source or not animator or source.AnimationId == "" then tool:SetAttribute("BloxCatalogHoldPose", "Unavailable"); return end
        animation = source:Clone()
        local ok, result = pcall(animator.LoadAnimation, animator, animation)
        if not ok then tool:SetAttribute("BloxCatalogHoldPose", "Failed"); return end
        track = result; track.Priority = Enum.AnimationPriority.Action; track.Looped = true; track:Play(.1)
        started = os.clock(); tool:SetAttribute("BloxCatalogHoldPose", "Loading")
    end)
    return function() connection:Disconnect(); stop() end
end
return MotionPacks
