extends SceneTree
var game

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
	game.menu.enter(2)
	game.profile = "Codex test"
	game.put("alias","Luna")
	game.put("model",2)
	game.put("xp",45)
	game.put("gold",0)
	game.reset_round()
	var book = load("res://codexbook.gd").new()
	game.add_child(book)
	book.setup(game)
	assert(not book.visible and book.trophy_count()==0 and book.title_text()=="Apprentice")

	# Todas las fichas tienen arte, texto y debilidades del motor de combate.
	assert(book.ids().size()==41)
	for id in book.ids():
		var data = book.info(id)
		assert(data.name!="" and data.lore!="" and data.weak.size()>0 and data.power!="")
		var art = book.portrait(id)
		assert(art.atlas!=null and Rect2(Vector2.ZERO,art.atlas.get_size()).encloses(art.region))
	assert(book.info("b4").weak_text=="Light (+30 damage)")
	assert(book.info("g4").weak==["light"])
	assert(book.info("p20").name=="Mimic" and book.info("p20").weak==["fire"])

	# Victorias, sortilegios e intentos.
	book.victory(0,false)
	book.victory(0,true)
	book.victory(0,true,0)
	book.victory(0,true,0)
	book.victory(12,false)
	book.victory(0,true,99)
	assert(book.kills("b0")==1 and book.kills("g0")==1 and book.kills("p0")==2)
	assert(book.species_count()==3 and "first" in book.unlocked())
	assert(game.stat("gold")==0)
	book.victory(1,false)
	book.victory(1,true)
	assert(game.stat("gold")==30 and "curious" in book.unlocked())
	book.victory(1,true)
	assert(game.stat("gold")==30)
	for i in 10: book.attempt(true)
	book.attempt(false)
	assert("streak" in book.unlocked() and not "words" in book.unlocked())
	for element in load("res://battle.gd").ELEMENTS: book.cast(element)
	book.cast("dance")
	for i in 10: book.cast("heal")
	assert("elements" in book.unlocked() and "healer" in book.unlocked())
	assert(book.trophy_count()==book.unlocked().size())

	# Títulos.
	assert(not book.wear_title("complete"))
	assert(book.wear_title("first") and book.title_text()=="Brave Beginner")

	# Persistencia y aislamiento por perfil.
	var saved = game.Progress.new(game.SAVE).get_stat("Codex test","codex_v1",{})
	assert(saved.kills.p0==2 and saved.title=="first" and saved.paid==1 and saved.best==10)
	game.profile = "Another apprentice"
	assert(book.species_count()==0 and book.trophy_count()==0 and book.title_text()=="Apprentice")
	# Las partidas antiguas reconocen los jefes ya superados.
	game.put("cleared",2)
	assert(book.kills("b0")==1 and book.kills("b1")==1 and book.kills("b2")==0)
	game.profile = "Codex test"

	# Interfaz.
	book.open()
	assert(book.visible and book.tab==0 and book.panel.has_node("card_b0"))
	await capture("bestiary")
	for i in 4:
		book.turn_page(1)
		await capture("bestiary_%d" % (i+2))
	assert(book.page==4 and book.selected=="p16")
	book.turn_page(1)
	assert(book.page==4)
	book.show_tab(1)
	assert(book.panel.has_node("title_first"))
	await capture("achievements")
	book.close()
	assert(not book.visible)
	book.open(1)
	assert(book.tab==1)
	book.close()
	game.voice.stop()
	game.student.stop()
	await create_timer(.5).timeout
	print("PASS")
	quit()
