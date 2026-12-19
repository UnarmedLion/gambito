class_name ChessEngine
extends RefCounted

var cols: int = 5
var rows: int = 5
var pieces: Array = []          # Array of Dictionary
var crumbled: Dictionary = {}   # Vector2i -> bool
var warning_tiles: Array = []   # Array of Vector2i
var tile_mods: Dictionary = {}  # Vector2i -> String
var tile_uses: Dictionary = {}  # Vector2i -> int

var boss_id: String = ""
var gambits: Array = []
var turn_number: int = 1
var turns_without_capture: int = 0
var capture_this_round: bool = false
var crumble_threshold: int = 6
var extra_moves_left: int = 0
var first_deploy_used: bool = false
var first_capture_this_turn_used: bool = false
var bishop_ricochet_used_this_turn: bool = false
var twin_shadows_used: bool = false
var second_wind_ready: bool = false
var last_crumble_count: int = 0
var _next_piece_id: int = 1

func has_gambit(gid: String) -> bool:
	return gambits.has(gid)

func setup_board(p_cols: int, p_rows: int, p_boss_id: String, p_gambits: Array, persistent_tiles: Dictionary) -> void:
	cols = p_cols
	rows = p_rows
	boss_id = p_boss_id
	gambits = p_gambits.duplicate()
	pieces.clear()
	crumbled.clear()
	warning_tiles.clear()
	tile_mods.clear()
	tile_uses.clear()
	turn_number = 1
	turns_without_capture = 0
	capture_this_round = false
	extra_moves_left = 0
	first_deploy_used = false
	first_capture_this_turn_used = false
	bishop_ricochet_used_this_turn = false
	twin_shadows_used = false
	second_wind_ready = false

	var base_thresh: int = 6
	if boss_id == "chronometer":
		base_thresh = 3
	elif boss_id == "axiom":
		base_thresh = 4
	if has_gambit("time_dilator"):
		base_thresh += 2
	crumble_threshold = base_thresh

	for pos_key in persistent_tiles.keys():
		var v: Vector2i = pos_key
		if v.x >= 0 and v.x < cols and v.y >= 0 and v.y < rows:
			tile_mods[v] = String(persistent_tiles[pos_key])
			tile_uses[v] = 0

	if boss_id == "singularity":
		crumbled[Vector2i(0, 0)] = true
		crumbled[Vector2i(cols - 1, 0)] = true
		crumbled[Vector2i(0, rows - 1)] = true
		crumbled[Vector2i(cols - 1, rows - 1)] = true

func make_piece(ptype: String, team: String, col: int, row: int, existing_id: int = -1, promoted: bool = false) -> Dictionary:
	var pid: int = existing_id
	if pid < 0:
		pid = _next_piece_id
		_next_piece_id += 1
	return {
		"id": pid,
		"type": ptype,
		"team": team,
		"col": col,
		"row": row,
		"shield": false,
		"blessed": 0,
		"phantom": 0,
		"moved": false,
		"promoted": promoted,
	}

func apply_start_of_match_gambits() -> void:
	var highest_val: int = -1
	var highest_p: Dictionary = {}
	for p_var in pieces:
		var p: Dictionary = p_var
		if String(p["team"]) != "player":
			continue
		var ptype: String = String(p["type"])
		if has_gambit("castle_wall") and ptype == "rook":
			p["shield"] = true
		if has_gambit("rook_charge") and ptype == "rook":
			p["phantom"] = 2
		if has_gambit("pawn_wall") and ptype == "pawn":
			p["shield"] = true
		if has_gambit("mirror_cloak") and ptype == "bishop":
			p["shield"] = true
		if has_gambit("phantom_step") and ptype == "bishop":
			p["phantom"] = 2
		if has_gambit("phantom_knight") and ptype == "knight":
			p["blessed"] = 2
		if has_gambit("royal_guard") and ptype == "king":
			p["shield"] = true
		if has_gambit("ascension"):
			p["blessed"] = 2
		var val: int = int(GameData.PIECE_TYPES.get(ptype, {}).get("value", 1))
		if val > highest_val:
			highest_val = val
			highest_p = p
	if has_gambit("fortress") and not highest_p.is_empty():
		highest_p["shield"] = true

func in_bounds(c: int, r: int) -> bool:
	return c >= 0 and c < cols and r >= 0 and r < rows

func is_crumbled(c: int, r: int) -> bool:
	return bool(crumbled.get(Vector2i(c, r), false))

func get_piece_at(c: int, r: int) -> Dictionary:
	for p_var in pieces:
		var p: Dictionary = p_var
		if int(p["col"]) == c and int(p["row"]) == r:
			return p
	return {}

func get_piece_by_id(pid: int) -> Dictionary:
	for p_var in pieces:
		var p: Dictionary = p_var
		if int(p["id"]) == pid:
			return p
	return {}

func count_team(team: String) -> int:
	var n: int = 0
	for p_var in pieces:
		var p: Dictionary = p_var
		if String(p["team"]) == team:
			n += 1
	return n

func get_reserve_drop_tiles() -> Array:
	var out: Array = []
	var start_r: int = maxi(0, rows - 2)
	for r in range(start_r, rows):
		for c in range(cols):
			if not is_crumbled(c, r) and get_piece_at(c, r).is_empty():
				out.append(Vector2i(c, r))
	# Fallback: any open non-crumbled tile in bottom half
	if out.is_empty():
		for r in range(rows / 2, rows):
			for c in range(cols):
				if not is_crumbled(c, r) and get_piece_at(c, r).is_empty():
					out.append(Vector2i(c, r))
	return out

func get_legal_moves(piece: Dictionary) -> Array:
	var moves: Array = []
	if piece.is_empty():
		return moves
	var c: int = int(piece["col"])
	var r: int = int(piece["row"])
	var ptype: String = String(piece["type"])
	var team: String = String(piece["team"])
	var is_phantom: bool = int(piece.get("phantom", 0)) > 0
	var max_slide: int = 12
	if boss_id == "lattice":
		max_slide = 2

	match ptype:
		"pawn":
			var dir: int = -1 if team == "player" else 1
			var nr: int = r + dir
			if in_bounds(c, nr) and not is_crumbled(c, nr):
				var fwd_occ: Dictionary = get_piece_at(c, nr)
				if fwd_occ.is_empty():
					moves.append(Vector2i(c, nr))
					var can_double: bool = (team == "player" and (not bool(piece.get("moved", false)) or has_gambit("vanguard"))) or (team == "enemy" and boss_id == "eclipse" and not bool(piece.get("moved", false)))
					var nr2: int = r + dir * 2
					if can_double and in_bounds(c, nr2) and not is_crumbled(c, nr2) and get_piece_at(c, nr2).is_empty():
						moves.append(Vector2i(c, nr2))
				elif team == "player" and has_gambit("berserker_pawn") and String(fwd_occ["team"]) != team:
					moves.append(Vector2i(c, nr))
			for dc in [-1, 1]:
				var nc: int = c + dc
				if not in_bounds(nc, nr) or is_crumbled(nc, nr):
					continue
				var target: Dictionary = get_piece_at(nc, nr)
				if not target.is_empty() and String(target["team"]) != team:
					moves.append(Vector2i(nc, nr))
				elif target.is_empty() and team == "player" and has_gambit("diagonal_pawn"):
					moves.append(Vector2i(nc, nr))
		"knight":
			var jumps: Array = [
				Vector2i(1, 2), Vector2i(2, 1), Vector2i(-1, 2), Vector2i(-2, 1),
				Vector2i(1, -2), Vector2i(2, -1), Vector2i(-1, -2), Vector2i(-2, -1),
			]
			for j in jumps:
				var nc: int = c + j.x
				var nr: int = r + j.y
				if _can_land(nc, nr, team):
					moves.append(Vector2i(nc, nr))
			if team == "player" and has_gambit("knight_spur"):
				for s in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nc: int = c + s.x
					var nr: int = r + s.y
					if in_bounds(nc, nr) and not is_crumbled(nc, nr) and get_piece_at(nc, nr).is_empty():
						moves.append(Vector2i(nc, nr))
		"bishop":
			_add_slide_moves(moves, c, r, team, [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)], max_slide, is_phantom)
		"rook":
			_add_slide_moves(moves, c, r, team, [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)], max_slide, is_phantom)
		"queen":
			_add_slide_moves(moves, c, r, team, [
				Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
				Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1),
			], max_slide, is_phantom)
		"king":
			for dc in [-1, 0, 1]:
				for dr in [-1, 0, 1]:
					if dc == 0 and dr == 0:
						continue
					if _can_land(c + dc, r + dr, team):
						moves.append(Vector2i(c + dc, r + dr))
			if team == "player" and has_gambit("sniper_sight"):
				_add_slide_moves(moves, c, r, team, [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)], 2, is_phantom)
	return moves

func _can_land(c: int, r: int, team: String) -> bool:
	if not in_bounds(c, r) or is_crumbled(c, r):
		return false
	var t: Dictionary = get_piece_at(c, r)
	return t.is_empty() or String(t["team"]) != team

func _add_slide_moves(out: Array, c: int, r: int, team: String, dirs: Array, max_steps: int, is_phantom: bool) -> void:
	for d_var in dirs:
		var d: Vector2i = d_var
		var jumped: int = 0
		for step in range(1, max_steps + 1):
			var nc: int = c + d.x * step
			var nr: int = r + d.y * step
			if not in_bounds(nc, nr) or is_crumbled(nc, nr):
				break
			var t: Dictionary = get_piece_at(nc, nr)
			if t.is_empty():
				out.append(Vector2i(nc, nr))
			elif String(t["team"]) != team:
				out.append(Vector2i(nc, nr))
				if is_phantom and jumped == 0:
					jumped += 1
				else:
					break
			else:
				if is_phantom and jumped == 0:
					jumped += 1
				else:
					break

func execute_move(piece_id: int, dst: Vector2i) -> Dictionary:
	var piece: Dictionary = get_piece_by_id(piece_id)
	var result: Dictionary = {
		"ok": false,
		"moved": false,
		"captured": {},
		"shield_blocked": false,
		"returned_to_reserve": false,
		"gold_earned": 0,
		"promoted": false,
		"extra_move": false,
		"tile_triggered": "",
		"gambit_notes": [],
		"spawn_reserve_pawn": false,
		"from": Vector2i.ZERO,
		"to": dst,
		"team": "",
		"piece_type": "",
	}
	if piece.is_empty():
		return result
	var src := Vector2i(int(piece["col"]), int(piece["row"]))
	var team: String = String(piece["team"])
	result["from"] = src
	result["team"] = team
	result["piece_type"] = String(piece["type"])
	result["ok"] = true

	var target: Dictionary = get_piece_at(dst.x, dst.y)
	if not target.is_empty() and String(target["team"]) != team:
		if bool(target.get("shield", false)):
			target["shield"] = false
			result["shield_blocked"] = true
			capture_this_round = true
			turns_without_capture = 0
			return result
		# Capture succeeds
		pieces.erase(target)
		result["captured"] = target
		capture_this_round = true
		turns_without_capture = 0
		if team == "player":
			if has_gambit("blood_gold"):
				result["gold_earned"] = int(result["gold_earned"]) + 1
				result["gambit_notes"].append("Blood Gold +$1")
			var cap_type: String = String(target["type"])
			if has_gambit("executioner") and (cap_type == "rook" or cap_type == "queen" or cap_type == "king"):
				result["gold_earned"] = int(result["gold_earned"]) + 4
				result["gambit_notes"].append("Executioner +$4")
			if has_gambit("pawn_tempo") and String(piece["type"]) == "pawn":
				result["extra_move"] = true
				result["gambit_notes"].append("Pawn Tempo!")
			if has_gambit("bishop_ricochet") and String(piece["type"]) == "bishop" and not bishop_ricochet_used_this_turn:
				bishop_ricochet_used_this_turn = true
				result["gold_earned"] = int(result["gold_earned"]) + 2
				result["extra_move"] = true
				result["gambit_notes"].append("Ricochet +$2!")
			if has_gambit("royal_decree") and not first_capture_this_turn_used:
				first_capture_this_turn_used = true
				result["extra_move"] = true
				result["gambit_notes"].append("Royal Decree!")
			if has_gambit("chain_reaction"):
				piece["shield"] = true
				result["gambit_notes"].append("Chain Shield!")
			if has_gambit("twin_shadows") and String(piece["type"]) == "knight" and not twin_shadows_used:
				twin_shadows_used = true
				result["spawn_reserve_pawn"] = true
				result["gambit_notes"].append("Twin Pawn!")
			if has_gambit("obsidian_blade") and (String(piece["type"]) == "knight" or String(piece["type"]) == "queen"):
				result["gold_earned"] = int(result["gold_earned"]) + 3
				result["gambit_notes"].append("Obsidian Blade +$3")
			if has_gambit("phantom_knight") and String(piece["type"]) == "knight":
				result["gold_earned"] = int(result["gold_earned"]) + 1
				result["gambit_notes"].append("Spectral Steed +$1")
			if has_gambit("royal_guard") and String(piece["type"]) == "king":
				result["gold_earned"] = int(result["gold_earned"]) + 3
				result["gambit_notes"].append("Royal Guard +$3")
			if has_gambit("bounty_hunter") and count_team("enemy") == 0:
				result["gold_earned"] = int(result["gold_earned"]) + 5
				result["gambit_notes"].append("Bounty Ledger +$5")
		else:
			if int(target.get("blessed", 0)) > 0:
				result["returned_to_reserve"] = true
			if has_gambit("martyr_bounty"):
				result["gold_earned"] = int(result["gold_earned"]) + 3
				result["gambit_notes"].append("Martyr's Bounty +$3")
			if has_gambit("second_wind"):
				second_wind_ready = true
				result["gambit_notes"].append("Second Wind Ready!")
	else:
		pass

	piece["col"] = dst.x
	piece["row"] = dst.y
	piece["moved"] = true
	result["moved"] = true

	# Check pawn promotion
	if String(piece["type"]) == "pawn":
		if (team == "player" and dst.y == 0) or (team == "enemy" and dst.y == rows - 1):
			piece["type"] = "queen"
			piece["promoted"] = true
			result["promoted"] = true
			if team == "player" and has_gambit("promotion_surge"):
				piece["shield"] = true
				result["gold_earned"] = int(result["gold_earned"]) + 3
				result["extra_move"] = true
				result["gambit_notes"].append("Promotion Surge +$3!")

	# Check special tile effects (player pieces only; Eclipse suppresses on even turns)
	var tiles_active: bool = not (boss_id == "eclipse" and (turn_number % 2 == 0))
	if team == "player" and tiles_active and tile_mods.has(dst):
		var mod: String = String(tile_mods[dst])
		var uses: int = int(tile_uses.get(dst, 0))
		match mod:
			"gold":
				var unlimited: bool = has_gambit("king_midas")
				if unlimited or uses < 3:
					var pay: int = 4 if unlimited else 2
					result["gold_earned"] = int(result["gold_earned"]) + pay
					tile_uses[dst] = uses + 1
					result["tile_triggered"] = "gold"
					result["gambit_notes"].append("Gold Tile +$%d" % pay)
			"blessing":
				piece["blessed"] = 2
				result["tile_triggered"] = "blessing"
			"aegis":
				if not bool(piece.get("shield", false)):
					piece["shield"] = true
					result["tile_triggered"] = "aegis"
			"phantom":
				piece["phantom"] = 2
				result["tile_triggered"] = "phantom"
			"boost":
				if uses < 1:
					tile_uses[dst] = uses + 1
					result["extra_move"] = true
					result["tile_triggered"] = "boost"
		if String(result["tile_triggered"]) != "" and has_gambit("alchemist"):
			result["gold_earned"] = int(result["gold_earned"]) + 2
			result["gambit_notes"].append("Tile Alchemist +$2")

	return result

func start_player_turn() -> void:
	capture_this_round = false
	first_capture_this_turn_used = false
	bishop_ricochet_used_this_turn = false
	extra_moves_left = 0
	for p_var in pieces:
		var p: Dictionary = p_var
		if String(p["team"]) == "player":
			if int(p.get("blessed", 0)) > 0:
				p["blessed"] = int(p["blessed"]) - 1
			if int(p.get("phantom", 0)) > 0:
				p["phantom"] = int(p["phantom"]) - 1

func advance_end_of_round() -> Dictionary:
	# Returns events: {"crumbled": Array, "lost_pieces": Array, "blessed_saved": Array, "mirage_swapped": bool}
	var ev: Dictionary = {
		"crumbled": [],
		"lost_pieces": [],
		"blessed_saved": [],
		"mirage_swapped": false,
	}
	turn_number += 1

	# Mirage Boss twist: every 3 turns, swap 2 enemy pieces & shield one
	if boss_id == "mirage" and (turn_number % 3 == 0):
		var enemies: Array = []
		for p_var in pieces:
			if String(p_var["team"]) == "enemy":
				enemies.append(p_var)
		if enemies.size() >= 2:
			var a: Dictionary = enemies[0]
			var b: Dictionary = enemies[enemies.size() - 1]
			var tc: int = int(a["col"])
			var tr: int = int(a["row"])
			a["col"] = int(b["col"])
			a["row"] = int(b["row"])
			b["col"] = tc
			b["row"] = tr
			a["shield"] = true
			ev["mirage_swapped"] = true
		elif enemies.size() == 1:
			enemies[0]["shield"] = true
			ev["mirage_swapped"] = true

	# Crumble mechanic: increment quiet counter ONCE per full round with no capture
	if capture_this_round:
		turns_without_capture = 0
	else:
		turns_without_capture += 1

	if turns_without_capture >= crumble_threshold:
		if not warning_tiles.is_empty():
			for v_var in warning_tiles:
				var v: Vector2i = v_var
				crumbled[v] = true
				ev["crumbled"].append(v)
				var victim: Dictionary = get_piece_at(v.x, v.y)
				if not victim.is_empty():
					pieces.erase(victim)
					if String(victim["team"]) == "player":
						if int(victim.get("blessed", 0)) > 0 or has_gambit("crumble_proof"):
							ev["blessed_saved"].append(victim)
						else:
							ev["lost_pieces"].append(victim)
			warning_tiles.clear()
			turns_without_capture = 0
		else:
			warning_tiles = _compute_next_crumble_ring()
	elif turns_without_capture == crumble_threshold - 1 and warning_tiles.is_empty():
		warning_tiles = _compute_next_crumble_ring()
	return ev

func _compute_next_crumble_ring() -> Array:
	var best_ring: Array = []
	var best_dist: int = 999
	for r in range(rows):
		for c in range(cols):
			var v := Vector2i(c, r)
			if crumbled.get(v, false):
				continue
			var d: int = mini(mini(c, cols - 1 - c), mini(r, rows - 1 - r))
			if d < best_dist:
				best_dist = d
				best_ring = [v]
			elif d == best_dist:
				best_ring.append(v)
	# Never crumble the very last center tiles
	var alive_count: int = cols * rows - crumbled.size()
	if alive_count - best_ring.size() < 4:
		return []
	# Avoid warning/crumbling tiles directly in front of a player Pawn about to promote
	var filtered: Array = []
	for v_var in best_ring:
		var v: Vector2i = v_var
		var protects_promo: bool = false
		if v.y == 0:
			var behind: Dictionary = get_piece_at(v.x, 1)
			if not behind.is_empty() and String(behind["team"]) == "player" and String(behind["type"]) == "pawn":
				protects_promo = true
		if not protects_promo:
			filtered.append(v)
	if not filtered.is_empty():
		best_ring = filtered
	# Cap at 4 corner/edge tiles per wave so board shrinks smoothly
	if best_ring.size() > 4:
		best_ring.shuffle()
		return best_ring.slice(0, 4)
	return best_ring

func choose_enemy_move(rng: RandomNumberGenerator) -> Dictionary:
	var best_score: float = -99999.0
	var best_move: Dictionary = {}
	for p_var in pieces:
		var p: Dictionary = p_var
		if String(p["team"]) != "enemy":
			continue
		var moves: Array = get_legal_moves(p)
		for dst_var in moves:
			var dst: Vector2i = dst_var
			var score: float = rng.randf_range(-0.35, 0.35)
			var target: Dictionary = get_piece_at(dst.x, dst.y)
			if not target.is_empty() and String(target["team"]) == "player":
				var tval: float = float(GameData.PIECE_TYPES.get(String(target["type"]), {}).get("value", 1))
				score += tval * 3.8
				if bool(target.get("shield", false)):
					score -= 1.2
			# Avoid warning tiles
			if warning_tiles.has(dst):
				score -= 4.0
			# Advance toward center / player side
			var dist_to_player: float = 99.0
			for pl_var in pieces:
				if String(pl_var["team"]) == "player":
					var d: float = absf(float(dst.x - int(pl_var["col"]))) + absf(float(dst.y - int(pl_var["row"])))
					if d < dist_to_player:
						dist_to_player = d
			score -= dist_to_player * 0.45
			if String(p["type"]) == "pawn" and dst.y == rows - 1:
				score += 9.0
			if score > best_score:
				best_score = score
				best_move = {"piece_id": int(p["id"]), "dst": dst}
	return best_move
