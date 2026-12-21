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
	game.put("gold",100)
	game.refresh()
	game.put("items",["Bastón de naturaleza","Hechizo de naturaleza","Espada de ámbar","Capa de estrellas"])
	game.enter_forest()
	var motion = preload("res://cast_pose.gd").new()
	for i in 6:
		game.put("model",i)
		for key in ["fire","nature"]:
			var weapon = "Bastón de naturaleza" if key=="nature" else "Espada de ámbar"
			game.put("equipment",{"weapon":weapon,"cape":"Capa de estrellas"})
			scene.visit(0)
			scene.set_process(false)
			assert(scene.hero_view.model==i and scene.hero_view.kit.weapon==weapon)
			scene.fight.mana = 2
			scene.start_turn()
			scene.choose(key)
			scene.check(scene.word.word)
			assert(scene.success)
			motion.sample(i,key,0)
			var idle = motion.tip
			motion.sample(i,key,.15)
			assert(motion.tip.y<idle.y)
			motion.sample(i,key,.4)
			assert(motion.legs*Vector2.ZERO==Vector2.ZERO)
			if key=="nature": assert(abs(motion.tip.y)<20)
			motion.sample(i,key,1)
			assert(motion.tip.is_equal_approx(idle))
			for t in ([.15,.33] if key=="fire" else [.23,.41,.76]):
				scene.elapsed = scene.move_duration*t
				scene.queue_redraw()
				await capture("%d_%s_%02d"%[i,key,roundi(t*100)])
	scene.sound.stop()
	scene.effects.stop()
	await create_timer(.5).timeout
	print("PASS")
	quit()
