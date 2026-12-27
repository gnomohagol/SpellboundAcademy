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
	shop.select("Leaf Cloak")
	shop.apply_item()
	assert(not game.progress.owns(game.profile,"Leaf Cloak"))
	game.toggle_shop()
	game.enter_forest()
	await capture("map0")
	scene.visit(4)
	assert(scene.phase=="map")
	# Una victoria con errores abre la región siguiente y permite volver por la capa.
	scene.visit(0)
	while scene.fight.status()=="playing":
		scene.start_turn()
		scene.choose("attack")
		scene.check("wronganswer" if scene.turn==1 else scene.word.word)
		scene.sound.stop()
		scene.elapsed=2
		scene._process(0.01)
	assert(scene.phase=="won" and game.progress.cleared(game.profile)==1)
	assert(not game.progress.owns(game.profile,"Leaf Cloak"))
	scene.world()
	for i in scene.PLACES.size():
		game.put("model",i%4)
		# Later encounters assume the artefacts earned on the trail.
		if i>=7:
			var chests = {}
			for n in i+1: chests[str(n)] = {"hits":2}
			game.put("adventure_v1",chests)
		scene.visit(i)
		assert(scene.phase=="intro" and scene.zone==i)
		if i<7: assert(scene.fight.attack_damage==23 and scene.fight.protection==3 and scene.fight.mana==3)
		else: assert(scene.fight.attack_damage>=31 and scene.fight.protection>=7 and scene.fight.mana>=6)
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
	game.toggle_shop()
	for item in game.Progress.CLOAKS:
		assert(game.progress.owns(game.profile,item))
		assert(not game.progress.award_cloak(game.profile,game.Progress.CLOAKS.find(item)))
		shop.select(item)
		shop.apply_item()
		assert(shop.doll.kit.cape==item)
	await capture("cloaks")
	var saved = game.Progress.new(game.SAVE)
	assert(saved.cleared("Ensayo")==10 and saved.cleared("Nuevo")==0)
	assert(saved.equipped("Ensayo","cape")=="Brass Cloak")
	assert(not saved.owns("Nuevo","Leaf Cloak"))
	game.voice.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
