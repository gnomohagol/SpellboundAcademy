extends SceneTree
var game
func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func capture(label):
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/"+label+".png")

func run():
	game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	await capture("start")
	assert(game.menu.visible and not game.voice.playing)
	game.menu.enter(1)
	game.edit_profile()
	assert(not game.menu.visible)
	assert(game.actors.model==game.menu.HOODED and game.avatar.visible)
	await capture("hood")
	game.field.text = "zz"
	game.submit()
	assert(game.student.playing and not game.voice.playing and game.spelling.size()==1)
	game.submit()
	for i in 3:
		game.field.text = game.current.word
		game.submit()
		assert(game.student.playing and not game.voice.playing)
		if i<2: game.submit()
	await create_timer(2.4).timeout
	assert(game.menu.visible and game.stat("xp")==45)
	await capture("choose")
	game.menu.select_model(1)
	game.menu.reveal()
	assert(game.menu.chimes.playing and game.actors.veil != null)
	await create_timer(0.46).timeout
	await capture("magic")
	await create_timer(1.75).timeout
	assert(game.menu.naming and game.voice.playing and game.actors.model == 1)
	await capture("name")
	game.menu.nickname.text = "Luna"
	game.menu.confirm()
	assert(game.profile=="Aprendiz 2" and game.stat("alias")=="Luna")
	while game.menu.busy and game.voice.stream.resource_path != "":
		await process_frame
	assert(game.voice.playing and game.voice.stream.resource_path == "")
	await capture("welcome")
	while game.menu.busy: await process_frame
	assert(not game.menu.visible and game.actors.veil == null)
	game.edit_profile()
	game.menu.confirm()
	assert(game.actors.veil == null)
	game.submit()
	for i in 4:
		game.actors.set_model(i)
		await capture("face"+str(i))
	game.menu.start()
	game.menu.enter(2)
	assert(game.stat("xp")==0 and game.actors.model==game.menu.HOODED)
	game.menu.start()
	game.menu.enter(1)
	assert(game.actors.model==1 and game.stat("gold")==30)
	var saved = game.Progress.new(game.SAVE)
	assert(saved.get_stat("Aprendiz 2","alias")=="Luna" and saved.get_stat("Aprendiz 2","model")==1)
	assert(not saved.buy("Aprendiz 2","Prueba",-10))
	game.voice.stop()
	game.student.stop()
	await create_timer(0.35).timeout
	print("PASS")
	quit()
