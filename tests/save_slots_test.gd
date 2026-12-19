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
	var menu = game.menu
	assert(menu.slots.size()==6)
	menu.select_slot(5)
	assert(menu.actions["Continue"].disabled)
	await capture("start")
	menu.slots[5].pressed.emit()
	menu.actions["New game"].pressed.emit()
	assert(not menu.visible and game.stat("xp")==0 and game.actors.model==menu.HOODED)
	await capture("hood")
	menu.start()
	assert(menu.actions["Choose character"].disabled)
	menu.actions["Continue"].pressed.emit()
	for i in 3:
		game.edit_profile()
		assert(not menu.visible and game.actors.model==menu.HOODED)
		game.field.text = game.current.word
		game.submit()
		game.submit()
	assert(menu.visible and menu.choices.size()==6 and game.stat("xp")==45)
	await capture("unlocked")
	menu.choices[5].pressed.emit()
	menu.reveal()
	await create_timer(2.2).timeout
	assert(menu.naming and game.actors.costume.visible)
	menu.nickname.text = "Pip"
	menu.confirm()
	while menu.busy: await process_frame
	assert(not menu.visible and game.stat("model")==5 and game.stat("alias")=="Pip")
	await capture("gnome")
	game.put("gold",55)
	game.put("items",["Bastón de fuego","Capa de estrellas","Armadura de plata"])
	for item in game.stat("items"): game.progress.equip(game.profile,item)
	game.put("xp",105)
	game.put("cleared",4)
	game.put("adventure_v1",{"0":{"hits":1}})
	game.put("pets",{"dragon":{"xp":4}})
	game.progress.set_stat("Aprendiz 1","alias","Robin")
	game.persist()
	game.toggle_shop()
	game.shop.select("Bastón de fuego")
	await capture("gear5")
	game.toggle_shop()
	menu.start()
	await capture("slots")
	menu.actions["Choose character"].pressed.emit()
	menu.choices[4].pressed.emit()
	menu.confirm()
	assert(game.stat("model")==4 and game.stat("gold")==55)
	game.toggle_shop()
	game.shop.select("Bastón de fuego")
	await capture("gear4")
	game.toggle_shop()
	menu.start()
	menu.actions["Reset character"].pressed.emit()
	await capture("reset")
	menu.actions["Cancel"].pressed.emit()
	assert(game.stat("gold")==55)
	menu.actions["Reset character"].pressed.emit()
	menu.actions["Reset"].pressed.emit()
	menu.actions["Continue"].pressed.emit()
	assert(game.stat("alias")=="Pip" and game.stat("model")==4 and game.stat("xp")==0)
	assert(game.actors.model==menu.HOODED)
	game.edit_profile()
	assert(not menu.visible)
	for key in ["gold","items","pets","equipment","cleared","adventure_v1"]:
		assert(not game.progress.data.has_section_key("Aprendiz 6",key))
	menu.start()
	menu.actions["Delete save"].pressed.emit()
	menu.actions["Delete"].pressed.emit()
	var saved = game.Progress.new(game.SAVE)
	assert(not saved.data.has_section("Aprendiz 6") and saved.get_stat("Aprendiz 1","alias")=="Robin")
	assert(menu.actions["Continue"].disabled)
	game.voice.stop()
	await create_timer(.25).timeout
	print("PASS")
	quit()
