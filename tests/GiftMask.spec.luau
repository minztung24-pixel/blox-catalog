return function(GiftMask)
    local pg=Instance.new("Folder")
    local screen=Instance.new("ScreenGui",pg);screen.Name="GiftWindow"
    local window=Instance.new("Frame",screen);window.Name="Window"
    local content=Instance.new("Frame",window);content.Name="Content"
    local list=Instance.new("Frame",content);list.Name="PlayerList"
    local nav=Instance.new("Frame",content);nav.Name="Navigation"
    local search=Instance.new("Frame",nav);search.Name="SearchFrame"
    local box=Instance.new("TextBox",search);box.Name="TextBox";box.Text=""
    local store=Instance.new("TextLabel",list);store.Text="Store into Inventory"
    local global=Instance.new("TextLabel",list);global.Text="Global:"
    local row=Instance.new("Frame",list);row:SetAttribute("UserId",987)
    local mask=GiftMask.new(pg,function()return {{Name="Alice",DisplayName="Alice",UserId=987}}end)
    local ok,why=pcall(function()
        mask:setHidden(true)
        assert(not row.Visible and store.Visible and global.Visible)
        row.Visible=true
        game:GetService("RunService").PreRender:Wait()
        task.defer(coroutine.running());coroutine.yield()
        assert(not row.Visible,"Rebuilt server rows must be hidden before the next rendered frame")
        local late=row:Clone();late.Visible=true;late.Parent=list
        game:GetService("RunService").PreRender:Wait()
        task.defer(coroutine.running());coroutine.yield()
        assert(not late.Visible,"New server rows must not flash for a polling interval")
        box.Text="Alice";mask:refresh()
        assert(row.Visible and late.Visible and store.Visible and global.Visible,"Keep Global search and Store")
        box.Text="";mask:refresh();assert(not row.Visible)
        mask:setHidden(false);assert(row.Visible and late.Visible)
    end)
    mask:close();pg:Destroy();assert(ok,why)
    return "Gift rows hidden before render; Global search, Store and restoration preserved"
end
