local mod = NepgearsyHUDReborn
local function enabled(key)
    return mod:GetOption(key) ~= false
end

if RequiredScript == "lib/units/enemies/cop/copdamage" then
    Hooks:PostHook(CopDamage, "_on_damage_received", "SoraPersonalHit", function(self, hit)
        local hud = managers.hud
        if not (hud and hud.sora_hit and hit and enabled("PersonalDamage")) then return end
        local player = managers.player:player_unit()
        if not alive(player) or not alive(self._unit) then return end
        local attacker = hit.attacker_unit
        if attacker ~= player then
            local base = alive(attacker) and attacker:base()
            if not (base and base.thrower_unit and base:thrower_unit() == player) then return end
        end
        local result = hit.result and hit.result.type
        if self._invulnerable or self._converted or result == "friendly_fire" or result == "healed" then return end
        local amount = tonumber(hit.damage) or 0
        if amount <= 0 or hit.is_synced then return end
        local body = hit.col_ray and hit.col_ray.body
        local head = hit.headshot or (body and self._head_body_name and body:name() == self._head_body_name)
        hud:sora_hit(amount, head, hit.critical_hit, result == "death" or self._dead)
    end)
    return
end

local function label(panel, size, y)
    local args = {font = tweak_data.menu.pd2_medium_font, font_size = size, y = y,
        h = size + 6, w = panel:w(), align = "center", vertical = "center", text = "", layer = 3}
    local front = panel:text(args)
    args.layer, args.color, args.y, args.x = 2, Color.black, y + 1, 1
    local shadow = panel:text(args)
    return function(value, color)
        front:set_text(value)
        shadow:set_text(value)
        front:set_color(color or Color.white)
    end
end

Hooks:PostHook(HUDManager, "_setup_player_info_hud_pd2", "SoraPersonalSetup", function(self)
    if not self:alive(PlayerBase.PLAYER_INFO_HUD_PD2) then return end
    local parent = self:script(PlayerBase.PLAYER_INFO_HUD_PD2).panel
    local old = parent:child("sora_combat")
    if old then parent:remove(old) end
    local root = parent:panel({name = "sora_combat", layer = 15})
    local bar = root:panel({w = 252, h = 38, visible = false})
    bar:set_center(root:w()/2, root:h()*0.32)
    bar:rect({color = Color.black, alpha = 0.72})
    local fill = bar:rect({x = 4, y = 28, w = 244, h = 6, color = Color("E96159"), layer = 1})
    self._sora_combat = {root = root, bar = bar, fill = fill, hp = label(bar, 19, 0),
        hits = {}, delay = 0, mask = managers.slot:get_mask("bullet_impact_targets")}
end)

function HUDManager:sora_hit(amount, head, crit, kill)
    local c = self._sora_combat
    if not c or not alive(c.root) then return end
    local hits = c.hits
    if #hits >= 5 then c.root:remove(table.remove(hits, 1).panel) end
    local p = c.root:panel({w = 220, h = 32})
    p:set_center(c.root:w()/2 + 124, c.root:h()/2 - 20)
    local s = tostring(math.max(1, math.floor(amount * 10 + 0.5)))
    if enabled("PersonalHitDetails") then
        if head then s = s .. "  HS" end
        if crit then s = s .. "  CRIT" end
        if kill then s = s .. "  KILL" end
    else
        head, crit, kill = false, false, false
    end
    label(p, 23, 0)(s, kill and Color("FF756B") or (head or crit) and Color("FFD574") or Color.white)
    hits[#hits + 1] = {panel = p, age = 0}
end

local function target(c, player)
    local cam = player:camera()
    if not cam then return end
    local from = cam:position()
    local ray = World:raycast("ray", from, from + cam:rotation():y() * 20000,
        "slot_mask", c.mask, "ignore_unit", player)
    local unit = ray and ray.unit
    if not alive(unit) or not managers.enemy:is_enemy(unit) then return end
    local dmg = unit:character_damage()
    if not dmg or dmg._converted or dmg._dead or not dmg._health or dmg._health <= 0 then return end
    local maxhp = dmg._HEALTH_INIT or dmg._health_max
    if not maxhp or maxhp <= 0 then return end
    local fraction = math.min(1, dmg._health / maxhp)
    c.fill:set_w(244 * fraction)
    local text = string.format("%d / %d HP", math.ceil(dmg._health * 10), math.ceil(maxhp * 10))
    if enabled("PersonalDistance") then
        text = text .. string.format("   |   %d m", math.floor(ray.distance / 100 + 0.5))
    end
    c.hp(text)
    return true
end

Hooks:PostHook(HUDManager, "update", "SoraPersonalUpdate", function(self, t, dt)
    local c = self._sora_combat
    if not c or not alive(c.root) then return end
    for i = #c.hits, 1, -1 do
        local hit = c.hits[i]
        hit.age = hit.age + dt
        if hit.age >= 0.9 then
            c.root:remove(hit.panel)
            table.remove(c.hits, i)
        else
            hit.panel:set_center_y(c.root:h()/2 - 20 - (#c.hits - i)*29 - hit.age*26)
            hit.panel:set_alpha(math.min(1, (0.9 - hit.age)*3))
        end
    end
    c.delay = c.delay - dt
    if c.delay > 0 then return end
    c.delay = 0.05
    local player = managers.player:player_unit()
    c.bar:set_visible(enabled("PersonalTargetHP") and alive(player) and target(c, player) or false)
end)
