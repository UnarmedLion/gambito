class_name ArtRenderer
extends RefCounted

# Crisp, multi-layered anti-aliased high-resolution chess pieces, tile enchantments,
# Gambit emblems, and animated ABSTRACT GEOMETRIC BOSS SIGILS (zero monsters).

static func draw_piece(
	canvas: CanvasItem,
	ptype: String,
	team: String,
	center: Vector2,
	radius: float,
	status: Dictionary = {},
	pulse_t: float = 0.0
) -> void:
	var is_player: bool = (team == "player")
	var fill: Color = Color(0.95, 0.93, 0.86) if is_player else Color(0.16, 0.18, 0.25)
	var shade: Color = Color(0.76, 0.72, 0.62) if is_player else Color(0.08, 0.09, 0.13)
	var rim: Color = Color(0.24, 0.20, 0.14) if is_player else Color(0.92, 0.30, 0.34)
	var glint: Color = Color(1.0, 0.99, 0.95, 0.75) if is_player else Color(1.0, 0.56, 0.56, 0.42)

	var is_blessed: bool = int(status.get("blessed", 0)) > 0
	var is_shielded: bool = bool(status.get("shield", false))
	var is_phantom: bool = int(status.get("phantom", 0)) > 0

	if is_phantom:
		fill.a = 0.72
		shade.a = 0.72

	# Grounded soft contact shadow
	canvas.draw_set_transform(center + Vector2(0, radius * 0.54), 0.0, Vector2(1.0, 0.34))
	canvas.draw_circle(Vector2.ZERO, radius * 0.58, Color(0, 0, 0, 0.28))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Blessed golden-cyan radiant aura
	if is_blessed:
		var pulse: float = 1.0 + sin(pulse_t * 4.5) * 0.07
		canvas.draw_arc(center, radius * 0.96 * pulse, 0.0, TAU, 36, Color(0.38, 0.90, 0.98, 0.85), maxf(2.0, radius * 0.09), true)
		canvas.draw_circle(center, radius * 0.86, Color(0.38, 0.90, 0.98, 0.14))

	# Phantom spectral ring
	if is_phantom:
		canvas.draw_arc(center, radius * 0.90, pulse_t * 2.0, pulse_t * 2.0 + PI * 1.4, 28, Color(0.78, 0.52, 0.99, 0.75), maxf(2.0, radius * 0.07), true)

	# Sculpted piece geometry normalized to r = radius
	var r: float = radius * 0.92
	var ox: float = center.x
	var oy: float = center.y
	var stroke: float = maxf(1.6, r * 0.07)

	match ptype:
		"pawn":
			var base_poly := PackedVector2Array([
				Vector2(ox - r * 0.54, oy + r * 0.66),
				Vector2(ox - r * 0.42, oy + r * 0.40),
				Vector2(ox - r * 0.18, oy - r * 0.04),
				Vector2(ox + r * 0.18, oy - r * 0.04),
				Vector2(ox + r * 0.42, oy + r * 0.40),
				Vector2(ox + r * 0.54, oy + r * 0.66),
			])
			_draw_shaded_poly(canvas, base_poly, fill, shade, rim, stroke)
			canvas.draw_circle(Vector2(ox, oy - r * 0.34), r * 0.30, fill)
			canvas.draw_arc(Vector2(ox, oy - r * 0.34), r * 0.30, 0.0, TAU, 28, rim, stroke, true)
			canvas.draw_circle(Vector2(ox - r * 0.09, oy - r * 0.44), r * 0.10, glint)
			# Collar band
			canvas.draw_line(Vector2(ox - r * 0.28, oy - r * 0.02), Vector2(ox + r * 0.28, oy - r * 0.02), rim, stroke * 1.15, true)
		"rook":
			var poly := PackedVector2Array([
				Vector2(ox - r * 0.58, oy + r * 0.68),
				Vector2(ox - r * 0.46, oy + r * 0.42),
				Vector2(ox - r * 0.34, oy - r * 0.26),
				Vector2(ox - r * 0.50, oy - r * 0.38),
				Vector2(ox - r * 0.50, oy - r * 0.68),
				Vector2(ox - r * 0.24, oy - r * 0.68),
				Vector2(ox - r * 0.24, oy - r * 0.48),
				Vector2(ox - r * 0.12, oy - r * 0.48),
				Vector2(ox - r * 0.12, oy - r * 0.68),
				Vector2(ox + r * 0.12, oy - r * 0.68),
				Vector2(ox + r * 0.12, oy - r * 0.48),
				Vector2(ox + r * 0.24, oy - r * 0.48),
				Vector2(ox + r * 0.24, oy - r * 0.68),
				Vector2(ox + r * 0.50, oy - r * 0.68),
				Vector2(ox + r * 0.50, oy - r * 0.38),
				Vector2(ox + r * 0.34, oy - r * 0.26),
				Vector2(ox + r * 0.46, oy + r * 0.42),
				Vector2(ox + r * 0.58, oy + r * 0.68),
			])
			_draw_shaded_poly(canvas, poly, fill, shade, rim, stroke)
			canvas.draw_rect(Rect2(ox - r * 0.10, oy - r * 0.16, r * 0.20, r * 0.32), shade)
			canvas.draw_line(Vector2(ox - r * 0.28, oy - r * 0.22), Vector2(ox - r * 0.24, oy + r * 0.36), glint, stroke * 0.9, true)
		"knight":
			var poly := PackedVector2Array([
				Vector2(ox - r * 0.58, oy + r * 0.68),
				Vector2(ox - r * 0.44, oy + r * 0.42),
				Vector2(ox - r * 0.26, oy - r * 0.08),
				Vector2(ox - r * 0.48, oy - r * 0.02),
				Vector2(ox - r * 0.56, oy - r * 0.20),
				Vector2(ox - r * 0.22, oy - r * 0.50),
				Vector2(ox - r * 0.10, oy - r * 0.72),
				Vector2(ox + r * 0.14, oy - r * 0.60),
				Vector2(ox + r * 0.46, oy - r * 0.30),
				Vector2(ox + r * 0.42, oy + r * 0.12),
				Vector2(ox + r * 0.50, oy + r * 0.42),
				Vector2(ox + r * 0.58, oy + r * 0.68),
			])
			_draw_shaded_poly(canvas, poly, fill, shade, rim, stroke)
			# Sculpted geometric crest & eye
			canvas.draw_line(Vector2(ox + r * 0.04, oy - r * 0.52), Vector2(ox + r * 0.28, oy - r * 0.18), rim, stroke * 0.85, true)
			canvas.draw_circle(Vector2(ox - r * 0.12, oy - r * 0.34), maxf(1.8, r * 0.065), rim)
			canvas.draw_line(Vector2(ox - r * 0.38, oy - r * 0.24), Vector2(ox - r * 0.10, oy - r * 0.54), glint, stroke * 0.8, true)
		"bishop":
			var poly := PackedVector2Array([
				Vector2(ox - r * 0.56, oy + r * 0.68),
				Vector2(ox - r * 0.40, oy + r * 0.42),
				Vector2(ox - r * 0.22, oy + r * 0.06),
				Vector2(ox - r * 0.34, oy - r * 0.22),
				Vector2(ox, oy - r * 0.66),
				Vector2(ox + r * 0.34, oy - r * 0.22),
				Vector2(ox + r * 0.22, oy + r * 0.06),
				Vector2(ox + r * 0.40, oy + r * 0.42),
				Vector2(ox + r * 0.56, oy + r * 0.68),
			])
			_draw_shaded_poly(canvas, poly, fill, shade, rim, stroke)
			# Mitre slit
			canvas.draw_line(Vector2(ox + r * 0.04, oy - r * 0.42), Vector2(ox + r * 0.22, oy - r * 0.14), rim, stroke * 1.1, true)
			canvas.draw_circle(Vector2(ox, oy - r * 0.72), r * 0.10, fill)
			canvas.draw_arc(Vector2(ox, oy - r * 0.72), r * 0.10, 0.0, TAU, 16, rim, stroke, true)
			canvas.draw_line(Vector2(ox - r * 0.14, oy - r * 0.32), Vector2(ox - r * 0.20, oy - r * 0.14), glint, stroke * 0.9, true)
		"queen":
			var poly := PackedVector2Array([
				Vector2(ox - r * 0.60, oy + r * 0.68),
				Vector2(ox - r * 0.48, oy + r * 0.40),
				Vector2(ox - r * 0.62, oy - r * 0.28),
				Vector2(ox - r * 0.28, oy + r * 0.02),
				Vector2(ox - r * 0.18, oy - r * 0.54),
				Vector2(ox, oy - r * 0.12),
				Vector2(ox + r * 0.18, oy - r * 0.54),
				Vector2(ox + r * 0.28, oy + r * 0.02),
				Vector2(ox + r * 0.62, oy - r * 0.28),
				Vector2(ox + r * 0.48, oy + r * 0.40),
				Vector2(ox + r * 0.60, oy + r * 0.68),
			])
			_draw_shaded_poly(canvas, poly, fill, shade, rim, stroke)
			var tips := [
				Vector2(ox - r * 0.62, oy - r * 0.34),
				Vector2(ox - r * 0.18, oy - r * 0.60),
				Vector2(ox + r * 0.18, oy - r * 0.60),
				Vector2(ox + r * 0.62, oy - r * 0.34),
			]
			for t in tips:
				canvas.draw_circle(t, r * 0.09, Color(0.96, 0.78, 0.30) if is_player else Color(0.94, 0.34, 0.36))
				canvas.draw_arc(t, r * 0.09, 0.0, TAU, 16, rim, stroke * 0.85, true)
			canvas.draw_line(Vector2(ox - r * 0.44, oy + r * 0.42), Vector2(ox + r * 0.44, oy + r * 0.42), rim, stroke * 0.9, true)
		"king":
			var poly := PackedVector2Array([
				Vector2(ox - r * 0.60, oy + r * 0.68),
				Vector2(ox - r * 0.46, oy + r * 0.42),
				Vector2(ox - r * 0.50, oy - r * 0.12),
				Vector2(ox - r * 0.22, oy - r * 0.28),
				Vector2(ox, oy - r * 0.16),
				Vector2(ox + r * 0.22, oy - r * 0.28),
				Vector2(ox + r * 0.50, oy - r * 0.12),
				Vector2(ox + r * 0.46, oy + r * 0.42),
				Vector2(ox + r * 0.60, oy + r * 0.68),
			])
			_draw_shaded_poly(canvas, poly, fill, shade, rim, stroke)
			# Crisp crown cross
			var cw: float = r * 0.09
			canvas.draw_rect(Rect2(ox - cw, oy - r * 0.78, cw * 2.0, r * 0.56), fill)
			canvas.draw_rect(Rect2(ox - r * 0.26, oy - r * 0.60, r * 0.52, cw * 2.0), fill)
			canvas.draw_rect(Rect2(ox - cw, oy - r * 0.78, cw * 2.0, r * 0.56), rim, false, stroke * 0.85)
			canvas.draw_rect(Rect2(ox - r * 0.26, oy - r * 0.60, r * 0.52, cw * 2.0), rim, false, stroke * 0.85)

	# Prominent metallic base stripe
	canvas.draw_line(Vector2(ox - r * 0.52, oy + r * 0.56), Vector2(ox + r * 0.52, oy + r * 0.56), Color(0.95, 0.77, 0.30, 0.78) if is_player else Color(0.92, 0.28, 0.32, 0.78), maxf(1.5, stroke * 0.85), true)

	# Promoted crown pip
	if bool(status.get("promoted", false)):
		canvas.draw_circle(Vector2(ox + r * 0.56, oy - r * 0.56), r * 0.17, Color(0.96, 0.78, 0.26))
		canvas.draw_arc(Vector2(ox + r * 0.56, oy - r * 0.56), r * 0.17, 0.0, TAU, 16, rim, maxf(1.2, stroke * 0.7), true)

	# Aegis hexagonal shield overlay
	if is_shielded:
		var hex := PackedVector2Array()
		for i in range(6):
			var ang: float = deg_to_rad(60.0 * i - 30.0)
			hex.append(center + Vector2(cos(ang), sin(ang)) * (radius * 0.96))
		hex.append(hex[0])
		canvas.draw_polyline(hex, Color(0.28, 0.92, 0.62, 0.92), maxf(2.4, radius * 0.095), true)

static func _draw_shaded_poly(canvas: CanvasItem, poly: PackedVector2Array, fill: Color, shade: Color, rim: Color, stroke: float) -> void:
	canvas.draw_colored_polygon(poly, fill)
	# Subtle bottom-right bevel tint via polyline
	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	canvas.draw_polyline(closed, shade, stroke * 1.45, true)
	canvas.draw_polyline(closed, rim, stroke, true)

static func draw_tile_mod(canvas: CanvasItem, mod_type: String, rect: Rect2, t: float, suppressed: bool = false) -> void:
	var c: Vector2 = rect.get_center()
	var s: float = minf(rect.size.x, rect.size.y) * 0.38
	var col: Color = GameData.TILE_MODS.get(mod_type, {}).get("color", Color.WHITE)
	if suppressed:
		col = Color(col.r * 0.45, col.g * 0.45, col.b * 0.45, 0.45)

	# Inlaid glowing border
	var inner := rect.grow(-4.0)
	canvas.draw_rect(inner, Color(col.r, col.g, col.b, 0.16 if not suppressed else 0.06))
	canvas.draw_rect(inner, Color(col.r, col.g, col.b, 0.72), false, 2.2)

	match mod_type:
		"gold":
			var pulse: float = 0.92 + sin(t * 2.8) * 0.08
			var dia := PackedVector2Array([
				c + Vector2(0, -s * pulse),
				c + Vector2(s * pulse, 0),
				c + Vector2(0, s * pulse),
				c + Vector2(-s * pulse, 0),
			])
			canvas.draw_colored_polygon(dia, Color(col.r, col.g, col.b, 0.32))
			dia.append(dia[0])
			canvas.draw_polyline(dia, col, 2.0, true)
			canvas.draw_circle(c, s * 0.28, col)
		"blessing":
			for i in range(8):
				var ang: float = t * 0.5 + float(i) * (TAU / 8.0)
				canvas.draw_line(c + Vector2(cos(ang), sin(ang)) * s * 0.32, c + Vector2(cos(ang), sin(ang)) * s * 1.0, col, 2.0, true)
			canvas.draw_circle(c, s * 0.30, Color(col.r, col.g, col.b, 0.45))
			canvas.draw_arc(c, s * 0.30, 0.0, TAU, 20, col, 2.0, true)
		"aegis":
			var hex := PackedVector2Array()
			for i in range(6):
				var ang: float = deg_to_rad(60.0 * i - 30.0)
				hex.append(c + Vector2(cos(ang), sin(ang)) * s * 0.95)
			canvas.draw_colored_polygon(hex, Color(col.r, col.g, col.b, 0.24))
			hex.append(hex[0])
			canvas.draw_polyline(hex, col, 2.2, true)
		"phantom":
			canvas.draw_arc(c, s * 0.85, t * 1.5, t * 1.5 + PI * 1.35, 22, col, 2.2, true)
			canvas.draw_arc(c, s * 0.48, -t * 2.1, -t * 2.1 + PI * 1.25, 18, col, 2.0, true)
		"boost":
			for off in [-s * 0.28, s * 0.16]:
				var chev := PackedVector2Array([
					c + Vector2(-s * 0.65, off + s * 0.30),
					c + Vector2(0, off - s * 0.32),
					c + Vector2(s * 0.65, off + s * 0.30),
				])
				canvas.draw_polyline(chev, col, 2.6, true)

static func draw_boss_sigil(canvas: CanvasItem, boss_id: String, center: Vector2, radius: float, t: float) -> void:
	# Pure abstract geometric boss emblems (NO monsters!)
	if boss_id == "":
		# Regular encounter: minimalist geometric vanguard crest
		var c_reg := Color(0.76, 0.80, 0.88, 0.85)
		canvas.draw_arc(center, radius * 0.78, 0.0, TAU, 36, Color(c_reg.r, c_reg.g, c_reg.b, 0.28), 2.0, true)
		var sq := PackedVector2Array([
			center + Vector2(0, -radius * 0.62),
			center + Vector2(radius * 0.62, 0),
			center + Vector2(0, radius * 0.62),
			center + Vector2(-radius * 0.62, 0),
			center + Vector2(0, -radius * 0.62),
		])
		canvas.draw_polyline(sq, c_reg, 2.4, true)
		canvas.draw_circle(center, radius * 0.14, Color(0.92, 0.32, 0.36))
		return

	var info: Dictionary = GameData.BOSSES.get(boss_id, {})
	var col: Color = info.get("color", UITheme.COL_GOLD)
	var glow := Color(col.r, col.g, col.b, 0.18)
	canvas.draw_circle(center, radius * 1.05, glow)

	match boss_id:
		"chronometer":
			# Concentric clockwork arcs + rotating pendulum diamond
			canvas.draw_arc(center, radius * 0.92, 0.0, TAU, 48, col, 2.6, true)
			canvas.draw_arc(center, radius * 0.70, t * 0.8, t * 0.8 + PI * 1.45, 36, Color(col.r, col.g, col.b, 0.75), 3.0, true)
			canvas.draw_arc(center, radius * 0.48, -t * 1.3, -t * 1.3 + PI * 1.2, 28, UITheme.COL_IVORY, 2.2, true)
			for i in range(12):
				var ang: float = float(i) * (TAU / 12.0)
				var p1 := center + Vector2(cos(ang), sin(ang)) * radius * 0.80
				var p2 := center + Vector2(cos(ang), sin(ang)) * radius * 0.92
				canvas.draw_line(p1, p2, UITheme.COL_IVORY, 2.0, true)
			var h1 := Vector2(cos(t * 0.9 - PI * 0.5), sin(t * 0.9 - PI * 0.5)) * radius * 0.62
			var h2 := Vector2(cos(t * 0.25 - PI * 0.5), sin(t * 0.25 - PI * 0.5)) * radius * 0.40
			canvas.draw_line(center, center + h1, col, 3.0, true)
			canvas.draw_line(center, center + h2, UITheme.COL_IVORY, 3.0, true)
			canvas.draw_circle(center, radius * 0.10, col)
		"prism":
			# Refracted rotating split octahedron
			var rot: float = t * 0.55
			var outer := PackedVector2Array()
			for i in range(6):
				var ang: float = rot + float(i) * (TAU / 6.0)
				outer.append(center + Vector2(cos(ang), sin(ang)) * radius * 0.92)
			canvas.draw_colored_polygon(outer, Color(col.r, col.g, col.b, 0.14))
			outer.append(outer[0])
			canvas.draw_polyline(outer, col, 2.6, true)
			for i in range(3):
				var a1: float = rot + float(i) * (TAU / 3.0)
				var a2: float = rot + float(i) * (TAU / 3.0) + PI
				canvas.draw_line(
					center + Vector2(cos(a1), sin(a1)) * radius * 0.92,
					center + Vector2(cos(a2), sin(a2)) * radius * 0.92,
					Color(1.0, 1.0, 1.0, 0.65),
					1.8,
					true
				)
			var core := PackedVector2Array([
				center + Vector2(cos(-rot), sin(-rot)) * radius * 0.44,
				center + Vector2(cos(-rot + PI * 0.5), sin(-rot + PI * 0.5)) * radius * 0.44,
				center + Vector2(cos(-rot + PI), sin(-rot + PI)) * radius * 0.44,
				center + Vector2(cos(-rot + PI * 1.5), sin(-rot + PI * 1.5)) * radius * 0.44,
			])
			canvas.draw_colored_polygon(core, Color(col.r, col.g, col.b, 0.40))
			core.append(core[0])
			canvas.draw_polyline(core, UITheme.COL_IVORY, 2.2, true)
		"lattice":
			# Hexagonal geometric node matrix
			var pts: Array = [center]
			for i in range(6):
				var ang: float = t * 0.25 + float(i) * (TAU / 6.0)
				pts.append(center + Vector2(cos(ang), sin(ang)) * radius * 0.56)
			for i in range(6):
				var ang: float = -t * 0.18 + float(i) * (TAU / 6.0) + (TAU / 12.0)
				pts.append(center + Vector2(cos(ang), sin(ang)) * radius * 0.92)
			for i in range(1, 7):
				canvas.draw_line(pts[0], pts[i], Color(col.r, col.g, col.b, 0.60), 1.8, true)
				canvas.draw_line(pts[i], pts[1 + (i % 6)], col, 2.2, true)
				canvas.draw_line(pts[i], pts[7 + ((i - 1) % 6)], Color(col.r, col.g, col.b, 0.72), 1.8, true)
				canvas.draw_line(pts[i], pts[7 + (i % 6)], Color(col.r, col.g, col.b, 0.45), 1.4, true)
			for p_var in pts:
				var p: Vector2 = p_var
				canvas.draw_circle(p, radius * 0.085, UITheme.COL_IVORY)
				canvas.draw_arc(p, radius * 0.085, 0.0, TAU, 16, col, 2.0, true)
		"mirage":
			# Rippling dual eclipse crescents
			for i in range(3):
				var rr: float = radius * (0.48 + 0.22 * float(i))
				var phase: float = t * (0.9 - 0.22 * float(i)) * (1.0 if i % 2 == 0 else -1.0)
				canvas.draw_arc(center, rr, phase, phase + PI * 1.15, 32, col, 2.6, true)
				canvas.draw_arc(center, rr, phase + PI, phase + PI * 1.65, 24, Color(UITheme.COL_IVORY.r, UITheme.COL_IVORY.g, UITheme.COL_IVORY.b, 0.55), 1.8, true)
			canvas.draw_circle(center + Vector2(sin(t * 1.4) * radius * 0.16, 0), radius * 0.18, col)
			canvas.draw_circle(center - Vector2(sin(t * 1.4) * radius * 0.16, 0), radius * 0.13, UITheme.COL_PANEL_DARK)
		"eclipse":
			# Void sphere with pulsating solar corona arcs
			for i in range(16):
				var ang: float = t * 0.35 + float(i) * (TAU / 16.0)
				var len_m: float = 0.86 + 0.14 * sin(t * 3.0 + float(i) * 1.3)
				canvas.draw_line(
					center + Vector2(cos(ang), sin(ang)) * radius * 0.56,
					center + Vector2(cos(ang), sin(ang)) * radius * len_m,
					col,
					2.4,
					true
				)
			canvas.draw_circle(center, radius * 0.56, Color(0.03, 0.03, 0.06))
			canvas.draw_arc(center, radius * 0.58, 0.0, TAU, 40, col, 3.0, true)
			canvas.draw_arc(center, radius * 0.64, t * 0.7, t * 0.7 + PI * 0.9, 28, UITheme.COL_GOLD, 2.0, true)
		"singularity":
			# Golden-ratio gravitational spiral vortex
			for arm in range(3):
				var pts := PackedVector2Array()
				var base_a: float = t * 0.85 + float(arm) * (TAU / 3.0)
				for s in range(26):
					var f: float = float(s) / 25.0
					var rr: float = radius * (0.12 + f * 0.86)
					var ang: float = base_a + f * 3.2
					pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
				canvas.draw_polyline(pts, Color(col.r, col.g, col.b, 0.86), 2.5, true)
			canvas.draw_circle(center, radius * 0.22, Color(0.03, 0.03, 0.05))
			canvas.draw_arc(center, radius * 0.24, 0.0, TAU, 24, UITheme.COL_IVORY, 2.2, true)
		"axiom":
			# Sacred geometry Metatron star (final boss)
			canvas.draw_arc(center, radius * 0.96, 0.0, TAU, 48, col, 2.2, true)
			for tri in range(2):
				var rot: float = (t * 0.28 if tri == 0 else -t * 0.28) + (0.0 if tri == 0 else PI / 3.0)
				var tpts := PackedVector2Array()
				for i in range(3):
					var ang: float = rot + float(i) * (TAU / 3.0) - PI * 0.5
					tpts.append(center + Vector2(cos(ang), sin(ang)) * radius * 0.88)
				tpts.append(tpts[0])
				canvas.draw_polyline(tpts, UITheme.COL_GOLD if tri == 0 else UITheme.COL_IVORY, 2.5, true)
			for i in range(6):
				var ang: float = t * 0.28 + float(i) * (TAU / 6.0)
				var nc := center + Vector2(cos(ang), sin(ang)) * radius * 0.48
				canvas.draw_arc(nc, radius * 0.22, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.55), 1.8, true)
			canvas.draw_circle(center, radius * 0.14, UITheme.COL_GOLD)
			canvas.draw_arc(center, radius * 0.22, 0.0, TAU, 24, UITheme.COL_IVORY, 2.0, true)

static func draw_gambit_icon(canvas: CanvasItem, icon_type: String, accent: Color, center: Vector2, r: float) -> void:
	canvas.draw_circle(center, r * 1.15, Color(accent.r, accent.g, accent.b, 0.18))
	canvas.draw_arc(center, r * 1.08, 0.0, TAU, 24, Color(accent.r, accent.g, accent.b, 0.72), 1.8, true)
	match icon_type:
		"crown":
			var p := PackedVector2Array([
				center + Vector2(-r * 0.65, r * 0.42),
				center + Vector2(-r * 0.72, -r * 0.30),
				center + Vector2(-r * 0.25, r * 0.05),
				center + Vector2(0, -r * 0.55),
				center + Vector2(r * 0.25, r * 0.05),
				center + Vector2(r * 0.72, -r * 0.30),
				center + Vector2(r * 0.65, r * 0.42),
			])
			canvas.draw_colored_polygon(p, accent)
		"coin":
			canvas.draw_circle(center, r * 0.68, accent)
			canvas.draw_arc(center, r * 0.48, 0.0, TAU, 20, UITheme.COL_PANEL_DARK, 1.8, true)
		"shield":
			var hex := PackedVector2Array()
			for i in range(6):
				var ang: float = deg_to_rad(60.0 * i - 30.0)
				hex.append(center + Vector2(cos(ang), sin(ang)) * r * 0.72)
			canvas.draw_colored_polygon(hex, accent)
		"star", "spark":
			var s := PackedVector2Array()
			for i in range(8):
				var ang: float = float(i) * (TAU / 8.0) - PI * 0.5
				var rad: float = r * (0.78 if i % 2 == 0 else 0.34)
				s.append(center + Vector2(cos(ang), sin(ang)) * rad)
			canvas.draw_colored_polygon(s, accent)
		"bolt", "chevron":
			var b := PackedVector2Array([
				center + Vector2(-r * 0.52, r * 0.25),
				center + Vector2(0, -r * 0.55),
				center + Vector2(r * 0.52, r * 0.25),
			])
			canvas.draw_polyline(b, accent, 3.0, true)
		_:
			var d := PackedVector2Array([
				center + Vector2(0, -r * 0.68),
				center + Vector2(r * 0.68, 0),
				center + Vector2(0, r * 0.68),
				center + Vector2(-r * 0.68, 0),
			])
			canvas.draw_colored_polygon(d, accent)
			canvas.draw_circle(center, r * 0.22, UITheme.COL_IVORY)
