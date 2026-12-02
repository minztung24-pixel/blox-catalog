return function(Identity)
    local lookups=0
    local players={GetUserIdFromNameAsync=function(_,name)lookups+=1;assert(name=="User_Name");return 42 end,
        GetPlayerByUserId=function()return nil end}
    local users={GetUserInfosByUserIdsAsync=function()return {{Id=7,Username="Other",DisplayName="Wrong"},{Id=42,Username="User_Name",DisplayName="Shown Name"}}end}
    local resolver=Identity.new(players,users)
    local identity=assert(resolver:resolve(" @User_Name "))
    assert(identity.username=="User_Name"and identity.displayName=="Shown Name"and identity.userId==42)
    assert(resolver:resolve("user_name")==identity and lookups==1,"Reuse resolved identities")
    assert(not resolver:resolve("<bad>"),"Reject malformed usernames before requests")
    assert(Identity.own({DisplayName="Current"},{GetDisplayName=function()return "Applied"end})=="Applied")
    assert(Identity.own({DisplayName="Current"},nil)=="Current")
    local bad=Identity.new(players,{GetUserInfosByUserIdsAsync=function()error("offline")end})
    assert(not bad:resolve("User_Name"),"Do not silently replace a failed Display Name lookup with @username")
    return "Trade identities, applied/default names, cache and request errors passed"
end
