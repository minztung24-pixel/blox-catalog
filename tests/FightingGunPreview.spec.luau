return function(Combat)
    assert(Combat.supports(1240)and Combat.supports(1238)and not Combat.supports(1250))
    local native={Lvl={},Cooldown={Z=4},Cost={},Cap=600}
    assert(Combat.combat(1240,native)==native,"Streamed Godhuman timings must take precedence over preview defaults")
    assert(Combat.combat(1240).Lvl.C==350 and Combat.combat(1238,nil)==nil)
    local tool=Instance.new("Tool");local character=Instance.new("Model")
    character:SetAttribute("GunCooldown",.2);character:SetAttribute("AllCooldown",.1)
    assert(math.abs(Combat.cooldown(native,"Z",tool,character,"Gun")-4.2)<.0001)
    assert(Combat.cooldown(native,"M1",tool,character,"Gun")==1.5)
    native.Cooldown.Z=0/0
    assert(not pcall(Combat.cooldown,native,"Z",tool,character,"Gun"),"Invalid cooldowns cannot strand a hotbar ability")
    tool:Destroy();character:Destroy()
    return true
end
