extends Node
## Autoload "Audio": Hintergrundmusik mit Ueberblendung und ein Pool von Soundeffekt-Playern.
## Alle Klaenge werden einmalig vorgeladen, damit beim Spielen nichts nachgeladen werden muss.

const SFX_NAMES := ["ui_click", "ui_move", "chip_place", "chip_stack", "card_deal", "card_flip",
	"wheel_spin", "ball_drop", "win", "big_win", "lose", "push", "footstep", "interact", "error",
	"coin", "reel_stop", "reel_spin", "cash_out", "shuffle", "whoosh"]
const POOL_SIZE := 10

var _sfx: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current_track := ""
var _music_bus: int
var _sfx_bus: int


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_bus = _ensure_bus("Music")
	_sfx_bus = _ensure_bus("SFX")
	for n: String in SFX_NAMES:
		_sfx[n] = load("res://assets/audio/sfx/%s.ogg" % n)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music_a = _make_music_player()
	_music_b = _make_music_player()
	Game.settings_changed.connect(apply_volumes)
	apply_volumes()


func _ensure_bus(bus_name: String) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")
	return idx


func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80
	add_child(p)
	return p


func apply_volumes() -> void:
	var s := Game.settings
	AudioServer.set_bus_mute(_music_bus, not s.music_enabled or s.music_volume <= 0.01)
	AudioServer.set_bus_volume_db(_music_bus, linear_to_db(maxf(s.music_volume, 0.001)))
	AudioServer.set_bus_mute(_sfx_bus, not s.sfx_enabled or s.sfx_volume <= 0.01)
	AudioServer.set_bus_volume_db(_sfx_bus, linear_to_db(maxf(s.sfx_volume, 0.001)))


func play(sfx_name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _sfx.get(sfx_name)
	if stream == null or not Game.settings.sfx_enabled:
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


func play_varied(sfx_name: String, volume_db: float = 0.0) -> void:
	play(sfx_name, randf_range(0.92, 1.08), volume_db)


## Spielt einen Musiktitel (menu / casino / gameover) mit weicher Ueberblendung.
func play_music(track: String, fade: float = 1.2) -> void:
	if track == _current_track:
		return
	_current_track = track
	var stream: AudioStreamOggVorbis = load("res://assets/audio/music/music_%s.ogg" % track)
	stream.loop = true
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	_music_a.stream = stream
	_music_a.volume_db = -40
	_music_a.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_music_a, "volume_db", 0.0, fade)
	tw.tween_property(_music_b, "volume_db", -60.0, fade)
	tw.chain().tween_callback(_music_b.stop)
