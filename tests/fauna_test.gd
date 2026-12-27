extends SceneTree
var game
var scene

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
	game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	scene = game.forest
	game.menu.enter(2)
	game.profile = "Test"
	game.put("alias","Willow")
	game.put("xp",45)
	game.put("cleared",scene.PLACES.size())
	game.refresh()
	game.enter_forest()
	scene.set_process(false)
	var seen = []
	for id in scene.PLACES.size()*2:
		var zone = floori(id/2.0)
		scene.visit(zone,true,id)
		scene.queue_redraw()
		var b = scene.fight
		assert(scene.opponent() not in seen)
		seen.append(scene.opponent())
		assert(b.enemy_power()!="" and b.guardian_hint()!="")
		assert(b.damage(b.weaknesses()[0])>b.ELEMENTS[b.weaknesses()[0]][2])
		assert(scene.beast_rect(id).end.x<=scene.enemy_atlas(true,id).get_width())
		await capture("foe"+str(id))
		assert(b.resolve("attack",false) and b.enemy_strikes)
		assert(b.status()=="playing")
		scene.open()
		assert(scene.fight.beast==id and scene.fight.slime_hp==scene.fight.enemy_max)
		scene.visit(zone,true)
		assert(scene.opponent()==scene.WILD[zone] and scene.fight.beast==-1)
		scene.visit(zone)
		assert(scene.opponent()==scene.FOES[zone] and not scene.fight.skirmish)
	scene.world()
	game.voice.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
