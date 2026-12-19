extends SceneTree
var game
var scene

func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func capture(title):
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/"+title+".png")

func play(action,ok):
	scene.choose(action)
	assert(scene.sound.playing and scene.line.visible)
	if not ok: await capture("spell")
	scene.check(scene.word.word if ok else "zz")
	assert(scene.phase=="resolve")
	if action=="fire": await capture("fire")
	while scene.phase=="resolve": await process_frame

func run():
	game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	scene = game.forest
	game.menu.enter(2)
	game.put("xp",0)
	game.enter_forest()
	assert(not scene.visible)
	game.put("alias","Luna")
	game.put("xp",45)
	game.refresh()
	var gold = game.stat("gold")
	var original = game.current.word
	await capture("academy")
	game.enter_forest()
	assert(scene.visible and not game.voice.playing)
	assert(scene.phase=="map")
	scene.visit(0)
	await capture("intro")
	scene.start_turn()
	await capture("choose")
	await play("attack",false)
	assert(scene.fight.hp==48 and scene.fight.slime_hp==45 and scene.sound.stream.resource_path.ends_with("_word.wav"))
	scene.start_turn()
	await play("heal",true)
	assert(scene.fight.hp==60)
	scene.start_turn()
	await play("fire",true)
	assert(scene.fight.slime_hp==20 and scene.fight.mana==0)
	for i in 2:
		scene.start_turn()
		await play("attack",true)
	assert(scene.phase=="won")
	await capture("won")
	scene.leave()
	assert(game.current.word==original and game.stat("gold")==gold+20)
	var saved = game.Progress.new(game.SAVE)
	assert(saved.owns(game.profile,"Insignia del bosque") and saved.owns(game.profile,"Bastón de aprendiz"))
	assert(saved.xp(game.profile)==75)
	game.toggle_shop()
	await capture("shop")
	game.voice.stop()
	await create_timer(0.45).timeout
	print("PASS")
	quit()
