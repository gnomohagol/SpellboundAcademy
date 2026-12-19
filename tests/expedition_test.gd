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
	game.profile = "Ensayo"
	game.put("alias","Luna")
	game.put("gold",500)
	game.put("xp",45)
	game.refresh()
	game.toggle_shop()
	var shop = game.shop
	for item in ["Bastón lunar","Armadura de plata","Capa de estrellas","Espada de ámbar"]:
		var gold = game.stat("gold")
		shop.select(item)
		assert(game.stat("gold")==gold and not game.progress.owns(game.profile,item))
		await capture(item.split(" ")[0])
		shop.apply_item()
		assert(game.stat("gold")==gold-game.CATALOG[item])
		shop.apply_item()
		assert(game.progress.equipped(game.profile,game.Progress.EQUIPMENT_SLOTS[item])==item)
	assert(shop.doll.kit.weapon=="Espada de ámbar")
	shop.apply_item()
	assert(shop.doll.kit.weapon=="" and game.progress.equipped(game.profile,"weapon")=="")
	shop.apply_item()
	assert(shop.doll.kit.weapon=="Espada de ámbar")
	game.toggle_shop()
	game.enter_forest()
	await capture("map0")
	scene.visit(4)
	assert(scene.phase=="map")
	for i in 5:
		game.put("model",i%4)
		scene.visit(i)
		assert(scene.phase=="intro" and scene.zone==i)
		assert(scene.fight.attack_damage==23 and scene.fight.protection==3 and scene.fight.mana==3)
		assert(scene.fight.slime_hp==45+i*15)
		scene.start_turn()
		await capture("zone"+str(i))
		while scene.fight.status()=="playing":
			scene.choose("attack")
			scene.check(scene.word.word)
			scene.sound.stop()
			scene.elapsed=2
			scene._process(0.01)
			if scene.phase=="playing": scene.start_turn()
		assert(scene.phase=="won")
		scene.world()
		assert(game.progress.cleared(game.profile)==i+1)
		await capture("map"+str(i+1))
	scene.leave()
	var saved = game.Progress.new(game.SAVE)
	assert(saved.cleared("Ensayo")==5 and saved.cleared("Nuevo")==0)
	game.voice.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
