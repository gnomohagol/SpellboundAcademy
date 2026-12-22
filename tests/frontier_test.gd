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
	game.put("cleared",7)
	game.put("items",["Bastón de luz","Hechizo de luz","Hechizo de rayo"])
	game.put("pets",{"otter":30,"lynx":30,"unicorn":30})
	game.put("pet","lynx")
	game.refresh()
	game.nursery.open()
	game.nursery.turn_page()
	await capture("pets")
	game.nursery.close()
	game.enter_forest()
	scene.set_process(false)
	for i in 3:
		game.put("pet","lynx" if i==2 else "")
		game.put("equipment", {"weapon":"Bastón de luz"} if i>0 else {})
		scene.visit(4)
		scene.start_turn()
		var value = [42,48,57][i]
		var found = false
		for b in scene.controls.get_children():
			if b is Button and b.text.begins_with("Light Spell"):
				assert(b.text.contains(str(value)))
				found = true
		assert(found)
		if i==2: await capture("dragon")
		scene.choose("light")
		scene.check(scene.word.word)
		assert(scene.fight.enemy_max-scene.fight.slime_hp==value)
	for z in [5,6]:
		scene.visit(z)
		scene.queue_redraw()
		scene.start_turn()
		await capture("boss"+str(z))
	scene.world()
	scene.adventure.journal()
	await capture("journal")
	game.voice.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
