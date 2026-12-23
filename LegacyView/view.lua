if _G.IS_VR then return end
if not _G.LegacyViewConfig then dofile(ModPath .. "config.lua") end
local cfg = _G.LegacyViewConfig
if type(cfg) ~= "table" then return end

if RequiredScript == "lib/units/beings/player/states/playerstandard" then
    if type(cfg.fov) == "number" then
        local original = PlayerStandard.get_zoom_fov
        function PlayerStandard:get_zoom_fov(...)
            if self:in_steelsight() then return original(self, ...) end
            return math.clamp(cfg.fov, 50, 120)
        end
    end
    return
end

local camera = FPCameraPlayerBase
local enter = camera.clbk_stance_entered
local function aiming(cam)
    local movement = cam._parent_movement_ext
    local state = movement and movement._current_state
    return state and state.in_steelsight and state:in_steelsight()
end

function camera:clbk_stance_entered(shoulder, ...)
    if shoulder and not aiming(self) then
        shoulder = clone(shoulder)
        -- A depth approximation, leaving the skeleton and sights intact.
        local depth = 35 * (100 / math.clamp(cfg.size, 50, 100) - 1)
        shoulder.translation = shoulder.translation + Vector3(cfg.x, cfg.y + depth, cfg.z)
    end
    return enter(self, shoulder, ...)
end

-- Only touch a scalar that can be read back and restored. Many opaque
-- shaders have no opacity parameter. Never change contour or glass settings.
local materialType, opacity = Idstring("material"), Idstring("opacity")
local function fade(unit, percent, saved)
    if not unit or not alive(unit) or percent <= 0 or percent >= 100 then return end
    for _, mat in ipairs(unit:get_objects_by_type(materialType)) do
        pcall(function()
            if saved[mat] == nil and mat:variable_exists(opacity) then
                local value = mat:get_variable(opacity)
                if type(value) == "number" then
                    saved[mat] = value
                    mat:set_variable(opacity, value * percent / 100)
                end
            end
        end)
    end
end

local function restore(cam, equipped)
    local state = cam._legacy_view
    if not state then return end
    for mat, value in pairs(state.saved) do
        pcall(function() if alive(mat) then mat:set_variable(opacity, value) end end)
    end
    if state.arms and alive(cam._unit) then cam:set_visible(true) end
    if state.hidden and state.gun == equipped and alive(equipped) then
        equipped:base():set_visibility_state(true)
    end
    cam._legacy_view = nil
end

Hooks:PostHook(camera, "update", "LegacyViewADS", function(cam)
    local last = cam._legacy_view
    local cap = aiming(cam) and (cfg.hide_ads and 0 or cfg.ads_opacity) or 100
    local w, h = math.min(cap, cfg.weapon_opacity), math.min(cap, cfg.hands_opacity)
    if not last and w == 100 and h == 100 then return end
    local parent = cam._parent_unit
    local inv = alive(parent) and parent:inventory()
    local gun = inv and inv:equipped_unit()
    if not gun or not alive(gun) then return restore(cam, nil) end
    if not last or last.gun ~= gun or last.w ~= w or last.h ~= h then
        restore(cam, gun)
        if w == 100 and h == 100 then return end
        last = {gun=gun, w=w, h=h, saved={}}
        cam._legacy_view = last
        fade(gun, w, last.saved)
        if w > 0 and w < 100 then
            for _, part in pairs(gun:base()._parts or {}) do
                fade(part.unit, w, last.saved)
            end
        end
        fade(cam._unit, h, last.saved)
    end
    if h == 0 and cam._unit:visible() then
        last.arms = true
        cam:set_visible(false)
    end
    if w == 0 and gun:visible() and gun:base().set_visibility_state then
        last.hidden = true
        gun:base():set_visibility_state(false)
    end
end)
Hooks:PreHook(camera, "destroy", "LegacyViewRestore", function(cam)
    local last = cam._legacy_view
    if last then restore(cam, last.gun) end
end)
