extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var score = preload("res://soundtrack.gd").new()
	root.add_child(score)
	var mock = {"forest":{"sound":{"playing":false}},"voice":{"playing":false},"student":{"playing":false}}
	score.setup(mock)
	assert(not score.player.playing)
	for zone in score.TRACKS.size():
		score.play_region(zone)
		var clip = score.player.stream
		assert(score.region==zone and score.player.playing and clip.loop)
		assert(clip.get_length()>20 and clip.get_length()<46)
		assert(clip.resource_path.ends_with(score.TRACKS[zone]+".ogg"))
		score.play_region(zone)
		assert(score.player.stream==clip)
	score._process(2)
	assert(is_equal_approx(score.player.volume_db,score.AMBIENT_DB))
	mock.forest.sound.playing = true
	score._process(.15)
	assert(is_equal_approx(score.player.volume_db,score.SPEECH_DB))
	mock.forest.sound.playing = false
	score._process(.1)
	assert(is_equal_approx(score.player.volume_db,score.SPEECH_DB))
	score._process(1)
	assert(is_equal_approx(score.player.volume_db,score.AMBIENT_DB))
	assert(not score.toggle() and not score.player.playing)
	score.play_region(4)
	assert(score.region==4 and not score.player.playing)
	assert(score.toggle() and score.player.playing and score.player.stream.resource_path.ends_with("castle.ogg"))
	score.stop_music()
	assert(score.region==-1 and not score.player.playing)
	score.queue_free()
	await create_timer(.45).timeout
	print("PASS")
	quit()
