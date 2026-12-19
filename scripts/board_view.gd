class_name BoardView
extends Control

signal tile_tapped(coord: Vector2i)

var engine: ChessEngine
var selected_coord: Vector2i = Vector2i(-1, -1)
var valid_moves: Array = []
var drop_tiles: Array = []
var interactive: bool = true

var _anim_t: float = 0.0
var _board_rect: Rect2 = Rect2()
var _tile_size: float = 64.0
var _effects: Array = [] # {"kind", "pos", "t", "dur", "color", "text"}
var _move_anims: Dictionary = {} # piece_id -> {"from": Vector2, "to": Vector2, "t": float, "dur": float}
var _shake_t: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)

func _process(delta: float) -> void:
	_anim_t += delta
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)

	var expired_anims: Array = []
	for pid in _move_anims.keys():
		var a: Dictionary = _move_anims[pid]
		a["t"] = float(a["t"]) + delta
		if float(a["t"]) >= float(a["dur"]):
			expired_anims.append(pid)
	for pid in expired_anims:
		_move_anims.erase(pid)

	var alive_fx: Array = []
	for fx_var in _effects:
		var fx: Dictionary = fx_var
		fx["t"] = float(fx["t"]) + delta
		if float(fx["t"]) < float(fx["dur"]):
			alive_fx.append(fx)
	_effects = alive_fx

	queue_redraw()

func trigger_move_anim(piece_id: int, from_coord: Vector2i, to_coord: Vector2i, dur: float = 0.18) -> void:
	_move_anims[piece_id] = {
		"from": Vector2(from_coord.x, from_coord.y),
		"to": Vector2(to_coord.x, to_coord.y),
		"t": 0.0,
		"dur": dur,
	}

func trigger_capture_fx(coord: Vector2i, color: Color = Color(0.98, 0.90, 0.72)) -> void:
	_effects.append({"kind": "beam", "coord": coord, "t": 0.0, "dur": 0.42, "color": color, "text": ""})
	_shake_t = 0.18

func trigger_popup(coord: Vector2i, text: String, color: Color = Color(0.96, 0.80, 0.30)) -> void:
	_effects.append({"kind": "text", "coord": coord, "t": 0.0, "dur": 0.95, "color": color, "text": text})

func _gui_input(event: InputEvent) -> void:
	if not interactive or engine == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if _board_rect.has_point(pos):
			var col: int = int((pos.x - _board_rect.position.x) / _tile_size)
			var row: int = int((pos.y - _board_rect.position.y) / _tile_size)
			if engine.in_bounds(col, row):
				emit_signal("tile_tapped", Vector2i(col, row))
				accept_event()

func _compute_layout() -> void:
	if engine == null:
		return
	var pad: float = 18.0
	var avail_w: float = maxf(64.0, size.x - pad * 2.0)
	var avail_h: float = maxf(64.0, size.y - pad * 2.0)
	_tile_size = floorf(minf(avail_w / float(engine.cols), avail_h / float(engine.rows)))
	var bw: float = _tile_size * float(engine.cols)
	var bh: float = _tile_size * float(engine.rows)
	var shake_off := Vector2.ZERO
	if _shake_t > 0.0:
		shake_off = Vector2(sin(_anim_t * 68.0), cos(_anim_t * 54.0)) * (_shake_t * 20.0)
	_board_rect = Rect2((size.x - bw) * 0.5 + shake_off.x, (size.y - bh) * 0.5 + shake_off.y, bw, bh)

func _tile_rect(c: int, r: int) -> Rect2:
	return Rect2(
		_board_rect.position.x + float(c) * _tile_size,
		_board_rect.position.y + float(r) * _tile_size,
		_tile_size,
		_tile_size
	)

func _draw() -> void:
	if engine == null:
		return
	_compute_layout()

	# Beveled outer mahogany frame with double antique-brass trim & corner studs
	var frame := _board_rect.grow(18.0)
	draw_rect(Rect2(frame.position + Vector2(0, 10), frame.size), Color(0.02, 0.0, 0.01, 0.60))
	draw_rect(frame, Color(0.17, 0.09, 0.11))
	draw_rect(frame, UITheme.COL_GOLD, false, 2.6)
	draw_rect(frame.grow(-5.0), UITheme.COL_GOLD_DIM, false, 1.3)
	draw_rect(_board_rect.grow(2.0), Color(0.07, 0.03, 0.05), false, 2.0)

	# Corner brass rivets
	var corners := [
		frame.position + Vector2(8, 8),
		Vector2(frame.end.x - 8, frame.position.y + 8),
		Vector2(frame.position.x + 8, frame.end.y - 8),
		frame.end - Vector2(8, 8),
	]
	for cp in corners:
		draw_circle(cp, 3.6, UITheme.COL_GOLD)
		draw_circle(cp + Vector2(-0.8, -0.8), 1.2, UITheme.COL_IVORY)

	# Subtle coordinate filigree along left & bottom frame edges
	var coord_font := ThemeDB.fallback_font
	for c in range(engine.cols):
		var letter: String = String.chr(65 + c)
		var lx: float = _board_rect.position.x + (float(c) + 0.5) * _tile_size - 4.0
		draw_string(coord_font, Vector2(lx, frame.end.y - 4.0), letter, HORIZONTAL_ALIGNMENT_CENTER, 12.0, 11, UITheme.COL_GOLD_DIM)
	for r in range(engine.rows):
		var num_s: String = str(engine.rows - r)
		var ry: float = _board_rect.position.y + (float(r) + 0.5) * _tile_size + 4.0
		draw_string(coord_font, Vector2(frame.position.x + 4.0, ry), num_s, HORIZONTAL_ALIGNMENT_CENTER, 12.0, 11, UITheme.COL_GOLD_DIM)

	var tiles_suppressed: bool = (engine.boss_id == "eclipse" and (engine.turn_number % 2 == 0))

	# Draw tiles
	for r in range(engine.rows):
		for c in range(engine.cols):
			var v := Vector2i(c, r)
			var rect := _tile_rect(c, r)
			if engine.is_crumbled(c, r):
				draw_rect(rect, Color(0.04, 0.05, 0.08, 0.92))
				draw_rect(rect.grow(-4.0), Color(0.12, 0.13, 0.18, 0.55), false, 1.5)
				continue

			var is_light: bool = ((c + r) % 2 == 0)
			var base_col: Color = UITheme.TILE_LIGHT if is_light else UITheme.TILE_DARK
			draw_rect(rect, base_col)

			# Subtle marble/rosewood luster & inner bevel
			draw_line(rect.position, rect.position + Vector2(rect.size.x, 0), Color(1, 0.96, 0.88, 0.16), 1.0)
			draw_line(rect.position, rect.position + Vector2(0, rect.size.y), Color(1, 0.96, 0.88, 0.12), 1.0)
			draw_line(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.08), rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.34), Color(1, 0.96, 0.86, 0.07 if is_light else 0.06), 1.2, true)

			# Special tile enchantment overlay
			if engine.tile_mods.has(v):
				ArtRenderer.draw_tile_mod(self, String(engine.tile_mods[v]), rect, _anim_t, tiles_suppressed)

			# Crumble warning hazard hatching
			if engine.warning_tiles.has(v):
				var pulse: float = 0.28 + 0.18 * sin(_anim_t * 6.5)
				draw_rect(rect, Color(0.96, 0.42, 0.16, pulse))
				draw_rect(rect.grow(-3.0), Color(0.98, 0.62, 0.20, 0.85), false, 2.5)
				draw_line(rect.position + Vector2(6, 6), rect.end - Vector2(6, 6), Color(1.0, 0.78, 0.35, 0.45), 2.0)

			# Selected tile highlight
			if v == selected_coord:
				draw_rect(rect.grow(-2.0), Color(0.96, 0.80, 0.30, 0.32))
				draw_rect(rect.grow(-2.0), UITheme.COL_GOLD, false, 3.0)

			# Reserve drop zone highlight
			if drop_tiles.has(v):
				var dp: float = 0.22 + 0.12 * sin(_anim_t * 5.0)
				draw_rect(rect.grow(-3.0), Color(0.28, 0.84, 0.98, dp))
				draw_rect(rect.grow(-3.0), UITheme.COL_CYAN, false, 2.4)

	# Move targets (dots, capture rings, & golden promotion crown rings)
	var sel_piece: Dictionary = {}
	if selected_coord.x >= 0 and selected_coord.y >= 0:
		sel_piece = engine.get_piece_at(selected_coord.x, selected_coord.y)
	var is_player_pawn_sel: bool = (not sel_piece.is_empty() and String(sel_piece["team"]) == "player" and String(sel_piece["type"]) == "pawn")
	for mv_var in valid_moves:
		var mv: Vector2i = mv_var
		var rect := _tile_rect(mv.x, mv.y)
		var occ: Dictionary = engine.get_piece_at(mv.x, mv.y)
		if is_player_pawn_sel and mv.y == 0:
			var cc: Vector2 = rect.get_center()
			draw_circle(cc, _tile_size * 0.36, Color(0.97, 0.80, 0.34, 0.28))
			draw_arc(cc, _tile_size * 0.38, 0.0, TAU, 32, UITheme.COL_GOLD, 3.6, true)
			ArtRenderer.draw_gambit_icon(self, "crown", UITheme.COL_GOLD, cc, _tile_size * 0.22)
		elif occ.is_empty():
			draw_circle(rect.get_center(), _tile_size * 0.16, Color(0.16, 0.86, 0.56, 0.85))
			draw_arc(rect.get_center(), _tile_size * 0.18, 0.0, TAU, 20, Color(0.05, 0.10, 0.12, 0.55), 1.5, true)
		else:
			draw_arc(rect.get_center(), _tile_size * 0.42, 0.0, TAU, 32, Color(0.96, 0.28, 0.32, 0.90), 4.0, true)

	# Draw vertical capture beams underneath pieces/text
	for fx_var in _effects:
		var fx: Dictionary = fx_var
		if String(fx["kind"]) == "beam":
			var p: float = float(fx["t"]) / float(fx["dur"])
			var vc: Vector2i = fx["coord"]
			var tr := _tile_rect(vc.x, vc.y)
			var col: Color = fx["color"]
			var alpha: float = (1.0 - p) * 0.85
			var beam_w: float = tr.size.x * lerpf(0.92, 0.28, p)
			var bx: float = tr.get_center().x - beam_w * 0.5
			draw_rect(Rect2(bx, 0.0, beam_w, tr.end.y), Color(col.r, col.g, col.b, alpha * 0.72))
			draw_circle(tr.get_center(), tr.size.x * (0.35 + p * 0.55), Color(col.r, col.g, col.b, alpha * 0.45))

	# Draw pieces (with smooth tween interpolation)
	for p_var in engine.pieces:
		var p: Dictionary = p_var
		var pid: int = int(p["id"])
		var grid_pos := Vector2(float(p["col"]), float(p["row"]))
		if _move_anims.has(pid):
			var a: Dictionary = _move_anims[pid]
			var frac: float = clampf(float(a["t"]) / float(a["dur"]), 0.0, 1.0)
			var eased: float = 1.0 - pow(1.0 - frac, 3.0)
			var fv: Vector2 = a["from"]
			var tv: Vector2 = a["to"]
			grid_pos = fv.lerp(tv, eased)
		var center := Vector2(
			_board_rect.position.x + (grid_pos.x + 0.5) * _tile_size,
			_board_rect.position.y + (grid_pos.y + 0.5) * _tile_size
		)
		ArtRenderer.draw_piece(self, String(p["type"]), String(p["team"]), center, _tile_size * 0.44, p, _anim_t)

	# Draw floating popup labels
	var font := ThemeDB.fallback_font
	for fx_var in _effects:
		var fx: Dictionary = fx_var
		if String(fx["kind"]) == "text":
			var p: float = float(fx["t"]) / float(fx["dur"])
			var vc: Vector2i = fx["coord"]
			var tr := _tile_rect(vc.x, vc.y)
			var col: Color = fx["color"]
			var txt: String = String(fx["text"])
			var pos := Vector2(tr.get_center().x - 44.0, tr.position.y - p * 36.0 + 12.0)
			var draw_col := Color(col.r, col.g, col.b, 1.0 - p * 0.85)
			draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, 88.0, 18, 4, Color(0, 0, 0, 0.85 * (1.0 - p)))
			draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, 88.0, 18, draw_col)
