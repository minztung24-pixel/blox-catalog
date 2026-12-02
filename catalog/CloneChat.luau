local Chat={}
local function clean(text)
    if type(text)~="string"then return nil end
    text=text:match("^%s*(.-)%s*$")
    local count=utf8.len(text)
    if not count or count<1 or count>200 then return nil end
    return text
end
local function display(actor,text)
    local head=actor.model:FindFirstChild("Head")or actor.model:FindFirstChild("HumanoidRootPart")
    if not head then error("Clone head is unavailable")end
    local service=game:GetService("TextChatService")
    local config=service:FindFirstChildOfClass("BubbleChatConfiguration")
    if config and config.Enabled then
        local ok=pcall(service.DisplayBubble,service,head,text)
        if ok then return end
    end
    local previous=head:FindFirstChild("CatalogCloneBubble");if previous then previous:Destroy()end
    local length=utf8.len(text)
    local bubble=Instance.new("BillboardGui");bubble.Name="CatalogCloneBubble";bubble.Adornee=head
    bubble.Size=UDim2.fromOffset(math.clamp(length*7+24,70,260),math.clamp(math.ceil(length/30)*20+14,34,150))
    bubble.StudsOffsetWorldSpace=Vector3.new(0,head.Size.Y/2+4.8,0);bubble.MaxDistance=100; bubble.Parent=head
    local label=Instance.new("TextLabel",bubble);label.Size=UDim2.fromScale(1,1)
    label.BackgroundColor3=Color3.fromRGB(250,250,250);label.TextColor3=Color3.fromRGB(40,40,40)
    label.Font=Enum.Font.Gotham;label.TextSize=14;label.TextWrapped=true;label.RichText=false;label.Text=text;label.BorderSizePixel=0
    local corner=Instance.new("UICorner",label);corner.CornerRadius=UDim.new(0,12)
    local padding=Instance.new("UIPadding",label);padding.PaddingLeft=UDim.new(0,10);padding.PaddingRight=UDim.new(0,10)
    task.delay(6,function()if bubble.Parent then bubble:Destroy()end end)
end
function Chat.new(api)
    local self={lines={},nextIndex=1}
    local function write(lines,nextIndex)
        if type(api.write)~="function"then return false,"Không lưu được tệp chat trên máy này."end
        local ok,why=pcall(function()api.write(api.path,api.http:JSONEncode({lines=lines,nextIndex=nextIndex}))end)
        if not ok then return false,tostring(why)end
        return true
    end
    function self:save(raw)
        if type(raw)~="string"or #raw>50000 then return false,"Danh sách chat quá dài."end
        local lines={}
        for line in (raw:gsub("\r\n","\n"):gsub("\r","\n").."\n"):gmatch("(.-)\n")do
            if line:match("%S")then
                local text=clean(line)
                if not text then return false,"Mỗi dòng cần từ 1 đến 200 ký tự."end
                lines[#lines+1]=text
                if #lines>100 then return false,"Tối đa 100 dòng chat."end
            end
        end
        local ok,why=write(lines,1)
        if not ok then return false,why end
        self.lines=lines;self.nextIndex=1
        return true
    end
    function self:say(actor,raw)
        local text=clean(raw)
        if not text then return false,"Nhập nội dung từ 1 đến 200 ký tự."end
        if not actor or actor.closed or not actor.model.Parent then return false,"Tạo clone trước khi chat."end
        local ok,why=pcall(api.display or display,actor,text)
        if not ok then return false,tostring(why)end
        return true
    end
    function self:afterTrade(actor,token)
        if self.lastTrade==token then return false end
        self.lastTrade=token
        if #self.lines==0 then return false end
        local ok,why=self:say(actor,self.lines[self.nextIndex])
        if not ok then return false,why end
        self.nextIndex=self.nextIndex%#self.lines+1
        local saved,message=write(self.lines,self.nextIndex)
        self.warning=not saved and message or nil
        return true
    end
    if type(api.read)=="function"then
        local ok,raw=pcall(api.read,api.path)
        if ok and type(raw)=="string"and #raw<=50000 then
            local decoded,value=pcall(api.http.JSONDecode,api.http,raw)
            if decoded and type(value)=="table"and type(value.lines)=="table"and #value.lines<=100 then
                local valid=true
                for _,line in ipairs(value.lines)do if not clean(line)then valid=false;break end end
                if valid then
                    self.lines=value.lines
                    local index=value.nextIndex
                    if type(index)=="number"and index%1==0 and index>=1 and index<=#self.lines then self.nextIndex=index end
                end
            end
        end
    end
    return self
end
return Chat
