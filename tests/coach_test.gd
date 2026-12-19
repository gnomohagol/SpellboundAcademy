extends SceneTree

func _initialize():
	if OS.get_environment("SPELL_TEST")!="1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func run():
	var game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	game.menu.enter(2)
	game.put("alias","Luna")
	var coach = game.coach
	for success in [true,false]:
		var seen := []
		for i in 8:
			var phrase = coach.draw(success)
			assert(phrase not in seen and "%s" in phrase)
			seen.append(phrase)
		assert(coach.draw(success)!=seen.back())
	for grade in [6,7]:
		game.grade = grade
		game.reset_round()
		var first = game.db.filter(func(row): return row.grade==grade and row.get("stage",0)==1).size()
		for i in first+16:
			assert(game.current.stage == (1 if i<first else 2))
			game.next_word()
		game.reset_round()
	game.field.text = game.current.word
	game.submit()
	assert(coach.pending.is_empty())
	game.submit()
	for success in [true,false]:
		coach.remaining[game.profile] = 1
		game.field.text = game.current.word if success else "cat"
		game.submit()
		assert("Luna" in coach.pending)
		assert(coach.remaining[game.profile] in [3,4,5])
		await game.student.finished
		if not success:
			assert(game.voice.playing and game.voice.stream.resource_path.ends_with("_word.wav"))
			await game.voice.finished
		while not coach.pending.is_empty(): await process_frame
		assert(game.voice.playing and game.voice.stream.resource_path == "")
		assert(not game.student.playing)
		game.submit()
		assert(game.voice.stream.resource_path.ends_with("_word.wav"))
	coach.remaining[game.profile] = 1
	game.field.text = game.current.word
	game.submit()
	game.submit()
	assert(coach.pending.is_empty())
	game.voice.stop()
	await create_timer(0.25).timeout
	print("PASS")
	quit()
