class_name UITheme
extends RefCounted

# Bespoke Art-Deco Royal Velvet, Rosewood & Burnished Brass palette
const COL_BG_DARK = Color(0.08, 0.04, 0.06, 1.0)
const COL_PANEL_DARK = Color(0.12, 0.07, 0.10, 0.96)
const COL_PANEL_MID = Color(0.19, 0.11, 0.15, 0.97)
const COL_PANEL_LIGHT = Color(0.26, 0.16, 0.21, 0.97)
const COL_PANEL_BORDER = Color(0.76, 0.59, 0.31, 0.92)
const COL_GOLD = Color(0.98, 0.82, 0.38)
const COL_GOLD_DIM = Color(0.70, 0.53, 0.24)
const COL_IVORY = Color(0.98, 0.95, 0.87)
const COL_CRIMSON = Color(0.92, 0.25, 0.30)
const COL_CYAN = Color(0.26, 0.76, 0.92)
const COL_EMERALD = Color(0.18, 0.68, 0.44)
const COL_VIOLET = Color(0.68, 0.38, 0.96)
const COL_AMBER = Color(0.95, 0.56, 0.18)
const COL_TEXT = Color(0.97, 0.94, 0.88)
const COL_MUTED = Color(0.80, 0.71, 0.62)

# Warm marble & rosewood-burgundy board squares
const TILE_LIGHT = Color(0.93, 0.87, 0.76)
const TILE_DARK = Color(0.44, 0.21, 0.25)

static var _tex_cache: Dictionary = {}

# Procedural 9-slice Art-Deco chamfered gilded plaque StyleBoxTexture
static func make_plaque_style(
	bg: Color,
	border: Color,
	state: String = "normal",
	cut: int = 8,
	pad_h: int = 14,
	pad_v: int = 8,
	damask: bool = false
) -> StyleBoxTexture:
	var key: String = "%s_%s_%s_%d_%d" % [bg.to_html(), border.to_html(), state, cut, 1 if damask else 0]
	var tex: ImageTexture
	if _tex_cache.has(key):
		tex = _tex_cache[key]
	else:
		tex = _bake_plaque_texture(bg, border, state, cut, damask)
		_tex_cache[key] = tex
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 18.0
	sb.texture_margin_right = 18.0
	sb.texture_margin_top = 18.0
	sb.texture_margin_bottom = 18.0
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v + (2 if state == "pressed" else 0))
	sb.content_margin_bottom = float(maxf(2.0, float(pad_v) - (1 if state == "pressed" else -1)))
	return sb

static func _bake_plaque_texture(bg: Color, border: Color, state: String, cut: int, damask: bool) -> ImageTexture:
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var col_top: Color = bg.lightened(0.18)
	var col_bot: Color = bg.darkened(0.28)
	var rim_col: Color = border
	if state == "hover":
		col_top = bg.lightened(0.28)
		col_bot = bg.darkened(0.14)
		rim_col = border.lightened(0.22)
	elif state == "pressed":
		col_top = bg.darkened(0.22)
		col_bot = bg.lightened(0.06)
		rim_col = border.darkened(0.10)
	elif state == "disabled":
		col_top = Color(0.17, 0.12, 0.14, 0.85)
		col_bot = Color(0.10, 0.07, 0.09, 0.85)
		rim_col = Color(0.36, 0.28, 0.22, 0.55)

	var inner_line: Color = Color(rim_col.r, rim_col.g, rim_col.b, 0.48 if state != "disabled" else 0.20)
	var groove_col: Color = Color(0.04, 0.01, 0.02, 0.88)
	var rivet_col: Color = rim_col.lightened(0.28)

	for y in range(sz):
		var fy: float = float(y) / float(sz - 1)
		for x in range(sz):
			var dx: int = mini(x, sz - 1 - x)
			var dy: int = mini(y, sz - 1 - y)
			var manh: int = dx + dy
			if manh < cut:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# Outer dark drop-shadow contour
			if dx == 0 or dy == 0 or manh == cut:
				img.set_pixel(x, y, groove_col)
				continue
			# Burnished metallic outer bevel rim (2px thick)
			if dx <= 2 or dy <= 2 or manh <= cut + 2:
				var shine: float = 1.0 - fy * 0.28
				img.set_pixel(x, y, Color(rim_col.r * shine, rim_col.g * shine, rim_col.b * shine, rim_col.a))
				continue
			# Dark engraved inner channel
			if dx == 3 or dy == 3 or manh == cut + 3:
				img.set_pixel(x, y, groove_col)
				continue
			# Fine champagne inner hairline frame
			if dx == 5 or dy == 5 or manh == cut + 6:
				img.set_pixel(x, y, inner_line)
				continue
			# Corner brass rivets inside the 4 chamfered corners
			if (dx == 8 and dy == 8) or (dx == 9 and dy == 8) or (dx == 8 and dy == 9):
				if state != "disabled":
					img.set_pixel(x, y, rivet_col)
					continue
			# Lacquered vertical gradient fill
			var c: Color = col_top.lerp(col_bot, fy)
			# Subtle horizontal top sheen band for buttons
			if not damask and y >= 6 and y <= 14 and state != "pressed":
				var sheen: float = (1.0 - float(y - 6) / 9.0) * 0.14
				c = c.lightened(sheen)
			# Subtle diagonal damask weave for larger panels
			if damask and ((x + y) % 8 == 0 or (x - y + sz) % 16 == 0):
				c = c.lightened(0.035)
			img.set_pixel(x, y, c)

	return ImageTexture.create_from_image(img)

static func build_global_theme() -> Theme:
	var th := Theme.new()

	# TabContainer — Art-Deco gilded tabs
	th.set_stylebox("panel", "TabContainer", make_plaque_style(Color(0.10, 0.06, 0.08, 0.96), COL_GOLD_DIM, "normal", 6, 12, 12, true))
	th.set_stylebox("tab_selected", "TabContainer", make_plaque_style(Color(0.24, 0.14, 0.18, 1.0), COL_GOLD, "hover", 6, 18, 8, false))
	th.set_stylebox("tab_unselected", "TabContainer", make_plaque_style(Color(0.12, 0.07, 0.09, 0.92), Color(0.46, 0.34, 0.22, 0.78), "normal", 6, 16, 7, false))
	th.set_stylebox("tab_hovered", "TabContainer", make_plaque_style(Color(0.20, 0.12, 0.15, 0.98), COL_GOLD_DIM, "hover", 6, 16, 7, false))
	th.set_color("font_selected_color", "TabContainer", COL_GOLD)
	th.set_color("font_unselected_color", "TabContainer", COL_MUTED)
	th.set_color("font_hovered_color", "TabContainer", COL_IVORY)
	th.set_font_size("font_size", "TabContainer", 15)

	# LineEdit — recessed velvet plaque with brass rim
	th.set_stylebox("normal", "LineEdit", make_plaque_style(Color(0.10, 0.05, 0.08, 0.96), COL_GOLD_DIM, "pressed", 6, 12, 7, false))
	th.set_stylebox("focus", "LineEdit", make_plaque_style(Color(0.14, 0.08, 0.11, 0.98), COL_GOLD, "normal", 6, 12, 7, false))
	th.set_color("font_color", "LineEdit", COL_IVORY)
	th.set_color("font_placeholder_color", "LineEdit", Color(0.66, 0.56, 0.48, 0.85))
	th.set_color("caret_color", "LineEdit", COL_GOLD)
	th.set_font_size("font_size", "LineEdit", 16)

	# CheckButton — gilded toggle plaque
	var cb_norm := make_plaque_style(Color(0.17, 0.10, 0.14, 0.96), COL_GOLD_DIM, "normal", 6, 12, 8, false)
	var cb_hov := make_plaque_style(Color(0.22, 0.13, 0.17, 0.98), COL_GOLD, "hover", 6, 12, 8, false)
	th.set_stylebox("normal", "CheckButton", cb_norm)
	th.set_stylebox("hover", "CheckButton", cb_hov)
	th.set_stylebox("pressed", "CheckButton", cb_norm)
	th.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	th.set_color("font_color", "CheckButton", COL_IVORY)
	th.set_color("font_pressed_color", "CheckButton", COL_GOLD)
	th.set_color("font_hover_color", "CheckButton", COL_GOLD)
	th.set_font_size("font_size", "CheckButton", 16)

	# ScrollBars — mahogany track & wider tactile burnished brass grabber for mobile
	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.08, 0.04, 0.06, 0.78)
	sb_track.set_corner_radius_all(6)
	sb_track.content_margin_left = 7
	sb_track.content_margin_right = 7
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = COL_GOLD_DIM
	sb_grab.set_corner_radius_all(6)
	sb_grab.content_margin_left = 7
	sb_grab.content_margin_right = 7
	var sb_grab_hi := sb_grab.duplicate()
	sb_grab_hi.bg_color = COL_GOLD
	th.set_stylebox("scroll", "VScrollBar", sb_track)
	th.set_stylebox("grabber", "VScrollBar", sb_grab)
	th.set_stylebox("grabber_highlight", "VScrollBar", sb_grab_hi)
	th.set_stylebox("grabber_pressed", "VScrollBar", sb_grab_hi)
	th.set_stylebox("scroll", "HScrollBar", sb_track)
	th.set_stylebox("grabber", "HScrollBar", sb_grab)
	th.set_stylebox("grabber_highlight", "HScrollBar", sb_grab_hi)
	th.set_stylebox("grabber_pressed", "HScrollBar", sb_grab_hi)

	# HSeparator — thin brass hairline
	var sep := StyleBoxLine.new()
	sep.color = Color(0.76, 0.59, 0.31, 0.62)
	sep.thickness = 1
	th.set_stylebox("separator", "HSeparator", sep)

	# TooltipPanel — chamfered velvet & gold plaque
	th.set_stylebox("panel", "TooltipPanel", make_plaque_style(Color(0.11, 0.06, 0.09, 0.98), COL_GOLD, "normal", 5, 10, 6, false))
	th.set_color("font_color", "TooltipLabel", COL_IVORY)

	return th

static func panel_box(bg: Color = COL_PANEL_DARK, border: Color = COL_PANEL_BORDER, _radius: int = 14, _border_w: int = 2, pad: int = 10) -> StyleBoxTexture:
	return make_plaque_style(bg, border, "normal", 8, pad + 2, pad + 2, true)

static func style_button(btn: Button, bg: Color, font_size: int = 17, _radius: int = 12, border_col: Color = Color(0, 0, 0, 0)) -> void:
	var bcol: Color = border_col if border_col.a > 0.01 else bg.lightened(0.24).lerp(COL_GOLD, 0.58)
	btn.add_theme_stylebox_override("normal", make_plaque_style(bg, bcol, "normal", 7, 14, 8, false))
	btn.add_theme_stylebox_override("hover", make_plaque_style(bg, bcol, "hover", 7, 14, 8, false))
	btn.add_theme_stylebox_override("pressed", make_plaque_style(bg, bcol, "pressed", 7, 14, 8, false))
	btn.add_theme_stylebox_override("disabled", make_plaque_style(bg, bcol, "disabled", 7, 14, 8, false))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COL_IVORY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", COL_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.47, 0.42))
	btn.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.03, 0.94))
	btn.add_theme_constant_override("outline_size", 2)

static func make_label(text: String, size: int = 16, color: Color = COL_TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, outline: int = 2) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = Color(0.05, 0.02, 0.03, 0.92)
	ls.shadow_size = 2
	ls.shadow_color = Color(0, 0, 0, 0.50)
	ls.shadow_offset = Vector2(0, 1)
	l.label_settings = ls
	return l

static func rarity_color(rarity: String) -> Color:
	match rarity:
		"common": return Color(0.45, 0.74, 0.96)
		"uncommon": return Color(0.28, 0.82, 0.56)
		"rare": return Color(0.97, 0.64, 0.24)
		"legendary": return Color(0.86, 0.50, 0.99)
	return COL_MUTED

static func highlight_desc(raw: String) -> String:
	var s := raw
	var rx_money := RegEx.new()
	rx_money.compile("(\\+?\\$[0-9]+)")
	s = rx_money.sub(s, "[color=#f7cc5c][b]$1[/b][/color]", true)

	var rx_key := RegEx.new()
	rx_key.compile("\\b(Blessed|Shielded|Phantom|Gold|Boost|Reserve|Graveyard|Promotion|Promote|Crumble)\\b")
	s = rx_key.sub(s, "[color=#6fd8ff][b]$1[/b][/color]", true)
	return s
