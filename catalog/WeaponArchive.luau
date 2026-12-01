local FruitVisuals = require(script.Parent.FruitVisuals)
local Http=game:GetService("HttpService")
local WeaponArchive={}
local indexFile="blox-catalog-weapon-archive-v1.json"
local backupFile="blox-catalog-weapon-archive-v1.backup.json"
local function valid(id,row)
    return type(id)=="string"and id:match("^native%d+$")and type(row)=="table"
        and type(row.file)=="string"and row.file:match("^blox%-catalog%-weapon%-"..id.."%-%x+%.rbxm$")
        and row.metadata==row.file:gsub("%.rbxm$",".json")and type(row.name)=="string"and #row.name<=100
end
function WeaponArchive.new(ops)
    ops=ops or {read=readfile,write=writefile,exists=isfile,uri=getcustomasset,
        objects=function(uri)return game:GetObjects(uri)end,
        export=type(saveinstance)=="function"and function(model,path)saveinstance(model,{FileName=path,Decompile=false,ShowStatus=false})end}
    local self={entries={},pending={},closed=false}
    local enabled=type(ops.read)=="function"and type(ops.exists)=="function"and type(ops.uri)=="function"and type(ops.objects)=="function"
    if enabled then
        for _,path in ipairs({indexFile,backupFile})do
        local read=pcall(function()
            local json=ops.read(path);assert(#json<=256*1024)
            local data=Http:JSONDecode(json);assert(data.schemaVersion==1 and type(data.entries)=="table")
            local count=0;for id,row in pairs(data.entries)do count+=1;assert(count<=128 and valid(id,row))end
            self.entries=data.entries
        end)
        if read then break end
        end
    end
    local function import(id,row,metadata)
        assert(valid(id,row),"Invalid weapon archive path")
        assert(#ops.read(row.file)<=8*1024*1024,"Weapon archive too large")
        if not metadata then
            local raw=ops.read(row.metadata);assert(#raw<=2*1024*1024);metadata=Http:JSONDecode(raw)
        end
        assert(metadata.id==id,"Weapon archive identity changed")
        local nodes=ops.objects(ops.uri(row.file))
        assert(type(nodes)=="table"and #nodes==1,"Expected one archived weapon")
        local model=nodes[1]
        local ok,why=pcall(function()
            assert(model:IsA("Model")and #model:GetDescendants()<=2048,"Invalid archived weapon")
            for _,node in ipairs(model:GetDescendants())do
                assert(not node:IsA("LuaSourceContainer")and not node:IsA("RemoteEvent")and not node:IsA("RemoteFunction")and not node:IsA("UnreliableRemoteEvent")and not node:IsA("Humanoid"),"Executable archive rejected")
                for _,tag in ipairs(game.CollectionService:GetTags(node))do game.CollectionService:RemoveTag(node,tag)end
            end
            FruitVisuals.restoreVisual(model,metadata)
            model.Name=row.name;model:SetAttribute("VisualSourceId",id);model:SetAttribute("BloxCatalogArchivedVisual",true)
            if type(row.sourcePath)=="string"then model:SetAttribute("VisualSourcePath",row.sourcePath:sub(1,500))end
        end)
        if not ok then model:Destroy();error(why)end
        return model
    end
    function self:loadAll()
        local folder=Instance.new("Folder");folder.Name="RetainedWeaponModels"
        if enabled then for id,row in pairs(self.entries)do
            local ok,model=pcall(import,id,row)
            if ok then model.Parent=folder end
        end end
        return folder
    end
    function self:save(id,name,model)
        if not enabled or self.closed or self.entries[id]or self.pending[id]or type(ops.write)~="function"or type(ops.export)~="function"then return end
        if not id:match("^native%d+$")then return end
        self.pending[id]=true
        local copy=model:Clone()
        -- Export must not block the equip worker or its prepare timeout.
        task.defer(function()
            local verified
            local ok,why=pcall(function()
                local metadata=FruitVisuals.describe(copy,id)
                local file="blox-catalog-weapon-"..id.."-"..Http:GenerateGUID(false):gsub("-","")..".rbxm"
                local row={file=file,metadata=file:gsub("%.rbxm$",".json"),name=name,sourcePath=model:GetAttribute("VisualSourcePath")}
                assert(valid(id,row));ops.export(copy,file)
                local deadline=os.clock()+10
                while not ops.exists(file)and not self.closed and os.clock()<deadline do task.wait(.1)end
                assert(not self.closed and ops.exists(file),"Weapon export incomplete")
                verified=import(id,row,metadata)
                local json=Http:JSONEncode(metadata);ops.write(row.metadata,json);assert(ops.read(row.metadata)==json)
                while self.committing and not self.closed do task.wait()end
                assert(not self.closed,"Weapon archive closed")
                self.committing=true
                local committed,problem=pcall(function()
                    local entries=table.clone(self.entries);entries[id]=row
                    local count=0;for _ in pairs(entries)do count+=1 end;assert(count<=128,"Weapon archive is full")
                    local backup=Http:JSONEncode({schemaVersion=1,entries=self.entries})
                    ops.write(backupFile,backup);assert(ops.read(backupFile)==backup)
                    local index=Http:JSONEncode({schemaVersion=1,entries=entries})
                    ops.write(indexFile,index);assert(ops.read(indexFile)==index)
                    self.entries=entries
                end)
                self.committing=nil;assert(committed,problem)
            end)
            if verified then verified:Destroy()end;copy:Destroy();self.pending[id]=nil
            if not ok and not self.closed then warn("[Blox Catalog] Weapon not retained: "..tostring(why))end
        end)
    end
    function self:close()self.closed=true end
    return self
end
return WeaponArchive
