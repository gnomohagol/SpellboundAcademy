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
	game.refresh()
	for model in [4,5]:
		game.edit_profile()
		assert(game.menu.choices.size()==6)
		game.menu.choices[model].pressed.emit()
		await capture("choose"+str(model))
		game.menu.confirm()
		var saved = game.Progress.new(game.SAVE)
		assert(saved.load_error==OK and saved.get_stat("Test","model")==model)
		assert(game.actors.model==model)
		await capture("hero"+str(model))
	for z in 5:
		game.put("cleared",z)
		game.put("model",4+z%2)
		game.enter_forest()
		var a = scene.adventure
		a.explore(z)
		await capture("trail"+str(z))
		assert(a.stops.back().tooltip_text==scene.WILD[z] if a.walking else a.stops.back().text==scene.WILD[z])
		if z%2==0:
			a.stops.back().pressed.emit()
			while a.moving: await process_frame
		else:
			for node in a.get_children():
				if node is TextureButton:
					node.pressed.emit()
					break
		assert(scene.skirmish and scene.fight.skirmish and scene.phase=="intro")
		assert(scene.foe_text.text.contains(scene.WILD[z]))
		scene.start_turn()
		await capture("fight"+str(z))
		var gold = game.stat("gold")
		var xp = game.stat("xp")
		scene.fight.slime_hp = 1
		scene.choose("attack")
		scene.check(scene.word.word)
		assert(scene.fight.status()=="won" and game.stat("cleared")==z)
		assert(game.stat("gold")==gold+10+2*z and game.stat("xp")==xp+15+2*z)
		assert(not game.progress.owns(game.profile,game.Progress.CLOAKS[z]))
		assert(not scene.fight.claim(game.progress,game.profile))
		scene.visit(z)
		assert(not scene.skirmish and scene.opponent()==scene.FOES[z])
		scene.leave()
	game.voice.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
