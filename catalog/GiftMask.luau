local GiftMask = {}

function GiftMask.new(playerGui)
    local self = {hidden = false}
    local list, original, written
    local function restore()
        if list and list.Parent and list.Visible == written then list.Visible = original end
        list, original, written = nil, nil, nil
    end
    function self:refresh()
        local screen = playerGui:FindFirstChild("GiftWindow")
        local window = screen and screen:FindFirstChild("Window")
        local content = window and window:FindFirstChild("Content")
        local current = content and content:FindFirstChild("PlayerList")
        if not current or not current:IsA("GuiObject") then restore(); return end
        if current ~= list then restore(); list = current; original = current.Visible end
        local navigation = content:FindFirstChild("Navigation")
        local search = navigation and navigation:FindFirstChild("SearchFrame")
        local box = search and search:FindFirstChild("TextBox")
        local searching = box and box:IsA("TextBox") and box.Text:find("%S") ~= nil
        local visible = original and (not self.hidden or searching) or false
        if written ~= nil and list.Visible ~= written then original = list.Visible; visible = original and (not self.hidden or searching) or false end
        list.Visible = visible; written = visible
    end
    function self:setHidden(hidden)
        self.hidden = hidden == true; self:refresh()
    end
    local age = 0
    local connection = game:GetService("RunService").Heartbeat:Connect(function(dt)
        age += dt
        if age >= .15 then age = 0; self:refresh() end
    end)
    function self:close() connection:Disconnect(); restore() end
    return self
end
return GiftMask
