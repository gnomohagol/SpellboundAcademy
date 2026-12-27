extends SceneTree
const Gear = preload("res://regalia.gd")
const Hero = preload("res://hero.gd")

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
	var game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	game.menu.enter(2)
	game.profile = "Wardrobe"
	game.put("alias","Willow")
	game.put("xp",45)
	game.hide()
	var backdrop = ColorRect.new()
	backdrop.color = Color("172038")
	backdrop.size = Vector2(1672,941)
	root.add_child(backdrop)
	var cloaks = Gear.CLOAKS+["Capa de estrellas"]
	var cells = []
	for item in Gear.WEAPONS+cloaks:
		var icon = Gear.icon(item)
		assert(icon and Rect2(Vector2.ZERO,icon.atlas.get_size()).encloses(icon.region))
		assert(not icon.region in cells)
		cells.append(icon.region)
	var heroes = []
	for i in 6:
		var hero = Hero.new()
		root.add_child(hero)
		hero.position = Vector2(285+551*(i%3),449+466*(i/3))
		hero.scale = Vector2.ONE*.82
		heroes.append(hero)
	for page in 2:
		for i in 6:
			var hero = heroes[i]
			game.put("model",i)
			var j = page*6+i
			var kit = game.progress.loadout(game.profile)
			kit.weapon = Gear.WEAPONS[[8,2,3,7,5,6,0,1,4,8,7,2][j]]
			kit.cape = cloaks[[0,3,2,1,5,6,10,4,7,8,9,3][j]]
			hero.setup(game,kit)
			assert(hero.model==i)
			hero.cast("",0)
		await capture("wardrobe"+str(page))
		for hero in heroes: hero.cast("lightning",.32)
		await capture("raised"+str(page))
	game.voice.stop()
	game.student.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
