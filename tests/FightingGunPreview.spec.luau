return function(Combat)
    assert(Combat.supports(1240)and Combat.supports(1238)and not Combat.supports(1250))
    local native={Lvl={Z=125,X=250,C=350},Cooldown={Z=4},Cost={},Cap=600}
    assert(Combat.combat(1240,native)==native,"Streamed Godhuman timings must take precedence over preview defaults")
    assert(Combat.combat(1240).Lvl.C==350)
    local guitar=Combat.combat(1238,nil)
    assert(guitar.Lvl.Z==150 and guitar.Lvl.X==300 and guitar.Cooldown.Z==7 and guitar.Cap==300,"A new account uses the exact previously captured Skull Guitar metadata")
    assert(Combat.combat(1238,{}).Lvl.X==300 and Combat.combat(1238,native)==native,"Empty replication data uses the snapshot; valid native data takes precedence")
    local tool=Instance.new("Tool");local character=Instance.new("Model")
    character:SetAttribute("GunCooldown",.2);character:SetAttribute("AllCooldown",.1)
    assert(math.abs(Combat.cooldown(native,"Z",tool,character,"Gun")-4.2)<.0001)
    assert(Combat.cooldown(native,"M1",tool,character,"Gun")==1.5)
    native.Cooldown.Z=0/0
    assert(not pcall(Combat.cooldown,native,"Z",tool,character,"Gun"),"Invalid cooldowns cannot strand a hotbar ability")
    tool:Destroy();character:Destroy()
    return true
end
