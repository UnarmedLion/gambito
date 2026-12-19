class_name PieceWheel
extends Control

signal wheel_finished(won_pieces: Array)
signal wheel_cancelled

var sfx: SfxEngine
var rng := RandomNumberGenerator.new()
var min_rewards: int = 1

var _reels: Array = ["pawn", "knight", "bishop"]
var _stopped: Array = [false, false, false]
var _spin_timer: float = 0.0
var _stop_index: int = 0
var _active: bool = false
var _done_wait: float = 0.0
var _result_label: Label
var _stop_btn: Button
var _canvas_box: Control
var _pool: Array = ["pawn", "pawn", "pawn", "knight", "knight", "bishop", "bishop", "rook", "queen", "king"]

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.01, 0.02, 0.84)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580, 360)
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.COL_PANEL_DARK, UITheme.COL_GOLD, 18, 3, 22))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	var title := UITheme.make_label("PIECE WHEEL", 28, UITheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER, 3)
	vb.add_child(title)

	var sub := UITheme.make_label("Stop all 3 reels — match pieces for bonus recruits!", 15, UITheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 1)
	vb.add_child(sub)

	_canvas_box = Control.new()
	_canvas_box.custom_minimum_size = Vector2(500, 150)
	_canvas_box.draw.connect(_draw_reels)
	vb.add_child(_canvas_box)

	_result_label = UITheme.make_label("Spinning...", 18, UITheme.COL_IVORY, HORIZONTAL_ALIGNMENT_CENTER, 2)
	vb.add_child(_result_label)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	_stop_btn = Button.new()
	_stop_btn.text = "STOP REEL 1"
	_stop_btn.custom_minimum_size = Vector2(220, 54)
	UITheme.style_button(_stop_btn, UITheme.COL_CRIMSON, 20, 12, UITheme.COL_GOLD)
	_stop_btn.pressed.connect(_on_stop_pressed)
	hb.add_child(_stop_btn)

func open_wheel(seed_rng: RandomNumberGenerator) -> void:
	rng = seed_rng
	_reels = ["pawn", "knight", "bishop"]
	_stopped = [false, false, false]
	_stop_index = 0
	_done_wait = 0.0
	_active = true
	_result_label.text = "Tap STOP to lock each reel!"
	_stop_btn.text = "STOP REEL 1"
	_stop_btn.disabled = false
	visible = true
	set_process(true)

func _process(delta: float) -> void:
	if not visible:
		return
	if _active:
		_spin_timer += delta
		if _spin_timer >= 0.075:
			_spin_timer = 0.0
			for i in range(3):
				if not bool(_stopped[i]):
					_reels[i] = String(_pool[rng.randi_range(0, _pool.size() - 1)])
			if sfx != null:
				sfx.play("wheel_tick", 0.95 + float(_stop_index) * 0.12)
	elif _done_wait > 0.0:
		_done_wait -= delta
		if _done_wait <= 0.0:
			visible = false
			set_process(false)
			var won: Array = _compute_rewards()
			emit_signal("wheel_finished", won)
	_canvas_box.queue_redraw()

func _on_stop_pressed() -> void:
	if not _active:
		return
	if _stop_index < 3:
		_stopped[_stop_index] = true
		if sfx != null:
			sfx.play("wheel_stop", 1.0 + float(_stop_index) * 0.14)
			sfx.vibrate(25)
		_stop_index += 1
		if _stop_index < 3:
			_stop_btn.text = "STOP REEL %d" % (_stop_index + 1)
		else:
			_active = false
			_stop_btn.disabled = true
			_stop_btn.text = "CLAIMED!"
			var won: Array = _compute_rewards()
			var names: Array = []
			for w in won:
				names.append(String(GameData.PIECE_TYPES[String(w)]["name"]))
			_result_label.text = "Recruited: %s!" % ", ".join(names)
			_done_wait = 1.05

func _compute_rewards() -> Array:
	var a: String = String(_reels[0])
	var b: String = String(_reels[1])
	var c: String = String(_reels[2])
	var out: Array = []
	if a == b and b == c:
		out = [a, b, c]
	elif a == b or a == c:
		out = [a, b if a == b else c]
	elif b == c:
		out = [b, c]
	else:
		# No match: award the highest-value single piece shown!
		var vals: Array = [a, b, c]
		vals.sort_custom(func(x, y): return int(GameData.PIECE_TYPES[String(x)]["value"]) > int(GameData.PIECE_TYPES[String(y)]["value"]))
		out = [String(vals[0])]
		if min_rewards >= 2:
			out.append(String(vals[1]))
	return out

func _draw_reels() -> void:
	var sz: Vector2 = _canvas_box.size
	var slot_w: float = 136.0
	var slot_h: float = 128.0
	var gap: float = 24.0
	var total_w: float = slot_w * 3.0 + gap * 2.0
	var start_x: float = (sz.x - total_w) * 0.5
	var y: float = (sz.y - slot_h) * 0.5
	var t_now: float = Time.get_ticks_msec() * 0.001

	# Marquee brass pips above & below reels
	for pip in range(11):
		var px: float = lerpf(start_x, start_x + total_w, float(pip) / 10.0)
		var lit: bool = ((pip + int(t_now * 6.0)) % 2 == 0)
		var pcol: Color = UITheme.COL_GOLD if lit else Color(0.45, 0.30, 0.18, 0.6)
		_canvas_box.draw_circle(Vector2(px, maxf(6.0, y - 8.0)), 3.2, pcol)
		_canvas_box.draw_circle(Vector2(px, minf(sz.y - 6.0, y + slot_h + 8.0)), 3.2, pcol)

	for i in range(3):
		var r := Rect2(start_x + float(i) * (slot_w + gap), y, slot_w, slot_h)
		var locked: bool = bool(_stopped[i])
		var bg: Color = Color(0.26, 0.15, 0.18) if locked else Color(0.14, 0.08, 0.10)
		var border: Color = UITheme.COL_GOLD if locked else UITheme.COL_GOLD_DIM
		_canvas_box.draw_rect(r, bg)
		_canvas_box.draw_rect(r, border, false, 3.0 if locked else 2.0)
		var ptype: String = String(_reels[i])
		ArtRenderer.draw_piece(_canvas_box, ptype, "player", r.get_center() - Vector2(0, 6), 40.0, {}, t_now)
		var pname: String = String(GameData.PIECE_TYPES[ptype]["name"])
		_canvas_box.draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.end.y - 10), pname, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, UITheme.COL_GOLD if locked else UITheme.COL_MUTED)
