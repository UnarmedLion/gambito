class_name Modals
extends Control

signal boss_intro_dismissed
signal reward_continue_pressed
signal tile_place_selected(coord: Vector2i)
signal tile_place_cancelled
signal game_over_restart
signal game_over_title
signal settings_changed(sound_on: bool, haptics_on: bool, fast_on: bool)

var _overlay: ColorRect
var _center: CenterContainer
var _anim_t: float = 0.0
var _sigil_canvas: Control
var _sigil_boss_id: String = ""

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay = ColorRect.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.04, 0.01, 0.02, 0.84)
	add_child(_overlay)

	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	set_process(false)

func _process(delta: float) -> void:
	_anim_t += delta
	if _sigil_canvas != null and is_instance_valid(_sigil_canvas):
		_sigil_canvas.queue_redraw()

func close() -> void:
	for c in _center.get_children():
		c.queue_free()
	_sigil_canvas = null
	visible = false
	set_process(false)

func _make_card(min_size: Vector2, border_col: Color = UITheme.COL_GOLD) -> VBoxContainer:
	for c in _center.get_children():
		c.queue_free()
	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, border_col, 18, 3, 24))
	_center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	visible = true
	return vb

func show_boss_intro(boss: Dictionary, stage: int) -> void:
	_sigil_boss_id = String(boss.get("id", ""))
	var bcol: Color = boss.get("color", UITheme.COL_GOLD)
	var vb := _make_card(Vector2(540, 390), bcol)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER

	vb.add_child(UITheme.make_label("STAGE %d • ABSTRACT BOSS" % stage, 14, bcol, HORIZONTAL_ALIGNMENT_CENTER, 2))
	vb.add_child(UITheme.make_label(String(boss.get("name", "Boss")), 32, UITheme.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 3))
	vb.add_child(UITheme.make_label(String(boss.get("subtitle", "")), 16, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 1))

	_sigil_canvas = Control.new()
	_sigil_canvas.custom_minimum_size = Vector2(180, 140)
	_sigil_canvas.draw.connect(func():
		ArtRenderer.draw_boss_sigil(_sigil_canvas, _sigil_boss_id, _sigil_canvas.size * 0.5, 58.0, _anim_t)
	)
	vb.add_child(_sigil_canvas)
	set_process(true)

	var rule := UITheme.make_label(String(boss.get("rule", "")), 17, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 1)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(rule)

	var btn := Button.new()
	btn.text = "ENGAGE"
	btn.custom_minimum_size = Vector2(220, 50)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(btn, bcol.darkened(0.25), 20, 12, bcol)
	btn.pressed.connect(func():
		close()
		emit_signal("boss_intro_dismissed")
	)
	vb.add_child(btn)

func show_victory_reward(stage: int, match_num: int, reward: Dictionary, survivors: int) -> void:
	var vb := _make_card(Vector2(480, 320), UITheme.COL_EMERALD)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER

	vb.add_child(UITheme.make_label("VICTORY!", 32, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, 3))
	vb.add_child(UITheme.make_label("Stage %d • Match %d Cleared" % [stage, match_num], 16, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 1))

	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, UITheme.COL_PANEL_BORDER, 10, 1, 14))
	vb.add_child(box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	box.add_child(rows)
	rows.add_child(_kv_row("Match Bounty", "+$%d" % int(reward.get("base", 0)), UITheme.COL_GOLD))
	if int(reward.get("interest", 0)) > 0:
		rows.add_child(_kv_row("Interest Ledger", "+$%d" % int(reward["interest"]), UITheme.COL_CYAN))
	if int(reward.get("tax", 0)) > 0:
		rows.add_child(_kv_row("Tax Collector (%d pieces)" % survivors, "+$%d" % int(reward["tax"]), UITheme.COL_EMERALD))
	rows.add_child(_kv_row("Total Earned", "+$%d" % int(reward.get("total", 0)), UITheme.COL_GOLD))

	var btn := Button.new()
	btn.text = "ENTER SHOP"
	btn.custom_minimum_size = Vector2(220, 50)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(btn, UITheme.COL_EMERALD, 19, 12, UITheme.COL_GOLD)
	btn.pressed.connect(func():
		close()
		emit_signal("reward_continue_pressed")
	)
	vb.add_child(btn)

func _kv_row(k: String, v: String, vcol: Color) -> HBoxContainer:
	var hb := HBoxContainer.new()
	var lk := UITheme.make_label(k, 16, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 1)
	lk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(lk)
	hb.add_child(UITheme.make_label(v, 18, vcol, HORIZONTAL_ALIGNMENT_RIGHT, 2))
	return hb

func show_tile_placement(mod_id: String, bsize: Vector2i, existing_tiles: Dictionary) -> void:
	var info: Dictionary = GameData.TILE_MODS.get(mod_id, {})
	var mcol: Color = info.get("color", UITheme.COL_GOLD)
	var vb := _make_card(Vector2(560, 470), mcol)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER

	var hdr_row := HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 12)
	vb.add_child(hdr_row)
	var prev := Control.new()
	prev.custom_minimum_size = Vector2(44, 44)
	var mod_cap := mod_id
	prev.draw.connect(func():
		var tr := Rect2(Vector2.ZERO, prev.size)
		prev.draw_rect(tr, UITheme.TILE_DARK)
		ArtRenderer.draw_tile_mod(prev, mod_cap, tr, 0.4, false)
	)
	hdr_row.add_child(prev)
	hdr_row.add_child(UITheme.make_label("PLACE %s" % String(info.get("name", mod_id)).to_upper(), 22, mcol, HORIZONTAL_ALIGNMENT_CENTER, 2))
	vb.add_child(UITheme.make_label(String(info.get("desc", "")), 14, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 1))

	var grid := GridContainer.new()
	grid.columns = bsize.x
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(grid)

	var tile_px: float = minf(56.0, 310.0 / float(maxi(bsize.x, bsize.y)))
	for r in range(bsize.y):
		for c in range(bsize.x):
			var v := Vector2i(c, r)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(tile_px, tile_px)
			var existing: String = String(existing_tiles.get(v, ""))
			var is_light: bool = ((c + r) % 2 == 0)
			var bg: Color = UITheme.TILE_LIGHT.darkened(0.25) if is_light else UITheme.TILE_DARK
			if existing != "":
				bg = GameData.TILE_MODS.get(existing, {}).get("color", bg).darkened(0.35)
				btn.text = existing.substr(0, 1).to_upper()
			UITheme.style_button(btn, bg, 15, 6, mcol if existing == "" else Color.WHITE)
			var coord := v
			btn.pressed.connect(func():
				close()
				emit_signal("tile_place_selected", coord)
			)
			grid.add_child(btn)

	var cancel := Button.new()
	cancel.text = "CANCEL (REFUND)"
	cancel.custom_minimum_size = Vector2(200, 42)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(cancel, UITheme.COL_PANEL_LIGHT, 15, 10)
	cancel.pressed.connect(func():
		close()
		emit_signal("tile_place_cancelled")
	)
	vb.add_child(cancel)

func show_game_over(won_run: bool, stage: int, captured: int, gold_total: int) -> void:
	var col: Color = UITheme.COL_GOLD if won_run else UITheme.COL_CRIMSON
	var vb := _make_card(Vector2(480, 330), col)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER

	vb.add_child(UITheme.make_label("RUN COMPLETE!" if won_run else "ARMY FALLEN", 32, col, HORIZONTAL_ALIGNMENT_CENTER, 3))
	vb.add_child(UITheme.make_label("Reached Stage %d of 7" % stage, 17, UITheme.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 1))
	vb.add_child(_kv_row("Enemies Captured", str(captured), UITheme.COL_CYAN))
	vb.add_child(_kv_row("Total Gold Earned", "$%d" % gold_total, UITheme.COL_GOLD))

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)

	var retry := Button.new()
	retry.text = "NEW RUN"
	retry.custom_minimum_size = Vector2(180, 50)
	UITheme.style_button(retry, UITheme.COL_EMERALD, 18, 10, UITheme.COL_GOLD)
	retry.pressed.connect(func():
		close()
		emit_signal("game_over_restart")
	)
	hb.add_child(retry)

	var menu := Button.new()
	menu.text = "TITLE"
	menu.custom_minimum_size = Vector2(150, 50)
	UITheme.style_button(menu, UITheme.COL_PANEL_LIGHT, 18, 10)
	menu.pressed.connect(func():
		close()
		emit_signal("game_over_title")
	)
	hb.add_child(menu)

func show_settings(sound_on: bool, haptics_on: bool, fast_on: bool) -> void:
	var vb := _make_card(Vector2(430, 300), UITheme.COL_GOLD)
	vb.add_child(UITheme.make_label("SETTINGS", 26, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, 2))

	var cb_sound := CheckButton.new()
	cb_sound.text = "Procedural Sound FX"
	cb_sound.button_pressed = sound_on
	vb.add_child(cb_sound)

	var cb_hap := CheckButton.new()
	cb_hap.text = "Android Haptic Feedback"
	cb_hap.button_pressed = haptics_on
	vb.add_child(cb_hap)

	var cb_fast := CheckButton.new()
	cb_fast.text = "Fast Animations"
	cb_fast.button_pressed = fast_on
	vb.add_child(cb_fast)

	var close_btn := Button.new()
	close_btn.text = "SAVE & CLOSE"
	close_btn.custom_minimum_size = Vector2(200, 46)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(close_btn, UITheme.COL_EMERALD, 17, 10)
	close_btn.pressed.connect(func():
		emit_signal("settings_changed", cb_sound.button_pressed, cb_hap.button_pressed, cb_fast.button_pressed)
		close()
	)
	vb.add_child(close_btn)

func _setup_touch_scroll(sc: ScrollContainer) -> void:
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	sc.scroll_deadzone = 6
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL

func _pass_mouse_recursive(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_PASS
	for ch in node.get_children():
		_pass_mouse_recursive(ch)

func show_codex() -> void:
	var vb := _make_card(Vector2(880, 530), UITheme.COL_GOLD)
	var header := HBoxContainer.new()
	vb.add_child(header)
	var t := UITheme.make_label("CODEX • BOSSES, GAMBITS & TILES", 22, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_LEFT, 2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(t)
	var xbtn := Button.new()
	xbtn.text = "CLOSE"
	xbtn.custom_minimum_size = Vector2(100, 38)
	UITheme.style_button(xbtn, UITheme.COL_CRIMSON, 14, 8)
	xbtn.pressed.connect(close)
	header.add_child(xbtn)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(tabs)

	# Tab 1: Abstract Bosses
	var boss_scroll := ScrollContainer.new()
	boss_scroll.name = "Abstract Bosses"
	_setup_touch_scroll(boss_scroll)
	tabs.add_child(boss_scroll)
	var boss_grid := GridContainer.new()
	boss_grid.columns = 2
	boss_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_grid.add_theme_constant_override("h_separation", 12)
	boss_grid.add_theme_constant_override("v_separation", 12)
	boss_scroll.add_child(boss_grid)
	for bid_var in GameData.STAGE_BOSS_ORDER:
		var bid: String = String(bid_var)
		var b: Dictionary = GameData.BOSSES[bid]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(360, 96)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, b["color"], 12, 2, 10))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var sig := Control.new()
		sig.custom_minimum_size = Vector2(70, 70)
		var b_id_cap := bid
		sig.draw.connect(func():
			ArtRenderer.draw_boss_sigil(sig, b_id_cap, sig.size * 0.5, 29.0, 0.4)
		)
		row.add_child(sig)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UITheme.make_label("Stage %d: %s" % [int(b["stage"]), String(b["name"])], 16, b["color"], HORIZONTAL_ALIGNMENT_LEFT, 1))
		var rl := UITheme.make_label(String(b["rule"]), 13, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 0)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(rl)
		row.add_child(info)
		boss_grid.add_child(card)
	_pass_mouse_recursive(boss_grid)

	# Tab 2: Gambits
	var g_scroll := ScrollContainer.new()
	g_scroll.name = "Gambits (%d)" % GameData.GAMBITS.size()
	_setup_touch_scroll(g_scroll)
	tabs.add_child(g_scroll)
	var g_grid := GridContainer.new()
	g_grid.columns = 2
	g_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_grid.add_theme_constant_override("h_separation", 10)
	g_grid.add_theme_constant_override("v_separation", 10)
	g_scroll.add_child(g_grid)
	for g in GameData.GAMBITS:
		var rc := UITheme.rarity_color(String(g["rarity"]))
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(360, 88)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, rc, 12, 2, 10))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var g_ic := Control.new()
		g_ic.custom_minimum_size = Vector2(54, 54)
		var g_icon_type: String = String(g.get("icon", "diamond"))
		var g_accent: Color = g.get("color", rc)
		g_ic.draw.connect(func():
			ArtRenderer.draw_gambit_icon(g_ic, g_icon_type, g_accent, g_ic.size * 0.5, 22.0)
		)
		row.add_child(g_ic)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UITheme.make_label("%s  •  $%d  [%s]" % [String(g["name"]), int(g["cost"]), String(g["rarity"]).to_upper()], 15, rc, HORIZONTAL_ALIGNMENT_LEFT, 1))
		var dl := UITheme.make_label(String(g["desc"]), 13, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 0)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(dl)
		row.add_child(col)
		g_grid.add_child(card)
	_pass_mouse_recursive(g_grid)

	# Tab 3: Tiles
	var t_scroll := ScrollContainer.new()
	t_scroll.name = "Special Tiles"
	_setup_touch_scroll(t_scroll)
	tabs.add_child(t_scroll)
	var t_vb := VBoxContainer.new()
	t_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_vb.add_theme_constant_override("separation", 10)
	t_scroll.add_child(t_vb)
	for tk in GameData.TILE_MODS.keys():
		var info: Dictionary = GameData.TILE_MODS[tk]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(700, 74)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, info["color"], 12, 2, 10))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var t_prev := Control.new()
		t_prev.custom_minimum_size = Vector2(52, 52)
		var tk_cap: String = String(tk)
		t_prev.draw.connect(func():
			var tr := Rect2(Vector2.ZERO, t_prev.size)
			t_prev.draw_rect(tr, UITheme.TILE_DARK)
			ArtRenderer.draw_tile_mod(t_prev, tk_cap, tr, 0.4, false)
		)
		row.add_child(t_prev)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UITheme.make_label("%s  ($%d)" % [String(info["name"]), int(info["cost"])], 16, info["color"], HORIZONTAL_ALIGNMENT_LEFT, 1))
		col.add_child(UITheme.make_label(String(info["desc"]), 14, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 0))
		row.add_child(col)
		t_vb.add_child(card)
	_pass_mouse_recursive(t_vb)
