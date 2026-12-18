extends SceneTree
## Erzeugt die adaptiven Android-Icons aus dem App-Icon (OWN-Chip).
##   godot --headless --path . --script res://scripts/build/make_icons.gd


func _init() -> void:
	var icon := Image.load_from_file(ProjectSettings.globalize_path("res://assets/ui/icon.png"))
	icon.convert(Image.FORMAT_RGBA8)
	var fg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	fg.fill(Color(0, 0, 0, 0))
	var small := icon.duplicate()
	small.resize(250, 250, Image.INTERPOLATE_LANCZOS)
	fg.blend_rect(small, Rect2i(0, 0, 250, 250), Vector2i(91, 91))
	fg.save_png(ProjectSettings.globalize_path("res://assets/ui/icon_adaptive_fg.png"))
	var bg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	for y in 432:
		for x in 432:
			var d := Vector2(x - 216, y - 216).length() / 305.0
			bg.set_pixel(x, y, Color("12754b").lerp(Color("06301d"), clampf(d, 0, 1)))
	bg.save_png(ProjectSettings.globalize_path("res://assets/ui/icon_adaptive_bg.png"))
	print("Icons erzeugt")
	quit()
