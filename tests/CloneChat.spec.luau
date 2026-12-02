return function(Chat)
    local files,shown={},{}
    local model=Instance.new("Model");model.Parent=workspace
    Instance.new("Part",model).Name="Head"
    local actor={model=model,closed=false}
    local api={http=game:GetService("HttpService"),path="fixture",read=function(path)return files[path]end,
        write=function(path,text)files[path]=text end,display=function(_,text)table.insert(shown,text)end}
    local chat=Chat.new(api)
    assert(chat:save("first\r\n\nsecond\nthird"))
    assert(#chat.lines==3 and chat.nextIndex==1)
    assert(chat:afterTrade(actor,11)and #shown==1 and shown[1]=="first"and chat.nextIndex==2)
    assert(not chat:afterTrade(actor,11)and #shown==1,"One line per successful trade, even if the UI polls repeatedly")
    assert(chat:say(actor,"manual")and chat.nextIndex==2,"Manual chat does not consume the saved sequence")
    assert(chat:afterTrade(actor,12)and shown[3]=="second")
    assert(chat:afterTrade(actor,13)and shown[4]=="third")
    assert(chat:afterTrade(actor,14)and shown[5]=="first","Cycle only after the whole list has been used")
    local loaded=Chat.new(api);assert(#loaded.lines==3 and loaded.nextIndex==2,"Persist the next line across reloads")
    assert(not chat:save(string.rep("a",201))and #chat.lines==3,"Reject an oversized line without replacing saved lines")
    assert(not chat:say(actor,"  "))
    actor.closed=true;assert(not chat:afterTrade(actor,15)and #shown==5,"Do not speak for a deleted clone")
    actor.closed=false
    local failed=Chat.new({http=api.http,path="bad",display=function()error("display failed")end})
    failed.lines={"still first"};assert(not failed:afterTrade(actor,16)and failed.nextIndex==1,"A failed bubble does not consume a line")
    model:Destroy()
    return "One saved line per trade, ordered wrap, independent manual chat, persistence and invalid input passed"
end
