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

func win_ambush(stop):
	var a = scene.adventure
	a.arrive(stop)
	assert(scene.skirmish and scene.beast==a.z*2+stop-8)
	scene.start_turn()
	scene.fight.slime_hp = 1
	scene.choose("attack")
	scene.check(scene.word.word)
	scene.resume_trail()
	assert(a.passed(stop))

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
	var a = scene.adventure
	await capture("academy")
	game.enter_forest()
	await capture("world_map")
	for button in scene.world_panel.get_children():
		if button is Button and button.text.contains("Enchanted Forest"):
			button.pressed.emit()
	assert(a.mode=="trail")
	await capture("trail")
	a.stops[0].pressed.emit()
	while a.moving: await process_frame
	assert(a.mode=="dialog")
	assert(root.gui_get_focus_owner().text=="Accept quest")
	await capture("guide")
	a.accept()
	a.stops[1].pressed.emit()
	while a.moving: await process_frame
	assert(a.region().pos==1 and a.mode=="quiz")
	await capture("lesson")
	a.answer("wronganswer")
	assert(not a.can_visit(2))
	a.answer(a.target.word)
	if game.events.visible: game.events.leave()
	a.arrive(6)
	a.respond(a.solution)
	win_ambush(8)
	await capture("route_art")
	a.stops[2].pressed.emit()
	while a.moving: await process_frame
	assert(a.region().pos==2)
	assert(root.gui_get_focus_owner().text=="Unlock")
	await capture("chest")
	a.start_quiz("chest")
	a.answer("zzzzz")
	assert(a.region().get("hits",0)==0)
	var first_word = a.target.word
	a.answer(first_word)
	assert(a.target.word!=first_word)
	a.back()
	a.back()
	scene.leave()
	var reload_progress = game.Progress.new(game.SAVE)
	assert(reload_progress.get_stat("Test","adventure_v1")["0"].hits==1)
	assert(reload_progress.get_stat("Test","adventure_v1")["0"].chest_first==first_word)
	a.target = {}
	game.enter_forest()
	a.explore(0)
	assert(a.region().pos==2)
	a.arrive(2)
	assert(a.region().hits==1)
	assert(game.progress.relics("Test").is_empty())
	a.start_quiz("chest")
	assert(a.target.word!=first_word)
	a.answer(a.target.word)
	assert(not a.region().has("chest_first"))
	assert(a.owns(0))
	assert(game.progress.relics("Test")==[0])
	a.claim()
	assert(a.owns(5))
	a.room()
	a.try_item(5)
	a.place_item()
	a.choose_slot(0)
	a.try_item(0)
	a.place_item()
	await capture("room")
	a.next_theme()
	assert(a.theme()==1)
	await capture("wood_room")
	a.next_theme()
	assert(a.theme()==2)
	a.next_theme()
	assert(a.theme()==0 and a.state.room["0"]==0)
	a.back()
	game.put("cleared",5)
	for i in range(1,5):
		a.explore(i)
		a.accept()
		for j in [1,6,2,3]:
			a.arrive(j)
			if a.mode=="encounter":
				a.respond(a.solution)
				win_ambush(8)
			if a.mode=="quiz": a.answer(a.target.word)
			if game.events.visible: game.events.leave()
			if j==2:
				a.start_quiz("chest")
				a.answer(a.target.word)
				a.answer(a.target.word)
				a.back()
		a.claim()
		assert(a.owns(i) and a.owns(i+5))
	a.room()
	for id in [8,7,9,6,4]:
		a.choose_slot(a.SLOT[id])
		a.try_item(id)
		a.place_item()
	await capture("full")
	a.back()
	a.journal()
	await capture("journal")
	a.back()
	var saved = game.Progress.new(game.SAVE)
	assert(saved.get_stat("Test","adventure_v1").room["2"]==9)
	assert(saved.get_stat("Other","adventure_v1",{}).is_empty())
	assert(saved.relics("Test")==[0,1,2,3,4] and saved.relics("Other").is_empty())
	var b = scene.Battle.new()
	b.configure(saved,"Test")
	assert(not b.resolve("ice",true))
	game.toggle_shop()
	game.shop.select("Hechizo de hielo")
	game.shop.apply_item()
	game.toggle_shop()
	assert(game.stat("gold")==60+5+6+7+8+9+30+50)
	game.put("gold",600)
	game.toggle_shop()
	for element in ["fire","ice","earth","water","light","lightning","nature"]:
		var suffix = scene.Battle.ELEMENTS[element][0]
		if element not in ["fire","ice"]:
			assert(not b.resolve(element,true))
			game.shop.select("Hechizo de "+suffix)
			game.shop.apply_item()
		game.shop.select("Bastón de "+suffix)
		game.shop.apply_item()
		game.shop.apply_item()
		var duel = scene.Battle.new()
		duel.configure(game.Progress.new(game.SAVE),"Test")
		assert(duel.affinity==element)
		duel.hp = 40
		assert(duel.resolve(element,true))
		# Con los cinco cofres abiertos: maná 4 y defensa +2.
		assert(duel.mana==3 and duel.slime_hp==45-scene.Battle.ELEMENTS[element][2]-6-(11 if element=="earth" else 0))
		assert(duel.hp=={"earth":40,"water":47,"light":46,"ice":40,"nature":40}.get(element,37))
		duel.mana = 0
		assert(not duel.resolve(element,true))
	assert(game.stat("gold")==15)
	await capture("staves")
	game.shop.select("Hechizo de agua")
	await capture("spells")
	game.toggle_shop()
	game.enter_forest()
	scene.visit(0)
	scene.start_turn()
	await capture("ice")
	var buttons = []
	for option in scene.controls.get_children():
		if option is Button and option.position.y>=719:
			var rect = option.get_rect()
			assert(rect.end.x<=1672 and rect.end.y<=941)
			for other in buttons: assert(not rect.intersects(other))
			buttons.append(rect)
	assert(buttons.size()==9)
	for option in scene.controls.get_children():
		if option is Button and option.text.begins_with("Ice Spell"): option.pressed.emit()
	assert(scene.move=="ice" and scene.phase=="spell")
	scene.check(scene.word.word)
	assert(scene.fight.hp==60 and scene.fight.mana==3 and scene.fight.slime_hp==27)
	assert(not scene.fight.enemy_strikes)
	scene.sound.stop()
	scene.effects.stop()
	scene.visit(2)
	scene.start_turn()
	assert(scene.weakness_text.text.contains("Fire"))
	await capture("golem")
	var fire_button = false
	for option in scene.controls.get_children():
		if option is Button and option.text.begins_with("Fireball"):
			assert(option.text.contains("38 damage"))
			option.pressed.emit()
			fire_button = true
			break
	assert(fire_button)
	await capture("fire_prompt")
	scene.check(scene.word.word)
	assert(scene.fight.slime_hp==37 and scene.message.contains("Weakness"))
	scene.foe_fx.reset()
	scene.companion.reset()
	scene.sound.stop()
	scene.effects.stop()
	await create_timer(1.2).timeout
	game.set_process(false)
	game.soundtrack.stop_music()
	await create_timer(.3).timeout
	print("PASS")
	quit()
