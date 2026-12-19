class_name RunState
extends RefCounted

const SAVE_PATH := "user://gambito_save.json"

var active_run: bool = false
var in_shop: bool = false
var stage: int = 1
var match_in_stage: int = 1   # 1..3 (3 = Abstract Boss)
var gold: int = 6
var gambits: Array = []       # Array of String IDs
var reserve: Array = []       # Array of {"id": int, "type": String, "promoted": bool}
var graveyard: Array = []     # Array of {"id": int, "type": String, "promoted": bool}
var persistent_tiles: Dictionary = {} # Vector2i -> String
var shop_gambits: Array = []  # Array of String IDs
var shop_tiles: Array = []    # Array of String IDs
var reroll_cost: int = 2
var seed_val: int = 0
var rng := RandomNumberGenerator.new()
var _next_uid: int = 100

var matches_won: int = 0
var enemies_captured: int = 0
var total_gold_earned: int = 0

var unlocked_bosses: Array = []
var unlocked_gambits: Array = []
var best_stage: int = 1

var settings: Dictionary = {
	"sound": true,
	"haptics": true,
	"fast_anim": false,
}

func start_new_run(custom_seed: String = "") -> void:
	if custom_seed.strip_edges() != "":
		seed_val = absi(custom_seed.strip_edges().hash())
	else:
		seed_val = randi() % 999999 + 1
	rng.seed = seed_val

	active_run = true
	in_shop = false
	stage = 1
	match_in_stage = 1
	gold = 6
	gambits.clear()
	reserve.clear()
	graveyard.clear()
	persistent_tiles.clear()
	shop_gambits.clear()
	shop_tiles.clear()
	reroll_cost = 2
	matches_won = 0
	enemies_captured = 0
	total_gold_earned = 0
	_next_uid = 100

	# Balanced starting army: 6 pieces (some start in Reserve so mechanic shines on Match 1!)
	add_reserve_piece("pawn")
	add_reserve_piece("pawn")
	add_reserve_piece("pawn")
	add_reserve_piece("knight")
	add_reserve_piece("bishop")
	add_reserve_piece("rook")

	# Seed one starter Gold tile near the bottom middle
	persistent_tiles[Vector2i(2, 3)] = "gold"
	save_all()

func max_gambits() -> int:
	return 6 if gambits.has("grandmaster_crown") else 5

func has_gambit(gid: String) -> bool:
	return gambits.has(gid)

func wheel_cost() -> int:
	return 2 if has_gambit("double_wheel") else 4

func get_reroll_cost() -> int:
	return 1 if has_gambit("silver_tongue") else reroll_cost

func revival_cost() -> int:
	return 3 if has_gambit("necromancer") else 6

func is_boss_match() -> bool:
	return match_in_stage == 3

func current_boss() -> Dictionary:
	if is_boss_match():
		return GameData.get_boss_for_stage(stage)
	return {}

func current_board_size() -> Vector2i:
	return GameData.get_board_size(stage)

func add_reserve_piece(ptype: String, promoted: bool = false, uid: int = -1) -> Dictionary:
	var id_val: int = uid
	if id_val < 0:
		id_val = _next_uid
		_next_uid += 1
	var p: Dictionary = {"id": id_val, "type": ptype, "promoted": promoted}
	reserve.append(p)
	return p

func populate_match_board(engine: ChessEngine) -> Array:
	# Returns the reserve pieces that were NOT auto-deployed (remaining on bench)
	var bsize: Vector2i = current_board_size()
	var bid: String = String(current_boss().get("id", ""))
	engine.setup_board(bsize.x, bsize.y, bid, gambits, persistent_tiles)

	# Auto-deploy up to 4 player pieces to bottom rank; keep remainder in Reserve
	var bench: Array = reserve.duplicate()
	var deploy_count: int = mini(4, bench.size())
	if bench.size() > 4:
		deploy_count = mini(4, bench.size() - 1)
	var cols_order: Array = _center_out_cols(bsize.x)
	for i in range(deploy_count):
		var rp: Dictionary = bench.pop_front()
		var c: int = int(cols_order[i % cols_order.size()])
		var r: int = bsize.y - 1 - (i / cols_order.size())
		if engine.is_crumbled(c, r):
			r = maxi(bsize.y - 2, 0)
		var ep: Dictionary = engine.make_piece(String(rp["type"]), "player", c, r, int(rp["id"]), bool(rp.get("promoted", false)))
		engine.pieces.append(ep)

	# Spawn enemy formation escalating with stage & match
	var enemy_list: Array = _build_enemy_roster()
	var ecols: Array = _center_out_cols(bsize.x)
	for i in range(enemy_list.size()):
		var etype: String = String(enemy_list[i])
		var row_idx: int = i / ecols.size()
		var col_idx: int = int(ecols[i % ecols.size()])
		if row_idx >= bsize.y - 2:
			break
		if engine.is_crumbled(col_idx, row_idx):
			col_idx = clampi(col_idx + 1, 1, bsize.x - 2)
		var ep: Dictionary = engine.make_piece(etype, "enemy", col_idx, row_idx)
		if bid == "prism" and i == 0:
			ep["shield"] = true
		engine.pieces.append(ep)

	engine.apply_start_of_match_gambits()
	return bench

func _center_out_cols(n: int) -> Array:
	var arr: Array = []
	for i in range(n):
		arr.append(i)
	var mid: float = float(n - 1) * 0.5
	arr.sort_custom(func(a, b): return absf(float(a) - mid) < absf(float(b) - mid))
	return arr

func _build_enemy_roster() -> Array:
	var boss_id: String = String(current_boss().get("id", ""))
	match stage:
		1:
			if match_in_stage == 1: return ["pawn", "pawn", "pawn"]
			if match_in_stage == 2: return ["knight", "pawn", "pawn", "pawn"]
			return ["bishop", "knight", "pawn", "pawn"]
		2:
			if match_in_stage == 1: return ["knight", "bishop", "pawn", "pawn"]
			if match_in_stage == 2: return ["rook", "pawn", "pawn", "knight"]
			return ["rook", "bishop", "knight", "pawn", "pawn"]
		3:
			if match_in_stage == 1: return ["rook", "knight", "pawn", "pawn", "pawn"]
			if match_in_stage == 2: return ["rook", "bishop", "knight", "pawn", "pawn"]
			return ["queen", "rook", "pawn", "pawn", "pawn"]
		4:
			if match_in_stage == 1: return ["rook", "rook", "pawn", "pawn", "knight"]
			if match_in_stage == 2: return ["queen", "knight", "pawn", "pawn", "bishop"]
			return ["queen", "bishop", "knight", "rook", "pawn"]
		5:
			if match_in_stage == 1: return ["queen", "rook", "pawn", "pawn", "knight"]
			if match_in_stage == 2: return ["queen", "rook", "bishop", "pawn", "pawn", "pawn"]
			return ["queen", "rook", "bishop", "knight", "pawn", "pawn"]
		6:
			if match_in_stage == 1: return ["queen", "rook", "rook", "pawn", "pawn"]
			if match_in_stage == 2: return ["queen", "rook", "bishop", "knight", "knight"]
			var extra: Array = ["queen", "rook", "bishop", "knight", "knight", "pawn"]
			if boss_id == "singularity":
				extra.append("knight")
			return extra
		_:
			if match_in_stage == 1: return ["queen", "rook", "rook", "bishop", "knight", "pawn"]
			if match_in_stage == 2: return ["queen", "queen", "knight", "pawn", "pawn", "pawn"]
			return ["queen", "rook", "rook", "bishop", "knight", "pawn", "pawn"]

func compute_victory_reward(survivors_on_board: int) -> Dictionary:
	var base: int = 4 + stage + (3 if is_boss_match() else 0)
	var interest: int = 0
	if has_gambit("interest_bearing"):
		interest = mini(6, gold / 5)
	var tax: int = survivors_on_board if has_gambit("tax_collector") else 0
	var total: int = base + interest + tax
	return {"base": base, "interest": interest, "tax": tax, "total": total}

func record_match_victory(engine: ChessEngine, bench_remaining: Array) -> void:
	# Recover surviving pieces from board back into reserve
	reserve.clear()
	for p_var in engine.pieces:
		var p: Dictionary = p_var
		if String(p["team"]) == "player":
			reserve.append({"id": int(p["id"]), "type": String(p["type"]), "promoted": bool(p.get("promoted", false))})
	for rp_var in bench_remaining:
		reserve.append(rp_var)

	if has_gambit("midas_touch"):
		var bsize: Vector2i = current_board_size()
		var candidates: Array = []
		for r in range(bsize.y):
			for c in range(bsize.x):
				var v := Vector2i(c, r)
				if not persistent_tiles.has(v):
					candidates.append(v)
		if not candidates.is_empty():
			var pick: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
			persistent_tiles[pick] = "gold"

	matches_won += 1
	if is_boss_match():
		var bid: String = String(current_boss().get("id", ""))
		if bid != "" and not unlocked_bosses.has(bid):
			unlocked_bosses.append(bid)
	if stage > best_stage:
		best_stage = stage

	roll_shop(true)
	save_all()

func advance_to_next_match() -> bool:
	# Returns true if the whole 7-stage run is won
	match_in_stage += 1
	if match_in_stage > 3:
		match_in_stage = 1
		stage += 1
		if stage > 7:
			active_run = false
			save_all()
			return true
	save_all()
	return false

func roll_shop(reset_cost: bool = false) -> void:
	if reset_cost:
		reroll_cost = 2
	shop_gambits.clear()
	var pool: Array = []
	for g in GameData.GAMBITS:
		var gid: String = String(g["id"])
		if not gambits.has(gid):
			pool.append(gid)
	pool.shuffle()
	for i in range(mini(3, pool.size())):
		shop_gambits.append(String(pool[i]))

	shop_tiles.clear()
	var tkeys: Array = GameData.TILE_MODS.keys()
	tkeys.shuffle()
	for i in range(mini(2, tkeys.size())):
		shop_tiles.append(String(tkeys[i]))

func unlock_gambit(gid: String) -> void:
	if gid != "" and not unlocked_gambits.has(gid):
		unlocked_gambits.append(gid)

func save_all() -> void:
	var tiles_out: Array = []
	for k in persistent_tiles.keys():
		var v: Vector2i = k
		tiles_out.append({"c": v.x, "r": v.y, "mod": String(persistent_tiles[k])})
	var data: Dictionary = {
		"active_run": active_run,
		"in_shop": in_shop,
		"stage": stage,
		"match_in_stage": match_in_stage,
		"gold": gold,
		"gambits": gambits,
		"reserve": reserve,
		"graveyard": graveyard,
		"shop_gambits": shop_gambits,
		"shop_tiles": shop_tiles,
		"reroll_cost": reroll_cost,
		"persistent_tiles": tiles_out,
		"seed_val": seed_val,
		"matches_won": matches_won,
		"enemies_captured": enemies_captured,
		"total_gold_earned": total_gold_earned,
		"unlocked_bosses": unlocked_bosses,
		"unlocked_gambits": unlocked_gambits,
		"best_stage": best_stage,
		"settings": settings,
		"next_uid": _next_uid,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))

func load_all() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	active_run = bool(d.get("active_run", false))
	in_shop = bool(d.get("in_shop", false))
	stage = int(d.get("stage", 1))
	match_in_stage = int(d.get("match_in_stage", 1))
	gold = int(d.get("gold", 6))
	gambits = d.get("gambits", [])
	reserve = d.get("reserve", [])
	graveyard = d.get("graveyard", [])
	shop_gambits = d.get("shop_gambits", [])
	shop_tiles = d.get("shop_tiles", [])
	reroll_cost = int(d.get("reroll_cost", 2))
	seed_val = int(d.get("seed_val", 0))
	matches_won = int(d.get("matches_won", 0))
	enemies_captured = int(d.get("enemies_captured", 0))
	total_gold_earned = int(d.get("total_gold_earned", 0))
	unlocked_bosses = d.get("unlocked_bosses", [])
	unlocked_gambits = d.get("unlocked_gambits", [])
	best_stage = int(d.get("best_stage", 1))
	_next_uid = int(d.get("next_uid", 100))
	if typeof(d.get("settings", null)) == TYPE_DICTIONARY:
		settings = d.get("settings", settings)
	persistent_tiles.clear()
	for entry in d.get("persistent_tiles", []):
		if typeof(entry) == TYPE_DICTIONARY:
			var v := Vector2i(int(entry.get("c", 0)), int(entry.get("r", 0)))
			persistent_tiles[v] = String(entry.get("mod", "gold"))
