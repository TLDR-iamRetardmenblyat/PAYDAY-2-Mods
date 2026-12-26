if _G.PD2ViewmodelXYZ then return end
local path = SavePath .. "viewmodel_xyz.json"
local vm = {values={x=0,y=0,z=0,pitch=0,yaw=0,roll=0}}
function vm:set(axis, value)
    local n = tonumber(value) or 0
    if n ~= n or math.abs(n) >= math.huge/10 then return end
    self.values[axis] = math.floor(n*10+0.5)/10
end
function vm:save()
    local file = io.open(path,"w")
    if not file then return log("[Viewmodel XYZ] Cannot write "..path) end
    file:write(json.encode(self.values))
    file:close()
end
local file = io.open(path,"r")
if file then
    local ok, data = pcall(json.decode, file:read("*all"))
    file:close()
    if ok and type(data)=="table" then
        for axis in pairs(vm.values) do vm:set(axis,data[axis]) end
    end
end
_G.PD2ViewmodelXYZ = vm
