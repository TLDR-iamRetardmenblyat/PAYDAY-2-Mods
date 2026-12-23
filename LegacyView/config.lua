if LegacyViewConfig then return LegacyViewConfig end
local root = ModPath
local path = SavePath .. "legacy_view.json"
-- Defaults. Saved Mod Options override these values.
local cfg = {
    x = 2.5, y = 2, z = -2,
    fov = 90,
    size = 80,
    weapon_opacity = 100,
    hands_opacity = 100,
    ads_opacity = 100,
    hide_ads = false
}
_G.LegacyViewConfig = cfg
local file = io.open(path, "r")
if file then
    local ok, saved = pcall(json.decode, file:read("*all"))
    file:close()
    if ok and type(saved) == "table" then
        for key, default in pairs(cfg) do
            if type(saved[key]) == type(default) then cfg[key] = saved[key] end
        end
    end
end
Hooks:Add("LocalizationManagerPostInit", "LegacyViewLabels", function(loc)
    loc:load_localization_file(root .. "en.json")
end)
Hooks:Add("MenuManagerInitialize", "LegacyViewOptions", function()
    for key, default in pairs(cfg) do
        local name = key
        local toggle = type(default) == "boolean"
        MenuCallbackHandler["lv_" .. name] = function(_, item)
            if toggle then cfg[name] = item:value() == "on"
            else cfg[name] = tonumber(item:value()) or cfg[name] end
            local out = io.open(path, "w")
            if out then
                out:write(json.encode(cfg))
                out:close()
            end
        end
    end
    MenuHelper:LoadFromJsonFile(root .. "menu.json", LegacyViewConfig, cfg)
end)
return cfg
