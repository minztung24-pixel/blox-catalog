local GiftMask = {}

function GiftMask.new(playerGui, getPlayers)
    getPlayers=getPlayers or function()return game:GetService("Players"):GetPlayers()end
    local self, saved = {hidden=false}, {}
    local function restore(row)
        local entry=saved[row]
        if entry and row.Parent and row.Visible==entry.written then row.Visible=entry.original end
        saved[row]=nil
    end
    local function playerRow(row, players)
        local button=row:FindFirstChild("TextButton")
        if button then
            local store,global=button:FindFirstChild("Store"),button:FindFirstChild("Global")
            if store and store:IsA("GuiObject")and store.Visible or global and global:IsA("GuiObject")and global.Visible then return false end
            local gift=button:FindFirstChild("Gift")
            if gift and gift:IsA("GuiObject")and gift.Visible then return true end
        end
        local labels={}
        for _,node in ipairs(row:GetDescendants())do
            if node:IsA("TextLabel")or node:IsA("TextButton")then
                if node.Text=="Store into Inventory"or node.Text=="Global:"then return false end
                labels[node.Text]=true
            end
        end
        for _,player in ipairs(players)do
            if row:GetAttribute("UserId")==player.UserId or labels["@"..player.Name]
                or labels[player.Name]or labels[player.DisplayName]then return true end
        end
        return false
    end
    function self:refresh()
        local screen = playerGui:FindFirstChild("GiftWindow")
        local window = screen and screen:FindFirstChild("Window")
        local content = window and window:FindFirstChild("Content")
        local list = content and content:FindFirstChild("PlayerList")
        local navigation = content and content:FindFirstChild("Navigation")
        local search = navigation and navigation:FindFirstChild("SearchFrame")
        local box = search and search:FindFirstChild("TextBox")
        if box and box:IsA("TextBox")and box.Text:find("%S")then
            -- Search has already filtered these rows; restoring old visibility would undo it.
            table.clear(saved)
            return
        end
        local hidden=self.hidden
        local current={}
        if list and hidden then
            local players=getPlayers()
            for _,row in ipairs(list:GetChildren())do
                if row:IsA("GuiObject")and playerRow(row,players)then
                    current[row]=true
                    local entry=saved[row]
                    if not entry then entry={original=row.Visible};saved[row]=entry end
                    if entry.written~=nil and row.Visible~=entry.written then entry.original=row.Visible end
                    row.Visible=false;entry.written=false
                end
            end
        end
        for row in pairs(saved)do if not current[row]then restore(row)end end
    end
    function self:setHidden(hidden)
        self.hidden = hidden == true; self:refresh()
    end
    local connection = game:GetService("RunService").PreRender:Connect(function()
        self:refresh()
    end)
    function self:close()
        connection:Disconnect()
        self:setHidden(false)
    end
    return self
end
return GiftMask
