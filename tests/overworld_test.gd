extends SceneTree
const Overworld = preload("res://overworld.gd")
var game
var scene

# Aventura de pega: anota qué paradas se activan sin cambiar de pantalla.
class Probe extends RefCounted:
	const Adventure = preload("res://adventure.gd")
	var NPC = Adventure.NPC
	var SPOTS = Adventure.SPOTS
	var g
	var f
	var moving = false
	var calls = []
	func region(): return {}
	func arrive(i): calls.append(i)
	func explore(i): calls.append(i)
	func battle(_optional = false): calls.append(5)

# Avanza hasta quedar quieto, comprobando que nunca se mueve en diagonal.
func settle(w):
	for frame in 1800:
		var before = w.pos
		w.step(Vector2.ZERO,1.0/60)
		var centre = w.tile_center(w.world_to_tile(w.pos))
		assert(absf(w.pos.x-centre.x)<.5 or absf(w.pos.y-centre.y)<.5)
		assert(w.free_at(w.pos))
		if w.pos==before and w.path.is_empty() and w.target_step==Vector2.INF: return
	assert(false,"El aprendiz se ha atascado")

func tap(w,key):
	var event = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	w._unhandled_key_input(event)
	w._process(1.0/60)
	settle(w)

func check_navigation():
	game.put("cleared",4)
	var probe = Probe.new()
	probe.g = game
	probe.f = scene
	for zone in [0,1,2,3,4,Overworld.HUB]:
		var w = Overworld.new()
		root.add_child(w)
		w.setup(probe,zone,5 if zone==Overworld.HUB else 0)
		w.set_process(false)
		# Un toque da exactamente un paso completo.
		var origin = w.world_to_tile(w.pos)
		for move in w.MOVES:
			if w.is_solid(origin+Vector2i(move[0])): continue
			tap(w,move[1])
			assert(w.pos==w.tile_center(origin+Vector2i(move[0])))
			break
		# Ida a cada parada: solo se activa la elegida.
		var order = [0,1,2,3,4] if zone==Overworld.HUB else [1,2,3,4,5,0]
		for i in order:
			probe.calls.clear()
			w.go_to_stop(i)
			settle(w)
			assert(probe.calls==[i])
			assert(w.pos==w.tile_center(w.stop_tiles[i]))
		if zone==Overworld.HUB:
			probe.calls.clear()
			w.pos = w.tile_center(w.stop_tiles[0]+Vector2i.UP)
			tap(w,KEY_DOWN)
			assert(probe.calls.is_empty() and w.hint.text.contains("Space"))
			var enter = InputEventKey.new()
			enter.keycode = KEY_SPACE
			enter.pressed = true
			w._input(enter)
			assert(probe.calls==[0])
			# El punto de aparición no tiene interacción.
			probe.calls.clear()
			assert(w.walk_to(w.stop_tiles[5]))
			settle(w)
			w.trigger(5)
			assert(probe.calls.is_empty())
		root.remove_child(w)
		w.free()

func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func capture(title):
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/"+title+".png")

func run():
	# Datos del mapa: tamaño, paradas y alcanzabilidad desde la parada 0.
	assert(Overworld.MAPS.size()==6)
	for zone in [0,1,2,3,4,Overworld.HUB]:
		var map = Overworld.new()
		map.load_map(zone)
		assert(map.grid.size()==Overworld.ROWS)
		for row in map.grid: assert(row.length()==Overworld.COLS)
		assert(map.stop_tiles.size()==6)
		for i in 6:
			assert(not map.is_solid(map.stop_tiles[i]))
			assert(not map.astar.get_id_path(map.stop_tiles[0],map.stop_tiles[i]).is_empty())
		assert(map.is_solid(Vector2i(0,0)) and map.is_solid(Vector2i(-1,3)))
		assert(not map.free_at(map.tile_center(Vector2i(11,3))))
		assert(map.free_at(map.tile_center(map.stop_tiles[0])))
		map.free()
	# Integración con la aventura: caminar a las paradas y activarlas.
	game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	scene = game.forest
	game.menu.enter(2)
	game.profile = "WalkingTest"
	game.put("alias","Willow")
	game.put("xp",45)
	game.put("gold",100)
	game.refresh()
	var a = scene.adventure
	game.enter_forest()
	a.explore(0)
	assert(a.mode=="trail" and a.walking)
	var w = a.world
	assert(w.stops.size()==6 and a.stops==w.stops)
	await capture("overworld_start")
	# Un árbol bloquea: caminar contra el de la casilla (7,3) no lo atraviesa.
	assert(w.is_solid(Vector2i(7,3)))
	w.pos = w.tile_center(Vector2i(6,3))
	for i in 40: w.step(Vector2.RIGHT,1.0/60)
	assert(w.world_to_tile(w.pos)==Vector2i(6,3))
	assert(w.pos.x<w.tile_center(Vector2i(7,3)).x-w.TILE/2.0)
	# Hablar con la guardabosques al pulsarla estando encima.
	w.pos = w.tile_center(w.stop_tiles[0])+Vector2(22,0)
	w.stops[0].pressed.emit()
	assert(a.mode=="dialog")
	a.accept()
	w = a.world
	assert(a.mode=="trail" and w.pos.distance_to(w.tile_center(w.stop_tiles[0]))<2)
	# Un fallo de escritura no debe bloquear el mapa ni iniciar un combate.
	game.progress.load_error = ERR_CANT_CREATE
	w.trigger(1)
	assert(w.is_processing() and not a.moving and a.region().pos==0)
	a.battle()
	assert(a.mode=="trail" and a.region().pos==0)
	game.progress.load_error = OK
	# Caminar con el teclado hasta la orilla del río (parada 1).
	var target = w.tile_center(w.stop_tiles[1])
	w.pos = target-Vector2(w.TILE,0)
	var frames = 0
	while a.mode=="trail" and frames<120:
		w.step(Vector2.RIGHT,1.0/60)
		frames += 1
	assert(a.region().pos==1)
	# Ir por clic/toque a la parada del roble cruzando el puente.
	w = a.world
	w.stops[2].pressed.emit()
	assert(a.moving)
	frames = 0
	while a.moving and frames<900:
		await process_frame
		frames += 1
	assert(a.region().pos==2)
	await capture("overworld_oak")
	# Con el aprendiz de pie sobre una parada, Espacio la activa de nuevo.
	a.back()
	w = a.world
	assert(a.mode=="trail" and w.pos.distance_to(w.tile_center(w.stop_tiles[2]))<2)
	var key = InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	w._input(key)
	assert(a.mode=="dialog")
	a.back()
	# "Battle now" deja al aprendiz en el sitio del combate para seguir desde ahí.
	a.battle()
	assert(a.region().pos==4)
	scene.world()
	a.explore(0)
	assert(a.world.pos.distance_to(a.world.tile_center(a.world.stop_tiles[4]))<2)
	check_navigation()
	scene.sound.stop()
	await create_timer(.35).timeout
	print("PASS")
	quit()
