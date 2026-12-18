class_name UiTheme
extends RefCounted
## Einheitliches Casino-Design: Farben, Schriften und das globale Godot-Theme.

const GOLD := Color("e9b949")
const GOLD_LIGHT := Color("f8dc8a")
const GOLD_DARK := Color("9c7426")
const CREAM := Color("fbf3df")
const FELT := Color("0f6b45")
const FELT_DARK := Color("0a4630")
const PANEL := Color(0.035, 0.11, 0.08, 0.95)
const BURGUNDY := Color("7a1428")
const BURGUNDY_DARK := Color("4a0b18")
const RED := Color("c62833")
const BLACK := Color("1b1b22")
const WIN := Color("6ee38f")
const LOSE := Color("ff6b6b")
const MUTED := Color(0.85, 0.85, 0.8, 0.7)

static var title_font: Font
static var body_font: Font
static var _theme: Theme


static func fonts() -> void:
	if title_font != null:
		return
	title_font = load("res://assets/fonts/Cinzel.ttf")
	var fv := FontVariation.new()
	fv.base_font = load("res://assets/fonts/Nunito.ttf")
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	body_font = fv
	var tv := FontVariation.new()
	tv.base_font = title_font
	tv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	title_font = tv


static func box(bg: Color, border: Color = GOLD, width: int = 2, radius: int = 12, shadow: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.anti_aliasing = true
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, 3)
	return s


static func build() -> Theme:
	if _theme != null:
		return _theme
	fonts()
	var t := Theme.new()
	t.default_font = body_font
	t.default_font_size = 22
	# Buttons: Fokus ist deutlich sichtbar (wichtig fuer DPad-/Gamepad-Bedienung)
	t.set_stylebox("normal", "Button", box(BURGUNDY, GOLD_DARK, 2, 12, 4))
	t.set_stylebox("hover", "Button", box(BURGUNDY.lightened(0.12), GOLD, 2, 12, 4))
	t.set_stylebox("pressed", "Button", box(BURGUNDY_DARK, GOLD, 2, 12, 2))
	t.set_stylebox("disabled", "Button", box(Color(0.22, 0.22, 0.22, 0.9), Color(0.4, 0.4, 0.4), 2, 12, 0))
	var focus := box(Color(0, 0, 0, 0), GOLD_LIGHT, 4, 14)
	focus.expand_margin_left = 3
	focus.expand_margin_right = 3
	focus.expand_margin_top = 3
	focus.expand_margin_bottom = 3
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", GOLD_LIGHT)
	t.set_color("font_focus_color", "Button", GOLD_LIGHT)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.6, 0.6))
	t.set_font_size("font_size", "Button", 24)
	t.set_constant("h_separation", "Button", 10)
	# Panels
	t.set_stylebox("panel", "PanelContainer", box(PANEL, GOLD, 3, 18, 10))
	t.set_stylebox("panel", "Panel", box(PANEL, GOLD, 3, 18, 10))
	# Labels
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.6))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_color("default_color", "RichTextLabel", CREAM)
	t.set_font("normal_font", "RichTextLabel", body_font)
	t.set_font("bold_font", "RichTextLabel", title_font)
	t.set_font_size("normal_font_size", "RichTextLabel", 21)
	t.set_font_size("bold_font_size", "RichTextLabel", 22)
	# Eingabefeld
	t.set_stylebox("normal", "LineEdit", box(Color(0.02, 0.06, 0.04), GOLD_DARK, 2, 10))
	t.set_stylebox("focus", "LineEdit", box(Color(0.02, 0.06, 0.04), GOLD_LIGHT, 3, 10))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("caret_color", "LineEdit", GOLD_LIGHT)
	t.set_font_size("font_size", "LineEdit", 28)
	# Schieberegler
	var slider_bg := box(Color(0.02, 0.06, 0.04), GOLD_DARK, 1, 6)
	slider_bg.content_margin_top = 4
	slider_bg.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", slider_bg)
	t.set_stylebox("grabber_area", "HSlider", box(GOLD_DARK, GOLD_DARK, 1, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, GOLD, 1, 6))
	var sfocus := box(Color(0, 0, 0, 0), GOLD_LIGHT, 3, 8)
	t.set_stylebox("focus", "HSlider", sfocus)
	t.set_stylebox("focus", "CheckButton", focus)
	t.set_stylebox("focus", "OptionButton", focus)
	t.set_color("font_color", "CheckButton", CREAM)
	t.set_font_size("font_size", "CheckButton", 22)
	t.set_stylebox("normal", "OptionButton", box(BURGUNDY, GOLD_DARK, 2, 12, 2))
	t.set_stylebox("hover", "OptionButton", box(BURGUNDY.lightened(0.12), GOLD, 2, 12, 2))
	t.set_stylebox("pressed", "OptionButton", box(BURGUNDY_DARK, GOLD, 2, 12, 2))
	t.set_stylebox("panel", "PopupMenu", box(PANEL, GOLD, 2, 10))
	t.set_stylebox("hover", "PopupMenu", box(BURGUNDY, GOLD, 1, 6))
	t.set_color("font_color", "PopupMenu", CREAM)
	t.set_font_size("font_size", "PopupMenu", 22)
	# Scrollleisten
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("grabber", "VScrollBar", box(GOLD_DARK, GOLD_DARK, 0, 6))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(GOLD, GOLD, 0, 6))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(GOLD_LIGHT, GOLD_LIGHT, 0, 6))
	t.set_stylebox("panel", "TooltipPanel", box(PANEL, GOLD, 1, 8))
	_theme = t
	return t
