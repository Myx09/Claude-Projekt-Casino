class_name UiKit
extends RefCounted
## Fabrikmethoden fuer wiederkehrende UI-Bausteine (einheitlicher Stil ueberall).


static func label(text: String, size: int = 22, color: Color = UiTheme.CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l


static func title(text: String, size: int = 52) -> Label:
	UiTheme.fonts()
	var l := label(text, size, UiTheme.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", UiTheme.title_font)
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.02))
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l


static func button(text: String, callback: Callable = Callable(), min_width: int = 0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 54)
	b.focus_mode = Control.FOCUS_ALL
	if callback.is_valid():
		b.pressed.connect(callback)
	b.pressed.connect(func() -> void: Audio.play("ui_click"))
	b.focus_entered.connect(func() -> void: if b.is_visible_in_tree(): Audio.play("ui_move", 1.0, -10.0))
	return b


static func panel(min_size: Vector2 = Vector2.ZERO) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	return p


static func vbox(sep: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func margin(m: int) -> MarginContainer:
	var c := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		c.add_theme_constant_override("margin_" + side, m)
	return c


static func dim_background(alpha: float = 0.6) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0, 0.02, 0.01, alpha)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


static func centered(child: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(child)
	return c


## Verbindet die Fokus-Nachbarn einer Liste vertikal (inkl. Umlauf), fuer DPad-Bedienung.
static func chain_focus(controls: Array) -> void:
	var list: Array[Control] = []
	for c: Variant in controls:
		if c is Control and (c as Control).focus_mode != Control.FOCUS_NONE:
			list.append(c)
	for i in list.size():
		var prev := list[(i - 1 + list.size()) % list.size()]
		var next := list[(i + 1) % list.size()]
		list[i].focus_neighbor_top = list[i].get_path_to(prev)
		list[i].focus_neighbor_bottom = list[i].get_path_to(next)
		list[i].focus_previous = list[i].get_path_to(prev)
		list[i].focus_next = list[i].get_path_to(next)


static func chip_texture(value_name: String) -> Texture2D:
	return load("res://assets/sprites/chips/chip_%s.png" % value_name)
