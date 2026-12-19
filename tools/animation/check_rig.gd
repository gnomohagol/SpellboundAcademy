extends SceneTree

func _initialize():
	if OS.get_environment("SPELL_TEST") != "1" or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		quit(1)
		return
	call_deferred("run")

func run():
	var game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var rig = game.get_child(2)
	assert(rig.energy.size() == 192)
	for part in rig.joints.values():
		assert(not Geometry2D.triangulate_polygon(part.polygon).is_empty(),part.name)
	assert(rig.joints.Beard.get_parent() == rig.joints.Wizard)
	game.speak("sentence")
	var peak := 0.0
	for i in 80:
		await process_frame
		peak = maxf(peak,rig.mouth)
	assert(peak > 0.05 and rig.action > 0.1)
	game.field.text = game.current.word
	game.submit()
	await create_timer(0.13).timeout
	assert(rig.cheer < 0.5 and rig.joints.Wing.rotation < -0.15)
	game.profile = "Aprendiz 2"
	game.reset_round()
	await process_frame
	await process_frame
	assert(rig.cheer >= 10)
	game.voice.stop()
	await create_timer(0.35).timeout
	print("RIG PASS")
	quit()
