if _G.IS_VR or FPCameraPlayerBase._vmxyz_loaded then return end
dofile(ModPath.."settings.lua")
local vm = _G.PD2ViewmodelXYZ
if not vm then log("[Viewmodel XYZ] Settings unavailable") return end
local original = FPCameraPlayerBase.set_position
local offset = Vector3()
FPCameraPlayerBase._vmxyz_loaded = true
local function active(self)
    local state = self._parent_movement_ext and self._parent_movement_ext._current_state
    local rotation = self._output_data and self._output_data.rotation
    return rotation and state
        and state.in_steelsight and not state:in_steelsight()
        and managers.player:current_state() == "standard"
end
function FPCameraPlayerBase:set_position(pos)
    local v = vm.values
    if (v.x ~= 0 or v.y ~= 0 or v.z ~= 0) and active(self) then
        local rotation = self._output_data.rotation
        -- Work on a separate vector so the game's position stays unchanged.
        mvector3.set_static(offset,v.x,v.y,v.z)
        mvector3.rotate_with(offset,rotation)
        mvector3.add(offset,pos)
        return original(self,offset)
    end
    return original(self,pos)
end

local original_rotation = FPCameraPlayerBase.set_rotation
function FPCameraPlayerBase:set_rotation(rot)
    local v = vm.values
    if (v.pitch ~= 0 or v.yaw ~= 0 or v.roll ~= 0) and active(self) then
        local result = Rotation()
        mrotation.multiply(result,rot)
        mrotation.multiply(result,Rotation(v.yaw%360,v.pitch%360,v.roll%360))
        return original_rotation(self,result)
    end
    return original_rotation(self,rot)
end
dofile(ModPath.."editor.lua")
