class_name GameData
extends RefCounted

const PIECE_TYPES := {
	"pawn": {"name": "Pawn", "value": 1, "weight": 34, "cost": 2, "hint": "Forward 1, captures diagonally. Promotes at back rank."},
	"knight": {"name": "Knight", "value": 3, "weight": 24, "cost": 4, "hint": "L-shape jump over any pieces."},
	"bishop": {"name": "Bishop", "value": 3, "weight": 20, "cost": 4, "hint": "Slides diagonally."},
	"rook": {"name": "Rook", "value": 5, "weight": 14, "cost": 6, "hint": "Slides horizontally or vertically."},
	"queen": {"name": "Queen", "value": 9, "weight": 6, "cost": 9, "hint": "Slides in all 8 directions."},
	"king": {"name": "King", "value": 4, "weight": 8, "cost": 5, "hint": "Steps 1 tile in any direction."},
}

const TILE_MODS := {
	"gold": {
		"name": "Gold Tile",
		"cost": 4,
		"color": Color(0.95, 0.77, 0.28),
		"desc": "Landing here grants +$2 (up to 3x per match).",
	},
	"blessing": {
		"name": "Blessing Tile",
		"cost": 5,
		"color": Color(0.38, 0.88, 0.96),
		"desc": "Grants Blessed (1 turn): if captured, returns to Reserve.",
	},
	"aegis": {
		"name": "Aegis Tile",
		"cost": 5,
		"color": Color(0.32, 0.84, 0.56),
		"desc": "Grants Shielded: blocks 1 enemy capture attempt.",
	},
	"phantom": {
		"name": "Phantom Tile",
		"cost": 4,
		"color": Color(0.76, 0.50, 0.98),
		"desc": "Grants Phantom (1 turn): slide through 1 blocking piece.",
	},
	"boost": {
		"name": "Boost Tile",
		"cost": 6,
		"color": Color(0.98, 0.56, 0.24),
		"desc": "Grants 1 extra move this turn (once per match).",
	},
}

# 7 Abstract Geometric Bosses (NO monsters — pure animated sacred geometry)
const BOSSES := {
	"chronometer": {
		"id": "chronometer",
		"stage": 1,
		"name": "The Chronometer",
		"subtitle": "Harmonic Timepiece",
		"color": Color(0.96, 0.76, 0.30),
		"rule": "Board Crumble triggers twice as fast (every 2 quiet turns).",
	},
	"prism": {
		"id": "prism",
		"stage": 2,
		"name": "The Mirror Prism",
		"subtitle": "Refracted Octahedron",
		"color": Color(0.34, 0.86, 0.98),
		"rule": "Deploying from Reserve spawns an enemy Pawn on the back rank.",
	},
	"lattice": {
		"id": "lattice",
		"stage": 3,
		"name": "The Lattice",
		"subtitle": "Node Matrix",
		"color": Color(0.30, 0.86, 0.60),
		"rule": "Sliding pieces (Rook, Bishop, Queen) are capped at 2-tile range.",
	},
	"mirage": {
		"id": "mirage",
		"stage": 4,
		"name": "The Mirage",
		"subtitle": "Eclipse Crescent",
		"color": Color(0.80, 0.48, 0.98),
		"rule": "Every 3 turns, 2 enemies swap places and one gains Shielded.",
	},
	"eclipse": {
		"id": "eclipse",
		"stage": 5,
		"name": "The Eclipse",
		"subtitle": "Solar Corona",
		"color": Color(0.98, 0.42, 0.34),
		"rule": "Special tiles are suppressed on even turns. Enemy Pawns step 2.",
	},
	"singularity": {
		"id": "singularity",
		"stage": 6,
		"name": "The Singularity",
		"subtitle": "Golden Vortex",
		"color": Color(0.98, 0.60, 0.24),
		"rule": "Corner tiles start crumbled. Extra enemy Knight joins battle.",
	},
	"axiom": {
		"id": "axiom",
		"stage": 7,
		"name": "The Axiom",
		"subtitle": "Final Geometric Core",
		"color": Color(0.96, 0.94, 0.88),
		"rule": "Elite formation with faster Crumble (3 turns). Ultimate trial.",
	},
}

const STAGE_BOSS_ORDER := [
	"chronometer", "prism", "lattice", "mirage", "eclipse", "singularity", "axiom"
]

# Board size [cols, rows] per stage (1..7)
const STAGE_BOARDS := {
	1: Vector2i(5, 5),
	2: Vector2i(6, 5),
	3: Vector2i(6, 6),
	4: Vector2i(6, 6),
	5: Vector2i(7, 6),
	6: Vector2i(7, 7),
	7: Vector2i(7, 7),
}

# 44 Synergistic Gambits
const GAMBITS := [
	{"id": "pawn_tempo", "name": "Pawn Tempo", "rarity": "common", "cost": 4, "icon": "arrow", "color": Color(0.36, 0.78, 0.98), "desc": "Capturing with a Pawn grants 1 extra move this turn."},
	{"id": "blood_gold", "name": "Blood Gold", "rarity": "common", "cost": 4, "icon": "coin", "color": Color(0.95, 0.77, 0.28), "desc": "Earn +$1 for every enemy piece you capture."},
	{"id": "king_midas", "name": "King Midas", "rarity": "uncommon", "cost": 6, "icon": "crown", "color": Color(0.98, 0.82, 0.30), "desc": "Gold tiles pay +$2 more and never run out of charges."},
	{"id": "flash_reserve", "name": "Flash Reserve", "rarity": "uncommon", "cost": 6, "icon": "bolt", "color": Color(0.98, 0.58, 0.24), "desc": "Deploying your first Reserve piece each match does not end your turn."},
	{"id": "knight_spur", "name": "Knight's Spur", "rarity": "common", "cost": 5, "icon": "diamond", "color": Color(0.42, 0.84, 0.64), "desc": "Knights can also step 1 tile orthogonally."},
	{"id": "diagonal_pawn", "name": "Diagonal Pawn", "rarity": "common", "cost": 4, "icon": "cross", "color": Color(0.50, 0.76, 0.98), "desc": "Pawns may also move 1 tile diagonally onto empty squares."},
	{"id": "castle_wall", "name": "Castle Wall", "rarity": "uncommon", "cost": 6, "icon": "shield", "color": Color(0.30, 0.84, 0.56), "desc": "Your Rooks begin every match Shielded."},
	{"id": "sanctuary", "name": "Sanctuary", "rarity": "uncommon", "cost": 5, "icon": "halo", "color": Color(0.40, 0.90, 0.96), "desc": "The first player piece you deploy each match enters Blessed."},
	{"id": "time_dilator", "name": "Time Dilator", "rarity": "common", "cost": 4, "icon": "clock", "color": Color(0.96, 0.74, 0.34), "desc": "Adds +2 turns before the board Crumble ring triggers."},
	{"id": "interest_bearing", "name": "Interest Ledger", "rarity": "common", "cost": 5, "icon": "chart", "color": Color(0.95, 0.77, 0.28), "desc": "Earn +$1 interest per $5 held after each match (max +$6)."},
	{"id": "crumble_proof", "name": "Void Anchor", "rarity": "uncommon", "cost": 5, "icon": "anchor", "color": Color(0.68, 0.50, 0.98), "desc": "Pieces on Crumbling tiles return to Reserve instead of dying."},
	{"id": "vanguard", "name": "Vanguard", "rarity": "common", "cost": 4, "icon": "chevron", "color": Color(0.96, 0.44, 0.36), "desc": "Pawns may move 2 tiles forward on ANY turn (even after moving)."},
	{"id": "bishop_ricochet", "name": "Bishop's Ricochet", "rarity": "rare", "cost": 7, "icon": "star", "color": Color(0.96, 0.62, 0.24), "desc": "Bishop captures grant +$2 and 1 extra move (once per turn)."},
	{"id": "promotion_surge", "name": "Promotion Surge", "rarity": "rare", "cost": 7, "icon": "prism", "color": Color(0.44, 0.88, 0.98), "desc": "Promoting a Pawn grants Shielded, +$3, and an extra move."},
	{"id": "golden_goose", "name": "Golden Goose", "rarity": "uncommon", "cost": 5, "icon": "ring", "color": Color(0.96, 0.80, 0.26), "desc": "Earn +$2 at the start of every match."},
	{"id": "tax_collector", "name": "Tax Collector", "rarity": "uncommon", "cost": 6, "icon": "hex", "color": Color(0.94, 0.70, 0.26), "desc": "Earn +$1 per surviving player piece on the board on victory."},
	{"id": "martyr_bounty", "name": "Martyr's Bounty", "rarity": "common", "cost": 4, "icon": "spark", "color": Color(0.96, 0.48, 0.42), "desc": "Whenever a player piece is captured, gain +$3."},
	{"id": "executioner", "name": "Executioner", "rarity": "rare", "cost": 7, "icon": "blade", "color": Color(0.95, 0.32, 0.34), "desc": "Capturing a Rook, Queen, or King pays +$4."},
	{"id": "phantom_step", "name": "Phantom Step", "rarity": "rare", "cost": 7, "icon": "wave", "color": Color(0.76, 0.48, 0.98), "desc": "Your Bishops start every match with Phantom status."},
	{"id": "sniper_sight", "name": "Sniper's Sight", "rarity": "uncommon", "cost": 6, "icon": "eye", "color": Color(0.32, 0.86, 0.94), "desc": "Your Kings gain diagonal slides up to 2 tiles."},
	{"id": "fortress", "name": "Aegis Doctrine", "rarity": "rare", "cost": 8, "icon": "shield", "color": Color(0.30, 0.88, 0.58), "desc": "Your highest-value piece begins every match Shielded."},
	{"id": "chain_reaction", "name": "Chain Reaction", "rarity": "legendary", "cost": 9, "icon": "orbit", "color": Color(0.86, 0.50, 0.98), "desc": "Capturing an enemy grants Shielded to the capturing piece."},
	{"id": "royal_decree", "name": "Royal Decree", "rarity": "legendary", "cost": 10, "icon": "crown", "color": Color(0.98, 0.82, 0.32), "desc": "Your first capture each turn grants 1 extra move."},
	{"id": "midas_touch", "name": "Midas Touch", "rarity": "uncommon", "cost": 6, "icon": "coin", "color": Color(0.96, 0.78, 0.28), "desc": "Winning a match converts 1 random empty tile into a Gold Tile."},
	{"id": "double_wheel", "name": "Lucky Wheel", "rarity": "common", "cost": 4, "icon": "ring", "color": Color(0.38, 0.82, 0.96), "desc": "Piece Wheel spins cost $2 instead of $4."},
	{"id": "twin_shadows", "name": "Twin Shadows", "rarity": "rare", "cost": 8, "icon": "prism", "color": Color(0.80, 0.50, 0.98), "desc": "Once per match, capturing with a Knight spawns a Pawn in Reserve."},
	{"id": "necromancer", "name": "Ledger of Echoes", "rarity": "rare", "cost": 7, "icon": "hex", "color": Color(0.34, 0.84, 0.64), "desc": "Graveyard revivals in the shop are 50% cheaper."},
	{"id": "grandmaster_crown", "name": "Grandmaster Seal", "rarity": "legendary", "cost": 9, "icon": "star", "color": Color(0.96, 0.92, 0.74), "desc": "Grants +1 Gambit slot (up to 6 active Gambits)."},
	{"id": "obsidian_blade", "name": "Obsidian Blade", "rarity": "rare", "cost": 7, "icon": "blade", "color": Color(0.92, 0.36, 0.48), "desc": "Capturing with a Knight or Queen grants +$3."},
	{"id": "pawn_wall", "name": "Phalanx", "rarity": "common", "cost": 4, "icon": "shield", "color": Color(0.46, 0.78, 0.94), "desc": "Your Pawns begin every match Shielded."},
	{"id": "silver_tongue", "name": "Gilded Broker", "rarity": "common", "cost": 5, "icon": "coin", "color": Color(0.96, 0.80, 0.34), "desc": "Shop Rerolls always cost $1."},
	{"id": "bounty_hunter", "name": "Bounty Ledger", "rarity": "uncommon", "cost": 6, "icon": "chart", "color": Color(0.94, 0.68, 0.28), "desc": "Capturing the final enemy of a match pays +$5."},
	{"id": "phantom_knight", "name": "Spectral Steed", "rarity": "uncommon", "cost": 5, "icon": "wave", "color": Color(0.76, 0.52, 0.98), "desc": "Knights start Blessed and pay +$1 on capture."},
	{"id": "rook_charge", "name": "Siege Engine", "rarity": "rare", "cost": 7, "icon": "arrow", "color": Color(0.98, 0.56, 0.24), "desc": "Rooks start every match with Phantom status."},
	{"id": "queen_gambit", "name": "Queen's Tribute", "rarity": "legendary", "cost": 9, "icon": "crown", "color": Color(0.98, 0.84, 0.36), "desc": "If a Queen is in your army, earn +$4 at match start."},
	{"id": "alchemist", "name": "Tile Alchemist", "rarity": "uncommon", "cost": 6, "icon": "prism", "color": Color(0.36, 0.88, 0.92), "desc": "Triggering any Special Tile also grants +$2."},
	{"id": "second_wind", "name": "Second Wind", "rarity": "rare", "cost": 8, "icon": "halo", "color": Color(0.38, 0.92, 0.72), "desc": "When a player piece falls, your next Reserve deploy enters Shielded & Blessed."},
	{"id": "clockwork_edge", "name": "Clockwork Edge", "rarity": "uncommon", "cost": 5, "icon": "clock", "color": Color(0.96, 0.74, 0.32), "desc": "Every 3 turns in a match, automatically gain +$2."},
	{"id": "royal_guard", "name": "Royal Guard", "rarity": "common", "cost": 5, "icon": "cross", "color": Color(0.94, 0.76, 0.34), "desc": "Your Kings start Shielded and pay +$3 on capture."},
	{"id": "berserker_pawn", "name": "Pawn Vanguard", "rarity": "uncommon", "cost": 5, "icon": "chevron", "color": Color(0.96, 0.42, 0.36), "desc": "Pawns may also capture 1 tile straight forward."},
	{"id": "mirror_cloak", "name": "Mirror Cloak", "rarity": "rare", "cost": 7, "icon": "eye", "color": Color(0.42, 0.86, 0.98), "desc": "Your Bishops begin every match Shielded."},
	{"id": "abyssal_harvest", "name": "Void Harvest", "rarity": "uncommon", "cost": 6, "icon": "anchor", "color": Color(0.74, 0.46, 0.98), "desc": "Whenever any board tile crumbles, gain +$2."},
	{"id": "lucky_charm", "name": "Gilded Wheel", "rarity": "rare", "cost": 7, "icon": "ring", "color": Color(0.98, 0.78, 0.28), "desc": "Piece Wheel spins always recruit at least 2 pieces."},
	{"id": "ascension", "name": "Ascension Seal", "rarity": "legendary", "cost": 10, "icon": "orbit", "color": Color(0.98, 0.92, 0.70), "desc": "All player pieces begin every match Blessed."},
]

static func get_gambit(gid: String) -> Dictionary:
	for g in GAMBITS:
		if String(g["id"]) == gid:
			return g
	return {}

static func get_boss_for_stage(stage: int) -> Dictionary:
	var idx: int = clampi(stage - 1, 0, STAGE_BOSS_ORDER.size() - 1)
	var bid: String = String(STAGE_BOSS_ORDER[idx])
	return BOSSES[bid]

static func get_board_size(stage: int) -> Vector2i:
	return STAGE_BOARDS.get(clampi(stage, 1, 7), Vector2i(6, 6))

static func roll_weighted_piece(rng: RandomNumberGenerator) -> String:
	var total: int = 0
	for k in PIECE_TYPES.keys():
		total += int(PIECE_TYPES[k]["weight"])
	var pick: int = rng.randi_range(1, total)
	var acc: int = 0
	for k in PIECE_TYPES.keys():
		acc += int(PIECE_TYPES[k]["weight"])
		if pick <= acc:
			return String(k)
	return "pawn"
