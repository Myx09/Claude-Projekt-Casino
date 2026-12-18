class_name CharacterFrames
extends RefCounted
## Erzeugt aus den zugeschnittenen Sprite-Sheets (9 Frames pro Figur) SpriteFrames-Animationen.
## Frames: 0-1 Idle, 2-5 Gehen, 6-8 Jubeln (Spieler) bzw. Austeilen 2-5 / Geste 6-8 (Dealer).

const SHEETS := ["player1", "player2", "player3", "player4", "dealer"]
const DEALER := 4

static var _cache: Dictionary = {}


static func sheet(index: int) -> Texture2D:
	return load("res://assets/sprites/characters/%s.png" % SHEETS[index])


static func frame(index: int, f: int) -> AtlasTexture:
	var tex := sheet(index)
	var w := tex.get_width() / 9
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = Rect2(f * w, 0, w, tex.get_height())
	return a


static func build(index: int) -> SpriteFrames:
	if _cache.has(index):
		return _cache[index]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var anims := {
		"idle": [[0, 1], 2.2, true],
		"walk": [[2, 3, 4, 5], 8.0, true],
		"cheer": [[6, 7, 8, 7], 6.0, true],
		"deal": [[2, 3, 4, 5], 7.0, false],
		"gesture": [[6, 7, 8], 4.0, false],
	}
	for anim: String in anims:
		var spec: Array = anims[anim]
		sf.add_animation(anim)
		sf.set_animation_speed(anim, spec[1])
		sf.set_animation_loop(anim, spec[2])
		for f: int in spec[0]:
			sf.add_frame(anim, frame(index, f))
	_cache[index] = sf
	return sf
