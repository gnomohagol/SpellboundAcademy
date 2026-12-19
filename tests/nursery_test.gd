extends SceneTree
var game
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
	await capture("start")
	game.menu.enter(2)
	game.profile = "Nursery test"
	game.put("alias","Luna")
	game.put("model",2)
	game.put("xp",45)
	game.reset_round()
	var n = game.nursery
	n.open()
	await capture("eggs")
	n.choose("dragon")
	n.edit_name("dragon")
	n.save_name("Moss")
	assert(n.display_name("dragon")=="Moss")
	assert(game.stat("gold")==0 and game.progress.active_pet(game.profile)=="dragon")
	n.close()
	await capture("shoulder")
	game.field.text = "zzz"
	game.submit()
	assert(game.progress.pet_points(game.profile,"dragon")==0)
	game.submit()
	for i in 30:
		game.field.text = game.current.word
		game.submit()
		if i==4:
			await game.student.finished
			assert(n.magic.visible and n.magic.sound.playing)
			await create_timer(.76).timeout
			await capture("crack")
			await n.magic.completed
			assert(not n.visible)
		if i in [14,29]:
			assert(game.progress.ready_to_evolve(game.profile,"dragon"))
			n.open()
			n.begin_spell("dragon")
			n.select_spell("ice")
			assert(not n.magic.visible and game.progress.ready_to_evolve(game.profile,"dragon"))
			await capture("elements")
			n.select_spell("nature")
			assert(n.audio.playing)
			n.cast("wrong")
			assert(game.progress.ready_to_evolve(game.profile,"dragon"))
			await capture("spell")
			n.cast(n.answer.to_upper())
			assert(n.magic.visible and n.magic.sound.playing)
			await create_timer(1.95).timeout
			await capture("magic"+str(i))
			await n.magic.completed
			assert(game.progress.pet_stage(game.profile,"dragon")== (2 if i==14 else 3))
			n.close()
		game.submit()
	n.open()
	n.choose("fox")
	n.choose("owl")
	for i in 15: game.progress.train_pet(game.profile)
	game.refresh()
	n.close()
	await capture("owl")
	n.open()
	n.choose("fox")
	for i in 5: game.progress.train_pet(game.profile)
	game.refresh()
	n.close()
	await capture("fox")
	n.open()
	n.choose("dragon")
	await capture("pets")
	n.close()
	await capture("academy")
	game.enter_forest()
	game.forest.visit(0)
	game.forest.start_turn()
	await capture("fight")
	game.forest.choose("attack")
	game.forest.check(game.forest.word.word)
	assert(game.forest.fight.slime_hp==24)
	game.forest.leave()
	game.toggle_shop()
	await capture("shop")
	game.voice.stop()
	game.student.stop()
	assert(game.Progress.new(game.SAVE).pet_name(game.profile,"dragon")=="Moss")
	await create_timer(.5).timeout
	print("PASS")
	quit()
