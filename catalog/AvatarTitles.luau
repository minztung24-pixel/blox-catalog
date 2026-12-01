local function createDeveloperNameplate(api)
	assert(type(api) == "table", "createDeveloperNameplate requires an api table")
	for _, field in ipairs({ "Instance", "UDim2", "Color3", "Enum", "TweenService" }) do
		assert(api[field] ~= nil, "createDeveloperNameplate requires api." .. field)
	end

	local Instance = api.Instance
	local UDim = api.UDim or UDim
	local UDim2 = api.UDim2
	local Color3 = api.Color3
	local Enum = api.Enum
	local TweenInfo = api.TweenInfo or TweenInfo
	local Vector2 = api.Vector2 or Vector2
	local Vector3 = api.Vector3 or Vector3
	local ColorSequence = api.ColorSequence or ColorSequence
	local ColorSequenceKeypoint = api.ColorSequenceKeypoint or ColorSequenceKeypoint
	local TweenService = api.TweenService
	local TextService = api.TextService or game:GetService("TextService")

	local palette = {
		blue = { text = Color3.fromRGB(0, 162, 255), accent = Color3.fromRGB(58, 158, 255), surface = Color3.fromRGB(12, 31, 59) },
		sky = { text = Color3.fromRGB(132, 215, 255), accent = Color3.fromRGB(132, 215, 255), surface = Color3.fromRGB(17, 40, 60) },
		navy = { text = Color3.fromRGB(32, 122, 248), accent = Color3.fromRGB(73, 154, 255), surface = Color3.fromRGB(15, 32, 69) },
		red = { text = Color3.fromRGB(255, 44, 52), accent = Color3.fromRGB(255, 44, 52), surface = Color3.fromRGB(57, 19, 32) },
		yellow = { text = Color3.fromRGB(255, 213, 77), accent = Color3.fromRGB(255, 209, 74), surface = Color3.fromRGB(54, 41, 18) },
	}
	local entries = {}
	local enabled = true
	local colorKey = "blue"
	local shineDirection = "right"
	local height = 0.75
	local size = 1
	local titleMode = "developer"
	local displayText = ""
	local roleMode = "off"
	local cloneTitleMode = "follow"
	local cloneRoleMode = "follow"
	local companionStyles = {}
	local roleShineColor = {owner = "white", admin = "white", developer = "white", creator = "white"}
	local roleColorKey = {owner = "red", admin = "red", developer = "red", creator = "red"}
	local roleShinePalette = {
		white = Color3.fromRGB(255, 255, 255),
		yellow = Color3.fromRGB(255, 229, 101),
		red = Color3.fromRGB(255, 25, 34),
	}
	local destroyed = false
	local feature = {}
	local badgeAsset = "rbxassetid://131402628625514"
	local badgeReady = false
	local function useOriginalBadge(badge)
		badge.Image = badgeAsset
		badge.ImageRectOffset = Vector2.new(311, 326)
		badge.ImageRectSize = Vector2.new(391, 390)
	end
	task.spawn(function()
		local probe = Instance.new("ImageLabel")
		probe.Image = badgeAsset
		local fetched = false
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({probe}, function(asset, status)
				if asset == badgeAsset and status == Enum.AssetFetchStatus.Success then
					fetched = true
				end
			end)
		end)
		probe:Destroy()
		if destroyed or not fetched then return end
		badgeReady = true
		for _, entry in pairs(entries) do
			if entry.badge and entry.badge.Parent then useOriginalBadge(entry.badge) end
		end
	end)
	local function companionStyle(entry)
		return entry and companionStyles[entry.key] or nil
	end
	local function textGradient(key)
		local base = palette[key].text
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, base),
			ColorSequenceKeypoint.new(0.37, base),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.63, base),
			ColorSequenceKeypoint.new(1, base),
		})
	end
	local function playShine(entry)
		if entry.shineTween then entry.shineTween:Cancel() end
		local style = companionStyle(entry)
		local start = (style and style.direction or shineDirection) == "right" and -1.3 or 1.3
		entry.gradient.Offset = Vector2.new(start, 0)
		entry.shineTween = TweenService:Create(entry.gradient,
			TweenInfo.new(1.35, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, 1.8),
			{ Offset = Vector2.new(-start, 0) })
		entry.shineTween:Play()
	end
	local function roleGradient(selectedRole, style, colorOverride)
		local base = palette[colorOverride or (style and style.roleColor) or roleColorKey[selectedRole]].text
		local selected = (style and style[selectedRole .. "Shine"])
			or roleShineColor[selectedRole] or "white"
		local shine = roleShinePalette[selected]
		local core = shine:Lerp(Color3.fromRGB(255, 255, 255), 0.18)
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, base),
			ColorSequenceKeypoint.new(0.42, base),
			ColorSequenceKeypoint.new(0.475, shine),
			ColorSequenceKeypoint.new(0.5, core),
			ColorSequenceKeypoint.new(0.525, shine),
			ColorSequenceKeypoint.new(0.58, base),
			ColorSequenceKeypoint.new(1, base),
		})
	end
	local function playRoleShine(entry)
		if entry.roleTween then entry.roleTween:Cancel() end
		local style = companionStyle(entry)
		local start = (style and style.direction or shineDirection) == "right" and -1.3 or 1.3
		entry.roleGradient.Offset = Vector2.new(start, 0)
		entry.roleTween = TweenService:Create(entry.roleGradient,
			TweenInfo.new(1.35, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, 1.8),
			{ Offset = Vector2.new(-start, 0) })
		entry.roleTween:Play()
	end

	local function getAnchor(model)
		local root = model:FindFirstChild("HumanoidRootPart", true)
		if root and root:IsA("BasePart") then
			return root, false
		end
		local head = model:FindFirstChild("Head", true)
		if head and head:IsA("BasePart") then
			return head, true
		end
		return nil, false
	end

	local function remove(key)
		local entry = entries[key]
		if not entry then
			return
		end
		entries[key] = nil
		if entry.destroying then
			entry.destroying:Disconnect()
		end
		if entry.shineTween then entry.shineTween:Cancel() end
		if entry.roleTween then entry.roleTween:Cancel() end
		entry.gui:Destroy()
	end

	local function makeCheck(gui)
		local badge = Instance.new("ImageLabel")
		badge.Name = "DecorativeBlueCheck"
		badge.BackgroundTransparency = 1
		badge.BorderSizePixel = 0
		badge.Position = UDim2.fromScale(0.82, 0.15)
		badge.Size = UDim2.fromScale(0.13, 0.70)
		badge.Image = "rbxasset://textures/ui/VerifiedBadgeNameIcon.png"
		badge.ImageColor3 = Color3.fromRGB(255, 255, 255)
		badge.ScaleType = Enum.ScaleType.Fit
		badge.ZIndex = 10
		badge.Visible = true
		badge.Parent = gui
		if badgeReady then useOriginalBadge(badge) end
		return badge
	end

	local function updateHeight(entry)
		local style = companionStyle(entry)
		local lift = entry.anchor.Size.Y * 0.5 + 0.85
		local visual = entry.visualModel or entry.model
		local head = visual:FindFirstChild("Head", true)
		if head and head:IsA("BasePart") then
			lift = math.max(lift, head.Position.Y + head.Size.Y * 0.5
				- entry.anchor.Position.Y + 0.65)
		end
		local ok, boundsCFrame, boundsSize = pcall(function()
			return visual:GetBoundingBox()
		end)
		local boundsTop
		if ok then
			boundsTop = boundsCFrame.Position.Y + boundsSize.Y * 0.5
				- entry.anchor.Position.Y
			lift = math.max(lift, boundsTop + 0.3)
		end
		local mode = style and style.mode or entry == entries.clone
			and cloneTitleMode ~= "follow" and cloneTitleMode or titleMode
		local role = style and style.role or entry == entries.clone
			and cloneRoleMode ~= "follow" and cloneRoleMode or roleMode
		local stacked = mode == "display" and role ~= "off"
		local offset = lift + (style and style.height or height) + (stacked and 0.2 or 0)
		local humanoid = entry.model:FindFirstChildOfClass("Humanoid")
		if mode == "display" and humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then
			offset = math.max(offset - 0.35, (boundsTop or lift - 0.3) + 0.2)
		end
		entry.gui.StudsOffsetWorldSpace = Vector3.new(0, offset, 0)
	end

	local function updateStyle(entry)
		local style = companionStyle(entry)
		local mode = style and style.mode or entry == entries.clone
			and cloneTitleMode ~= "follow" and cloneTitleMode or titleMode
		local role = style and style.role or entry == entries.clone
			and cloneRoleMode ~= "follow" and cloneRoleMode or roleMode
		local chosenColor = style and style.color or colorKey
		local chosenSize = style and style.size or size
		local isDisplay = mode == "display"
		local stacked = isDisplay and role ~= "off"
		local shownName = entry.displayName or displayText
		entry.label.Text = isDisplay and (shownName ~= "" and shownName or "Display Name")
			or "[" .. mode:upper() .. "]"
		entry.label.Font = isDisplay and Enum.Font.GothamSemibold or Enum.Font.GothamBlack
		entry.label.TextColor3 = isDisplay and Color3.fromRGB(246, 248, 255)
			or palette[chosenColor].text
		entry.label.TextStrokeColor3 = isDisplay and Color3.fromRGB(5, 12, 27)
			or Color3.fromRGB(10, 3, 5)
		entry.label.TextStrokeTransparency = isDisplay and 0.72 or 0
		entry.gradient.Enabled = not isDisplay
		entry.gradient.Color = isDisplay and textGradient(chosenColor)
			or roleGradient(mode, style, chosenColor)
		entry.plate.BackgroundColor3 = palette[chosenColor].surface
		entry.stroke.Color = palette[chosenColor].accent
		entry.gui.Size = UDim2.fromScale(3.2 * chosenSize, (stacked and 1.04 or 0.64) * chosenSize)
		local labelY = stacked and 0.43 or 0
		local labelHeight = stacked and 0.57 or 1
		if isDisplay then
			local measured = TextService:GetTextSize(entry.label.Text, 100, entry.label.Font,
				Vector2.new(2000, 150))
			local labelWidth = math.clamp(measured.X / 100
				* (stacked and 1.04 or 0.64) / 3.2 * labelHeight, 0.13, 0.72)
			local groupWidth = labelWidth + 0.012 + 0.13
			local left = (1 - groupWidth) * 0.5
			entry.label.Position = UDim2.fromScale(left, labelY)
			entry.label.Size = UDim2.fromScale(labelWidth, labelHeight)
			entry.badge.Position = UDim2.fromScale(left + labelWidth + 0.012,
				stacked and 0.52 or 0.15)
		else
			entry.label.Position = UDim2.fromScale(0.05, labelY)
			entry.label.Size = UDim2.fromScale(0.72, labelHeight)
			entry.badge.Position = UDim2.fromScale(0.82, stacked and 0.52 or 0.15)
		end
		entry.badge.Size = UDim2.fromScale(0.13, stacked and 0.40 or 0.70)
		entry.roleLabel.Visible = stacked
		entry.roleGradient.Enabled = stacked
		local longRole = role == "developer" or role == "creator"
		entry.roleLabel.Position = UDim2.fromScale(longRole and 0.07 or 0.22, 0)
		entry.roleLabel.Size = UDim2.fromScale(longRole and 0.86 or 0.56, 0.40)
		if isDisplay then
			if entry.shineTween then entry.shineTween:Cancel() end
			if stacked then
				entry.roleLabel.Text = "[" .. role:upper() .. "]"
				entry.roleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
				entry.roleGradient.Color = roleGradient(role, style)
				playRoleShine(entry)
			elseif entry.roleTween then entry.roleTween:Cancel() end
		else
			if entry.roleTween then entry.roleTween:Cancel() end
			playShine(entry)
		end
		updateHeight(entry)
	end
	local function entryEnabled(key)
		local style = companionStyles[key]
		if style then return style.mode ~= "off" end
		if key == "clone" and cloneTitleMode ~= "follow" then return cloneTitleMode ~= "off" end
		return enabled
	end

	function feature:Attach(model, key, visualModel, nameOverride)
		if destroyed then
			return nil
		end
		assert(key ~= nil, "Attach requires a key")
		assert(model and model:IsA("Model"), "Attach requires a Model")

		local anchor, isHead = getAnchor(model)
		if not anchor then
			return nil
		end
		local old = entries[key]
		if old and old.model == model and old.anchor == anchor and old.gui.Parent == anchor then
			old.visualModel = visualModel
			old.displayName = nameOverride
			updateHeight(old)
			updateStyle(old)
			return old.gui
		end
		remove(key)

		local gui = Instance.new("BillboardGui")
		gui.Name = "LocalDeveloperNameplate"
		gui.Adornee = anchor
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.MaxDistance = 90
		gui.Size = UDim2.fromScale(3.2 * size, 0.64 * size)
		gui.Enabled = entryEnabled(key)

		local plate = Instance.new("Frame")
		plate.Name = "Plate"
		plate.BackgroundColor3 = palette[colorKey].surface
		plate.BackgroundTransparency = 1
		plate.BorderSizePixel = 0
		plate.ClipsDescendants = false
		plate.Size = UDim2.fromScale(1, 1)
		plate.Parent = gui

		local stroke = Instance.new("UIStroke")
		stroke.Name = "AccentStroke"
		stroke.Color = palette[colorKey].accent
		stroke.Thickness = 1.5
		stroke.Transparency = 1
		stroke.Parent = plate

		local label = Instance.new("TextLabel")
		label.Name = "DeveloperText"
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBlack
		label.Text = "Developer"
		label.TextColor3 = palette[colorKey].text
		label.TextStrokeColor3 = Color3.fromRGB(5, 12, 27)
		label.TextStrokeTransparency = 0.2
		label.TextScaled = true
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Position = UDim2.fromScale(0.05, 0)
		label.Size = UDim2.fromScale(0.72, 1)
		label.Parent = plate
		local gradient = Instance.new("UIGradient")
		gradient.Name = "TextShine"
		gradient.Color = textGradient(colorKey)
		gradient.Rotation = 16
		gradient.Parent = label

		local roleLabel = Instance.new("TextLabel")
		roleLabel.Name = "RoleText"
		roleLabel.BackgroundTransparency = 1
		roleLabel.Font = Enum.Font.GothamBlack
		roleLabel.TextScaled = true
		local roleSizeLimit = Instance.new("UITextSizeConstraint")
		roleSizeLimit.MinTextSize = 10
		roleSizeLimit.MaxTextSize = 14
		roleSizeLimit.Parent = roleLabel
		roleLabel.TextXAlignment = Enum.TextXAlignment.Center
		roleLabel.TextStrokeColor3 = Color3.fromRGB(10, 3, 5)
		roleLabel.TextStrokeTransparency = 0
		roleLabel.Position = UDim2.fromScale(0.22, 0)
		roleLabel.Size = UDim2.fromScale(0.56, 0.40)
		roleLabel.Visible = false
		roleLabel.Parent = plate
		local roleShine = Instance.new("UIGradient")
		roleShine.Name = "RoleShine"
		roleShine.Rotation = 16
		roleShine.Parent = roleLabel
		local badge = makeCheck(gui)
		gui.Parent = anchor

		local entry = { key = key, model = model, visualModel = visualModel, displayName = nameOverride, anchor = anchor, isHead = isHead, gui = gui, stroke = stroke,
			plate = plate, label = label, gradient = gradient, badge = badge,
			roleLabel = roleLabel, roleGradient = roleShine }
		entries[key] = entry
		updateHeight(entry)
		entry.destroying = model.Destroying:Connect(function()
			remove(key)
		end)
		updateStyle(entry)
		return gui
	end

	function feature:Detach(key)
		remove(key)
	end

	function feature:SetEnabled(value)
		assert(type(value) == "boolean", "SetEnabled requires a boolean")
		if destroyed then
			return
		end
		enabled = value
		for key, entry in pairs(entries) do
			entry.gui.Enabled = entryEnabled(key)
		end
	end

	function feature:SetCloneStyle(mode, role)
		assert(mode == "follow" or mode == "off" or mode == "developer"
			or mode == "creator" or mode == "owner" or mode == "admin"
			or mode == "display", "Invalid clone title mode")
		assert(role == "follow" or role == "off" or role == "owner"
			or role == "admin" or role == "developer" or role == "creator", "Invalid clone role")
		if destroyed then return end
		cloneTitleMode, cloneRoleMode = mode, role
		if entries.clone then
			entries.clone.gui.Enabled = entryEnabled("clone")
			updateStyle(entries.clone)
		end
	end

	function feature:SetCompanionStyle(index, style)
		assert(index == 1 or index == 2, "Companion index must be 1 or 2")
		assert(type(style) == "table" and (style.mode == "off" or style.mode == "developer"
			or style.mode == "creator" or style.mode == "owner"
			or style.mode == "admin" or style.mode == "display"), "Invalid companion title")
		assert(style.role == "off" or style.role == "owner" or style.role == "admin"
			or style.role == "developer" or style.role == "creator", "Invalid companion role")
		assert(palette[style.color] and palette[style.roleColor]
			and roleShinePalette[style.ownerShine]
			and roleShinePalette[style.adminShine]
			and roleShinePalette[style.developerShine]
			and roleShinePalette[style.creatorShine], "Invalid companion colors")
		assert(style.direction == "left" or style.direction == "right", "Invalid shine direction")
		assert(type(style.height) == "number" and type(style.size) == "number", "Invalid companion size")
		if destroyed then return end
		local key = "friend" .. index
		companionStyles[key] = {
			mode = style.mode, role = style.role, color = style.color,
			roleColor = style.roleColor,
			ownerShine = style.ownerShine, adminShine = style.adminShine,
			developerShine = style.developerShine, creatorShine = style.creatorShine,
			direction = style.direction, height = math.clamp(style.height, 0, 3),
			size = math.clamp(style.size, 0.7, 1.6),
		}
		if entries[key] then
			entries[key].gui.Enabled = entryEnabled(key)
			updateStyle(entries[key])
		end
	end

	function feature:SetColor(newColorKey)
		assert(palette[newColorKey] ~= nil, "SetColor accepts only blue, sky, red, or yellow")
		if destroyed then
			return
		end
		colorKey = newColorKey
		for _, entry in pairs(entries) do
			entry.plate.BackgroundColor3 = palette[colorKey].surface
			entry.stroke.Color = palette[colorKey].accent
			updateStyle(entry)
		end
	end

	function feature:SetMode(value)
		assert(value == "developer" or value == "creator" or value == "owner"
			or value == "admin" or value == "display", "Invalid title mode")
		if destroyed then return end
		titleMode = value
		for _, entry in pairs(entries) do updateStyle(entry) end
	end

	function feature:SetRole(value)
		assert(value == "off" or value == "owner" or value == "admin"
			or value == "developer" or value == "creator", "Invalid role")
		if destroyed then return end
		roleMode = value
		for _, entry in pairs(entries) do updateStyle(entry) end
	end

	function feature:SetRoleShineColor(role, value)
		assert(roleShineColor[role] ~= nil, "Invalid shine role")
		assert(roleShinePalette[value] ~= nil, "SetRoleShineColor expects white, yellow, or red")
		if destroyed then return end
		roleShineColor[role] = value
		for _, entry in pairs(entries) do updateStyle(entry) end
	end

	function feature:SetRoleColor(role, value)
		assert(roleColorKey[role] and palette[value], "SetRoleColor expects a role and color")
		if destroyed then return end
		roleColorKey[role] = value
		for _, entry in pairs(entries) do updateStyle(entry) end
	end

	function feature:SetDisplayText(value)
		if destroyed then return end
		displayText = type(value) == "string" and value:sub(1, 40) or ""
		if titleMode == "display" then
			for _, entry in pairs(entries) do updateStyle(entry) end
		end
	end

	function feature:SetShineDirection(direction)
		assert(direction == "right" or direction == "left", "Shine direction must be right or left")
		if destroyed or shineDirection == direction then return end
		shineDirection = direction
		for _, entry in pairs(entries) do updateStyle(entry) end
	end

	function feature:SetHeight(value)
		assert(type(value) == "number", "SetHeight requires a number")
		if destroyed then return end
		height = math.clamp(value, 0, 3)
		for _, entry in pairs(entries) do updateHeight(entry) end
	end

	function feature:SetSize(value)
		assert(type(value) == "number", "SetSize requires a number")
		if destroyed then return end
		size = math.clamp(value, 0.7, 1.6)
		for _, entry in pairs(entries) do updateStyle(entry) end
	end

	function feature:Destroy()
		if destroyed then
			return
		end
		destroyed = true
		for key in pairs(entries) do
			remove(key)
		end
	end

	return feature
end


return createDeveloperNameplate
