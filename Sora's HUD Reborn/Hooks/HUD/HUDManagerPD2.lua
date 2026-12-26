if RequiredScript == "lib/managers/hudmanagerpd2" then
	dofile(ModPath .. "Hooks/HUD/HUDTeammateWide.lua")
	function HUDManager:set_stamina_value(value)
		if self._hud_stamina then
			self._hud_stamina:set_stamina_value(value)
		end
	end

	function HUDManager:set_max_stamina(value)
		if self._hud_stamina then
			self._hud_stamina:set_max_stamina(value)
		end
	end

	-- Keep native child coordinates for ammo changes, radial meters and animations.
	-- The workspace scales all of them together, independently of the team strip.
	local function release_card(self)
		local card = self._sora_card
		self._sora_card = nil
		if card and not card.ws and alive(card.hud_panel) and alive(card.box) then
			card.hud_panel:remove(card.box)
		elseif card and alive(card.ws) then
			managers.gui_data:destroy_workspace(card.ws)
		end
	end

	local function sync_card(self)
		local card = self._sora_card
		if not card or (card.ws and not alive(card.ws)) then return end
		if not alive(card.strip) or not alive(card.hud_panel) or not alive(card.box) then
			release_card(self)
			return
		end
		-- Never walk parent links. A root panel can point back to itself.
		local visible = card.strip:visible() and card.hud_panel:visible()
		if alive(self._saferect) and self._saferect.visible and not self._saferect:visible() then
			visible = false
		end
		if visible ~= card.visible then
			card.box:set_visible(visible)
			card.visible = visible
		end
		if not card.ws then
			if card.vw ~= card.hud_panel:w() or card.vh ~= card.hud_panel:h() then
				self:sora_refresh_personal()
			end
			return
		end
		local res = RenderSettings.resolution
		if res.x ~= card.rx or res.y ~= card.ry or card.ws:panel():w() ~= card.vw then
			self:sora_refresh_personal()
		end
	end

	Hooks:PostHook(HUDManager, "update", "SoraSyncLocalCard", sync_card)
	if HUDManager.destroy then
		Hooks:PreHook(HUDManager, "destroy", "SoraReleaseLocalCard", release_card)
	end

	function HUDManager:sora_refresh_personal()
		local card = self._sora_card
		if not card or not alive(card.box) or not alive(card.hud_panel) or (card.ws and not alive(card.ws)) then return end
		local function percent(key, lo, hi)
			return math.max(lo, math.min(hi, tonumber(NepgearsyHUDReborn:GetOption(key)) or 100)) / 100
		end
		if not card.ws then
			local w, h = card.hud_panel:w(), card.hud_panel:h()
			card.vw, card.vh = w, h
			local x = math.max(0, w - 270) * percent("MyPanelX", 0, 100)
			local y = math.max(0, h - 120) * percent("MyPanelY", 0, 100)
			card.box:set_shape(math.floor(x), math.floor(y), 270, 120)
		else
			local res = RenderSettings.resolution
			if res.x <= 0 or res.y <= 0 then return end
			local spacing = tonumber(NepgearsyHUDReborn:GetOption("Spacing")) or 0.95
			local base = 2 - (tonumber(NepgearsyHUDReborn:GetOption("Scale")) or 0.8)
			local scale = math.min(res.x / 1280, res.y / 720) * spacing / base
			scale = scale * percent("MyPanelSize", 50, 200)
			local w = math.max(270, math.ceil(res.x / scale))
			local h = math.max(120, math.ceil(res.y / scale))
			card.ws:set_screen(w, h, 0, 0, math.min(res.x, res.y * w / h))
			card.rx, card.ry, card.vw = res.x, res.y, card.ws:panel():w()
			local margin = (1 - spacing) / 2
			local function position(span, size, key)
				local inset = math.min(math.floor(span * margin), (span - size) / 2)
				return math.floor(inset + (span - size - 2 * inset) * percent(key, 0, 100))
			end
			card.box:set_shape(position(w, 270, "MyPanelX"), position(h, 120, "MyPanelY"), 270, 120)
		end
		local slot = self._teammate_panels and self._teammate_panels[self.PLAYER_PANEL or 4]
		if slot and alive(slot._panel) then
			local bg = slot._panel:child("subpanel_bg")
			local texture = NepgearsyHUDReborn:GetTeammateSkinBySave()
			if alive(bg) and texture and texture ~= card.texture then
				card.texture = texture
				bg:set_image(texture)
				bg:set_color(Color.white)
			end
		end
	end

	function HUDManager:_create_teammates_panel(hud)
		release_card(self)
		hud = hud or managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
		if hud.panel:child("teammates_panel") then
			hud.panel:remove(hud.panel:child("teammates_panel"))
		end

		self._hud.teammate_panels_data = self._hud.teammate_panels_data or {}
		self._teammate_panels = {}

		if not (NepgearsyHUDReborn:GetOption("TeammatePanelStyle") == "nepgearsy_hud_reborn_sora_wide") then
			local h = self:teampanels_height()
			local teammates_panel = hud.panel:panel({
				halign = "grow",
				name = "teammates_panel",
				valign = "bottom",
				h = h,
				y = hud.panel:h() - h
			})

			local teammate_w = 309
			local player_gap = 0
			local small_gap = ((teammates_panel:w() - player_gap) - teammate_w * 4) / 3

			for i = 1, 4 do
				local is_player = true
				local is_four = i == 4
				self._hud.teammate_panels_data[i] = {
					taken = false and is_player,
					special_equipments = {}
				}
				local pw = teammate_w + (is_player and not is_four and 0 or 10)
				local personal = i == (self.PLAYER_PANEL or 4) and not _G.IS_VR
				local box
				if personal then
					local ws
					local parent = hud.panel
					if NepgearsyHUDReborn:GetOption("IndependentCardScale") == true then
						ws = managers.gui_data:create_fullscreen_workspace()
						parent = ws:panel()
					end
					box = parent:panel({name = "sora_self", w = 270, h = 120})
					self._sora_card = {texture = NepgearsyHUDReborn:GetTeammateSkinBySave(), ws = ws, box = box, strip = teammates_panel, hud_panel = hud.panel}
				end
				local teammate = HUDTeammate:new(i, box or teammates_panel, is_player, pw)
				if personal then
					teammate._panel:child("player_name_bg"):set_w(270)
				end

				if not _G.IS_VR then
					local x = math.floor((pw + small_gap) * (i - 1) + (i == HUDManager.PLAYER_PANEL and player_gap or 0))

					teammate._panel:set_x(personal and 0 or math.floor(x))
				end

				table.insert(self._teammate_panels, teammate)
			end
			self:sora_refresh_personal()
			sync_card(self)
		else
			local h = 135
			local teammates_panel = hud.panel:panel({
				halign = "grow",
				name = "teammates_panel",
				valign = "bottom",
				h = h,
				y = hud.panel:h() - h
			})

			local teammate_w = 336

			local player_gap = 0
			local small_gap = 0

			for i = 1, 4 do
				local is_player = true
				local is_four = i == 4
				self._hud.teammate_panels_data[i] = {
					taken = false and is_player,
					special_equipments = {}
				}
				local pw = teammate_w
				local teammate = HUDTeammateWide:new(i, teammates_panel, is_player, pw)

				if not _G.IS_VR then
					local x = math.floor((pw + small_gap) * (i - 1) + (i == HUDManager.PLAYER_PANEL and player_gap or 0))

					teammate._panel:set_x(math.floor(x))
				end

				table.insert(self._teammate_panels, teammate)
			end
		end
	end

	--[[
	NepHook:Post(HUDManager, "align_teammate_name_label", function(self, panel, interact)
		local nameLabel = panel:child("text")
		local actionLabel = panel:child("action")
		local cheater = panel:child("cheater")

		if nameLabel then
			nameLabel:set_font(Idstring("fonts/font_large_mf"))
			nameLabel:set_font_size(tweak_data.hud.name_label_font_size - 4)
			actionLabel:set_top(nameLabel:bottom())
			actionLabel:set_font(Idstring("fonts/font_large_mf"))
			actionLabel:set_font_size(tweak_data.hud.name_label_font_size - 4)

			cheater:set_visible(false)
		end
	end)
	]]

	NepHook:Post(HUDManager, "add_teammate_panel", function(self, character_name, player_name, ai, peer_id)
		local panel_id = nil
		for i, panel in ipairs(self._teammate_panels) do
			if panel._peer_id == peer_id then
				panel_id = i
				break
			end
		end

		local bg_texture_id = managers.player._player_teammate_bgs[peer_id]
		local bg_texture_path = NepgearsyHUDReborn:GetTeammateSkinById(bg_texture_id)
		if bg_texture_id then
			if self._teammate_panels[panel_id] then
				self._teammate_panels[panel_id]:_update_player_bg(bg_texture_path)
			end
		end
	end)

	function HUDManager:hide_panels_real_slow(...)
		local function fade_out(o)
			for t, p, dt in seconds(180) do
				o:set_alpha(1 - p)
			end

			o:set_visible(false)
		end

		local hud = managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
		local panels = {
			...
		}

		for _, panel_name in ipairs(panels) do
			local panel = hud.panel:child(panel_name)

			if panel then
				panel:animate(fade_out)
			end
		end
	end

	-- Credits to Luffy for his code below
	NepHook:Pre(HUDManager, "_setup_player_info_hud_pd2", function(self)
		if (NepgearsyHUDReborn:GetOption("TeammatePanelStyle") == "nepgearsy_hud_reborn_sora_wide") then
			managers.gui_data:layout_scaled_fullscreen_workspace(managers.hud._saferect, 0.95, 1)
			return
		end

		managers.gui_data:layout_scaled_fullscreen_workspace(managers.hud._saferect, NepgearsyHUDReborn:GetOption("Scale"), NepgearsyHUDReborn:GetOption("Spacing"))
	end)

	NepHook:Post(HUDManager, "_setup_player_info_hud_pd2", function(self)
		if self:alive(PlayerBase.PLAYER_INFO_HUD_PD2) then
			local hud = managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
			self:_create_stamina_hud(hud)
			self:_create_money_hud(hud)
		end
	end)

	function HUDManager:recreate_player_info_hud_pd2()
		if not self:alive(PlayerBase.PLAYER_INFO_HUD_PD2) then return end
		local hud = managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
		self:_create_present_panel(hud)
		self:_create_interaction(hud)
		self:_create_progress_timer(hud)
		self:_create_objectives(hud)
		self:_create_hint(hud)
		self:_create_heist_timer(hud)
		self:_create_temp_hud(hud)
		self:_create_suspicion(hud)
		self:_create_hit_confirm(hud)
		self:_create_hit_direction(hud)
		self:_create_downed_hud()
		self:_create_custody_hud()
		self:_create_waiting_legend(hud)
		self:_create_stamina_hud(hud)
		self:_create_money_hud(hud)
	end

	function HUDManager:_create_stamina_hud(hud)
		if not NepgearsyHUDReborn:GetOption("ActivateStaminaBar") then
			return
		end

		hud = hud or managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
		self._hud_stamina = HUDStamina:new(hud)
	end

	function HUDManager:_create_money_hud(hud)
		if not NepgearsyHUDReborn:GetOption("ActivateMoneyHUD") then
			return
		end

		hud = hud or managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
		self._hud_money = HUDMoney:new(hud)
	end

	if NepgearsyHUDReborn:GetOption("EnableHPSMeter") then
		function HUDManager:change_health(...)
			self._teammate_panels[self.PLAYER_PANEL]:change_health(...)
		end

		NepHook:Post(HUDManager, "feed_heist_time", function(self)
			self._teammate_panels[self.PLAYER_PANEL]:change_health(0)
		end)
	end

elseif RequiredScript == "lib/units/beings/player/playerdamage" then
	if NepgearsyHUDReborn:GetOption("EnableHPSMeter") then
		local change_health_orig = PlayerDamage.change_health
		function PlayerDamage:change_health(change_of_health)
			managers.hud:change_health(math.max(0, change_of_health or 0))
			return change_health_orig(self, change_of_health)
		end
	end

elseif RequiredScript == "core/lib/managers/coreguidatamanager" then
	core:module("CoreGuiDataManager")
	function GuiDataManager:layout_scaled_fullscreen_workspace(ws, scale, on_screen_scale)
		local base_res = { x = 1280, y = 720 }
		local res = RenderSettings.resolution
		local sc = (2 - scale)
		local aspect_width = base_res.x / self:_aspect_ratio()
		local h = math.round(sc * math.max(base_res.y, aspect_width))
		local w = math.round(sc * math.max(base_res.x, aspect_width / h))

		local safe_w = math.round(on_screen_scale * res.x)
		local safe_h = math.round(on_screen_scale * res.y)
		local sh = math.min(safe_h, safe_w / (w / h))
		local sw = math.min(safe_w, safe_h * (w / h))
		local x = res.x / 2 - sh * (w / h) / 2
		local y = res.y / 2 - sw / (w / h) / 2
		ws:set_screen(w, h, x, y, math.min(sw, sh * (w / h)))
	end
end