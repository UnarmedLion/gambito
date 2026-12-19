class_name UITheme
extends RefCounted

# Bespoke Royal Velvet, Rosewood & Antique Brass tabletop palette
const COL_BG_DARK = Color(0.08, 0.04, 0.06, 1.0)
const COL_PANEL_DARK = Color(0.12, 0.08, 0.10, 0.96)
const COL_PANEL_MID = Color(0.18, 0.12, 0.15, 0.97)
const COL_PANEL_LIGHT = Color(0.25, 0.16, 0.20, 0.97)
const COL_PANEL_BORDER = Color(0.66, 0.52, 0.30, 0.85)
const COL_GOLD = Color(0.97, 0.80, 0.36)
const COL_GOLD_DIM = Color(0.70, 0.54, 0.25)
const COL_IVORY = Color(0.97, 0.94, 0.86)
const COL_CRIMSON = Color(0.92, 0.27, 0.31)
const COL_CYAN = Color(0.30, 0.80, 0.94)
const COL_EMERALD = Color(0.22, 0.74, 0.48)
const COL_VIOLET = Color(0.72, 0.44, 0.98)
const COL_AMBER = Color(0.97, 0.60, 0.20)
const COL_TEXT = Color(0.97, 0.94, 0.88)
const COL_MUTED = Color(0.78, 0.70, 0.62)

# Warm marble & rosewood-burgundy board squares
const TILE_LIGHT = Color(0.93, 0.87, 0.76)
const TILE_DARK = Color(0.44, 0.21, 0.25)

static func build_global_theme() -> Theme:
	var th := Theme.new()

	# TabContainer — eliminate stock Godot grey tabs
	var tc_panel := StyleBoxFlat.new()
	tc_panel.bg_color = Color(0.10, 0.06, 0.08, 0.92)
	tc_panel.border_color = COL_GOLD_DIM
	tc_panel.set_border_width_all(2)
	tc_panel.set_corner_radius_all(12)
	tc_panel.content_margin_left = 12
	tc_panel.content_margin_right = 12
	tc_panel.content_margin_top = 12
	tc_panel.content_margin_bottom = 12
	th.set_stylebox("panel", "TabContainer", tc_panel)

	var tab_sel := StyleBoxFlat.new()
	tab_sel.bg_color = Color(0.22, 0.14, 0.17, 1.0)
	tab_sel.border_color = COL_GOLD
	tab_sel.border_width_top = 3
	tab_sel.border_width_left = 2
	tab_sel.border_width_right = 2
	tab_sel.border_width_bottom = 0
	tab_sel.corner_radius_top_left = 10
	tab_sel.corner_radius_top_right = 10
	tab_sel.content_margin_left = 18
	tab_sel.content_margin_right = 18
	tab_sel.content_margin_top = 8
	tab_sel.content_margin_bottom = 8
	th.set_stylebox("tab_selected", "TabContainer", tab_sel)

	var tab_unsel := tab_sel.duplicate()
	tab_unsel.bg_color = Color(0.12, 0.07, 0.09, 0.90)
	tab_unsel.border_color = Color(0.42, 0.31, 0.20, 0.70)
	tab_unsel.border_width_top = 1
	th.set_stylebox("tab_unselected", "TabContainer", tab_unsel)

	var tab_hov := tab_unsel.duplicate()
	tab_hov.bg_color = Color(0.20, 0.12, 0.15, 0.98)
	tab_hov.border_color = COL_GOLD_DIM
	th.set_stylebox("tab_hovered", "TabContainer", tab_hov)

	th.set_color("font_selected_color", "TabContainer", COL_GOLD)
	th.set_color("font_unselected_color", "TabContainer", COL_MUTED)
	th.set_color("font_hovered_color", "TabContainer", COL_IVORY)
	th.set_font_size("font_size", "TabContainer", 15)

	# LineEdit — warm velvet input with brass focus ring
	var le_norm := StyleBoxFlat.new()
	le_norm.bg_color = Color(0.10, 0.06, 0.08, 0.96)
	le_norm.border_color = COL_GOLD_DIM
	le_norm.set_border_width_all(2)
	le_norm.set_corner_radius_all(10)
	le_norm.content_margin_left = 12
	le_norm.content_margin_right = 12
	le_norm.content_margin_top = 6
	le_norm.content_margin_bottom = 6
	th.set_stylebox("normal", "LineEdit", le_norm)

	var le_focus := le_norm.duplicate()
	le_focus.border_color = COL_GOLD
	le_focus.shadow_color = Color(0.97, 0.80, 0.36, 0.22)
	le_focus.shadow_size = 5
	th.set_stylebox("focus", "LineEdit", le_focus)
	th.set_color("font_color", "LineEdit", COL_IVORY)
	th.set_color("font_placeholder_color", "LineEdit", Color(0.65, 0.56, 0.48, 0.8))
	th.set_color("caret_color", "LineEdit", COL_GOLD)
	th.set_font_size("font_size", "LineEdit", 16)

	# CheckButton — warm velvet pill
	var cb_norm := StyleBoxFlat.new()
	cb_norm.bg_color = Color(0.16, 0.10, 0.13, 0.94)
	cb_norm.border_color = Color(0.46, 0.35, 0.22, 0.72)
	cb_norm.set_border_width_all(1)
	cb_norm.set_corner_radius_all(10)
	cb_norm.content_margin_left = 12
	cb_norm.content_margin_right = 12
	cb_norm.content_margin_top = 8
	cb_norm.content_margin_bottom = 8
	th.set_stylebox("normal", "CheckButton", cb_norm)
	th.set_stylebox("hover", "CheckButton", cb_norm)
	th.set_stylebox("pressed", "CheckButton", cb_norm)
	th.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	th.set_color("font_color", "CheckButton", COL_IVORY)
	th.set_color("font_pressed_color", "CheckButton", COL_GOLD)
	th.set_color("font_hover_color", "CheckButton", COL_GOLD)
	th.set_font_size("font_size", "CheckButton", 16)

	# ScrollBars — thin mahogany track & antique-brass grabber
	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.08, 0.05, 0.06, 0.65)
	sb_track.set_corner_radius_all(4)
	sb_track.content_margin_left = 4
	sb_track.content_margin_right = 4
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = COL_GOLD_DIM
	sb_grab.set_corner_radius_all(4)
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
	sep.color = Color(0.70, 0.54, 0.25, 0.55)
	sep.thickness = 1
	th.set_stylebox("separator", "HSeparator", sep)

	# TooltipPanel — velvet & gold
	var tt := StyleBoxFlat.new()
	tt.bg_color = Color(0.11, 0.07, 0.09, 0.98)
	tt.border_color = COL_GOLD
	tt.set_border_width_all(2)
	tt.set_corner_radius_all(8)
	tt.content_margin_left = 10
	tt.content_margin_right = 10
	tt.content_margin_top = 6
	tt.content_margin_bottom = 6
	th.set_stylebox("panel", "TooltipPanel", tt)
	th.set_color("font_color", "TooltipLabel", COL_IVORY)

	return th

static func panel_box(bg: Color = COL_PANEL_DARK, border: Color = COL_PANEL_BORDER, radius: int = 14, border_w: int = 2, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_top = border_w + 1
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = Color(0.02, 0.0, 0.01, 0.52)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb

static func style_button(btn: Button, bg: Color, font_size: int = 17, radius: int = 12, border_col: Color = Color(0, 0, 0, 0)) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = bg
	norm.border_width_top = 2
	norm.border_width_left = 2
	norm.border_width_right = 2
	norm.border_width_bottom = 4
	norm.border_color = border_col if border_col.a > 0.01 else bg.lightened(0.18).lerp(COL_GOLD_DIM, 0.45)
	norm.set_corner_radius_all(radius)
	norm.content_margin_left = 14
	norm.content_margin_right = 14
	norm.content_margin_top = 7
	norm.content_margin_bottom = 9
	norm.shadow_color = Color(0.02, 0.0, 0.01, 0.46)
	norm.shadow_size = 5
	norm.shadow_offset = Vector2(0, 3)

	var hov := norm.duplicate()
	hov.bg_color = bg.lightened(0.12)
	hov.border_color = norm.border_color.lightened(0.18)

	var prs := norm.duplicate()
	prs.bg_color = bg.darkened(0.14)
	prs.border_width_bottom = 1
	prs.content_margin_top = 9
	prs.content_margin_bottom = 7

	var dis := norm.duplicate()
	dis.bg_color = Color(0.14, 0.09, 0.11, 0.72)
	dis.border_color = Color(0.30, 0.22, 0.18, 0.55)

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COL_IVORY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", COL_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.47, 0.42))
	btn.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.03, 0.92))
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
	ls.shadow_color = Color(0, 0, 0, 0.48)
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
