local root = ModPath
dofile(root.."settings.lua")
local vm = _G.PD2ViewmodelXYZ
if not vm then log("[Viewmodel XYZ] Settings unavailable") return end
Hooks:Add("LocalizationManagerPostInit","VMXYZ_text",function(loc)
    loc:add_localized_strings({
        vmxyz_title="Viewmodel XYZ", vmxyz_help="Adjust your weapon position during hip fire.",
        vmxyz_x="X   /   Horizontal", vmxyz_x_help="Negative moves left. Positive moves right.",
        vmxyz_y="Y   /   Depth", vmxyz_y_help="Negative brings the weapon closer. Positive pushes it forward.",
        vmxyz_z="Z   /   Height", vmxyz_z_help="Negative moves down. Positive moves up.",
        vmxyz_pitch="Pitch   /   Degrees", vmxyz_pitch_help="Tilt the weapon up or down.",
        vmxyz_yaw="Yaw   /   Degrees", vmxyz_yaw_help="Turn the weapon left or right.",
        vmxyz_roll="Roll   /   Degrees", vmxyz_roll_help="Lean the weapon sideways.",
        vmxyz_expand="Double slider range", vmxyz_expand_help="Press repeatedly for larger ranges. Reset restores the original ranges.",
        vmxyz_reset="Reset to default", vmxyz_reset_help="Return all six offsets to zero."
    })
end)
Hooks:Add("MenuManagerInitialize","VMXYZ_menu",function()
    local scale = 1
    local held = {}
    local function base(axis)
        return (axis=="x" or axis=="y" or axis=="z") and 10 or 45
    end
    local function refresh(node)
        if not node then return end
        for axis,value in pairs(vm.values) do
            local slider = node:item("vmxyz_"..axis)
            if slider then
                local limit = base(axis)*scale
                slider:set_min(-limit)
                slider:set_max(limit)
                slider:set_decimal_count(1)
                slider:set_value(value)
            end
        end
    end
    function MenuCallbackHandler:vmxyz_expand_all()
        if scale*900 < math.huge then scale = scale*2 end
        refresh(managers.menu:active_menu().logic:selected_node())
    end
    for axis in pairs(vm.values) do
        local key = axis
        MenuCallbackHandler["vmxyz_change_"..key] = function(_,item)
            vm:set(key,item:value())
            local fraction = math.abs(vm.values[key]) / (base(key)*scale)
            if fraction < 0.99 then
                held[key] = nil
            elseif fraction >= 1 and not held[key] then
                held[key] = true
                MenuCallbackHandler:vmxyz_expand_all()
            end
            vm:save()
        end
    end
    function MenuCallbackHandler:vmxyz_reset_all()
        local node = managers.menu:active_menu().logic:selected_node()
        for axis in pairs(vm.values) do
            vm:set(axis,0)
        end
        scale = 1
        held = {}
        refresh(node)
        vm:save()
    end
    MenuHelper:LoadFromJsonFile(root.."menu.json",vm,vm.values)
    Hooks:Add("MenuManagerBuildCustomMenus","VMXYZ_restore",function(_,nodes)
        for axis,value in pairs(vm.values) do
            while math.abs(value)>base(axis)*scale do scale=scale*2 end
        end
        refresh(nodes.vmxyz_menu)
        vm.sync_menu = function()
            scale = 1
            held = {}
            for axis,value in pairs(vm.values) do
                while math.abs(value)>base(axis)*scale do scale=scale*2 end
            end
            refresh(nodes.vmxyz_menu)
        end
    end)
end)
