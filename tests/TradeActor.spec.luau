return function(Actor)
    local tables=Instance.new("Folder")
    local first=Instance.new("Model",tables)
    local own=Instance.new("Seat",first);own.Name="P1";own.CFrame=CFrame.new(5,2,0)*CFrame.Angles(0,math.pi/2,0)
    local peer=Instance.new("Seat",first);peer.Name="P2";peer.CFrame=CFrame.new(-5,2,0)*CFrame.Angles(0,-math.pi/2,0)
    local other=Instance.new("Model",tables)
    local wrong=Instance.new("Seat",other);wrong.Name="P2";wrong.Position=Vector3.new(4,2,0)
    assert(Actor.opposite(own)==peer,"Use the same table, not a nearer chair at another table")
    peer:Destroy();assert(not Actor.opposite(own),"Do not silently choose a different table")
    assert(Actor.phase(0,5.5)=="Walking"and Actor.phase(5.49,5.5)=="Walking")
    assert(Actor.phase(5.5,5.5)=="Sitting"and Actor.phase(6.49,5.5)=="Sitting")
    assert(Actor.phase(6.5,5.5)=="Seated","Open Trade only after the one-second sitting transition")
    for seed=1,20 do
        local stats=Actor.profile(Random.new(seed))
        assert(stats.honor>=0 and (stats.rank=="Seaman Recruit"and stats.honor==0 or stats.rank=="Commander"and stats.honor>=2450000 and stats.honor<=2549999))
    end
    tables:Destroy()
    return "Same-table seat selection, run/sit timing and coherent local profiles passed"
end
