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
	game.profile = "TrailTest"
	game.put("alias","Willow")
	game.put("xp",45)
	game.put("cleared",scene.PLACES.size())
	game.refresh()
	game.enter_forest()
	var a = scene.adventure
	for zone in scene.PLACES.size():
		a.explore(zone)
		assert(a.stops.size()==10)
		for i in a.ROUTE:
			assert(a.stops[i].position+Vector2(154,36)==a.PTS[i])
			assert(a.stops[i].visible==(i==0))
		if zone<2: await capture("start"+str(zone))
	a.explore(0)
	a.accept()
	a.arrive(1)
	a.answer(a.target.word)
	if game.events.visible: game.events.leave()
	a.arrive(6)
	assert(a.mode=="encounter" and not a.can_visit(2))
	await capture("echo")
	a.back()
	assert(not a.passed(6) and not a.can_visit(2))
	a.advance()
	for b in a.get_children():
		if b is Button and b.text==a.solution:
			b.pressed.emit()
			break
	assert(a.passed(6) and a.can_visit(8) and not a.can_visit(2))
	await capture("rat")
	win_ambush(8)
	await capture("rat_replay")
	assert(a.can_visit(2))
	# Existing saves that reached the chest retain access to it.
	var old = {"accepted":true,"trials":10,"hits":2,"pos":3}
	game.put("adventure_v1",{"0":old})
	a.explore(0)
	assert(a.passed(6) and a.next_stop()==7)
	a.arrive(7)
	await capture("rune")
	assert(a.solution.length()==1 and not a.can_visit(5))
	a.respond(a.solution)
	assert(a.can_visit(9) and not a.can_visit(5))
	await capture("wolf")
	win_ambush(9)
	await capture("wolf_replay")
	assert(a.can_visit(5) and not a.can_visit(4))
	await capture("guardian")
	old.pos = 5
	game.put("adventure_v1",{"0":old})
	a.explore(0)
	assert(a.passed(7) and a.current_stop()==5)
	a.arrive(9)
	assert(a.mode=="trail" and a.passed(9) and a.passed(7) and a.can_visit(5))
	assert(game.stat("adventure_v1")["0"].rune)
	a.ambush()
	assert(scene.beast==1 and scene.opponent()=="Timber Wolf")
	scene.resume_trail()
	assert(a.can_visit(5))
	old.guardian = true
	game.put("adventure_v1",{"0":old})
	a.explore(0)
	assert(a.can_visit(4))
	var up = InputEventKey.new()
	up.keycode = KEY_UP
	up.pressed = true
	a._input(up)
	assert(a.stops[4].has_focus())
	await capture("complete")
	scene.world()
	game.voice.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
