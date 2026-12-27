extends SceneTree
# Ramas Solar y Lunar: elección, guardado y adorno del compañero.

const CompanionFx = preload("res://companion_fx.gd")

# Combates simulados, con y sin la propiedad pet_path.
class Fight extends RefCounted:
	var pet_id = "dragon"
	var pet_stage = 3
	var pet_path = ""

class PlainFight extends RefCounted:
	var pet_id = "dragon"
	var pet_stage = 3

var game
var failures = 0

func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func check(ok,name):
	if not ok:
		failures += 1
		printerr("FAIL ",name)

func run():
	game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	game.menu.enter(2)
	game.profile = "Paths test"
	game.put("alias","Luna")
	game.put("xp",45)
	game.reset_round()
	var n = game.nursery
	var p = game.progress
	var key = game.profile
	check(p.adopt(key,"dragon"),"adopta")

	# Solo las mascotas adultas pueden elegir rama.
	for i in 30:
		check(n.pet_path("dragon")=="","sin rama antes de adulta")
		check(not n.choose_path("dragon","solar"),"no elige antes de adulta")
		p.train_pet(key)
		if p.ready_to_evolve(key,"dragon"):
			check(not n.choose_path("dragon","solar"),"no elige sin evolucionar")
			p.evolve(key,"dragon","nature")
	check(p.pet_stage(key,"dragon")==3,"adulta")
	check(n.pet_path("dragon")=="","adulta sin rama")
	check(not n.choose_path("dragon","stellar"),"rama desconocida")
	check(not n.choose_path("owl","solar"),"mascota no adoptada")

	n.open()
	n.show_paths("dragon")
	n.select_path("dragon","solar")
	check(n.pet_path("dragon")=="solar","elige Solar")
	check(game.Progress.new(game.SAVE).get_stat(key,"pet_paths",{}).get("dragon")=="solar","guarda Solar")
	n.show_paths("dragon")
	n.select_path("dragon","lunar")
	check(n.pet_path("dragon")=="lunar","cambia a Lunar")
	var saved = game.Progress.new(game.SAVE)
	check(saved.load_error==OK and saved.get_stat(key,"pet_paths",{}).get("dragon")=="lunar","recarga Lunar")
	check(saved.pet_stage(key,"dragon")==3,"conserva la fase")
	n.close()

	# Datos inválidos equivalen a no tener rama.
	for bad in ["solar",{"dragon":7},{"dragon":"stellar"}]:
		game.put("pet_paths",bad)
		check(n.pet_path("dragon")=="","dato inválido")

	var fx = CompanionFx.new()
	root.add_child(fx)
	var fight = Fight.new()
	for path in ["solar","lunar",""]:
		fight.pet_path = path
		fx.setup(n,fight)
		check(fx.path==path,"compañero "+path)
		fx.tick(1.0,4.0)
		await process_frame
		await process_frame
	fight.pet_path = "solar"
	fight.pet_stage = 2
	fx.setup(n,fight)
	check(fx.path=="","joven sin adorno")
	fx.setup(n,PlainFight.new())
	check(fx.path=="","combate sin pet_path")

	fx.queue_free()
	game.voice.stop()
	game.student.stop()
	await create_timer(.35).timeout
	if failures==0: print("PASS")
	quit(0 if failures==0 else 1)
