extends SceneTree

func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func run():
	var game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	game.menu.enter(1)
	game.profile = "Enemy demo"
	game.put("alias","Luna")
	game.put("model",2)
	game.put("xp",45)
	game.put("cleared",4)
	game.refresh()
	var scene = game.forest
	game.enter_forest()
	var record = OS.get_environment("RECORD_FOES")=="1"
	for i in 5:
		if i==4:
			game.progress.adopt(game.profile,"owl")
			for j in 15: game.progress.train_pet(game.profile)
			game.progress.evolve(game.profile,"owl","ice")
		scene.visit(i)
		scene.start_turn()
		assert(not scene.foe_fx.active)
		if record: await create_timer(.48).timeout
		scene.choose("attack")
		if record:
			await create_timer(1.13).timeout
			for c in scene.word.word:
				scene.line.insert_text_at_caret(c)
				await create_timer(.09).timeout
		scene.check(scene.word.word)
		assert(scene.foe_fx.active and scene.foe_fx.zone==i)
		var hp = scene.fight.hp
		assert(hp==60-5-i+(2 if i==4 else 0))
		while scene.phase=="resolve":
			assert(scene.life.value==(60 if scene.elapsed<scene.foe_fx.CONTACT else hp))
			await process_frame
		assert(scene.foe_fx.cue_played and not scene.foe_fx.active)
		if record: await create_timer(.29).timeout
		scene.world()
		assert(not scene.foe_fx.visible and not scene.foe_fx.audio.playing)
	scene.visit(0)
	scene.start_turn()
	scene.fight.hp=20
	scene.choose("heal")
	scene.check(scene.word.word)
	assert(not scene.foe_fx.active)
	scene.world()
	scene.visit(0)
	scene.start_turn()
	scene.choose("attack")
	scene.check("zzz")
	assert(scene.foe_fx.active)
	scene.world()
	assert(not scene.foe_fx.active)
	scene.leave()
	game.voice.stop()
	await create_timer(.3).timeout
	print("PASS")
	quit()
