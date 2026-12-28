extends Control
const Battle = preload("res://battle.gd")
const Heraldry = preload("res://heraldry.gd")
const BACK = preload("res://art/forest.png")
const DUEL = preload("res://art/duel.png")
const GOLD = Color("ffda85")
var game
var adventure = preload("res://adventure.gd").new()
var fight
var phase = "intro"
var move = ""
var word = {}
var bags = {}
var line = LineEdit.new()
var sound = AudioStreamPlayer.new()
const SpellFX = preload("res://spell_fx.gd")
var effects = AudioStreamPlayer.new()
var controls = Control.new()
var hp_text
var foe_text
var weakness_text
var life = ProgressBar.new()
var enemy = ProgressBar.new()
var turn = 1
var clock = 0.0
const Magic = preload("res://luminous.gd")
var charged_cast = false
var elapsed = 3.0
var foe_fx = preload("res://enemy_fx.gd").new()
var companion = preload("res://companion_fx.gd").new()
var hp_before = 0
var enemy_before = 0
var move_duration = 1.1
var success = false
var message = ""
var perfect = true
var unlocked = false
var stored = true
var hidden_controls := []

func frame(x,y,w,h,parent=self):
	var p = game.place(Panel.new(),x,y,w,h,parent)
	Heraldry.banner(p,Vector2(w,h))
	return p

func label(text,x,y,w,h,sz,parent,color=GOLD):
	var l = game.place(Label.new(),x,y,w,h,parent)
	Heraldry.ink(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Heraldry.inked(color))
	l.text = text
	return l

func button(title,x,y,w,callback,tint="225650",enabled=true):
	var b = game.place(Button.new(),x,y,w,72,controls)
	b.text = title
	b.disabled = not enabled
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",26)
	preload("res://heraldry.gd").plaque(b,tint)
	b.pressed.connect(callback)
	return b

func _ready():
	game = get_parent()
	size = Vector2(1672,941)
	add_child(sound)
	add_child(effects)
	frame(40,34,472,119)
	frame(1160,34,472,162)
	frame(581,34,510,82)
	heading = label("Enchanted Forest",581,34,510,82,37,self)
	hp_text = label("",48,43,456,54,26,self)
	weakness_text = label("",1168,135,456,45,24,self,Color("ffdb86"))
	foe_text = label("",1168,43,456,54,26,self)
	for bar in [life,enemy]:
		game.place(bar,70 if bar==life else 1190,106,412,22,self)
		bar.show_percentage = false
		bar.max_value = 60 if bar==life else 45
		bar.add_theme_stylebox_override("background",game.box("081b20"))
		bar.add_theme_stylebox_override("fill",game.box("47d9bb" if bar==life else "a0d950"))
	frame(82,644,1508,268)
	add_child(controls)
	game.place(line,377,781,567,72,self)
	line.placeholder_text = "Type the word"
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.max_length = 32
	Heraldry.field(line)
	line.text_submitted.connect(check)
	line.hide()
	pet_badge = label("",34,160,480,53,17,self)
	pet_badge.add_theme_stylebox_override("normal",Heraldry.paper(Heraldry.SCROLL,34))
	add_child(hero_view)
	add_child(foe_fx)
	add_child(companion)
	world_panel.size = size
	add_child(world_panel)
	add_child(adventure)
	adventure.setup(self)
	world_panel.hide()
	hide()

const PLACES = ["Enchanted Forest","Ruined Tower","Crystal Glacier","Ash Volcano","Midnight Castle","Sunken Temple","Sky Citadel","Cursed Desert","Mushroom Grove","Clockwork City"]
const WILD = ["Forest Spider","Skeleton Guard","Frost Wolf","Lava Bat","Shadow Wraith","Coral Crab","Storm Falcon","Mummy","Thorn Wolf","Iron Knight"]
const WILD_RECTS = [Rect2(843,51,400,310),Rect2(28,391,374,394),Rect2(414,400,414,380),Rect2(835,413,416,302),Rect2(12,803,391,425)]
const REALM = preload("res://art/realm.png")
var skirmish = false
var beast = -1
const FAUNA = preload("res://art/fauna.png")
const REALM2 = preload("res://art/realm2.png")

# The painted silhouettes extend beyond a regular grid, especially the wolf and titan.
const REALM2_RECTS = [
	[Rect2(20,32,320,315),Rect2(366,94,328,247),Rect2(723,31,332,314),Rect2(1086,13,355,338)],
	[Rect2(15,456,325,237),Rect2(372,379,293,314),Rect2(695,399,381,288),Rect2(1098,364,343,338)],
	[Rect2(4,765,339,285),Rect2(367,761,322,288),Rect2(704,724,333,350),Rect2(1067,716,375,357)],
]

func frontier_sprite(row,column):
	return REALM2_RECTS[row][column]

# Carga diferida: si falta el dibujo, el Mimic usa una silueta de la fauna.
func mimic_art():
	return load("res://art/mimic.png") if ResourceLoader.exists("res://art/mimic.png") else null

func enemy_atlas(guardian,monster=-1):
	if monster==Battle.MIMIC:
		var art = mimic_art()
		return art if art else FAUNA
	if zone>=7: return REALM2
	if monster>=0: return FAUNA
	if zone>=5: return EXTRA
	if guardian: return REALM
	return MONSTERS if zone>0 else DUEL

func beast_rect(id):
	if id==Battle.MIMIC:
		var art = mimic_art()
		if art: return Rect2(Vector2.ZERO,art.get_size())
		id = 0
	if id>=14 and id<20: return frontier_sprite(floori(id/2.0)-7,id%2)
	var cell = FAUNA.get_size()/4.0
	return Rect2(Vector2(id%4,floori(id/4.0))*cell,cell)


const EXTRA = preload("res://art/frontier.png")
const VISTAS = [preload("res://art/temple.png"),preload("res://art/citadel.png"),preload("res://art/desert.png"),preload("res://art/grove.png"),preload("res://art/clockwork.png")]

func foe_rect(guardian):
	if zone>=7: return frontier_sprite(zone-7,2 if guardian else 3)
	if zone<5: return WILD_RECTS[zone] if guardian else (region(MONSTERS) if zone>0 else Rect2(887,0,887,887))
	var cell = EXTRA.get_size()*.5
	return Rect2(Vector2(zone-5,0 if guardian else 1)*cell,cell)

func landscape(canvas):
	var screen = Rect2(0,0,1672,941)
	if zone==0: canvas.draw_texture_rect(BACK,screen,false)
	elif zone>=5: canvas.draw_texture_rect(VISTAS[zone-5],screen,false)
	else: canvas.draw_texture_rect_region(SCENES,screen,region(SCENES))

func opponent():
	if beast>=0: return Battle.PACK[beast][0]
	return WILD[zone] if skirmish else FOES[zone]

const FOES = ["Forest Slime","Tower Goblin","Ice Golem","Fire Salamander","Amethyst Dragon","Abyssal Serpent","Solar Gryphon","Pharaoh","Spore Queen","Bronze Titan"]
const PINS = [Vector2(210,587),Vector2(508,291),Vector2(845,539),Vector2(1160,254),Vector2(1491,473),Vector2(1160,684),Vector2(785,196),Vector2(522,711),Vector2(215,383),Vector2(1438,155)]
const SCENES = preload("res://art/scenes.png")
const MONSTERS = preload("res://art/foes.png")
var owl_guard = 0
var pet_badge
var zone = 0
var heading
var hero_view = preload("res://hero.gd").new()
var landing_pose = preload("res://cast_pose.gd").new()
var world_panel = Control.new()
var stage = 1
var weapon_name = ""

func world(keep_music=false):
	adventure.close()
	if game.stat("xp")<45 or game.stat("alias","")=="": return
	if not keep_music: stop_music()
	pause_academy()
	phase = "map"
	sound.stop()
	effects.stop()
	line.hide()
	hero_view.hide()
	companion.reset()
	foe_fx.reset()
	world_panel.show()
	for child in world_panel.get_children():
		world_panel.remove_child(child)
		child.queue_free()
	var done = game.progress.cleared(game.profile)
	var map = game.place(TextureRect.new(),0,0,1672,941,world_panel)
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.texture = preload("res://art/land.png")
	map.material = ShaderMaterial.new()
	map.material.shader = preload("res://art/fog.gdshader")
	map.material.set_shader_parameter("edge",[.213,.397,.607,.799,1.3][mini(done,4)])
	frame(462,28,748,92,world_panel)
	label("Adventure Map   ·   %d/%d" % [done,PLACES.size()],462,28,748,92,37,world_panel)
	frame(186,806,1300,95,world_panel)
	var count = 0
	for cloak in game.Progress.CLOAKS:
		if game.progress.owns(game.profile,cloak): count += 1
	var hint = "Win without spelling mistakes to earn a cloak." if count<game.Progress.CLOAKS.size() else "All cloaks collected! Try them on in the shop."
	label("Cloaks %d/%d   ·   %s" % [count,game.Progress.CLOAKS.size(),hint],446,811,1012,84,26,world_panel)
	var diary = button("Journal",1250,38,190,adventure.journal)
	diary.reparent(world_panel,false)
	var back = button("‹  Academy",215,818,221,leave)
	back.reparent(world_panel,false)
	for i in range(mini(PLACES.size(),done+1)):
		var pos = PINS[i]
		var marker = button(("" if i<done else str(i+1)+"   ")+PLACES[i],pos.x-155,pos.y-35,310,adventure.explore.bind(i))
		marker.reparent(world_panel,false)
		marker.add_theme_font_size_override("font_size",23)
		Heraldry.scroll(marker)
		Heraldry.seal(marker,Heraldry.SEAL_GREEN if i<done else Heraldry.SEAL_RED,Vector2(268,42))
		if i==mini(PLACES.size()-1,done): marker.grab_focus()
	controls.hide()

func visit(index,optional=false,monster=-1):
	if index<0 or index>=PLACES.size() or index>game.progress.cleared(game.profile): return
	zone = index
	skirmish = optional
	beast = monster if optional else -1
	open()

func pause_academy():
	game.coach.cancel()
	game.voice.stop()
	game.student.stop()
	game.spelling.clear()
	game.field.release_focus()
	if not visible:
		for node in game.get_children():
			if node != self and node is Control and node.visible:
				hidden_controls.append(node)
				node.hide()
	show()

var ingredient = ""
var assist_clock = -1.0

func open():
	ingredient = ""
	assist_clock = -1.0
	pause_academy()
	world_panel.hide()
	hero_view.show()
	controls.show()
	var score = game.get("soundtrack")
	if score: score.play_region(zone)
	fight = Battle.new()
	fight.configure(game.progress,game.profile)
	fight.encounter(zone,skirmish,beast)
	foe_fx.reset()
	companion.setup(game.nursery,fight)
	owl_guard = maxi(0,fight.pet_stage) if fight.pet_id=="owl" else 0
	pet_badge.visible = fight.pet_stage>0
	if pet_badge.visible:
		pet_badge.text = game.nursery.display_name(fight.pet_id)+" · "+game.nursery.perk(fight.pet_id,fight.pet_stage)
		if fight.pet_path!="":
			var path = game.nursery.PATHS[fight.pet_path]
			pet_badge.text += "\n"+path.name+" path  ·  "+path.effect
	heading.text = PLACES[zone]
	hero_view.setup(game,game.progress.loadout(game.profile))
	weapon_name = "Sword" if hero_view.kit.weapon=="Espada de ámbar" else "Staff"
	enemy.max_value = fight.enemy_max
	bags.clear()
	turn = 1
	charged_cast = false
	elapsed = 3
	move_duration = 1.1
	perfect = true
	unlocked = false
	stored = true
	refresh()
	if not game.progress.owns(game.profile,"Bastón de aprendiz"):
		var items = game.progress.items(game.profile).duplicate()
		items.append("Bastón de aprendiz")
		game.put("items",items)
		game.persist()
	phase = "intro"
	sound.stop()
	if zone==0 and not skirmish:
		sound.stream = preload("res://ceremony/forest.wav")
		sound.play()
	clear()
	var cloak = game.Progress.CLOAKS[zone]
	var quest = cloak+" earned" if game.progress.owns(game.profile,cloak) else "Perfect spelling wins the "+cloak
	if skirmish: quest = "Guardian   ·   %d gold   ·   %d XP" % [fight.gold_reward(),fight.xp_reward()]
	if beast==Battle.MIMIC: quest = "Treasure trap   ·   %d gold   ·   %d XP" % [fight.gold_reward(),fight.xp_reward()]
	elif beast>=0: quest = "Ambush   ·   %d gold   ·   %d XP" % [fight.gold_reward(),fight.xp_reward()]
	label("%s   ·   %s" % [opponent(),quest],120,658,1432,57,38,controls)
	label(fight.guardian_hint() if skirmish else "Counterattack: %d damage on a hit, %d on a miss. Healing prevents a hit." % [maxi(0,5+zone-fight.protection-owl_guard),maxi(0,12+zone-fight.protection-owl_guard)],100,718,1472,46,26,controls,Color.WHITE)
	button("Start battle",576,794,520,start_turn).grab_focus()

func refresh():
	if fight.unicorn_used: pet_badge.text = "Dawn Unicorn · Revival used"
	var hp = fight.hp
	var foe = fight.slime_hp
	if phase=="resolve" and (charged_cast or fight.pet_effect>0 or fight.enemy_strikes):
		if elapsed<(Magic.HIT*Magic.DURATION if charged_cast else .8): foe = enemy_before
		if elapsed<foe_fx.CONTACT and fight.enemy_strikes:
			hp = hp_before
		elif fight.pet_id=="fox" and elapsed<1.88:
			hp = fight.hp-fight.pet_effect
	hp_text.text = "%s   ·   %d/60   ·   Mana %d/%d" % [game.stat("alias","Apprentice"),hp,fight.mana,fight.max_mana]
	hp_text.add_theme_font_size_override("font_size",22 if game.stat("alias","").length()>9 else 26)
	var weaknesses = PackedStringArray()
	for element in fight.weaknesses():
		weaknesses.append(element.capitalize())
	weakness_text.text = "Weak to " + " & ".join(weaknesses) + ("   ·   +%d damage" % fight.weakness_bonus("light") if zone==4 and not skirmish else "   ·   +50%")
	foe_text.text = "%s   ·   %d/%d" % [opponent(),foe,fight.enemy_max]
	life.value = hp
	enemy.value = foe

func clear():
	line.hide()
	for c in controls.get_children():
		controls.remove_child(c)
		c.queue_free()
	button("‹  Map",111,659,210,world,"314247").size.y = 52

func stop_music():
	var score = game.get("soundtrack")
	if score: score.stop_music()

func leave():
	stop_music()
	adventure.close()
	companion.reset()
	foe_fx.reset()
	sound.stop()
	effects.stop()
	hide()
	for node in hidden_controls: node.show()
	hidden_controls.clear()
	game.refresh()
	game.field.grab_focus()
	if not game.answered: game.play_word()

func support():
	if phase!="choose": return
	phase = "support"
	clear()
	label("One potion per turn   ·   One skill per battle   ·   Effects end on exit",338,660,1220,55,26,controls)
	var effects_list = ["+25 HP","+2 mana","+20 next hit","Block a hit","Revive at 25 HP"]
	for i in 5:
		var n = game.satchel.count(i)
		var b = button(effects_list[i]+"  ×"+str(n),116+290*i,730,277,use_potion.bind(i),"385483",n>0 and fight.can_drink(i))
		b.add_theme_font_size_override("font_size",19)
		b.icon = game.satchel.icon(i)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width",42)
	var skill = "Hatch a companion in the Nursery"
	if fight.pet_born():
		skill = game.nursery.display_name(fight.pet_id)+" · "+fight.SKILLS[fight.pet_id]+(" (used)" if fight.skill_used else "")
	button(skill,215,825,805,use_companion,"225650",fight.can_assist())
	button("Back",1050,825,370,start_turn).grab_focus()

func use_companion():
	if phase!="support": return
	var hp = fight.hp
	var mana = fight.mana
	if not fight.assist(): return
	assist_clock = clock
	var caption = fight.SKILLS[fight.pet_id]
	if fight.pet_id=="fox": caption = "+%d HP" % (fight.hp-hp)
	if fight.pet_id=="otter": caption = "+%d mana" % (fight.mana-mana)
	companion.begin(1,caption)
	refresh()
	start_turn()

func use_potion(i):
	if phase!="support" or not fight.can_drink(i): return
	if not game.satchel.consume(i): return
	fight.drink(i)
	refresh()
	start_turn()

func start_turn():
	phase = "choose"
	sound.stop()
	clear()
	var buffs = []
	if fight.power: buffs.append("+%d power"%fight.power)
	if fight.shield: buffs.append("Shield")
	if fight.revive: buffs.append("Revival")
	if fight.clue: buffs.append("Clue")
	label("Turn %d   ·   "%turn+("Choose your move" if buffs.is_empty() else " · ".join(buffs)),324,658,835,55,27,controls)
	var aid = button("Potions & Companion",1165,659,390,support,"583b76")
	aid.size.y = 52
	aid.add_theme_font_size_override("font_size",22)
	var levels = ["Easy","Medium","Hard","Expert"]
	var tier = mini(2,floori(zone/2.0))
	var options = [
		["attack", "%s   ·   %d damage" % [weapon_name,fight.attack_damage+fight.pet_damage_bonus("attack")+fight.power+fight.chain.preview("attack")], "225650", true, tier],
		["fire", "Fireball   ·   %d damage" % (fight.damage("fire")+fight.pet_damage_bonus("fire")+fight.power+fight.chain.preview("fire")), "8c3925", fight.mana>0, tier+1],
		["heal", "Heal   ·   +20 HP", "385483", fight.mana>0 and fight.hp<60, 0],
	]
	for element in fight.known:
		if element=="fire": continue
		var info = Battle.ELEMENTS[element]
		var tint = Color(info[3]).darkened(.59).to_html(false)
		options.append([element, "%s   ·   %d damage" % [info[1],fight.damage(element)+fight.pet_damage_bonus(element)+fight.power+fight.chain.preview(element)], tint, fight.mana>0, tier+1])
	var compact = options.size()>4
	var crowded = options.size()>8
	for i in options.size():
		var opt = options[i]
		var x = 110+(i%4)*366 if options.size()>=4 else 173+453*i
		var width = 350 if options.size()>=4 else 420
		var y = 719+int(i/4)*99 if compact else 753
		if crowded:
			width = 282
			x = 105+(i%5)*294+(147 if i>=5 else 0)
			y = 719+int(i/5)*99
		var action = button(opt[1],x,y,width,choose.bind(opt[0]),opt[2],opt[3])
		if options.size()>=4: action.add_theme_font_size_override("font_size",16 if crowded else 21)
		if compact: action.size = Vector2(width,54)
		if i==0: action.grab_focus()
		var advantage = opt[0] in fight.weaknesses()
		var detail = levels[opt[4]]+("   ·   Free" if i==0 else "   ·   1 mana")
		if advantage: detail += "   ·   +%d vs foe" % fight.weakness_bonus(opt[0])
		# La pista sustituye al detalle para que quepa bajo botones estrechos.
		var hint = fight.chain.hint(opt[0])
		if hint!="": detail = hint
		var font = 20
		if crowded: font = 15 if hint!="" else 17
		label(detail,x,y+(54 if compact else 81),width,38,font,controls,Color("a2ffbb") if advantage or hint!="" else GOLD)

func choose(action):
	if phase!="choose": return
	if not fight.can_use(action): return
	move = action
	stage = 1+mini(2,floori(zone/2.0)) + (1 if move in Battle.ELEMENTS else 0)
	if move=="heal": stage=1
	if not bags.has(stage) or bags[stage].is_empty():
		bags[stage] = game.db.filter(func(row): return row.grade==game.grade and row.get("stage",3 if row.word.length()<=game.grade+1 else 4)==stage)
		bags[stage].shuffle()
	word = bags[stage].pop_back()
	phase = "spell"
	clear()
	var title = Battle.ELEMENTS[move][1] if move in Battle.ELEMENTS else ("Healing" if move=="heal" else weapon_name)
	label(title+"   ·   Listen and type the word",330,664,1012,60,34,controls)
	button("Repeat",141,781,213,listen)
	button("Hear a sentence",967,781,229,listen.bind("sentence"))
	button("Cast",1219,781,293,func(): check(line.text),"835025")
	line.clear()
	line.placeholder_text = "Type the word"
	if fight.clue:
		label("Owl clue   ·   "+word.word.left(2)+"_".repeat(maxi(0,word.word.length()-2)),325,856,1030,48,28,controls)
	line.show()
	listen()

func listen(kind="word"):
	sound.stream = load("res://voice/%s_%s.wav" % [word.word,kind])
	sound.play()
	line.grab_focus()

func check(value):
	if phase!="spell": return
	value = value.strip_edges().to_lower()
	if value.is_empty() or not RegEx.create_from_string("^[a-z]+$").search(value):
		line.clear()
		line.placeholder_text = "Use letters A to Z only"
		listen()
		return
	success = value==word.word.to_lower()
	var old_hp = fight.hp
	var old_foe = fight.slime_hp
	if not fight.resolve(move,success): return
	var grimoire = game.get("grimoire")
	if grimoire: grimoire.record(word,success)
	if success: game.codexbook.cast(move)
	if success and move in SpellFX.TINT:
		effects.stream = load("res://ceremony/spell_"+move+".wav")
		effects.volume_db = -10
		effects.play()
	perfect = perfect and success
	phase = "resolve"
	hp_before = old_hp
	enemy_before = old_foe
	assist_clock = -1.0
	companion.begin(fight.pet_effect)
	foe_fx.begin(fight)
	move_duration = 1.86 if fight.pet_effect>0 or fight.enemy_strikes else 1.1
	charged_cast = success and move in Magic.KEYS
	if charged_cast: move_duration = Magic.DURATION
	if success and move in ["nature","earth"]: landing_pose.sample(hero_view.model,move,.41)
	if success and move=="nature": move_duration = 2.45
	elapsed = 0
	turn += 1
	if not success: bags[stage].insert(maxi(0,bags[stage].size()-2),word)
	sound.stream = load("res://student/%s.wav" % word.word) if success else load("res://voice/%s_word.wav" % word.word)
	sound.play()
	message = "Correct!   ·   Enemy −%d   ·   Health %+d" % [old_foe-fight.slime_hp,fight.hp-old_hp]
	if success and move=="nature": message = "Rooted!   ·   Enemy −%d   ·   No counterattack" % (old_foe-fight.slime_hp)
	if success and move=="ice": message = "Frozen!   ·   Enemy −%d   ·   No counterattack" % (old_foe-fight.slime_hp)
	if success and move=="heal": message = "Healed!   ·   +%d HP" % (fight.hp-old_hp)
	if success and move in fight.weaknesses(): message = "Weakness!   ·   "+message
	if not success: message = "Listen again   ·   %s   ·   Health −%d" % [word.word,old_hp-fight.hp]
	if fight.chain.event!="": message += "   ·   "+fight.chain.event
	if fight.guardian_event!="": message += "   ·   "+fight.guardian_event
	if fight.rescue: message = "Revived with 25 HP   ·   "+word.word
	if fight.claim(game.progress,game.profile):
		game.codexbook.victory(zone,skirmish and beast<0,beast)
		# Guardians also drop the complementary flower in the first region.
		ingredient = game.satchel.grant(zone)
		if skirmish and beast<0:
			var extra = game.satchel.grant((zone+4)%5)
			if extra!="": ingredient += " & "+extra
		if skirmish and beast==Battle.MIMIC:
			game.events.complete()
		if skirmish and beast!=Battle.MIMIC:
			var routes = game.stat("adventure_v1",{}).duplicate(true)
			var route = routes.get(str(zone),{})
			var stop = 8+beast%2 if beast>=0 else 5
			if route.get("pos",0)==stop:
				route["hunt"+str(stop) if beast>=0 else "guardian"] = true
				routes[str(zone)] = route
				game.put("adventure_v1",routes)
		unlocked = not skirmish and perfect and game.progress.award_cloak(game.profile,zone)
		stored = game.progress.save()==OK
	clear()
	refresh()
	label(message,325,659,1245,72,23 if fight.guardian_event!="" or fight.chain.event!="" else 30,controls)
	var caption = "Ready for another spell?" if fight.status()=="playing" else "Battle over"
	if fight.pet_effect>0:
		caption = game.nursery.display_name(fight.pet_id)+"  ·  "+companion.NAMES[fight.pet_id]
	if fight.enemy_strikes:
		var attack = opponent()+"  ·  "+fight.enemy_power()
		if fight.pet_effect>0:
			label(caption,154,773,650,66,28,controls,Color("9bf3df"))
			label(attack,826,773,709,66,28,controls,Color("ffd19a"))
		else: label(attack,160,773,1352,66,32,controls)
	else: label(caption,160,773,1352,66,32,controls)

func outcome():
	phase = fight.status()
	clear()
	if phase=="playing":
		label(message,325,659,1245,72,23 if fight.guardian_event!="" or fight.chain.event!="" else 30,controls)
		button("Next turn",546,779,580,start_turn).grab_focus()
	else:
		var won = phase=="won"
		if won:
			effects.volume_db = 0
			effects.stream = preload("res://ceremony/chimes.wav")
			effects.play()
		label("Victory at %s!" % PLACES[zone] if won else "Try again!",335,655,1002,65,38,controls)
		var detail = "+%d gold   ·   +%d XP   ·   %s" % [fight.gold_reward(),fight.xp_reward(),PLACES[zone]] if won else message
		if won and skirmish: detail = "+%d gold   ·   +%d XP   ·   %s defeated" % [fight.gold_reward(),fight.xp_reward(),opponent()]
		if unlocked: detail += "   ·   "+game.Progress.CLOAKS[zone]+" unlocked in the shop!"
		if won and ingredient!="": detail += "   ·   +1 "+ingredient
		if won and not stored: detail = "Could not save your reward."
		label(detail,104,721,1464,57,21 if detail.length()>85 else 26,controls,Color.WHITE)
		if won and skirmish:
			button("Continue along the trail",546,798,580,resume_trail).grab_focus()
		else: button("View map" if won else "Retry",546,798,580,world if won else open).grab_focus()

func resume_trail():
	world(true)
	adventure.explore(zone)

func _process(dt):
	if not visible or phase=="map": return
	clock += dt
	elapsed += dt
	foe_fx.tick(elapsed)
	companion.tick(clock,clock-assist_clock if assist_clock>=0 else elapsed)
	if phase=="resolve":
		var duration = companion.DURATION if fight.pet_effect>0 else (foe_fx.END if fight.enemy_strikes else 1.12)
		if charged_cast or fight.pet_effect>0 or fight.enemy_strikes: refresh()
		if elapsed>=maxf(duration,move_duration) and not sound.playing: outcome()
	queue_redraw()

func _draw():
	if not visible or phase=="map": return
	landscape(self)
	for i in 35:
		var pt = Vector2(60+fmod(i*276.4+clock*13,1550),260+145*sin(i*8.6+clock*.7))
		draw_circle(pt,3+2*sin(clock*2+i),Color("fff1a7aa"))
	var t = clampf(elapsed/move_duration,0,1)
	var hit = sin(PI*clampf((t-(Magic.HIT if charged_cast else (.55 if move=="nature" else .38)))*4,0,1)) if success and move!="heal" else 0.0
	var hero = Vector2(408,617)
	hero_view.cast(move if success else "",t if success else 0.0)
	draw_set_transform(Vector2(hero.x,588),0,Vector2(1,.17))
	draw_circle(Vector2.ZERO,178,Color("102c2280"),true,-1,true)
	var impact = sin(PI*clampf((elapsed-foe_fx.CONTACT)/.29,0,1)) if fight.enemy_damage>0 else 0.0
	hero.x -= impact*23
	hero_view.position = hero
	hero_view.rotation = -.045*impact
	hero_view.scale = Vector2(.88,.88+.007*sin(clock*3))
	hero_view.modulate = Color(1,1-.4*impact,1-.45*impact)
	var shrink = 1.0-smoothstep(.55,1,t) if fight.slime_hp==0 else 1.0
	var normal = enemy_atlas(skirmish,beast)
	foe_fx.draw_foe(self,zone,normal,beast_rect(beast) if beast>=0 else foe_rect(skirmish),[364,402,420,430,456,450,460,435,440,458][zone],hit,shrink,clock,skirmish,beast)
	if success and t<1 and not charged_cast:
		var tip = hero_view.transform*hero_view.pose.tip
		var ground = Vector2(408+.88*landing_pose.tip.x,604)
		if move in ["nature","earth"]:
			preload("res://grove.gd").impact(self,ground,t,Color(SpellFX.TINT[move]))
		if move=="nature":
			preload("res://grove.gd").roots(self,ground,t)
			return
		if t>=.69: return
		if move in SpellFX.TINT:
			SpellFX.cast(self,move,t,hero,tip)
			return
		var tint = Color("50ffe2")
		if move=="attack" and hero_view.kit.weapon!="":
			tint = Color("ffcd53") if weapon_name=="Sword" else Color("8baaff")
		for i in 24:
			var u = clampf((t-i*.005)/.43,0,1)
			var pos = tip.lerp(Vector2(1192,481),u)-Vector2(0,105*sin(PI*u))
			draw_circle(pos,(25-i)*sin(PI*u),tint)
		for i in 24:
			var centre = Vector2(1230,465)
			draw_circle(centre+Vector2.from_angle(i*2.4)*hit*(100+i*4),6*hit,tint)

func region(tex):
	var half = tex.get_size()*.5
	return Rect2(Vector2((zone-1)%2,int((zone-1)/2.0))*half+Vector2(2,2),half-Vector2(4,4))
