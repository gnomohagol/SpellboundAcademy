extends SceneTree
var game
var scene

func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func run():
	game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	game.menu.enter(1)
	game.profile = "Companion demo"
	game.put("alias","Luna")
	game.put("model",2)
	game.put("xp",45)
	game.put("gold",500)
	game.put("cleared",4)
	game.refresh()
	scene = game.forest
	game.enter_forest()
	var record = OS.get_environment("RECORD_PETS")=="1"
	for i in 3:
		var id = ["dragon","owl","fox"][i]
		var key = game.profile
		game.progress.adopt(key,id)
		game.progress.rename_pet(key,id,["Moss","Lumi","Ember"][i])
		for j in 30:
			game.progress.train_pet(key)
			if game.progress.ready_to_evolve(key,id):
				game.progress.evolve(key,id,game.progress.pet_element(id))
		scene.visit([1,2,3][i])
		scene.fight.hp = 42
		scene.refresh()
		scene.start_turn()
		assert(scene.companion.visible and scene.companion.kind==id)
		if record: await create_timer(.76).timeout
		scene.choose("attack")
		if record:
			await create_timer(1.38).timeout
			for c in scene.word.word:
				scene.line.insert_text_at_caret(c)
				await create_timer(.12).timeout
		scene.check(scene.word.word)
		assert(scene.fight.pet_effect==[6,3,6][i])
		assert(scene.life.value==42 and scene.enemy.value==scene.fight.enemy_max)
		while scene.phase=="resolve": await process_frame
		assert(scene.companion.cue_played)
		assert(scene.life.value==scene.fight.hp and scene.enemy.value==scene.fight.slime_hp)
		if record: await create_timer(.65).timeout
		scene.world()
		assert(not scene.companion.visible and not scene.companion.audio.playing)
	scene.leave()
	game.voice.stop()
	await create_timer(.35).timeout
	print("PASS")
	quit()
