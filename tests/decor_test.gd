extends SceneTree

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
	game.profile = "Decor"
	game.put("alias","Willow")
	game.put("xp",45)
	var a = game.forest.adventure
	var state = {}
	for i in 10: state[str(i)] = {"hits":2,"done":true}
	game.put("adventure_v1",state)
	a.room()
	var seen = []
	for row in 4:
		game.put("pet","dragon")
		game.put("pets",{"dragon":[30,8,17,0][row]})
		a.render_room()
		assert(a.sleep_stage==[3,1,2,0][row])
		for slot in 5:
			var id = [[0,1,2,3,4],[8,5,9,6,11],[10,7,13,12,17],[14,15,18,16,19]][row][slot]
			assert(a.SLOT[id]==slot)
			if slot==2: assert(a.GIFTS[id].ends_with("Charm"))
			var art = a.decor_icon(id)
			assert(art and Rect2(Vector2.ZERO,art.atlas.get_size()).encloses(art.region))
			assert(not art.region in seen)
			seen.append(art.region)
			a.choose_slot(slot)
			a.try_item(id)
			a.place_item()
			assert(game.stat("adventure_v1").room[str(slot)]==id)
		a.choose_slot(row)
		await capture("decor"+str(row))
		a.next_theme()
	assert(seen.size()==20)
	for pet in game.nursery.IDS:
		game.put("pet",pet)
		for stage in 4:
			game.put("pets",{pet:[0,5,15,30][stage]})
			a.render_room()
			assert(a.sleep_stage==stage and a.sleep_row==game.nursery.IDS.find(pet))
			assert(a.SLEEPING.get_height()>=(a.sleep_row+1)*320)
		await capture("sleep_"+pet)
	game.put("pet","")
	a.render_room()
	assert(a.sleep_stage==-1 and a.sleep_row==-1)
	a.wardrobe()
	assert(game.spoils.visible)
	game.spoils.close()
	game.voice.stop()
	game.student.stop()
	await create_timer(.4).timeout
	print("PASS")
	quit()
