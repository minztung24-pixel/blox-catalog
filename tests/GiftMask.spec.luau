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
    local label=Instance.new("TextLabel",row);label.Text="Alice"
    local other=Instance.new("Frame",list);other:SetAttribute("UserId",654)
    local otherLabel=Instance.new("TextLabel",other);otherLabel.Text="Bob"
    local mask=GiftMask.new(pg,function()return {{Name="Alice",DisplayName="Alice",UserId=987},{Name="Bob",DisplayName="Bob",UserId=654}}end)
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
        box.Text="OutsideUser"
        -- The native search already filtered its server rows before the next render.
        row.Visible=false;late.Visible=false;other.Visible=false
        mask:refresh()
        assert(not row.Visible and not late.Visible and not other.Visible,"Typing a Global query must not restore stale server visibility")
        local result=Instance.new("Frame",list)
        local resultLabel=Instance.new("TextLabel",result);resultLabel.Text="OutsideUser"
        mask:refresh();mask:refresh()
        assert(result.Visible and not row.Visible and not other.Visible and store.Visible and global.Visible,"Keep only the native Global result after Enter")
        box.Text="Alice";row.Visible=true;late.Visible=true;other.Visible=false;result.Visible=false;mask:refresh()
        assert(row.Visible and late.Visible and not other.Visible,"A matching current-server player can still be a Global result")
        mask:setHidden(false)
        assert(row.Visible and not other.Visible and not result.Visible,"Turning OFF during search must preserve the native filter")
        box.Text="";row.Visible=true;late.Visible=true;other.Visible=false
        mask:setHidden(true)
        box.Text="";mask:refresh();assert(not row.Visible)
        mask:setHidden(false);assert(row.Visible and late.Visible and not other.Visible,"Restore the original visibility outside search")
        mask:setHidden(true)
        box.Text="OutsideUser";row.Visible=false;late.Visible=false
        mask:close()
        assert(not row.Visible and not late.Visible,"Closing before the next render must not undo an active search")
    end)
    mask:close();pg:Destroy();assert(ok,why)
    return "Gift masking preserves native Global filtering, delayed results, matching server users, OFF and close"
end
