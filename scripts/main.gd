extends Control

var run := RunState.new()
var engine := ChessEngine.new()
var sfx: SfxEngine

var _bg_rect: ColorRect
var _deco_layer: Control
var _title_layer: Control
var _match_layer: Control
var _shop_layer: Control
var _modals: Modals
var _wheel: PieceWheel
var _board_view: BoardView

# Live animated canvases
var _title_emblem: Control
var _boss_canvas: Control
var _anim_t: float = 0.0

# Match UI refs
var _lbl_stage: Label
var _lbl_gold: Label
var _lbl_crumble: Label
var _lbl_turn: Label
var _lbl_toast: Label
var _lbl_boss_name: Label
var _lbl_boss_rule: Label
var _lbl_enemies: Label
var _lbl_grave: Label
var _gambit_bar: HBoxContainer
var _reserve_list: VBoxContainer

# Shop UI refs
var _shop_gold_lbl: Label
var _shop_stage_lbl: Label
var _shop_gambits_box: HBoxContainer
var _shop_tiles_box: HBoxContainer
var _shop_active_box: HBoxContainer
var _btn_reroll: Button
var _btn_wheel: Button
var _btn_revive: Button

# Active match transient state
var _bench_pieces: Array = []
var _selected_reserve_idx: int = -1
var _selected_piece_id: int = -1
var _player_turn: bool = true
var _busy: bool = false
var _pending_tile_mod: String = ""
var _pending_tile_cost: int = 0
var _toast_timer: float = 0.0
var _seed_input: LineEdit
var _btn_continue: Button

func _ready() -> void:
	theme = UITheme.build_global_theme()
	run.load_all()
	sfx = SfxEngine.new()
	add_child(sfx)
	sfx.sound_enabled = bool(run.settings.get("sound", true))
	sfx.haptics_enabled = bool(run.settings.get("haptics", true))

	_build_background()
	_build_title_screen()
	_build_match_screen()
	_build_shop_screen()

	_wheel = PieceWheel.new()
	_wheel.sfx = sfx
	_wheel.wheel_finished.connect(_on_wheel_finished)
	add_child(_wheel)

	_modals = Modals.new()
	_modals.boss_intro_dismissed.connect(_on_boss_intro_dismissed)
	_modals.reward_continue_pressed.connect(_open_shop)
	_modals.tile_place_selected.connect(_on_tile_placed)
	_modals.tile_place_cancelled.connect(_on_tile_cancelled)
	_modals.game_over_restart.connect(_on_start_new_run)
	_modals.game_over_title.connect(_show_title)
	_modals.settings_changed.connect(_on_settings_changed)
	add_child(_modals)

	_show_title()
	set_process(true)

func _process(delta: float) -> void:
	_anim_t += delta
	if _deco_layer != null:
		_deco_layer.queue_redraw()
	if _title_layer.visible and _title_emblem != null:
		_title_emblem.queue_redraw()
	if _match_layer.visible and _boss_canvas != null:
		_boss_canvas.queue_redraw()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _lbl_toast != null:
			_lbl_toast.text = ""

func _build_background() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_rect.material = Shaders.make_bg_material()
	add_child(_bg_rect)

	_deco_layer = Control.new()
	_deco_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_deco_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deco_layer.draw.connect(_draw_art_deco_backdrop)
	add_child(_deco_layer)

func _draw_art_deco_backdrop() -> void:
	var sz: Vector2 = _deco_layer.size
	var c: Vector2 = sz * 0.5
	var g_soft := Color(0.96, 0.78, 0.36, 0.08)
	var g_faint := Color(0.96, 0.78, 0.36, 0.045)
	var max_r: float = minf(sz.x, sz.y) * 0.48

	# Rotating celestial compass rings & fine radial ticks
	_deco_layer.draw_arc(c, max_r, 0.0, TAU, 96, g_faint, 1.5, true)
	_deco_layer.draw_arc(c, max_r * 0.78, _anim_t * 0.06, _anim_t * 0.06 + PI * 1.4, 64, g_soft, 1.5, true)
	_deco_layer.draw_arc(c, max_r * 0.78, _anim_t * 0.06 + PI * 1.55, _anim_t * 0.06 + PI * 1.9, 24, g_soft, 1.5, true)
	_deco_layer.draw_arc(c, max_r * 1.18, -_anim_t * 0.04, -_anim_t * 0.04 + PI * 0.9, 48, g_faint, 1.2, true)
	for i in range(16):
		var ang: float = _anim_t * 0.02 + float(i) * (TAU / 16.0)
		var p1 := c + Vector2(cos(ang), sin(ang)) * (max_r * 0.94)
		var p2 := c + Vector2(cos(ang), sin(ang)) * (max_r * 1.03)
		_deco_layer.draw_line(p1, p2, g_soft, 1.2, true)

	# Art-Deco corner bracketsframing the entire viewport
	var m: float = 16.0
	var blen: float = 44.0
	var bc := Color(0.96, 0.78, 0.36, 0.22)
	var corners := [
		[Vector2(m, m), Vector2(1, 0), Vector2(0, 1)],
		[Vector2(sz.x - m, m), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(m, sz.y - m), Vector2(1, 0), Vector2(0, -1)],
		[Vector2(sz.x - m, sz.y - m), Vector2(-1, 0), Vector2(0, -1)],
	]
	for cr in corners:
		var o: Vector2 = cr[0]
		var dx: Vector2 = cr[1]
		var dy: Vector2 = cr[2]
		_deco_layer.draw_line(o, o + dx * blen, bc, 1.8, true)
		_deco_layer.draw_line(o, o + dy * blen, bc, 1.8, true)
		_deco_layer.draw_circle(o + (dx + dy) * 7.0, 2.2, bc)

func _show_toast(msg: String) -> void:
	if _lbl_toast != null:
		_lbl_toast.text = msg
		_toast_timer = 2.6

# ==================== TITLE SCREEN ====================
func _build_title_screen() -> void:
	_title_layer = Control.new()
	_title_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_title_layer)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_layer.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	_title_emblem = Control.new()
	_title_emblem.custom_minimum_size = Vector2(220, 180)
	_title_emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title_emblem.draw.connect(_draw_title_emblem)
	vb.add_child(_title_emblem)

	var title := UITheme.make_label("GAMBITO", 62, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, 5)
	vb.add_child(title)

	var sub := UITheme.make_label("High-Resolution Tactical Chess Roguelike", 19, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 2)
	vb.add_child(sub)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	vb.add_child(btns)

	var play_btn := Button.new()
	play_btn.text = "NEW RUN"
	play_btn.custom_minimum_size = Vector2(200, 56)
	UITheme.style_button(play_btn, UITheme.COL_EMERALD, 22, 12, UITheme.COL_GOLD)
	play_btn.pressed.connect(_on_start_new_run)
	btns.add_child(play_btn)

	_btn_continue = Button.new()
	_btn_continue.text = "CONTINUE"
	_btn_continue.custom_minimum_size = Vector2(180, 56)
	UITheme.style_button(_btn_continue, UITheme.COL_CYAN.darkened(0.18), 20, 12, UITheme.COL_CYAN)
	_btn_continue.pressed.connect(_on_continue_run)
	btns.add_child(_btn_continue)

	var seed_hb := HBoxContainer.new()
	seed_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	seed_hb.add_theme_constant_override("separation", 10)
	vb.add_child(seed_hb)

	_seed_input = LineEdit.new()
	_seed_input.placeholder_text = "Optional Seed..."
	_seed_input.custom_minimum_size = Vector2(220, 38)
	_seed_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_hb.add_child(_seed_input)

	var util_hb := HBoxContainer.new()
	util_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	util_hb.add_theme_constant_override("separation", 14)
	vb.add_child(util_hb)

	var codex_btn := Button.new()
	codex_btn.text = "CODEX"
	codex_btn.custom_minimum_size = Vector2(140, 44)
	UITheme.style_button(codex_btn, UITheme.COL_PANEL_LIGHT, 16, 10, UITheme.COL_GOLD_DIM)
	codex_btn.pressed.connect(func(): _modals.show_codex())
	util_hb.add_child(codex_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.custom_minimum_size = Vector2(140, 44)
	UITheme.style_button(set_btn, UITheme.COL_PANEL_LIGHT, 16, 10)
	set_btn.pressed.connect(func():
		_modals.show_settings(
			bool(run.settings.get("sound", true)),
			bool(run.settings.get("haptics", true)),
			bool(run.settings.get("fast_anim", false))
		)
	)
	util_hb.add_child(set_btn)

func _draw_title_emblem() -> void:
	var c := _title_emblem.size * 0.5
	ArtRenderer.draw_boss_sigil(_title_emblem, "axiom", c, 74.0, _anim_t * 0.7)
	ArtRenderer.draw_piece(_title_emblem, "queen", "player", c, 44.0, {"blessed": 1}, _anim_t)

func _show_title() -> void:
	_title_layer.visible = true
	_match_layer.visible = false
	_shop_layer.visible = false
	_btn_continue.visible = run.active_run

# ==================== MATCH SCREEN ====================
func _build_match_screen() -> void:
	_match_layer = Control.new()
	_match_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_match_layer.visible = false
	add_child(_match_layer)

	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vb.offset_left = 24
	root_vb.offset_top = 10
	root_vb.offset_right = -24
	root_vb.offset_bottom = -10
	root_vb.add_theme_constant_override("separation", 8)
	_match_layer.add_child(root_vb)

	# Top Bar
	var top_bar := PanelContainer.new()
	top_bar.custom_minimum_size = Vector2(0, 62)
	top_bar.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_GOLD_DIM, 12, 2, 8))
	root_vb.add_child(top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 12)
	top_bar.add_child(top_hb)

	_lbl_stage = UITheme.make_label("STAGE 1 • M1", 17, UITheme.COL_IVORY, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_lbl_stage.custom_minimum_size = Vector2(132, 0)
	top_hb.add_child(_lbl_stage)

	var coin_ic := Control.new()
	coin_ic.custom_minimum_size = Vector2(28, 28)
	coin_ic.draw.connect(func():
		ArtRenderer.draw_consumable_icon(coin_ic, "coin_stack", coin_ic.size * 0.5, 11.5)
	)
	top_hb.add_child(coin_ic)

	_lbl_gold = UITheme.make_label("$6", 22, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_lbl_gold.custom_minimum_size = Vector2(54, 0)
	top_hb.add_child(_lbl_gold)

	var crumb_ic := Control.new()
	crumb_ic.custom_minimum_size = Vector2(26, 26)
	crumb_ic.draw.connect(func():
		ArtRenderer.draw_consumable_icon(crumb_ic, "crumble", crumb_ic.size * 0.5, 11.0)
	)
	top_hb.add_child(crumb_ic)

	_lbl_crumble = UITheme.make_label("CRUMBLE: 0/4", 15, UITheme.COL_AMBER, HORIZONTAL_ALIGNMENT_LEFT, 1)
	_lbl_crumble.custom_minimum_size = Vector2(128, 0)
	top_hb.add_child(_lbl_crumble)

	_gambit_bar = HBoxContainer.new()
	_gambit_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gambit_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_gambit_bar.add_theme_constant_override("separation", 8)
	top_hb.add_child(_gambit_bar)

	var codex_btn := Button.new()
	codex_btn.text = "CODEX"
	codex_btn.custom_minimum_size = Vector2(88, 38)
	UITheme.style_button(codex_btn, UITheme.COL_PANEL_LIGHT, 13, 8)
	codex_btn.pressed.connect(func(): _modals.show_codex())
	top_hb.add_child(codex_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.custom_minimum_size = Vector2(118, 40)
	UITheme.style_button(menu_btn, UITheme.COL_PANEL_LIGHT, 13, 8)
	menu_btn.pressed.connect(func():
		run.save_all()
		_show_title()
	)
	top_hb.add_child(menu_btn)

	# Body Row: Left Reserve | Center Board | Right Abstract Boss Panel
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root_vb.add_child(body)

	# Left Rail: Reserve Bench
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(215, 0)
	left_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_PANEL_BORDER, 14, 2, 10))
	body.add_child(left_panel)

	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_vb)
	left_vb.add_child(UITheme.make_label("YOUR RESERVE", 16, UITheme.COL_CYAN, HORIZONTAL_ALIGNMENT_CENTER, 2))
	var res_hint := UITheme.make_label("Tap a piece to deploy", 12, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 0)
	left_vb.add_child(res_hint)

	var res_scroll := ScrollContainer.new()
	res_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	res_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	res_scroll.scroll_deadzone = 6
	left_vb.add_child(res_scroll)
	_reserve_list = VBoxContainer.new()
	_reserve_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reserve_list.add_theme_constant_override("separation", 6)
	res_scroll.add_child(_reserve_list)

	var grave_hb := HBoxContainer.new()
	grave_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	grave_hb.add_theme_constant_override("separation", 6)
	left_vb.add_child(grave_hb)
	var grave_ic := Control.new()
	grave_ic.custom_minimum_size = Vector2(22, 22)
	grave_ic.draw.connect(func():
		ArtRenderer.draw_consumable_icon(grave_ic, "grave", grave_ic.size * 0.5, 9.5)
	)
	grave_hb.add_child(grave_ic)
	_lbl_grave = UITheme.make_label("Graveyard: 0", 14, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 1)
	grave_hb.add_child(_lbl_grave)

	# Center: Board + Status Strip
	var center_vb := VBoxContainer.new()
	center_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_vb.add_theme_constant_override("separation", 4)
	body.add_child(center_vb)

	var status_hb := HBoxContainer.new()
	center_vb.add_child(status_hb)
	_lbl_turn = UITheme.make_label("YOUR TURN", 18, UITheme.COL_EMERALD, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_lbl_turn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_hb.add_child(_lbl_turn)
	_lbl_toast = UITheme.make_label("", 16, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 2)
	status_hb.add_child(_lbl_toast)

	_board_view = BoardView.new()
	_board_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_view.tile_tapped.connect(_on_board_tile_tapped)
	center_vb.add_child(_board_view)

	# Right Rail: Abstract Boss / Opponent Sigil Panel
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(235, 0)
	right_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_PANEL_BORDER, 14, 2, 12))
	body.add_child(right_panel)

	var right_vb := VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vb)

	_boss_canvas = Control.new()
	_boss_canvas.custom_minimum_size = Vector2(180, 150)
	_boss_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_boss_canvas.draw.connect(_draw_boss_panel_sigil)
	right_vb.add_child(_boss_canvas)

	_lbl_boss_name = UITheme.make_label("Vanguard", 20, UITheme.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 2)
	_lbl_boss_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vb.add_child(_lbl_boss_name)

	_lbl_boss_rule = UITheme.make_label("Capture every enemy piece to clear the match.", 14, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 0)
	_lbl_boss_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_boss_rule.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(_lbl_boss_rule)

	_lbl_enemies = UITheme.make_label("Enemies Left: 3", 17, UITheme.COL_CRIMSON, HORIZONTAL_ALIGNMENT_CENTER, 2)
	right_vb.add_child(_lbl_enemies)

	var sep := HSeparator.new()
	right_vb.add_child(sep)
	var legend := UITheme.make_label("Goal: Eliminate all enemies.\nNo checkmate needed.", 12, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 0)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vb.add_child(legend)

func _draw_boss_panel_sigil() -> void:
	var bid: String = String(run.current_boss().get("id", ""))
	ArtRenderer.draw_boss_sigil(_boss_canvas, bid, _boss_canvas.size * 0.5, 58.0, _anim_t)

# ==================== SHOP SCREEN ====================
func _build_shop_screen() -> void:
	_shop_layer = Control.new()
	_shop_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_layer.visible = false
	add_child(_shop_layer)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 24
	vb.offset_top = 18
	vb.offset_right = -24
	vb.offset_bottom = -18
	vb.add_theme_constant_override("separation", 14)
	_shop_layer.add_child(vb)

	# Header
	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_GOLD, 14, 2, 12))
	vb.add_child(hdr)
	var hhb := HBoxContainer.new()
	hhb.add_theme_constant_override("separation", 18)
	hdr.add_child(hhb)

	hhb.add_child(UITheme.make_label("THE ARMORY", 28, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_LEFT, 3))
	_shop_stage_lbl = UITheme.make_label("Next: Stage 1 • Match 2", 16, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, 1)
	_shop_stage_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(_shop_stage_lbl)
	_shop_gold_lbl = UITheme.make_label("$10", 26, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, 2)
	hhb.add_child(_shop_gold_lbl)

	var s_codex_btn := Button.new()
	s_codex_btn.text = "CODEX"
	s_codex_btn.custom_minimum_size = Vector2(96, 44)
	UITheme.style_button(s_codex_btn, UITheme.COL_PANEL_LIGHT, 14, 10)
	s_codex_btn.pressed.connect(func(): _modals.show_codex())
	hhb.add_child(s_codex_btn)

	var s_menu_btn := Button.new()
	s_menu_btn.text = "MAIN MENU"
	s_menu_btn.custom_minimum_size = Vector2(124, 44)
	UITheme.style_button(s_menu_btn, UITheme.COL_PANEL_LIGHT, 14, 10)
	s_menu_btn.pressed.connect(func():
		run.save_all()
		_show_title()
	)
	hhb.add_child(s_menu_btn)

	var next_btn := Button.new()
	next_btn.text = "NEXT MATCH ▶"
	next_btn.custom_minimum_size = Vector2(180, 48)
	UITheme.style_button(next_btn, UITheme.COL_EMERALD, 17, 10, UITheme.COL_GOLD)
	next_btn.pressed.connect(_on_next_match_pressed)
	hhb.add_child(next_btn)

	# Gambits Shelf
	var g_panel := PanelContainer.new()
	g_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_PANEL_BORDER, 14, 2, 12))
	vb.add_child(g_panel)
	var g_vb := VBoxContainer.new()
	g_vb.add_theme_constant_override("separation", 8)
	g_panel.add_child(g_vb)
	var g_hdr := HBoxContainer.new()
	g_vb.add_child(g_hdr)
	var gt := UITheme.make_label("GAMBITS (Rule-Breaking Passives)", 17, UITheme.COL_IVORY, HORIZONTAL_ALIGNMENT_LEFT, 1)
	gt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_hdr.add_child(gt)
	_btn_reroll = Button.new()
	_btn_reroll.text = "      REROLL ($2)"
	_btn_reroll.custom_minimum_size = Vector2(166, 38)
	UITheme.style_button(_btn_reroll, UITheme.COL_CYAN.darkened(0.28), 14, 10, UITheme.COL_CYAN)
	var rr_ic := Control.new()
	rr_ic.custom_minimum_size = Vector2(24, 24)
	rr_ic.position = Vector2(10, 7)
	rr_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rr_ic.draw.connect(func():
		ArtRenderer.draw_consumable_icon(rr_ic, "reroll", Vector2(12, 12), 10.0)
	)
	_btn_reroll.add_child(rr_ic)
	_btn_reroll.pressed.connect(_on_reroll_shop)
	g_hdr.add_child(_btn_reroll)
	_shop_gambits_box = HBoxContainer.new()
	_shop_gambits_box.add_theme_constant_override("separation", 12)
	_shop_gambits_box.alignment = BoxContainer.ALIGNMENT_CENTER
	g_vb.add_child(_shop_gambits_box)

	# Lower Row: Tiles | Actions (Wheel + Revival)
	var low_hb := HBoxContainer.new()
	low_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	low_hb.add_theme_constant_override("separation", 14)
	vb.add_child(low_hb)

	var t_panel := PanelContainer.new()
	t_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_PANEL_BORDER, 14, 2, 12))
	low_hb.add_child(t_panel)
	var t_vb := VBoxContainer.new()
	t_vb.add_theme_constant_override("separation", 8)
	t_panel.add_child(t_vb)
	t_vb.add_child(UITheme.make_label("TILE ENCHANTMENTS (Persist Across Matches)", 17, UITheme.COL_IVORY, HORIZONTAL_ALIGNMENT_LEFT, 1))
	_shop_tiles_box = HBoxContainer.new()
	_shop_tiles_box.add_theme_constant_override("separation", 12)
	t_vb.add_child(_shop_tiles_box)

	var a_panel := PanelContainer.new()
	a_panel.custom_minimum_size = Vector2(360, 0)
	a_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_PANEL_BORDER, 14, 2, 12))
	low_hb.add_child(a_panel)
	var a_vb := VBoxContainer.new()
	a_vb.add_theme_constant_override("separation", 10)
	a_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	a_panel.add_child(a_vb)
	a_vb.add_child(UITheme.make_label("RECRUIT & RESTORE", 17, UITheme.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 1))

	_btn_wheel = Button.new()
	_btn_wheel.text = "      SPIN PIECE WHEEL ($4)"
	_btn_wheel.custom_minimum_size = Vector2(316, 58)
	UITheme.style_button(_btn_wheel, UITheme.COL_AMBER.darkened(0.24), 17, 12, UITheme.COL_GOLD)
	var wh_ic := Control.new()
	wh_ic.custom_minimum_size = Vector2(34, 34)
	wh_ic.position = Vector2(12, 12)
	wh_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wh_ic.draw.connect(func():
		ArtRenderer.draw_consumable_icon(wh_ic, "wheel", Vector2(17, 17), 15.0)
	)
	_btn_wheel.add_child(wh_ic)
	_btn_wheel.pressed.connect(_on_spin_wheel_pressed)
	a_vb.add_child(_btn_wheel)

	_btn_revive = Button.new()
	_btn_revive.text = "      REVIVE PIECE ($6)"
	_btn_revive.custom_minimum_size = Vector2(316, 54)
	UITheme.style_button(_btn_revive, UITheme.COL_VIOLET.darkened(0.28), 16, 12, UITheme.COL_VIOLET)
	var rv_ic := Control.new()
	rv_ic.custom_minimum_size = Vector2(32, 32)
	rv_ic.position = Vector2(12, 11)
	rv_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv_ic.draw.connect(func():
		ArtRenderer.draw_consumable_icon(rv_ic, "revive", Vector2(16, 16), 14.0)
	)
	_btn_revive.add_child(rv_ic)
	_btn_revive.pressed.connect(_on_revive_pressed)
	a_vb.add_child(_btn_revive)

	# Active Gambits Footer
	var act_panel := PanelContainer.new()
	act_panel.custom_minimum_size = Vector2(0, 62)
	act_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_GOLD_DIM, 12, 2, 8))
	vb.add_child(act_panel)
	_shop_active_box = HBoxContainer.new()
	_shop_active_box.add_theme_constant_override("separation", 10)
	_shop_active_box.alignment = BoxContainer.ALIGNMENT_CENTER
	act_panel.add_child(_shop_active_box)

# ==================== RUN & MATCH FLOW ====================
func _on_start_new_run() -> void:
	sfx.play("select")
	run.start_new_run(_seed_input.text if _seed_input != null else "")
	_start_match()

func _on_continue_run() -> void:
	sfx.play("select")
	if run.in_shop:
		if run.shop_gambits.is_empty():
			run.roll_shop(false)
		_title_layer.visible = false
		_match_layer.visible = false
		_shop_layer.visible = true
		_refresh_shop_ui()
	else:
		_start_match()

func _start_match() -> void:
	run.in_shop = false
	run.save_all()
	_title_layer.visible = false
	_shop_layer.visible = false
	_match_layer.visible = true

	_bench_pieces = run.populate_match_board(engine)
	_board_view.engine = engine
	_board_view.selected_coord = Vector2i(-1, -1)
	_board_view.valid_moves = []
	_board_view.drop_tiles = []
	_board_view.interactive = true
	_selected_reserve_idx = -1
	_selected_piece_id = -1
	_player_turn = true
	_busy = false

	if run.has_gambit("golden_goose"):
		run.gold += 2
		run.total_gold_earned += 2
		_show_toast("Golden Goose +$2")
	if run.has_gambit("queen_gambit"):
		var has_q: bool = false
		for p_var in engine.pieces:
			if String(p_var["team"]) == "player" and String(p_var["type"]) == "queen":
				has_q = true
		for rp_var in _bench_pieces:
			if String(rp_var["type"]) == "queen":
				has_q = true
		if has_q:
			run.gold += 4
			run.total_gold_earned += 4
			_show_toast("Queen's Tribute +$4")

	_refresh_match_ui()

	if run.is_boss_match():
		_board_view.interactive = false
		_modals.show_boss_intro(run.current_boss(), run.stage)

func _on_boss_intro_dismissed() -> void:
	_board_view.interactive = true
	sfx.play("gambit")

func _refresh_match_ui() -> void:
	var tag: String = "BOSS" if run.is_boss_match() else ("M%d" % run.match_in_stage)
	_lbl_stage.text = "STAGE %d • %s" % [run.stage, tag]
	_lbl_gold.text = "$%d" % run.gold
	_lbl_crumble.text = "CRUMBLE: %d/%d" % [engine.turns_without_capture, engine.crumble_threshold]
	_lbl_crumble.label_settings.font_color = UITheme.COL_CRIMSON if engine.turns_without_capture >= engine.crumble_threshold - 1 else UITheme.COL_AMBER
	_lbl_turn.text = "YOUR TURN" if _player_turn else "OPPONENT TURN..."
	_lbl_turn.label_settings.font_color = UITheme.COL_EMERALD if _player_turn else UITheme.COL_CRIMSON
	if _player_turn and engine.count_team("player") == 0 and not _bench_pieces.is_empty():
		_lbl_turn.text = "DEPLOY FROM RESERVE!"
		_lbl_turn.label_settings.font_color = UITheme.COL_CYAN
	elif _player_turn and engine.extra_moves_left > 0:
		_lbl_turn.text = "EXTRA MOVE (%d)!" % engine.extra_moves_left
		_lbl_turn.label_settings.font_color = UITheme.COL_GOLD

	var boss := run.current_boss()
	if not boss.is_empty():
		_lbl_boss_name.text = String(boss["name"])
		_lbl_boss_name.label_settings.font_color = boss["color"]
		_lbl_boss_rule.text = String(boss["rule"])
	else:
		_lbl_boss_name.text = "Stage %d Vanguard" % run.stage
		_lbl_boss_name.label_settings.font_color = UITheme.COL_IVORY
		_lbl_boss_rule.text = "Capture every enemy piece before the board crumbles."
	_lbl_enemies.text = "Enemies Left: %d" % engine.count_team("enemy")
	_lbl_grave.text = "Graveyard: %d" % run.graveyard.size()

	# Rebuild Gambit bar
	for c in _gambit_bar.get_children():
		c.queue_free()
	var max_g: int = run.max_gambits()
	for i in range(max_g):
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(114, 44)
		if i < run.gambits.size():
			var gd := GameData.get_gambit(String(run.gambits[i]))
			var rc := UITheme.rarity_color(String(gd.get("rarity", "common")))
			slot.text = "      " + String(gd.get("name", "?"))
			slot.tooltip_text = String(gd.get("desc", ""))
			UITheme.style_button(slot, rc.darkened(0.52), 11, 10, rc)
			var g_ic := Control.new()
			g_ic.custom_minimum_size = Vector2(28, 28)
			g_ic.position = Vector2(6, 8)
			g_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ic_type: String = String(gd.get("icon", "diamond"))
			var ic_col: Color = gd.get("color", rc)
			g_ic.draw.connect(func():
				ArtRenderer.draw_gambit_icon(g_ic, ic_type, ic_col, Vector2(14, 14), 11.0)
			)
			slot.add_child(g_ic)
			var g_desc := String(gd.get("desc", ""))
			var g_name := String(gd.get("name", ""))
			slot.pressed.connect(func(): _show_toast("%s: %s" % [g_name, g_desc]))
		else:
			slot.text = "EMPTY"
			slot.disabled = true
			UITheme.style_button(slot, UITheme.COL_PANEL_MID, 11, 10)
		_gambit_bar.add_child(slot)

	# Rebuild Reserve bench
	for c in _reserve_list.get_children():
		c.queue_free()
	if _bench_pieces.is_empty():
		_reserve_list.add_child(UITheme.make_label("Bench Empty", 13, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 0))
	for i in range(_bench_pieces.size()):
		var rp: Dictionary = _bench_pieces[i]
		var ptype: String = String(rp["type"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 56)
		var is_sel: bool = (i == _selected_reserve_idx)
		UITheme.style_button(btn, UITheme.COL_CYAN.darkened(0.28) if is_sel else UITheme.COL_PANEL_MID, 15, 10, UITheme.COL_GOLD if is_sel else UITheme.COL_PANEL_BORDER)
		btn.text = "      %s%s" % [String(GameData.PIECE_TYPES[ptype]["name"]), " ★" if bool(rp.get("promoted", false)) else ""]
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(40, 40)
		icon.position = Vector2(8, 8)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pt_cap := ptype
		icon.draw.connect(func():
			ArtRenderer.draw_piece(icon, pt_cap, "player", Vector2(20, 22), 16.0, {}, 0.0)
		)
		btn.add_child(icon)
		var idx := i
		btn.pressed.connect(func(): _on_reserve_tapped(idx))
		_reserve_list.add_child(btn)

func _on_reserve_tapped(idx: int) -> void:
	if not _player_turn or _busy:
		return
	if _selected_reserve_idx == idx:
		_selected_reserve_idx = -1
		_board_view.drop_tiles = []
	else:
		_selected_reserve_idx = idx
		_selected_piece_id = -1
		_board_view.selected_coord = Vector2i(-1, -1)
		_board_view.valid_moves = []
		_board_view.drop_tiles = engine.get_reserve_drop_tiles()
		sfx.play("select")
	_refresh_match_ui()

func _on_board_tile_tapped(coord: Vector2i) -> void:
	if not _player_turn or _busy:
		return

	# Deploying from Reserve?
	if _selected_reserve_idx >= 0 and _board_view.drop_tiles.has(coord):
		var rp: Dictionary = _bench_pieces[_selected_reserve_idx]
		_bench_pieces.remove_at(_selected_reserve_idx)
		_selected_reserve_idx = -1
		_board_view.drop_tiles = []
		var np: Dictionary = engine.make_piece(String(rp["type"]), "player", coord.x, coord.y, int(rp["id"]), bool(rp.get("promoted", false)))
		if not engine.first_deploy_used and run.has_gambit("sanctuary"):
			np["blessed"] = 2
			_board_view.trigger_popup(coord, "BLESSED!", UITheme.COL_CYAN)
		if engine.second_wind_ready:
			engine.second_wind_ready = false
			np["shield"] = true
			np["blessed"] = 2
			_board_view.trigger_popup(coord, "SECOND WIND!", UITheme.COL_EMERALD)
		engine.pieces.append(np)
		sfx.play("move", 1.15)
		sfx.vibrate(22)

		# Prism Boss twist: deploying spawns enemy pawn on back rank
		if String(run.current_boss().get("id", "")) == "prism":
			for c in range(engine.cols):
				if not engine.is_crumbled(c, 0) and engine.get_piece_at(c, 0).is_empty():
					engine.pieces.append(engine.make_piece("pawn", "enemy", c, 0))
					_board_view.trigger_popup(Vector2i(c, 0), "PRISM!", UITheme.COL_CYAN)
					break

		var free_deploy: bool = (not engine.first_deploy_used and run.has_gambit("flash_reserve"))
		engine.first_deploy_used = true
		if free_deploy:
			_show_toast("Flash Reserve! Still your turn.")
			_refresh_match_ui()
		else:
			_end_player_action()
		return

	# Moving a selected piece?
	if _selected_piece_id >= 0 and _board_view.valid_moves.has(coord):
		var res := engine.execute_move(_selected_piece_id, coord)
		_selected_piece_id = -1
		_board_view.selected_coord = Vector2i(-1, -1)
		_board_view.valid_moves = []
		_handle_move_result(res, true)
		return

	# Selecting a player piece
	var p: Dictionary = engine.get_piece_at(coord.x, coord.y)
	if not p.is_empty() and String(p["team"]) == "player":
		_selected_reserve_idx = -1
		_board_view.drop_tiles = []
		_selected_piece_id = int(p["id"])
		_board_view.selected_coord = coord
		_board_view.valid_moves = engine.get_legal_moves(p)
		sfx.play("select")
		_refresh_match_ui()
	else:
		_selected_reserve_idx = -1
		_selected_piece_id = -1
		_board_view.selected_coord = Vector2i(-1, -1)
		_board_view.valid_moves = []
		_board_view.drop_tiles = []
		_refresh_match_ui()

func _handle_move_result(res: Dictionary, is_player: bool) -> void:
	var anim_dur: float = 0.08 if bool(run.settings.get("fast_anim", false)) else 0.18
	var dst: Vector2i = res["to"]
	var src: Vector2i = res["from"]
	if bool(res.get("moved", false)):
		var p := engine.get_piece_at(dst.x, dst.y)
		if not p.is_empty():
			_board_view.trigger_move_anim(int(p["id"]), src, dst, anim_dur)

	if bool(res.get("shield_blocked", false)):
		sfx.play("shield")
		_board_view.trigger_popup(dst, "SHIELD!", UITheme.COL_EMERALD)
	elif not Dictionary(res.get("captured", {})).is_empty():
		var cap: Dictionary = res["captured"]
		sfx.play("capture", 1.0 if is_player else 0.85)
		sfx.vibrate(34)
		_board_view.trigger_capture_fx(dst, UITheme.COL_GOLD if is_player else UITheme.COL_CRIMSON)
		if is_player:
			run.enemies_captured += 1
		else:
			if bool(res.get("returned_to_reserve", false)):
				_bench_pieces.append({"id": int(cap["id"]), "type": String(cap["type"]), "promoted": bool(cap.get("promoted", false))})
				_board_view.trigger_popup(dst, "SAVED!", UITheme.COL_CYAN)
			else:
				run.graveyard.append({"id": int(cap["id"]), "type": String(cap["type"]), "promoted": bool(cap.get("promoted", false))})
	else:
		sfx.play("move")

	if int(res.get("gold_earned", 0)) > 0:
		var ge: int = int(res["gold_earned"])
		run.gold += ge
		run.total_gold_earned += ge
		sfx.play("coin")
		_board_view.trigger_popup(dst, "+$%d" % ge, UITheme.COL_GOLD)

	if bool(res.get("promoted", false)):
		sfx.play("promote")
		_board_view.trigger_popup(dst, "QUEEN!", UITheme.COL_GOLD)

	if bool(res.get("spawn_reserve_pawn", false)):
		var np: Dictionary = run.add_reserve_piece("pawn")
		_bench_pieces.append(np)

	var notes: Array = res.get("gambit_notes", [])
	if not notes.is_empty():
		_show_toast(" • ".join(notes))

	if is_player and bool(res.get("extra_move", false)):
		engine.extra_moves_left += 1

	_refresh_match_ui()

	# Win/loss checks
	if engine.count_team("enemy") == 0:
		_on_match_won()
		return
	if engine.count_team("player") == 0 and _bench_pieces.is_empty():
		_on_match_lost()
		return

	if is_player:
		if engine.extra_moves_left > 0:
			engine.extra_moves_left -= 1
			_refresh_match_ui()
		else:
			_end_player_action()

func _end_player_action() -> void:
	_player_turn = false
	_busy = true
	_refresh_match_ui()
	var wait: float = 0.16 if bool(run.settings.get("fast_anim", false)) else 0.42
	await get_tree().create_timer(wait).timeout
	_run_enemy_turn()

func _run_enemy_turn() -> void:
	var mv: Dictionary = engine.choose_enemy_move(run.rng)
	if not mv.is_empty():
		var res := engine.execute_move(int(mv["piece_id"]), mv["dst"])
		_handle_move_result(res, false)
		if engine.count_team("player") == 0 and _bench_pieces.is_empty():
			return

	var ev := engine.advance_end_of_round()
	if bool(ev.get("mirage_swapped", false)):
		_show_toast("The Mirage swapped enemies!")
		sfx.play("gambit", 0.85)
	var crumbled_list: Array = ev.get("crumbled", [])
	if not crumbled_list.is_empty():
		sfx.play("crumble")
		if run.has_gambit("abyssal_harvest"):
			var ah_gold: int = crumbled_list.size() * 2
			run.gold += ah_gold
			run.total_gold_earned += ah_gold
			_show_toast("Void Harvest +$%d" % ah_gold)
		for lp_var in ev.get("lost_pieces", []):
			var lp: Dictionary = lp_var
			run.graveyard.append({"id": int(lp["id"]), "type": String(lp["type"]), "promoted": bool(lp.get("promoted", false))})
		for sp_var in ev.get("blessed_saved", []):
			var sp: Dictionary = sp_var
			_bench_pieces.append({"id": int(sp["id"]), "type": String(sp["type"]), "promoted": bool(sp.get("promoted", false))})
		_show_toast("Board crumbled!")

	if run.has_gambit("clockwork_edge") and (engine.turn_number % 3 == 0):
		run.gold += 2
		run.total_gold_earned += 2
		sfx.play("coin")
		_show_toast("Clockwork Edge +$2")

	if engine.count_team("enemy") == 0:
		_on_match_won()
		return
	if engine.count_team("player") == 0 and _bench_pieces.is_empty():
		_on_match_lost()
		return

	engine.start_player_turn()
	_player_turn = true
	_busy = false
	_refresh_match_ui()

func _on_match_won() -> void:
	_busy = true
	sfx.play("win")
	sfx.vibrate(45)
	var survivors: int = engine.count_team("player")
	var reward := run.compute_victory_reward(survivors)
	run.gold += int(reward["total"])
	run.total_gold_earned += int(reward["total"])
	run.record_match_victory(engine, _bench_pieces)
	_modals.show_victory_reward(run.stage, run.match_in_stage, reward, survivors)

func _on_match_lost() -> void:
	_busy = true
	sfx.play("lose")
	run.active_run = false
	run.save_all()
	_modals.show_game_over(false, run.stage, run.enemies_captured, run.total_gold_earned)

# ==================== SHOP FLOW ====================
func _open_shop() -> void:
	var won_all: bool = run.advance_to_next_match()
	if won_all:
		sfx.play("win", 1.15)
		_modals.show_game_over(true, 7, run.enemies_captured, run.total_gold_earned)
		return
	run.in_shop = true
	run.save_all()
	_match_layer.visible = false
	_shop_layer.visible = true
	_refresh_shop_ui()

func _refresh_shop_ui() -> void:
	var tag: String = "BOSS" if run.is_boss_match() else ("Match %d" % run.match_in_stage)
	_shop_stage_lbl.text = "Next: Stage %d • %s  |  Army: %d  |  Graveyard: %d" % [run.stage, tag, run.reserve.size(), run.graveyard.size()]
	_shop_gold_lbl.text = "$%d" % run.gold
	_btn_reroll.text = "      REROLL ($%d)" % run.get_reroll_cost()
	_btn_reroll.disabled = run.gold < run.get_reroll_cost()
	_btn_wheel.text = "      SPIN PIECE WHEEL ($%d)" % run.wheel_cost()
	_btn_wheel.disabled = run.gold < run.wheel_cost()
	_btn_revive.text = "      REVIVE PIECE ($%d)" % run.revival_cost()
	_btn_revive.disabled = run.graveyard.is_empty() or run.gold < run.revival_cost()

	# Gambits shelf
	for c in _shop_gambits_box.get_children():
		c.queue_free()
	for i in range(run.shop_gambits.size()):
		var gid: String = String(run.shop_gambits[i])
		var g := GameData.get_gambit(gid)
		var rarity_s: String = String(g.get("rarity", "common"))
		var rc := UITheme.rarity_color(rarity_s)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(372, 168)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, rc, 14, 2, 12))
		if rarity_s == "rare" or rarity_s == "legendary":
			card.material = Shaders.make_sheen_material(rc.lightened(0.35), 0.14)
		var vb := VBoxContainer.new()
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 8)
		card.add_child(vb)

		var top_row := HBoxContainer.new()
		top_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		top_row.add_theme_constant_override("separation", 12)
		vb.add_child(top_row)
		var ic_box := Control.new()
		ic_box.custom_minimum_size = Vector2(58, 58)
		ic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var g_icon: String = String(g.get("icon", "diamond"))
		var g_col: Color = g.get("color", rc)
		ic_box.draw.connect(func():
			ArtRenderer.draw_gambit_icon(ic_box, g_icon, g_col, ic_box.size * 0.5, 24.0)
		)
		top_row.add_child(ic_box)

		var text_vb := VBoxContainer.new()
		text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		text_vb.add_child(UITheme.make_label("%s" % String(g["name"]), 17, rc, HORIZONTAL_ALIGNMENT_LEFT, 1))
		text_vb.add_child(UITheme.make_label("%s GAMBIT" % rarity_s.to_upper(), 11, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, 0))
		var dl := UITheme.make_label(String(g["desc"]), 13, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 0)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		text_vb.add_child(dl)
		top_row.add_child(text_vb)

		var buy := Button.new()
		var cost: int = int(g["cost"])
		buy.text = "BUY $%d" % cost
		buy.custom_minimum_size = Vector2(0, 42)
		buy.disabled = (run.gold < cost) or (run.gambits.size() >= run.max_gambits())
		UITheme.style_button(buy, UITheme.COL_EMERALD if not buy.disabled else UITheme.COL_PANEL_LIGHT, 15, 10)
		var idx := i
		buy.pressed.connect(func(): _buy_gambit(idx))
		vb.add_child(buy)
		_shop_gambits_box.add_child(card)

	# Tile Enchantments shelf
	for c in _shop_tiles_box.get_children():
		c.queue_free()
	for i in range(run.shop_tiles.size()):
		var tid: String = String(run.shop_tiles[i])
		var info: Dictionary = GameData.TILE_MODS[tid]
		var tc: Color = info["color"]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(300, 168)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_MID, tc, 14, 2, 12))
		var vb := VBoxContainer.new()
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 8)
		card.add_child(vb)

		var top_row := HBoxContainer.new()
		top_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		top_row.add_theme_constant_override("separation", 12)
		vb.add_child(top_row)
		var t_prev := Control.new()
		t_prev.custom_minimum_size = Vector2(58, 58)
		t_prev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var t_id_cap := tid
		t_prev.draw.connect(func():
			var tr := Rect2(Vector2.ZERO, t_prev.size)
			t_prev.draw_rect(tr, UITheme.TILE_DARK)
			ArtRenderer.draw_tile_mod(t_prev, t_id_cap, tr, 0.4, false)
		)
		top_row.add_child(t_prev)

		var text_vb := VBoxContainer.new()
		text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		text_vb.add_child(UITheme.make_label(String(info["name"]), 17, tc, HORIZONTAL_ALIGNMENT_LEFT, 1))
		var dl := UITheme.make_label(String(info["desc"]), 13, UITheme.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 0)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		text_vb.add_child(dl)
		top_row.add_child(text_vb)

		var buy := Button.new()
		var cost: int = int(info["cost"])
		buy.text = "PLACE $%d" % cost
		buy.custom_minimum_size = Vector2(0, 42)
		buy.disabled = (run.gold < cost)
		UITheme.style_button(buy, tc.darkened(0.35), 15, 10, tc)
		var t_idx := i
		buy.pressed.connect(func(): _buy_tile(t_idx))
		vb.add_child(buy)
		_shop_tiles_box.add_child(card)

	# Active Gambits footer
	for c in _shop_active_box.get_children():
		c.queue_free()
	_shop_active_box.add_child(UITheme.make_label("ACTIVE (%d/%d):" % [run.gambits.size(), run.max_gambits()], 14, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, 1))
	for i in range(run.gambits.size()):
		var gid: String = String(run.gambits[i])
		var g := GameData.get_gambit(gid)
		var sell_val: int = maxi(1, int(g.get("cost", 4)) / 2)
		var sb := Button.new()
		sb.text = "      %s ($%d)" % [String(g["name"]), sell_val]
		sb.custom_minimum_size = Vector2(174, 42)
		var rc := UITheme.rarity_color(String(g["rarity"]))
		UITheme.style_button(sb, rc.darkened(0.50), 12, 10, rc)
		var fg_ic := Control.new()
		fg_ic.custom_minimum_size = Vector2(26, 26)
		fg_ic.position = Vector2(7, 8)
		fg_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fg_type: String = String(g.get("icon", "diamond"))
		var fg_col: Color = g.get("color", rc)
		fg_ic.draw.connect(func():
			ArtRenderer.draw_gambit_icon(fg_ic, fg_type, fg_col, Vector2(13, 13), 10.5)
		)
		sb.add_child(fg_ic)
		var g_idx := i
		sb.pressed.connect(func(): _sell_gambit(g_idx, sell_val))
		_shop_active_box.add_child(sb)

func _buy_gambit(idx: int) -> void:
	if idx >= run.shop_gambits.size():
		return
	var gid: String = String(run.shop_gambits[idx])
	var g := GameData.get_gambit(gid)
	var cost: int = int(g["cost"])
	if run.gold < cost or run.gambits.size() >= run.max_gambits():
		return
	run.gold -= cost
	run.gambits.append(gid)
	run.unlock_gambit(gid)
	run.shop_gambits.remove_at(idx)
	sfx.play("buy")
	run.save_all()
	_refresh_shop_ui()

func _sell_gambit(idx: int, val: int) -> void:
	if idx >= run.gambits.size():
		return
	run.gambits.remove_at(idx)
	run.gold += val
	sfx.play("coin")
	run.save_all()
	_refresh_shop_ui()

func _on_reroll_shop() -> void:
	var rc: int = run.get_reroll_cost()
	if run.gold < rc:
		return
	run.gold -= rc
	if not run.has_gambit("silver_tongue"):
		run.reroll_cost += 1
	run.roll_shop(false)
	sfx.play("select", 1.1)
	_refresh_shop_ui()

func _buy_tile(idx: int) -> void:
	if idx >= run.shop_tiles.size():
		return
	var tid: String = String(run.shop_tiles[idx])
	var cost: int = int(GameData.TILE_MODS[tid]["cost"])
	if run.gold < cost:
		return
	run.gold -= cost
	_pending_tile_mod = tid
	_pending_tile_cost = cost
	run.shop_tiles.remove_at(idx)
	_modals.show_tile_placement(tid, run.current_board_size(), run.persistent_tiles)

func _on_tile_placed(coord: Vector2i) -> void:
	run.persistent_tiles[coord] = _pending_tile_mod
	_pending_tile_mod = ""
	_pending_tile_cost = 0
	sfx.play("buy")
	run.save_all()
	_refresh_shop_ui()

func _on_tile_cancelled() -> void:
	if _pending_tile_mod != "":
		run.gold += _pending_tile_cost
		run.shop_tiles.append(_pending_tile_mod)
		_pending_tile_mod = ""
		_pending_tile_cost = 0
	_refresh_shop_ui()

func _on_spin_wheel_pressed() -> void:
	var cost: int = run.wheel_cost()
	if run.gold < cost:
		return
	run.gold -= cost
	sfx.play("gambit")
	_wheel.min_rewards = 2 if run.has_gambit("lucky_charm") else 1
	_wheel.open_wheel(run.rng)

func _on_wheel_finished(won_pieces: Array) -> void:
	for wp_var in won_pieces:
		run.add_reserve_piece(String(wp_var))
	sfx.play("win", 1.1)
	run.save_all()
	_refresh_shop_ui()

func _on_revive_pressed() -> void:
	var cost: int = run.revival_cost()
	if run.graveyard.is_empty() or run.gold < cost:
		return
	run.gold -= cost
	var rev: Dictionary = run.graveyard.pop_back()
	run.add_reserve_piece(String(rev["type"]), bool(rev.get("promoted", false)), int(rev.get("id", -1)))
	sfx.play("promote", 0.95)
	run.save_all()
	_refresh_shop_ui()

func _on_next_match_pressed() -> void:
	sfx.play("select")
	_start_match()

func _on_settings_changed(sound_on: bool, haptics_on: bool, fast_on: bool) -> void:
	run.settings["sound"] = sound_on
	run.settings["haptics"] = haptics_on
	run.settings["fast_anim"] = fast_on
	sfx.sound_enabled = sound_on
	sfx.haptics_enabled = haptics_on
	run.save_all()
