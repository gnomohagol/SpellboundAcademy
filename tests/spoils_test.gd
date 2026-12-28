extends SceneTree

var game
var vault
var events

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
	game.profile = "Treasure"
	game.put("alias","Willow")
	game.put("xp",45)
	game.put("gold",0)
	game.put("cleared",10)
	game.refresh()
	await capture("classroom")
	vault = game.spoils
	events = game.events
	assert(vault.bonus()=={"atk":0,"def":0,"mana":0})
	vault.open()
	vault.toggle(9)
	assert(vault.grant(9)=="" and vault.bonus().atk==0)
	await capture("locked")
	# Older players may have opened a chest before the vault existed.
	var routes = {}
	for i in 10: routes[str(i)] = {"hits":2}
	game.put("adventure_v1",routes)
	vault.open()
	assert(vault.grant(9)=="Legendary · Clockwork Ring")
	vault.toggle(0)
	assert(vault.bonus().atk==2)
	vault.toggle(9)
	vault.toggle(7)
	vault.toggle(8)
	assert(vault.bonus()=={"atk":8,"def":4,"mana":2})
	await capture("vault")
	vault.show_tab(true)
	for i in 10:
		var art = vault.Relics.icon(i)
		assert(Rect2(Vector2.ZERO,art.atlas.get_size()).encloses(art.region))
	await capture("relics")
	vault.open_gear()
	assert(game.shop.visible and not vault.visible)
	await capture("equipment")
	vault.open()
	assert(not vault.relic_tab and not game.shop.visible)
	assert(vault.bonus()=={"atk":8,"def":4,"mana":2})
	var saved = game.Progress.new(game.SAVE)
	assert(vault.equipped_bonus(saved,"Treasure")==vault.bonus())
	assert(vault.equipped_bonus(saved,"Someone else").atk==0)
	game.progress.load_error = ERR_CANT_CREATE
	vault.toggle(9)
	assert(vault.bonus().atk==8)
	game.progress.load_error = OK
	vault.toggle(9)
	assert(vault.bonus().atk==2)
	vault.close()
	var scene = game.forest
	var a = scene.adventure
	game.enter_forest()
	a.z = 4
	a.show_treasure()
	await capture("crown")
	a.equip_prize()
	assert(vault.equipped(game.progress,game.profile).Brooch==4)
	assert(vault.equipped(game.Progress.new(game.SAVE),game.profile).Brooch==4)
	await capture("crown_equipped")
	# Visit both completed trials in every region. Their encounters must differ.
	seed(762)
	var kinds = []
	for zone in 10:
		var first = ""
		for stop in [1,3]:
			routes[str(zone)] = {"accepted":true,"hits":2,"trials":10,"pos":stop}
			game.put("adventure_v1",routes)
			a.explore(zone)
			assert(events.trigger(a) and events.visible and a.mode=="event")
			assert(events.kind!=first)
			first = events.kind
			if first not in kinds:
				kinds.append(first)
				await capture(first)
			events.leave()
			assert(events.pending(zone,stop)==first)
			assert(events.trigger(a) and events.kind==first)
			var coins = game.stat("gold")
			if first==events.MIMIC:
				events.fight()
				assert(scene.skirmish and scene.beast==20 and not events.visible)
				scene.resume_trail()
				assert(events.trigger(a) and events.kind==events.MIMIC)
				events.fight()
				scene.start_turn()
				scene.fight.slime_hp = 1
				scene.choose("attack")
				scene.check(scene.word.word)
				scene.resume_trail()
				assert(events.pending(zone,stop)=="")
			else:
				if first==events.RIDDLE:
					events.choose("incorrect")
					assert(game.stat("gold")==coins and not events.finished)
				events.choose(events.answer if first==events.RIDDLE else "gold")
				assert(events.finished and game.stat("gold")>coins)
				var reward = game.stat("gold")
				events.choose("gold")
				assert(game.stat("gold")==reward)
				events.leave()
			assert(a.mode=="trail" and not events.trigger(a))
	assert(kinds.size()==3)
	assert(game.Progress.new(game.SAVE).get_stat(game.profile,events.KEY,{}).size()==20)
	routes["0"] = {"accepted":true,"hits":2,"trials":10,"guardian":true,"pos":4}
	game.put("adventure_v1",routes)
	a.explore(0)
	a.arrive(5)
	assert(a.mode=="trail" and a.current_stop()==5 and a.passed(5))
	await capture("guardian")
	a.battle(true)
	assert(scene.skirmish and scene.beast==-1)
	scene.world()
	game.voice.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
