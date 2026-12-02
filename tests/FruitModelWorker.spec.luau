return function(FruitModels)
    local item={id="999036",name="Worker fixture",storageKey="Worker fixture",category="Fruits"}
    local requester
    local reads=0
    local release=false
    local started=false
    local cache=FruitModels.new(function()return true end,function()return "fixture"end,function()
        assert(coroutine.running()~=requester,"Local assets must load on the constructor's worker, not the UI caller")
        reads+=1;started=true
        while not release do task.wait()end
        local tool=Instance.new("Tool");Instance.new("Part",tool).Name="Handle"
        return {tool}
    end)
    local result,joined
    local function await(predicate)
        local deadline=os.clock()+2
        while not predicate()and os.clock()<deadline do task.wait()end
        assert(predicate(),"Model request did not complete")
    end
    local ok,why=pcall(function()
        task.spawn(function()requester=coroutine.running();result=table.pack(cache:load(item))end)
        await(function()return started or result end)
        assert(started,"UI caller must not perform the import")
        task.spawn(function()joined=table.pack(cache:load(item))end)
        task.wait();release=true
        await(function()return result and joined end)
        assert(result[1]and not joined[1]and joined[2]:find("loading",1,true)and reads==1,"A duplicate request stays busy instead of equipping two clones")
        assert(cache:load(item)==result[1]and reads==1,"Completed models are reused")
        assert(cache:available(item),"A caller-context failure must not hide an existing model")
        cache:close()
        local archived=FruitModels.new(function()return false end,function()return "fixture"end,function()error("Wrong fallback")end)
        archived.archive={load=function()
            assert(coroutine.running()~=requester,"Archive imports also use the constructor's worker")
            local tool=Instance.new("Tool");Instance.new("Part",tool).Name="Handle";return tool
        end,close=function()end}
        result=nil
        task.spawn(function()requester=coroutine.running();result=table.pack(archived:load(item))end)
        await(function()return result end)
        assert(result[1]and archived.archived[item.id],"Keep archive priority on cold load")
        archived:close()
        local blocked=false
        release=false;started=false
        local closing=FruitModels.new(function()return true end,function()return "fixture"end,function()
            started=true
            while not release do task.wait()end
            local tool=Instance.new("Tool");Instance.new("Part",tool).Name="Handle"
            return {tool}
        end)
        task.spawn(function()local model,message=closing:load(item);blocked=not model and message:find("closed",1,true)~=nil end)
        await(function()return started end)
        closing:close()
        await(function()return blocked end)
        release=true;task.wait(.1)
        assert(next(closing.models)==nil,"A late import must not repopulate a closed cache")
    end)
    release=true;cache:close();assert(ok,why)
    return "Cold model worker, archive priority, duplicate-request guard and closure passed"
end
