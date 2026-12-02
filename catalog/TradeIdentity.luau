local Identity={}
function Identity.own(player,visualizer)
    return visualizer and visualizer.GetDisplayName and visualizer.GetDisplayName()or player.DisplayName
end
function Identity.new(players,users)
    local self={cache={}}
    function self:resolve(raw)
        local name=type(raw)=="string"and raw:match("^%s*(.-)%s*$"):gsub("^@","")or ""
        if #name<3 or #name>20 or not name:match("^[%w_]+$")then return nil,"Enter a Roblox username (3–20 letters, digits or underscores)."end
        local key=name:lower()
        if self.cache[key]then return self.cache[key]end
        local ok,result=pcall(function()
            local id=players:GetUserIdFromNameAsync(name)
            local room=players:GetPlayerByUserId(id)
            if room then return {userId=id,username=room.Name,displayName=room.DisplayName}end
            for _,info in ipairs(users:GetUserInfosByUserIdsAsync({id}))do
                if info.Id==id and type(info.DisplayName)=="string"and info.DisplayName~=""then
                    return {userId=id,username=info.Username,displayName=info.DisplayName}
                end
            end
            error("Display Name unavailable")
        end)
        if not ok or not result then return nil,"Could not resolve Display Name. Check the username and try again."end
        self.cache[key]=result
        return result
    end
    return self
end
return Identity
