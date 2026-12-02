return function(Movement)
    local plan=Movement.plan({Vector3.zero,Vector3.new(10,0,0),Vector3.new(10,0,10)},3)
    assert(plan.total==20)
    assert(plan:frame(5).Position==Vector3.new(5,3,0))
    assert(plan:frame(15).Position==Vector3.new(10,3,5))
    assert(plan:frame(25).Position==Vector3.new(10,3,10))
    assert(Movement.hop(0)==0 and Movement.hop(1)==0 and Movement.hop(.5)==2.2,"Jump lands at ground level")
    local vertical=Movement.plan({Vector3.zero,Vector3.new(0,1,0)},3):frame(.5)
    assert(vertical.LookVector.X==vertical.LookVector.X,"Vertical path sections must not produce NaN heading")
    return "Walking path interpolation, ground offsets, jump arc and finite heading passed"
end
