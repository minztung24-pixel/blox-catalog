-- Own Catalog UI only; no native item/purchase/ability actions.
local gui=assert(game.Players.LocalPlayer.PlayerGui:FindFirstChild("BloxCatalogSim"))
assert(gui:GetAttribute("Version")=="12.28")
local report={version="12.28",complete=false,passed=false}
local ok,message=xpcall(function()
    local content=gui.Panel.Items
    content.CanvasPosition=Vector2.new(0,280);task.wait(.2)
    local before=content.CanvasPosition.Y
    assert(before>100,"Fixture has no scroll range")
    local callbacks=getconnections(gui.Panel.Footer.Rescan.Activated)
    assert(#callbacks==1 and type(callbacks[1].Function)=="function")
    callbacks[1].Function();task.wait(1)
    report.scrollBefore=before;report.scrollAfter=content.CanvasPosition.Y
    assert(math.abs(report.scrollAfter-before)<1,"Refresh lost the current scroll position")
    assert(content.AbsolutePosition.Y>=gui.Panel.QuickActions.AbsolutePosition.Y+gui.Panel.QuickActions.AbsoluteSize.Y,"All Shop overlaps items")
end,debug.traceback)
report.complete=true;report.passed=ok
if not ok then report.error=tostring(message)end
writefile("blox-catalog-controls-check-v1.json",game.HttpService:JSONEncode(report))
print("Catalog controls verification saved | passed="..tostring(ok))
