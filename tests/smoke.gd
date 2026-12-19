extends SceneTree
func _initialize():
	if OS.get_environment("SPELL_TEST") != "1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		printerr("Ejecuta ./test.sh para aislar las partidas")
		quit(1)
		return
	call_deferred("run")
func run():
	var game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	game.menu.enter(0)
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("/tmp/spell_preview.png")
	assert(game.db.size()==260 and game.deck.size()==129)
	assert(game.current.stage==1 and game.current.word.length()==3)
	for w in game.db:
		assert(load("res://student/%s.wav" % w.word).get_length()>0)
		for kind in ["word","sentence"]:
			assert(load("res://voice/%s_%s.wav" % [w.word,kind]).get_length()>0)
	game.field.text = "zzz"
	game.submit()
	assert(game.stat("gold")==0 and game.deck.size()==130)
	for i in 7:
		game.submit()
		if game.menu.visible:
			game.menu.resume()
			game.submit()
		game.field.text = game.current.word
		game.submit()
	assert(game.stat("gold")==70 and game.level.text=="Level 2")
	game.toggle_shop()
	game.buy("Bastón lunar")
	game.buy("Bastón lunar")
	assert(game.stat("gold")==40)
	game.profile="Aprendiz 2"
	game.grade=7
	game.reset_round()
	assert(game.current.grade==7 and game.current.stage==1 and game.stat("gold")==0)
	var check = ConfigFile.new()
	assert(check.load(game.SAVE)==OK and check.get_value("Aprendiz 1","gold")==40)
	print("PASS")
	game.voice.stop()
	await create_timer(0.3).timeout
	quit()
