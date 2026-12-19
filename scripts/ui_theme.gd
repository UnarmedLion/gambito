class_name UITheme
extends RefCounted

# Crisp modern high-resolution tabletop palette (obsidian slate, brushed gold, ivory, crimson)
const COL_BG_DARK = Color(0.06, 0.07, 0.11, 1.0)
const COL_PANEL_DARK = Color(0.09, 0.11, 0.16, 0.94)
const COL_PANEL_MID = Color(0.13, 0.16, 0.23, 0.96)
const COL_PANEL_LIGHT = Color(0.18, 0.21, 0.29, 0.96)
const COL_PANEL_BORDER = Color(0.32, 0.37, 0.48, 0.85)
const COL_GOLD = Color(0.95, 0.77, 0.30)
const COL_GOLD_DIM = Color(0.72, 0.56, 0.22)
const COL_IVORY = Color(0.96, 0.94, 0.89)
const COL_CRIMSON = Color(0.92, 0.27, 0.31)
const COL_CYAN = Color(0.30, 0.78, 0.94)
const COL_EMERALD = Color(0.24, 0.78, 0.52)
const COL_VIOLET = Color(0.68, 0.44, 0.98)
const COL_AMBER = Color(0.97, 0.60, 0.18)
const COL_TEXT = Color(0.96, 0.96, 0.94)
const COL_MUTED = Color(0.67, 0.73, 0.82)

# Board wood/marble tones (crisp high-res contrast)
const TILE_LIGHT = Color(0.89, 0.84, 0.74)
const TILE_DARK = Color(0.31, 0.37, 0.46)

static func panel_box(bg: Color = COL_PANEL_DARK, border: Color = COL_PANEL_BORDER, radius: int = 12, border_w: int = 2, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = Color(0, 0, 0, 0.40)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func style_button(btn: Button, bg: Color, font_size: int = 17, radius: int = 10, border_col: Color = Color(0, 0, 0, 0)) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = bg
	norm.border_width_top = 1
	norm.border_width_left = 1
	norm.border_width_right = 1
	norm.border_width_bottom = 4
	norm.border_color = border_col if border_col.a > 0.01 else bg.darkened(0.38)
	norm.set_corner_radius_all(radius)
	norm.content_margin_left = 12
	norm.content_margin_right = 12
	norm.content_margin_top = 6
	norm.content_margin_bottom = 8
	norm.shadow_color = Color(0, 0, 0, 0.36)
	norm.shadow_size = 4
	norm.shadow_offset = Vector2(0, 2)

	var hov := norm.duplicate()
	hov.bg_color = bg.lightened(0.11)

	var prs := norm.duplicate()
	prs.bg_color = bg.darkened(0.13)
	prs.border_width_bottom = 1
	prs.content_margin_top = 8
	prs.content_margin_bottom = 6

	var dis := norm.duplicate()
	dis.bg_color = Color(0.18, 0.21, 0.26, 0.72)
	dis.border_color = Color(0.14, 0.16, 0.20, 0.8)

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.95, 0.95))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.60, 0.67))
	btn.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.07, 0.88))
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
	ls.outline_color = Color(0.03, 0.04, 0.07, 0.90)
	ls.shadow_size = 2
	ls.shadow_color = Color(0, 0, 0, 0.42)
	ls.shadow_offset = Vector2(0, 1)
	l.label_settings = ls
	return l

static func rarity_color(rarity: String) -> Color:
	match rarity:
		"common": return Color(0.45, 0.72, 0.96)
		"uncommon": return Color(0.28, 0.80, 0.56)
		"rare": return Color(0.95, 0.62, 0.24)
		"legendary": return Color(0.84, 0.48, 0.98)
	return COL_MUTED

static func highlight_desc(raw: String) -> String:
	var s := raw
	var rx_money := RegEx.new()
	rx_money.compile("(\\+?\\$[0-9]+)")
	s = rx_money.sub(s, "[color=#f5c44c][b]$1[/b][/color]", true)

	var rx_key := RegEx.new()
	rx_key.compile("\\b(Blessed|Shielded|Phantom|Gold|Boost|Reserve|Graveyard|Promotion|Promote|Crumble)\\b")
	s = rx_key.sub(s, "[color=#6fd8ff][b]$1[/b][/color]", true)
	return s
