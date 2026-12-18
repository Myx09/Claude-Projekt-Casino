class_name CasinoWorld
extends Node2D
## Baut die Casino-Map (2560 x 1600 px) aus Code auf: Boden-Shader, Waende, Tische mit Dealern,
## Automaten, Bar, Kasse, Lounge, Brunnen, Leuchtreklamen, Lichter und spazierende Gaeste.

const MAP := Vector2(2560, 1600)
const SPAWN := Vector2(1280, 1460)

var player: Player
var entities: Node2D
var stations: Array[TableStation] = []
var _solid: StaticBody2D
var _decor: Node2D
var _lights: Node2D


func _ready() -> void:
	_build_floor()
	_decor = Node2D.new()
	add_child(_decor)
	_solid = StaticBody2D.new()
	_solid.collision_layer = 1
	_solid.collision_mask = 0
	add_child(_solid)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	_build_walls()
	_build_tables()
	_build_furniture()
	_lights = Node2D.new()
	add_child(_lights)
	_build_lights()
	add_child(entities)
	_spawn_player()
	_spawn_guests()


# ------------------------------------------------------------ Boden
func _build_floor() -> void:
	var carpet := ColorRect.new()
	carpet.size = MAP
	var cm := ShaderMaterial.new()
	cm.shader = load("res://src/world/shaders/carpet.gdshader")
	carpet.material = cm
	carpet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(carpet)
	var marble_mat := ShaderMaterial.new()
	marble_mat.shader = load("res://src/world/shaders/marble.gdshader")
	for r: Rect2 in [Rect2(40, 700, 2480, 140), Rect2(1200, 90, 160, 1510)]:
		var m := ColorRect.new()
		m.position = r.position
		m.size = r.size
		m.material = marble_mat
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(m)
	var plaza := Polygon2D.new()
	plaza.polygon = Decor.ellipse(Vector2(1280, 770), 230, 230, 0, TAU, 64)
	plaza.material = marble_mat
	add_child(plaza)
	var trim := Trim.new()
	add_child(trim)


## Goldkanten der Laufwege und roter Eingangsteppich.
class Trim extends Node2D:
	func _draw() -> void:
		var g := Color("c9963c")
		draw_rect(Rect2(40, 700, 2480, 140), g, false, 3.0)
		draw_rect(Rect2(1200, 90, 160, 1510), g, false, 3.0)
		draw_arc(Vector2(1280, 770), 230, 0, TAU, 96, g, 4.0, true)
		draw_rect(Rect2(1225, 1180, 110, 420), Color("8a1428"))
		draw_rect(Rect2(1225, 1180, 110, 420), Color("e0b04a"), false, 3.0)
		for y in range(1200, 1600, 60):
			draw_colored_polygon(PackedVector2Array([Vector2(1280, y), Vector2(1300, y + 20), Vector2(1280, y + 40), Vector2(1260, y + 20)]), Color("e0b04a", 0.6))


# ------------------------------------------------------------ Waende
func _build_walls() -> void:
	var walls := WallGfx.new()
	_decor.add_child(walls)
	_box(Rect2(0, 0, MAP.x, 90))
	_box(Rect2(0, 0, 40, MAP.y))
	_box(Rect2(MAP.x - 40, 0, 40, MAP.y))
	_box(Rect2(0, MAP.y - 40, 1180, 40))
	_box(Rect2(1380, MAP.y - 40, MAP.x - 1380, 40))
	_box(Rect2(1180, MAP.y + 30, 200, 20))   # Eingang: unsichtbare Tuer, man bleibt im Casino


class WallGfx extends Node2D:
	func _draw() -> void:
		var wall := Color("2a1220")
		var paper := Color("4a1a2c")
		var gold := Color("e0b04a")
		draw_rect(Rect2(0, 0, 2560, 90), wall)
		var x := 0.0
		while x < 2560:
			draw_rect(Rect2(x + 6, 10, 52, 66), paper)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 32, 22), Vector2(x + 44, 43), Vector2(x + 32, 64), Vector2(x + 20, 43)]), Color(gold, 0.35))
			x += 64
		draw_rect(Rect2(0, 82, 2560, 8), gold)
		draw_rect(Rect2(0, 0, 40, 1600), wall)
		draw_rect(Rect2(2520, 0, 40, 1600), wall)
		draw_rect(Rect2(34, 90, 6, 1510), gold)
		draw_rect(Rect2(2520, 90, 6, 1510), gold)
		draw_rect(Rect2(0, 1560, 1180, 40), wall)
		draw_rect(Rect2(1380, 1560, 1180, 40), wall)
		draw_rect(Rect2(0, 1556, 1180, 6), gold)
		draw_rect(Rect2(1380, 1556, 1180, 6), gold)
		# Eingangstuer (Glas, golden gerahmt)
		draw_rect(Rect2(1180, 1572, 200, 28), Color(0.6, 0.85, 0.95, 0.5))
		draw_rect(Rect2(1180, 1572, 200, 28), gold, false, 3.0)
		draw_line(Vector2(1280, 1572), Vector2(1280, 1600), gold, 3.0)


func _box(r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	cs.shape = s
	cs.position = r.get_center()
	_solid.add_child(cs)


func _circle(c: Vector2, radius: float) -> void:
	var cs := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = radius
	cs.shape = s
	cs.position = c
	_solid.add_child(cs)


# ------------------------------------------------------------ Tische
func _build_tables() -> void:
	for p: Vector2 in [Vector2(520, 400), Vector2(520, 1150)]:
		var t := Decor.RouletteTableGfx.new()
		t.position = p
		_decor.add_child(t)
		_box(Rect2(p - Vector2(200, 90), Vector2(400, 180)))
		_add_dealer(p + Vector2(-108, -122), 0.0)
		_add_station("roulette", "Roulette", p, Rect2(-200, 92, 400, 70))
	for p: Vector2 in [Vector2(2040, 400), Vector2(2040, 1150)]:
		var t := Decor.BlackjackTableGfx.new()
		t.position = p
		_decor.add_child(t)
		_box(Rect2(p + Vector2(-190, -95), Vector2(380, 120)))
		_box(Rect2(p + Vector2(-130, 25), Vector2(260, 60)))
		_add_dealer(p + Vector2(0, -124), 0.0)
		_add_station("blackjack", "Blackjack", p, Rect2(-190, 92, 380, 70))
	var slots := Decor.SlotRowGfx.new()
	slots.count = 7
	slots.position = Vector2(965, 100)
	_decor.add_child(slots)
	_box(Rect2(965, 90, 630, 108))
	_add_station("slots", "Spielautomaten", Vector2(965, 100), Rect2(0, 100, 630, 70))
	var cashier := Decor.CashierGfx.new()
	cashier.position = Vector2(110, 1400)
	_decor.add_child(cashier)
	_box(Rect2(110, 1400, 260, 160))
	_add_dealer(Vector2(240, 1500), PI)
	_add_station("cashier", "Kasse – Run beenden", Vector2(110, 1400), Rect2(0, -76, 260, 70))


func _add_dealer(pos: Vector2, facing: float) -> void:
	var d := Npc.new(Npc.Role.DEALER, CharacterFrames.DEALER, facing)
	d.position = pos
	entities.add_child(d)


func _add_station(kind: String, title: String, pos: Vector2, zone: Rect2) -> void:
	var s := TableStation.new(kind, title, zone)
	s.position = pos
	_decor.add_child(s)
	stations.append(s)


# ------------------------------------------------------------ Einrichtung
func _build_furniture() -> void:
	var fountain := Decor.FountainGfx.new()
	fountain.position = Vector2(1280, 770)
	_decor.add_child(fountain)
	_circle(Vector2(1280, 770), 126)
	var bar := Decor.BarGfx.new()
	bar.position = Vector2(2180, 1380)
	_decor.add_child(bar)
	_box(Rect2(2180, 1380, 300, 70))
	_add_dealer(Vector2(2330, 1352), 0.0)   # Barkeeper hinter der Theke, Blick zu den Hockern
	for p: Vector2 in [Vector2(640, 1430), Vector2(1700, 1430)]:
		var s := Decor.SofaGfx.new()
		s.position = p
		_decor.add_child(s)
		_box(Rect2(p, Vector2(180, 80)))
	for p: Vector2 in [Vector2(90, 150), Vector2(2470, 150), Vector2(90, 640), Vector2(2470, 640), Vector2(90, 900),
			Vector2(2470, 900), Vector2(1120, 1500), Vector2(1440, 1500), Vector2(900, 1430), Vector2(1960, 1430)]:
		var pl := Decor.PlantGfx.new()
		pl.position = p
		_decor.add_child(pl)
		_circle(p, 26)
	for p: Vector2 in [Vector2(900, 560), Vector2(1660, 560), Vector2(900, 990), Vector2(1660, 990)]:
		var c := Decor.ColumnGfx.new()
		c.position = p
		_decor.add_child(c)
		_circle(p, 34)
	var signs := [["ROULETTE", Color("ff4f9a"), Vector2(520, 45), 320.0], ["SLOTS", Color("ffcc33"), Vector2(1280, 45), 240.0],
		["BLACKJACK", Color("38d6ff"), Vector2(2040, 45), 340.0], ["KASSE", Color("7dff8a"), Vector2(240, 1300), 200.0],
		["BAR", Color("c38bff"), Vector2(2330, 1300), 160.0]]
	for s: Array in signs:
		var n := Decor.NeonSign.new(s[0], s[1], s[3])
		n.position = s[2]
		_decor.add_child(n)
	# Lauflichter entlang der Laufwege
	for seg: Array in [[Vector2(50, 708), Vector2(1040, 708)], [Vector2(1520, 708), Vector2(2510, 708)],
			[Vector2(50, 832), Vector2(1040, 832)], [Vector2(1520, 832), Vector2(2510, 832)],
			[Vector2(1208, 1010), Vector2(1208, 1590)], [Vector2(1352, 1010), Vector2(1352, 1590)],
			[Vector2(1208, 100), Vector2(1208, 530)], [Vector2(1352, 100), Vector2(1352, 530)]]:
		_decor.add_child(Decor.MarqueeStrip.new(seg[0], seg[1]))


func _build_lights() -> void:
	var warm := Color(1.0, 0.8, 0.45, 0.22)
	for p: Vector2 in [Vector2(520, 400), Vector2(520, 1150), Vector2(2040, 400), Vector2(2040, 1150)]:
		_lights.add_child(Decor.light_pool(p, 330, warm))
	_lights.add_child(Decor.light_pool(Vector2(1280, 770), 300, Color(0.4, 0.85, 1.0, 0.18)))
	_lights.add_child(Decor.light_pool(Vector2(1280, 180), 380, Color(1.0, 0.75, 0.3, 0.16)))
	for p: Vector2 in [Vector2(900, 560), Vector2(1660, 560), Vector2(900, 990), Vector2(1660, 990)]:
		_lights.add_child(Decor.light_pool(p, 170, Color(1.0, 0.9, 0.6, 0.2)))
	_lights.add_child(Decor.light_pool(Vector2(2330, 1420), 240, Color(0.8, 0.5, 1.0, 0.16)))
	_lights.add_child(Decor.light_pool(Vector2(240, 1430), 240, Color(0.5, 1.0, 0.6, 0.14)))


# ------------------------------------------------------------ Figuren
func _spawn_player() -> void:
	player = Player.new(Game.session.run.character)
	player.position = SPAWN
	player.camera.limit_left = 0
	player.camera.limit_top = 0
	player.camera.limit_right = int(MAP.x)
	player.camera.limit_bottom = int(MAP.y)
	entities.add_child(player)
	player.station_changed.connect(_on_station_changed)


func _on_station_changed(s: TableStation) -> void:
	for st in stations:
		st.set_highlight(st == s)
	if Main.instance.hud != null:
		Main.instance.hud.set_prompt(s)


func _spawn_guests() -> void:
	var points: Array[Vector2] = [Vector2(1050, 770), Vector2(1510, 770), Vector2(1280, 1100), Vector2(1280, 470),
		Vector2(760, 770), Vector2(1800, 770), Vector2(300, 770), Vector2(2250, 770), Vector2(1100, 300),
		Vector2(1460, 300), Vector2(800, 1250), Vector2(1760, 1250), Vector2(2260, 1500), Vector2(2380, 1500),
		Vector2(520, 580), Vector2(2040, 580), Vector2(520, 960), Vector2(2040, 960)]
	var others: Array[int] = []
	for i in 4:
		if i != Game.session.run.character:
			others.append(i)
	for k in 4:
		var g := Npc.new(Npc.Role.GUEST, others[k % others.size()])
		g.waypoints = points
		g.position = points[(k * 5) % points.size()]
		g.modulate = Color(0.95, 0.95, 0.95)
		entities.add_child(g)
