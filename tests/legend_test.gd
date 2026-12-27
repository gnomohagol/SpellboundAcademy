extends SceneTree
const Battle = preload("res://battle.gd")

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
	for id in Battle.SKILLS:
		var b = Battle.new()
		b.pet_id = id
		b.pet_stage = 1
		b.hp = 30
		b.mana = 0
		assert(b.assist() and not b.assist())
		match id:
			"owl": assert(b.clue)
			"fox": assert(b.hp==48)
			"otter": assert(b.mana==2)
			"unicorn": assert(b.shield)
			"dragon": assert(b.power==15)
			"lynx": assert(b.power==12)
		b.encounter(0)
		assert(not b.skill_used and b.power==0 and not b.clue and not b.shield)
	var fight = Battle.new()
	fight.hp = 1
	assert(fight.drink(4) and not fight.drink(0))
	fight.resolve("attack",false)
	assert(fight.hp==25 and fight.rescue and not fight.revive)
	assert(fight.drink(3))
	fight.resolve("attack",false)
	assert(fight.hp==25 and not fight.shield)
	assert(fight.drink(2))
	fight.resolve("attack",true)
	assert(fight.slime_hp==10 and fight.power==0)
	assert(fight.drink(0) and fight.hp==45)
	var game = load("res://academy.tscn").instantiate()
	root.add_child(game)
	game.menu.enter(0)
	game.put("alias","Luna")
	game.put("xp",30)
	assert(game.trials._award("order:test",Vector2i(3,5))==Vector2i(3,0))
	assert(game.stat("xp")==30)
	game.put("xp",60)
	game.put("pets",{"owl":9})
	game.put("pet","owl")
	game.put("satchel_v1",{"potions":[1,1,1,1,1]})
	for id in game.codexbook.ids(): assert(ResourceLoader.exists("res://bestiary/"+id+".wav"))
	for i in 5:
		game.campus.open()
		if i==0: await capture("campus")
		game.campus.extras[i].pressed.emit()
		assert(game.overlay()==[game.codexbook,game.codexbook,game.satchel,game.satchel,game.trials][i])
		game.overlay().close()
	game.forest.visit(0)
	var f = game.forest
	f.start_turn()
	f.support()
	await capture("support")
	f.use_companion()
	assert(f.fight.clue and f.companion.skill_text=="Word clue")
	f.support()
	f.use_potion(2)
	assert(game.satchel.count(2)==0 and f.fight.power==20)
	f.choose("attack")
	await capture("clue")
	f.fight.slime_hp = 1
	f.check(f.word.word)
	assert(game.codexbook.kills("b0")==1 and game.satchel._stock().ingredients.leaf==1)
	f.leave()
	assert(game.codexbook.wear_title("first"))
	assert(game.profile_button.text.contains("Brave Beginner"))
	game.codexbook.open()
	game.codexbook.pronounce()
	assert(game.voice.stream.resource_path=="res://bestiary/b0.wav")
	game.codexbook.close()
	game.voice.stop()
	game.student.stop()
	await create_timer(.5).timeout
	print("PASS")
	quit()
