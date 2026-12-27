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
	var items = []
	game.toggle_shop()
	for element in scene.Battle.ELEMENTS:
		var suffix = scene.Battle.ELEMENTS[element][0]
		items.append("Bastón de "+suffix)
		if element!="fire": items.append("Hechizo de "+suffix)
		game.shop.select("Bastón de "+suffix)
		await capture("staff_"+element)
	game.toggle_shop()
	game.put("items",items)
	game.enter_forest()
	scene.visit(0)
	scene.set_process(false)
	var clips = []
	for key in scene.SpellFX.TINT:
		scene.fight.hp = 35
		scene.fight.slime_hp = 45
		scene.fight.mana = 2
		scene.start_turn()
		scene.choose(key)
		scene.check(scene.word.word)
		assert(scene.success and scene.effects.playing)
		var clip = scene.effects.stream
		assert(clip.resource_path.ends_with("spell_"+key+".wav"))
		assert(clip.get_length()>.8 and clip not in clips)
		if key in ["ice","light","lightning"]:
			assert(absf(clip.get_length()-1.86)<.01)
		clips.append(clip)
		scene.elapsed = scene.move_duration*.33
		scene.queue_redraw()
		await capture("cast_"+key)
		scene.elapsed = scene.move_duration*.52
		scene.queue_redraw()
		await capture("hit_"+key)
	assert(clips.size()==8)
	scene.effects.stop()
	scene.sound.stop()
	await create_timer(1.2).timeout
	game.set_process(false)
	game.soundtrack.stop_music()
	await create_timer(.3).timeout
	print("PASS")
	quit()
