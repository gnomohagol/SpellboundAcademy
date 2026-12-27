extends SceneTree
var game
var scene

func collection_bonus():
	var after = game.codexbook.species_count()+1
	return {5:30,10:50,20:80,30:120,41:250}.get(after,0)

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
	for z in scene.PLACES.size():
		game.put("cleared",z)
		game.put("model",4+z%2)
		game.enter_forest()
		scene.world()
		await capture("world"+str(z))
		var a = scene.adventure
		a.explore(z)
		await capture("trail"+str(z))
		assert(a.stops[0].visible and not a.stops[4].visible and not a.stops[5].visible)
		assert(a.stops[5].text==scene.WILD[z])
		assert(not a.can_visit(4) and not a.can_visit(5))
		a.stops[4].pressed.emit()
		a.stops[5].pressed.emit()
		assert(not a.moving and a.mode=="trail")
		a.arrive(0)
		a.accept()
		for i in [1,6,8,2,3,7,9]:
			assert(a.next_stop()==i and not a.can_visit(5))
			a.advance()
			if a.moving: a.tween.set_speed_scale(8.0)
			while a.moving: await process_frame
			assert(a.current_stop()==i)
			if i in [8,9]:
				var id = z*2+i-8
				assert(scene.skirmish and scene.beast==id and scene.fight.beast==id)
				assert(scene.opponent()==scene.Battle.PACK[id][0])
				assert(scene.fight.weaknesses()==[scene.Battle.PACK[id][1]])
				assert(not a.passed(i) and not a.can_visit(2 if i==8 else 5))
				scene.start_turn()
				await capture("beast"+str(id))
				var coins = game.stat("gold")+collection_bonus()
				while scene.fight.status()=="playing":
					scene.choose("attack")
					scene.check(scene.word.word)
					if scene.fight.status()=="playing": scene.start_turn()
				assert(scene.fight.status()=="won" and game.stat("cleared")==z)
				assert(game.stat("gold")==coins+5+z)
				scene.resume_trail()
				assert(a.passed(i) and not a.passed(5))
				continue
			if i in [6,7]:
				assert(a.mode=="encounter")
				a.respond("wrong")
				assert(not a.passed(i))
				a.respond(a.solution)
				assert(a.passed(i))
				continue
			if i==2:
				a.start_quiz("chest")
				a.answer(a.target.word)
				assert(not a.can_visit(3))
				a.answer(a.target.word)
				a.back()
			else:
				assert(a.mode=="quiz")
				a.answer("zzzzz")
				assert(not a.passed(i))
				a.answer(a.target.word)
				if game.events.visible: game.events.leave()
		assert(a.owns(a.CHESTS[z]) and z in game.progress.relics(game.profile))
		if z>=7:
			a.claim()
			assert(a.owns(a.REWARDS[z]))
			a.back()
		assert(a.next_stop()==5 and not a.can_visit(4))
		assert(a.stops[5].visible and not a.stops[4].visible)
		if z%2==0:
			a.stops[5].pressed.emit()
			if a.moving: a.tween.set_speed_scale(8.0)
			while a.moving: await process_frame
		else:
			for node in a.get_children():
				if node is TextureButton:
					node.pressed.emit()
					if a.moving: a.tween.set_speed_scale(8.0)
					while a.moving: await process_frame
					break
		assert(scene.skirmish and scene.fight.skirmish and scene.phase=="intro")
		assert(scene.foe_text.text.contains(scene.WILD[z]))
		scene.world()
		a.explore(z)
		assert(a.current_stop()==5 and not a.can_visit(4))
		a.arrive(4)
		assert(a.mode=="trail" and not a.passed(5))
		a.advance()
		if a.moving: a.tween.set_speed_scale(8.0)
		while a.moving: await process_frame
		assert(scene.skirmish and scene.phase=="intro")
		scene.start_turn()
		await capture("fight"+str(z))
		var gold = game.stat("gold")+collection_bonus()
		var xp = game.stat("xp")
		scene.fight.slime_hp = 1
		scene.choose("attack")
		scene.check(scene.word.word)
		assert(scene.fight.status()=="won" and game.stat("cleared")==z)
		assert(game.stat("gold")==gold+10+2*z and game.stat("xp")==xp+15+2*z)
		assert(not game.progress.owns(game.profile,game.Progress.CLOAKS[z]))
		assert(not scene.fight.claim(game.progress,game.profile))
		scene.resume_trail()
		assert(a.passed(5) and a.can_visit(4))
		assert(a.stops[4].visible)
		a.advance()
		if a.moving: a.tween.set_speed_scale(8.0)
		while a.moving: await process_frame
		assert(not scene.skirmish and scene.opponent()==scene.FOES[z])
		scene.leave()
	game.voice.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
