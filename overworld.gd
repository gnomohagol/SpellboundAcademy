extends Control
# Mapa cenital caminable de una región de la aventura (estilo juegos antiguos).
# El aprendiz recorre un mapa de casillas con flechas/WASD o tocando el suelo.
# Las 5 paradas de cada región (0 = personaje, 1-3 = lugares, 4 = enemigo) llaman
# a adventure.arrive(), así que misiones, cofres, quizzes y combate no cambian.
# Arte provisional dibujado por código: se puede sustituir por texturas después.

const TILE = 64
const ORIGIN = Vector2(4, 22)
const COLS = 26
const ROWS = 14
const SPEED = 270.0
const HUB = 5
const HELP = "Move: arrows / WASD or tap the ground  ·  Space: interact"
const Terrain = preload("res://terrain.gd")
const REACH = 14.0
# Leyenda: # árbol · . hierba · , camino · ~ agua · = puente/muelle · f flores · r roca
# H cabaña · O roble hueco · c cueva · 0-4 paradas (sobre camino).
const SOLID = "#rOHc~"
const MAPS = {
	0: {
		"rows": [
			"##########################",
			"##########################",
			"##...#.....~~~..........##",
			"##.Hf..#.#.~~~.#.O.#....##",
			"##..0,,....~3~#..2...#..##",
			"##.f..,f..f~=~.r.,f.....##",
			"##f.#.,,,,,===,,,,,,,f#.##",
			"##..f.....,~~~......,...##",
			"##f#.f.#r.1~~~.f#...,,4c##",
			"##..5#r.##.~~~.#..#r....##",
			"###.f......~~~....f..#..##",
			"##########################",
			"##########################",
			"##########################",
		],
	},
	1: {"rows": [
		"##########################",
		"##########################",
		"###f#..###.~~.##.f.#f...##",
		"###.##.#...~~#.#f.f.#f####",
		"##fff.ff1.f~~.3.f..#ff..##",
		"##.f....,ff~~.,ff.f..f4.##",
		"##.,,,,,,,,==,,,,,,,,,,f##",
		"##f.,...ff,~~ff#.,f..f..##",
		"##..0.f...,~~..f.2ff...f##",
		"###ff.#ff#5~~.###.ff#f#f##",
		"##f#.##.##.~~f###.#f#..###",
		"##########################",
		"##########################",
		"##########################",
	]},
	2: {"rows": [
		"##########################",
		"##########################",
		"##ff.#f##.##~~..#f#.#.####",
		"###.#f#.#..#~~#.#ffff##f##",
		"##f..f...5.f~~f2.ff...f.##",
		"##f.0.ff.,f.~~.,f#fff...##",
		"##f.,f..f,.f~~.,.f.f.f4.##",
		"##f,,,,,,,,,==,,,,,,,,,f##",
		"##..f#..,...~~f.f.,.....##",
		"##.f.#ff1#..~~f#..3.##f###",
		"##.....##f##~~##...###f.##",
		"##########################",
		"##########################",
		"##########################",
	]},
	3: {"rows": [
		"##########################",
		"##########################",
		"####.#f#.f~~f.f.#.##.f#.##",
		"##f##.f.##~~.f#ff..#f.####",
		"##.....1ff~~f.fff.3.f...##",
		"##ff.#.,.f~~f.f.ff,f....##",
		"##.,,,,,,,==,,,,,,,,,,,.##",
		"##f0....,f~~f,f.ff.#ff,.##",
		"##......,.~~.,..f...f.4.##",
		"###.f..#5#~~#2##..#f######",
		"##f.####f.~~####f.#ff.#.##",
		"##########################",
		"##########################",
		"##########################",
	]},
	4: {"rows": [
		"##########################",
		"##########################",
		"##..##..#ff#~~.#.##ff##f##",
		"##fff.f..###~~..#.##.#..##",
		"##..f..1....~~2.f..f....##",
		"##..ff.,...f~~,f.#ff.f4f##",
		"##.,,,,,,,,,==,,,,,,,,,.##",
		"##..,f..f#f,~~...,f.....##",
		"##.f0.f.f.f,~~...,ff.fff##",
		"##f##f.ff##5~~f#f3..#.f###",
		"##..f#f.ff#.~~#.###.#.#.##",
		"##########################",
		"##########################",
		"##########################",
	]},
	5: {"rows": [
		"##########################",
		"##########################",
		"##ff#ff#.#~~######.#.f#.##",
		"#######.##~~.#.#.f.#f.####",
		"##...f.1..~~..#.f.3f.#..##",
		"##.5.f.,ff~~.f.fff,f..ff##",
		"##.,,,,,,,==,,,,,,,,,,,f##",
		"##.,f.ffff~~.,..fff..f,.##",
		"##.0.fff..~~f2.fffff.f,.##",
		"##ff.#f.#.~~##ff#ff##f4###",
		"###f#..f#.~~f##.f#f#ff#.##",
		"##########################",
		"##########################",
		"##########################",
	]},
}

class Layer extends Node2D:
	var painter = Callable()
	var animated = false
	func _draw():
		if painter.is_valid():
			painter.call(self)

var a
var g
var z = 0
var grid = []
var stop_tiles = {}
var astar = AStarGrid2D.new()
var pos = Vector2.ZERO
var path = []
var armed = {}
var destination = -1
var hint: Label
var clock = 0.0
var facing = 1.0
var heading = Vector2.DOWN
var stride = 0.0
var target_step = Vector2.INF
var speed = SPEED
var moving_now = false
var stops = []
var props
var hero_holder
var hero
var pet_holder
var pet_pos = Vector2.ZERO
var names = []
var markers

static func has_map(zone):
	return MAPS.has(zone)

func load_map(zone):
	z = zone
	grid = MAPS[zone].rows
	stop_tiles.clear()
	for r in ROWS:
		for c in COLS:
			var ch = grid[r][c]
			if ch in "012345":
				stop_tiles[int(ch)] = Vector2i(c, r)
	astar.region = Rect2i(0, 0, COLS, ROWS)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for r in ROWS:
		for c in COLS:
			if is_solid(Vector2i(c, r)):
				astar.set_point_solid(Vector2i(c, r))

func is_solid(tile):
	if tile.x < 0 or tile.y < 0 or tile.x >= COLS or tile.y >= ROWS: return true
	return grid[tile.y][tile.x] in SOLID

func tile_center(tile):
	return ORIGIN + (Vector2(tile) + Vector2(.5, .5)) * TILE

func world_to_tile(p):
	var t = (p - ORIGIN) / TILE
	return Vector2i(floori(t.x), floori(t.y))

func free_at(p):
	for o in [Vector2(-15, -9), Vector2(15, -9), Vector2(-15, 5), Vector2(15, 5)]:
		if is_solid(world_to_tile(p + o)): return false
	return true

func setup(adventure, zone, start_stop):
	a = adventure
	g = a.g
	load_map(zone)
	if OS.get_environment("SPELL_TEST") == "1": speed = SPEED * 4
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	pos = tile_center(stop_tiles[start_stop])
	for i in stop_tiles:
		armed[i] = i != start_stop
	props = Node2D.new()
	props.y_sort_enabled = true
	add_child(props)
	build_props()
	hero_holder = Node2D.new()
	hero_holder.position = pos
	props.add_child(hero_holder)
	var shadow = Layer.new()
	shadow.painter = draw_shadow
	hero_holder.add_child(shadow)
	hero = preload("res://walker.gd").new()
	hero_holder.add_child(hero)
	hero.model = g.menu.appearance(g.profile)
	hero.relics = g.progress.relics(g.profile)
	hero.scale = Vector2.ONE*4
	var pet = g.progress.active_pet(g.profile)
	pet_pos = pos + Vector2(-34, 6)
	if pet != "":
		pet_holder = Node2D.new()
		pet_holder.position = pet_pos
		props.add_child(pet_holder)
		var sprite = Sprite2D.new()
		sprite.texture = g.nursery.icon(pet, g.progress.pet_stage(g.profile, pet))
		var side = max(sprite.texture.get_width(), sprite.texture.get_height())
		sprite.scale = Vector2.ONE * (64.0 / side)
		sprite.position = Vector2(0, -26)
		pet_holder.add_child(sprite)
	hint = Label.new()
	hint.text = HELP
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(336, 750 if z==HUB else 700)
	hint.size = Vector2(1000, 30)
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color("fff0b8"))
	hint.add_theme_color_override("font_outline_color", Color("1d1426"))
	hint.add_theme_constant_override("outline_size", 7)
	add_child(hint)
	markers = Layer.new()
	markers.z_index = 20
	markers.animated = true
	markers.painter = draw_markers
	add_child(markers)
	build_stops()

func draw_shadow(n):
	n.draw_set_transform(Vector2.ZERO, 0, Vector2(1, .38))
	n.draw_circle(Vector2.ZERO, 20, Color("0000004a"))

func add_prop(tile, painter, animated = false, lift = 0.0):
	var p = Layer.new()
	p.position = tile_center(tile) + Vector2(0, TILE / 2.0 - lift)
	p.painter = painter
	p.animated = animated
	props.add_child(p)
	return p

func build_props():
	for r in ROWS:
		for c in COLS:
			var t = Vector2i(c, r)
			var ch = grid[r][c]
			var seed_value = hash_tile(c, r, 1)
			if z!=0:
				if ch=="#": add_prop(t,Terrain.border.bind(z,seed_value))
				elif ch=="f" and seed_value%3==0: add_prop(t,Terrain.details.bind(z,seed_value),false,13)
				continue
			match ch:
				"#": add_prop(t, draw_tree.bind(seed_value))
				"O": add_prop(t, draw_oak)
				"H": add_prop(t, draw_hut)
				"r": add_prop(t, draw_rock.bind(seed_value))
				"c": add_prop(t, draw_cave)
				"1": add_prop(t, draw_reeds, true)
				"3": add_prop(t, draw_lantern, true)
	if z==HUB:
		for i in 5: add_prop(stop_tiles[i],Terrain.landmark.bind(i),false,61)
		return
	if z!=0:
		for i in [1,2,3]: add_prop(stop_tiles[i],Terrain.site.bind(z,i),false,56)
		var boss = Sprite2D.new()
		boss.texture = a.f.MONSTERS
		boss.region_enabled = true
		boss.region_rect = a.f.region(a.f.MONSTERS)
		boss.position = tile_center(stop_tiles[4])-Vector2(0,59)
		boss.scale = Vector2.ONE*112/maxf(boss.region_rect.size.x,boss.region_rect.size.y)
		props.add_child(boss)
	add_prop(stop_tiles[0] + Vector2i(-1, 0), draw_ranger, true, 14)
	if z==0: add_prop(stop_tiles[4] + Vector2i(0, -1), draw_slime, true, 10)

func build_stops():
	if z==HUB:
		names = a.f.PLACES.duplicate()
	else:
		build_encounters()
	for i in names.size():
		var centre = tile_center(stop_tiles[i])
		var locked = z==HUB and i>g.progress.cleared(g.profile)
		var b = Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = names[i]
		b.position = centre - Vector2(62, 115)
		b.size = Vector2(124, 137)
		b.pressed.connect(go_to_stop.bind(i))
		add_child(b)
		stops.append(b)
		var title = Button.new()
		title.text = names[i] + ("  ·  Locked" if locked else "")
		title.focus_mode = Control.FOCUS_NONE
		title.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		title.add_theme_font_size_override("font_size",19 if locked else 21)
		title.size = Vector2(240 if z==HUB else 204,38)
		title.position = centre - Vector2(title.size.x/2,161 if z==HUB else 141)
		for state in ["normal","hover","pressed"]:
			title.add_theme_stylebox_override(state,g.box("333044" if locked else ("164c46" if state=="normal" else "85522b"),8))
		title.add_theme_color_override("font_color",Color("d4cddd" if locked else "fff0b8"))
		title.pressed.connect(go_to_stop.bind(i))
		add_child(title)

func build_encounters():
	names = [a.NPC[z]] + a.SPOTS[z] + [a.f.FOES[z], a.f.WILD[z]]
	var spider = Sprite2D.new()
	spider.texture = a.f.REALM
	spider.region_enabled = true
	spider.region_rect = a.f.WILD_RECTS[z]
	spider.scale = Vector2.ONE*.22
	spider.position = tile_center(stop_tiles[5])-Vector2(0,40)
	props.add_child(spider)
func hash_tile(x, y, k):
	return ((x * 73856093) ^ (y * 19349663) ^ (k * 83492791)) & 0xffff

# --- Movimiento -------------------------------------------------------------

func go_to_stop(i):
	if z==HUB and i>g.progress.cleared(g.profile):
		hint.text = "Defeat the "+a.f.FOES[i-1]+" to enter "+names[i]+"."
		return
	var here = stop_tiles[i]
	if world_to_tile(pos) == here and (target_step == Vector2.INF or target_step == tile_center(here)):
		trigger(i)
		return
	if not walk_to(here): return
	destination = i
	a.moving = true

func walk_to(tile):
	if is_solid(tile): return false
	# A mitad de un paso, la ruta sale de la casilla a la que ya se dirige.
	var idle = target_step == Vector2.INF
	var from = world_to_tile(pos if idle else target_step)
	var route = astar.get_id_path(from, tile)
	if route.is_empty(): return false
	stop_walking()
	queued = Vector2.ZERO
	path = Array(route).map(func(t): return tile_center(t))
	if idle and path.size() > 1 and pos.distance_to(path[0]) < .5: path.pop_front()
	return true

func stop_walking():
	# No borra target_step: el paso empezado siempre termina en el centro de su casilla.
	destination = -1
	path.clear()
	a.moving = false

# Toque de teclado pendiente y última dirección pulsada.
var queued = Vector2.ZERO
var latest = Vector2.ZERO
const MOVES = [
	[Vector2.LEFT, KEY_LEFT, KEY_A], [Vector2.RIGHT, KEY_RIGHT, KEY_D],
	[Vector2.UP, KEY_UP, KEY_W], [Vector2.DOWN, KEY_DOWN, KEY_S]]

func _unhandled_key_input(event):
	# Recuerda los toques cortos, aunque se suelten antes del siguiente fotograma.
	if not is_visible_in_tree() or not event.pressed or event.echo: return
	for move in MOVES:
		if event.physical_keycode in [move[1], move[2]]:
			queued = move[0]
			latest = move[0]

func wanted_direction():
	var wanted = []
	if queued != Vector2.ZERO: wanted.append(queued)
	for move in MOVES:
		if key_down(move[1], move[2]):
			if move[0] == latest: wanted.insert(1 if queued != Vector2.ZERO else 0, move[0])
			else: wanted.append(move[0])
	if wanted.is_empty(): return Vector2.ZERO
	# Si la preferida está bloqueada, prueba otra tecla mantenida.
	var from = world_to_tile(pos if target_step == Vector2.INF else target_step)
	for dir in wanted:
		if not is_solid(from + Vector2i(dir)): return dir
	return wanted[0]

func start_step(dir):
	for i in stop_tiles:
		if pos.distance_to(tile_center(stop_tiles[i])) > 44: armed[i] = true
	var tile = world_to_tile(pos)
	var centre = tile_center(tile)
	var off = centre - pos
	# Fuera del centro en el otro eje: primero se alinea, sin diagonales.
	if absf(off.dot(dir.orthogonal())) > .5:
		target_step = centre
		return
	if dir.x != 0: facing = signf(dir.x)
	queued = Vector2.ZERO
	if not is_solid(tile + Vector2i(dir)): target_step = tile_center(tile + Vector2i(dir))
	elif off.dot(dir) > .5: target_step = centre

func step(dir, dt):
	# Avanza por casillas: sigue la ruta o, si no hay, la dirección cardinal dir.
	# El sobrante de un paso pasa al siguiente para que no haya tirones.
	var budget = speed * dt
	while budget > 0:
		if target_step == Vector2.INF:
			if not path.is_empty(): target_step = path[0]
			elif dir != Vector2.ZERO: start_step(dir)
			if target_step == Vector2.INF: return
		var to = target_step - pos
		if absf(to.x) > 1: facing = signf(to.x)
		if to.length() > budget:
			pos += to.normalized() * budget
			return
		budget -= to.length()
		pos = target_step
		target_step = Vector2.INF
		if not path.is_empty() and path[0] == pos: path.pop_front()
		if check_stops(): return

func check_stops():
	if z==HUB: hint.text = HELP
	# Solo al llegar al centro de una casilla; en ruta, solo cuenta el final.
	for i in stop_tiles:
		var d = pos.distance_to(tile_center(stop_tiles[i]))
		if d > 44: armed[i] = true
		elif d < REACH and path.is_empty() and not (z==HUB and i==5) and (destination==i or (destination==-1 and armed[i])):
			armed[i] = false
			if z==HUB and destination==-1 and i<=g.progress.cleared(g.profile):
				hint.text = "Press Space to enter "+names[i]
				return true
			trigger(i)
			return true
	return false

func trigger(i):
	stop_walking()
	armed[i] = false
	if z==HUB and i==5: return
	queued = Vector2.ZERO
	if z==HUB:
		if i>g.progress.cleared(g.profile):
			go_to_stop(i)
			return
		a.f.last_gate = i
		a.explore(i)
	elif i==5: a.battle(true)
	else: a.arrive(i)

func save_error():
	stop_walking()
	hint.text = "Could not save. Select the destination again to retry."
	hint.add_theme_color_override("font_color",Color("ffb39e"))

func _process(dt):
	if not is_visible_in_tree(): return
	var old_pos = pos
	clock += dt
	var dir = wanted_direction()
	# El teclado cancela la ruta elegida con clic.
	if dir != Vector2.ZERO and (not path.is_empty() or a.moving): stop_walking()
	step(dir, dt)
	if not is_inside_tree(): return
	var delta = pos-old_pos
	moving_now = delta.length_squared()>.001
	if moving_now:
		heading = Vector2(signf(delta.x),0) if absf(delta.x)>absf(delta.y) else Vector2(0,signf(delta.y))
		stride += delta.length()/TILE*PI
	animate(dt)
	queue_redraw()
	markers.queue_redraw()
	for p in props.get_children():
		if p is Layer and p.animated: p.queue_redraw()

func key_down(arrow, letter):
	return Input.is_physical_key_pressed(arrow) or Input.is_physical_key_pressed(letter)

func animate(dt):
	hero_holder.position = pos
	hero.walk(heading,sin(stride) if moving_now else 0.0)
	if pet_holder:
		var want = pos + Vector2(-34 * facing, 6)
		pet_pos = pet_pos.lerp(want, clampf(dt * 4.0, 0, 1))
		pet_holder.position = pet_pos
		pet_holder.scale.x = signf(pet_pos.x - pos.x) * -1 if absf(pet_pos.x - pos.x) > 6 else pet_holder.scale.x
		pet_holder.get_child(0).position.y = -26 - (absf(sin(clock * 11.0)) * 4.0 if pet_pos.distance_to(want) > 5 else 0.0)

func _input(event):
	if not is_visible_in_tree(): return
	# Espacio, Intro o E activan la parada bajo los pies (útil al volver de un combate).
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
		for i in stop_tiles:
			if pos.distance_to(tile_center(stop_tiles[i])) < REACH * 2:
				get_viewport().set_input_as_handled()
				trigger(i)
				return

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var tile = world_to_tile(event.position)
		if walk_to(tile):
			a.moving = false
		accept_event()

# --- Dibujo del suelo -------------------------------------------------------

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color(Terrain.LAND[z]).darkened(.48))
	for r in ROWS:
		for c in COLS:
			draw_ground(c, r)

func neighbour(c, r):
	if c < 0 or r < 0 or c >= COLS or r >= ROWS: return "#"
	return grid[r][c]

func draw_ground(c, r):
	var ch = grid[r][c]
	var rect = Rect2(ORIGIN + Vector2(c, r) * TILE, Vector2(TILE, TILE))
	var h = hash_tile(c, r, 7)
	if z!=0 or ch in ",01245":
		Terrain.ground(self,z,ch,rect,h,clock)
		return
	var greens = [Color("5fa83f"), Color("68b246"), Color("579c3a")]
	var ground = greens[h % 3]
	if ch == "#" or ch == "O" or ch == "H" or ch == "c" or ch == "r":
		ground = Color("4a8a33")
	draw_rect(rect, ground)
	match ch:
		"~":
			draw_water(c, r, rect)
		"=", "3":
			if ch == "3":
				draw_water(c, r, rect)
			var across = neighbour(c - 1, r) == "~" or neighbour(c + 1, r) == "~"
			draw_rect(rect, Color("9b6a3a"))
			for k in 4:
				if across: draw_line(rect.position + Vector2(8 + k * 16, 0), rect.position + Vector2(8 + k * 16, TILE), Color("6e4724"), 3)
				else: draw_line(rect.position + Vector2(0, 8 + k * 16), rect.position + Vector2(TILE, 8 + k * 16), Color("6e4724"), 3)
			if across:
				draw_rect(Rect2(rect.position, Vector2(TILE, 7)), Color("6e4724"))
				draw_rect(Rect2(rect.position + Vector2(0, TILE - 7), Vector2(TILE, 7)), Color("6e4724"))
			else:
				draw_rect(Rect2(rect.position, Vector2(7, TILE)), Color("6e4724"))
				draw_rect(Rect2(rect.position + Vector2(TILE - 7, 0), Vector2(7, TILE)), Color("6e4724"))
		"f":
			for k in 4:
				var q = rect.position + Vector2((h >> (k * 2)) % 48 + 8, (h >> (k * 3 + 1)) % 48 + 8)
				var col = [Color("ffe27a"), Color("ff8fb0"), Color("fff4f0"), Color("b99bff")][(h + k) % 4]
				draw_circle(q, 4, col)
				draw_circle(q, 1.6, Color("e29a2c"))
		".":
			if h % 5 == 0:
				var q = rect.position + Vector2(h % 44 + 10, (h >> 4) % 44 + 10)
				draw_line(q, q + Vector2(-3, -9), Color("3d7d2a"), 2)
				draw_line(q, q + Vector2(3, -10), Color("3d7d2a"), 2)
	if ch in "012345":
		var centre = rect.position + Vector2(TILE, TILE) / 2.0
		var pulse = .5 + .5 * sin(clock * 3.0)
		draw_arc(centre, 26 + pulse * 3, 0, TAU, 32, Color(1, .9, .5, .35 + pulse * .3), 3, true)

func draw_water(c, r, rect):
	draw_rect(rect, Color("3b86c9"))
	var shift = sin(clock * 1.6 + c * .9 + r * .5) * 6.0
	for k in 2:
		var y = rect.position.y + 18 + k * 26
		draw_line(Vector2(rect.position.x + 10 + shift, y), Vector2(rect.position.x + 34 + shift, y), Color("8cc7ee"), 3)
	for side in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
		var n = neighbour(c + side[0], r + side[1])
		if n != "~" and n != "=" and n != "3":
			var e = Vector2(side[0], side[1])
			var from = rect.position + Vector2(TILE, TILE) / 2.0 + e * TILE / 2.0
			var tang = Vector2(-e.y, e.x) * TILE / 2.0
			draw_line(from - tang, from + tang, Color("e1cc8a"), 9)

# --- Dibujo de objetos (origen = base de la casilla, centro) ---------------

func draw_tree(n, s):
	Terrain.pine(n,0,0,Color("226141").lightened(s%7*.026))

func draw_oak(n):
	n.draw_set_transform(Vector2.ZERO, 0, Vector2(1, .3))
	n.draw_circle(Vector2.ZERO, 44, Color("00000040"))
	n.draw_set_transform(Vector2.ZERO)
	n.draw_rect(Rect2(-18, -48, 36, 48), Color("6b4526"))
	n.draw_circle(Vector2(0, -88), 46, Color("2a6e32"))
	n.draw_circle(Vector2(-32, -62), 32, Color("38853a"))
	n.draw_circle(Vector2(32, -62), 32, Color("38853a"))
	n.draw_circle(Vector2(-10, -98), 22, Color("4a9d48"))
	n.draw_circle(Vector2(0, -22), 11, Color("22140c"))
	n.draw_circle(Vector2(0, -22), 5 + 2 * sin(clock * 3), Color("ffd870"))

func draw_hut(n):
	n.draw_set_transform(Vector2.ZERO, 0, Vector2(1, .3))
	n.draw_circle(Vector2.ZERO, 52, Color("00000040"))
	n.draw_set_transform(Vector2.ZERO)
	n.draw_rect(Rect2(-44, -58, 88, 58), Color("e2cfa0"))
	n.draw_rect(Rect2(-44, -58, 88, 5), Color("c4ad7d"))
	n.draw_colored_polygon(PackedVector2Array([Vector2(-58, -54), Vector2(0, -108), Vector2(58, -54)]), Color("9a4a35"))
	n.draw_colored_polygon(PackedVector2Array([Vector2(-58, -54), Vector2(0, -108), Vector2(0, -54)]), Color("b45a40"))
	n.draw_rect(Rect2(-10, -34, 20, 34), Color("5a3a22"))
	n.draw_rect(Rect2(22, -42, 16, 16), Color("ffe08a"))
	n.draw_rect(Rect2(22, -42, 16, 16), Color("5a3a22"), false, 2)

func draw_rock(n, s):
	n.draw_set_transform(Vector2.ZERO, 0, Vector2(1, .3))
	n.draw_circle(Vector2.ZERO, 26, Color("00000040"))
	n.draw_set_transform(Vector2.ZERO)
	n.draw_colored_polygon(PackedVector2Array([Vector2(-26, -4), Vector2(-18, -30), Vector2(6, -38), Vector2(26, -22), Vector2(28, -2)]), Color("8b8f96"))
	n.draw_colored_polygon(PackedVector2Array([Vector2(-18, -30), Vector2(6, -38), Vector2(0, -20), Vector2(-14, -16)]), Color("b0b4ba"))

func draw_cave(n):
	n.draw_set_transform(Vector2.ZERO, 0, Vector2(1, .3))
	n.draw_circle(Vector2.ZERO, 40, Color("00000040"))
	n.draw_set_transform(Vector2.ZERO)
	n.draw_colored_polygon(PackedVector2Array([Vector2(-34, 0), Vector2(-34, -30), Vector2(-14, -64), Vector2(18, -66), Vector2(34, -34), Vector2(34, 0)]), Color("7a7f87"))
	n.draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-18, -26), Vector2(0, -42), Vector2(18, -26), Vector2(18, 0)]), Color("1b1424"))

func draw_reeds(n):
	for k in 5:
		var x = -22 + k * 11
		var sway = sin(clock * 2 + k) * 3
		n.draw_line(Vector2(x, -4), Vector2(x + sway, -44 - (k % 2) * 8), Color("3f8a3a"), 3)
		n.draw_rect(Rect2(x + sway - 3, -58 - (k % 2) * 8, 6, 14), Color("7a5530"))
	var glint = .5 + .5 * sin(clock * 4)
	n.draw_line(Vector2(14, -12), Vector2(34, -22), Color(1, 1, 1, .8), 4)
	n.draw_line(Vector2(34, -22), Vector2(26, -8), Color(1, .86, .4, .6 + glint * .4), 4)

func draw_lantern(n):
	n.draw_rect(Rect2(-4, -66, 8, 66), Color("4b3320"))
	n.draw_rect(Rect2(-10, -86, 20, 24), Color("ffd870"))
	n.draw_rect(Rect2(-10, -86, 20, 24), Color("4b3320"), false, 3)
	n.draw_circle(Vector2(0, -74), 22 + 3 * sin(clock * 3), Color("ffd87022"))

func draw_ranger(n):
	var bob = sin(clock * 2.2) * 2
	n.draw_set_transform(Vector2.ZERO, 0, Vector2(1, .38))
	n.draw_circle(Vector2(0, 14), 20, Color("00000040"))
	n.draw_set_transform(Vector2.ZERO)
	n.draw_colored_polygon(PackedVector2Array([Vector2(-18, 8), Vector2(-12, -42 + bob), Vector2(12, -42 + bob), Vector2(18, 8)]), Color(Terrain.LAND[z]).darkened(.23))
	n.draw_circle(Vector2(0, -52 + bob), 15, Color("f1c9a0"))
	n.draw_colored_polygon(PackedVector2Array([Vector2(-18, -50 + bob), Vector2(0, -80 + bob), Vector2(18, -50 + bob), Vector2(10, -56 + bob), Vector2(-10, -56 + bob)]), Color(Terrain.LAND[z]).darkened(.43))
	n.draw_circle(Vector2(-5, -52 + bob), 2, Color("2a1a14"))
	n.draw_circle(Vector2(5, -52 + bob), 2, Color("2a1a14"))
	n.draw_arc(Vector2(22, -30 + bob), 24, -1.2, 1.2, 14, Color("6b4526"), 4)

func draw_slime(n):
	var squish = sin(clock * 3.2) * .08
	n.draw_set_transform(Vector2.ZERO, 0, Vector2(1 + squish, 1 - squish))
	n.draw_circle(Vector2(0, -22), 26, Color("49b852"))
	n.draw_rect(Rect2(-26, -22, 52, 24), Color("49b852"))
	n.draw_circle(Vector2(-9, -30), 7, Color("fff"))
	n.draw_circle(Vector2(9, -30), 7, Color("fff"))
	n.draw_circle(Vector2(-8, -29), 3, Color("1d1426"))
	n.draw_circle(Vector2(10, -29), 3, Color("1d1426"))
	n.draw_circle(Vector2(-14, -44), 6, Color("8be58f"))

func draw_markers(n):
	if not path.is_empty():
		for point in path:
			n.draw_circle(point,5,Color("ffe492ac"))
		n.draw_arc(path.back(),19,0,TAU,24,Color("ffe492"),3)
	var done = a.region().get("marks", 0)
	for i in stop_tiles:
		if z==HUB and i==5: continue
		if pos.distance_to(tile_center(stop_tiles[i]))<28: continue
		var base = tile_center(stop_tiles[i]) + Vector2(0, -6 + sin(clock * 3.0 + i) * 4)
		var col = Color("ffd35a")
		var tick = false
		if z==HUB:
			tick = i<g.progress.cleared(g.profile)
			if i>g.progress.cleared(g.profile): col = Color("90889b")
			elif tick: col = Color("7be8b7")
		elif i in [1, 2, 3] and done & (1 << (i - 1)):
			col = Color("7be8b7")
			tick = true
		if i == 0 and not a.region().get("accepted", false): col = Color("ff9f4a")
		n.draw_colored_polygon(PackedVector2Array([base + Vector2(0, -12), base + Vector2(10, 0), base + Vector2(0, 12), base + Vector2(-10, 0)]), col)
		n.draw_polyline(PackedVector2Array([base + Vector2(0, -12), base + Vector2(10, 0), base + Vector2(0, 12), base + Vector2(-10, 0), base + Vector2(0, -12)]), Color("3a2418"), 2)
		if tick: n.draw_polyline(PackedVector2Array([base + Vector2(-5, 0), base + Vector2(-1, 4), base + Vector2(6, -5)]), Color("1d3b30"), 3)
