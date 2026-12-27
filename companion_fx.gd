extends Node2D
# Coordinates in the battle canvas. Each row has distinct silhouettes at each age.
const CAST = preload("res://art/pet_cast.png")
const POSES = {
	"dragon":[Rect2(35,112,293,302),Rect2(373,63,374,353),Rect2(769,0,470,436)],
	"owl":[Rect2(24,498,315,226),Rect2(356,471,389,295),Rect2(761,440,488,351)],
	"fox":[Rect2(23,875,308,273),Rect2(345,832,391,330),Rect2(741,803,511,391)]}
const CUES = {"dragon":preload("res://ceremony/nature_power.wav"),"owl":preload("res://ceremony/ice_power.wav"),"fox":preload("res://ceremony/fire_power.wav"),"otter":preload("res://ceremony/spell_water.wav"),"lynx":preload("res://ceremony/spell_lightning.wav"),"unicorn":preload("res://ceremony/spell_heal.wav")}
const COLOURS = {"dragon":Color("9eff67"),"owl":Color("97edff"),"fox":Color("ffbf51"),"otter":Color("5fd6e8"),"lynx":Color("cda0ff"),"unicorn":Color("ffe58a")}
const NAMES = {"dragon":"Wild Vines","owl":"Frost Ward","fox":"Healing Flame","otter":"Tidal Gift","lynx":"Storm Claws","unicorn":"Guardian Light"}
# Momento del sonido y de la cifra flotante. El unicornio coincide con el golpe (1.53).
const CUE_AT = {"dragon":.27,"owl":1.02,"fox":1.18,"otter":.45,"lynx":.18,"unicorn":1.30}
const TEXT_AT = {"dragon":.72,"owl":1.36,"fox":1.51,"otter":1.05,"lynx":.80,"unicorn":1.53}
const DURATION = 2.25
var kind = ""
var path = ""
var age = 0
var amount = 0
var skill_text = ""
var rest
var pose
var audio = AudioStreamPlayer.new()
var clock = 0.0
var elapsed = 3.0
var cue_played = false

func _ready():
	add_child(audio)
	audio.volume_db = -6

func reset():
	audio.stop()
	amount = 0
	path = ""
	hide()

func setup(nursery,fight):
	reset()
	kind = fight.pet_id
	age = fight.pet_stage
	if age<=0: return
	var chosen = fight.get("pet_path")
	if age>=3 and chosen is String and chosen in ["solar","lunar"]: path = chosen
	rest = nursery.icon(kind,age)
	# Los familiares nuevos no tienen pose de lanzamiento: usan su retrato.
	pose = rest
	if POSES.has(kind):
		pose = AtlasTexture.new()
		pose.atlas = CAST
		pose.region = POSES[kind][age-1]
		pose.filter_clip = true
	show()

func begin(value,caption=""):
	skill_text = caption
	amount = value
	elapsed = 0
	cue_played = false

func tick(now,seconds):
	if not visible: return
	clock = now
	elapsed = seconds
	if amount>0 and not cue_played and elapsed >= CUE_AT[kind]:
		cue_played = true
		audio.stream = CUES[kind]
		audio.play()
	queue_redraw()

func halo(pt,r,c):
	for i in 4:
		draw_circle(pt,r*(1.0-i*.22),Color(c,c.a*(.09+i*.06)),true,-1,true)

# Aura de rama (detrás de la mascota). También la usa la guardería.
static func draw_aura(canvas,branch,centre,r,t):
	if branch=="solar":
		canvas.draw_circle(centre,r*.92,Color("ffb52e30"),true,-1,true)
		for i in 12:
			var dir = Vector2.from_angle(TAU*i/12.0+t*.35)
			var side = dir.orthogonal()*r*.09
			var tip = r*(1.18 if i%2==0 else 1.03)
			canvas.draw_colored_polygon(PackedVector2Array([centre+dir*r*.72-side,centre+dir*tip,centre+dir*r*.72+side]),Color("ffc94a90"))
		for i in 7:
			var k = fmod(t*.4+i*.29,1.0)
			var q = centre+Vector2(sin(i*2.4)*r*.95,r*.8-k*r*1.7)
			canvas.draw_circle(q,4.5*(1-k)+1,Color("fff0a0",1-k),true,-1,true)
	elif branch=="lunar":
		canvas.draw_circle(centre,r*.92,Color("7f9cff30"),true,-1,true)
		for j in 2:
			var start = t*(.6 if j==0 else -.45)
			canvas.draw_arc(centre,r*(.86+j*.2),start,start+TAU*.72,48,Color("cfe0ffb0"),3,true)
		for i in 5:
			var q = centre+Vector2.from_angle(t*.8+TAU*i/5.0)*Vector2(r*1.12,r*.62)
			var s = 6+2*sin(t*4+i)
			for axis in [Vector2.RIGHT,Vector2.UP]:
				canvas.draw_line(q-axis*s,q+axis*s,Color("f2f7ff"),2,true)

# Emblema de rama sobre la cabeza: corona solar o media luna.
static func draw_crest(canvas,branch,centre,s,t):
	var c = centre+Vector2(0,sin(t*2.5)*2)
	if branch=="solar":
		var crown = PackedVector2Array()
		for q in [Vector2(-1,.5),Vector2(-1.1,-.55),Vector2(-.5,-.05),Vector2(0,-.85),Vector2(.5,-.05),Vector2(1.1,-.55),Vector2(1,.5)]:
			crown.append(c+q*s)
		canvas.draw_colored_polygon(crown,Color("ffd34f"))
		crown.append(crown[0])
		canvas.draw_polyline(crown,Color("8a3b0c"),2.5,true)
		canvas.draw_circle(c+Vector2(0,s*.18),s*.18,Color("e0442c"),true,-1,true)
	elif branch=="lunar":
		var moon = PackedVector2Array()
		for i in 17:
			moon.append(c+Vector2.from_angle(PI*.35+PI*1.3*i/16.0)*s)
		for i in range(15,0,-1):
			var u = i/16.0
			moon.append(moon[0].lerp(moon[16],u)-Vector2(s*.6*sin(PI*u),0))
		canvas.draw_colored_polygon(moon,Color("e4eeff"))
		moon.append(moon[0])
		canvas.draw_polyline(moon,Color("31508c"),2.5,true)
		canvas.draw_circle(c+Vector2(s*.5,0),s*.16,Color("fff6c9"),true,-1,true)

func leaf(p,a,s):
	var tip = Vector2.from_angle(a)*s
	var v = tip.orthogonal()*.46
	draw_colored_polygon(PackedVector2Array([p-tip,p+v,p+tip,p-v]),Color("1a7237"))
	draw_colored_polygon(PackedVector2Array([p-tip,p+v,p+tip]),Color("caff68"))
	draw_line(p-tip,p+tip,Color("f7ff99"),1.5,true)

func nature(p,t):
	var start = p+Vector2(52+age*7,-20)
	var end = Vector2(1230,461)
	var front = clampf((t-.25)/.54,0,1)
	var back = clampf((t-.57)/.49,0,1)
	if front>back:
		for i in 32:
			var u = lerpf(back,front,i/31.0)
			var q = start.lerp(end,u)-Vector2(0,74*sin(u*PI)-78*sin(u*TAU))+Vector2(0,14*sin(u*18-t*10))
			var r = (5+13*i/31.0)*sin(PI*(i+1)/34.0)
			halo(q,r*2.7,Color("56f962"))
			draw_circle(q,r,Color("dbff8c"))
			if i%3==0: leaf(q+Vector2(0,27*sin(i*7+t*14)),t*8+i,r+6)
		halo(start,57*sin(PI*front),Color("8aff40"))
	var growth = smoothstep(.67,.96,t)*(1-smoothstep(1.0,1.25,t))
	if growth<=0: return
	for j in 3:
		var last = Vector2(1150+j*101,573)
		for i in 1+int(21*growth):
			var u = i/21.0
			var q = Vector2(1150+j*101+48*sin(6*u+j*2)*u,573-u*(197+57*(j%2)))
			draw_line(last,q,Color("115335"),12-6*u,true)
			draw_line(last,q,Color("aade37"),5-3*u,true)
			if i%4==3: leaf(q+Vector2(13 if i%8==3 else -13,-9),-.7 if i%8==3 else -2.44,23)
			last=q
	halo(Vector2(1240,425),95*growth,Color("affc46"))

func ice(t):
	var v = smoothstep(.91,1.25,t)*(1-smoothstep(1.69,2.08,t))
	if v<.025: return
	var centre = Vector2(628,394)
	var vertices = PackedVector2Array()
	for i in 6:
		vertices.append(centre+Vector2(103,173)*Vector2.from_angle(i*PI/3-PI/2)*v)
	for i in 6:
		var a = vertices[i]
		var b = vertices[(i+1)%6]
		draw_colored_polygon(PackedVector2Array([centre,a,b]),Color("66dfff91") if i%2 else Color("3289ddb0"))
		draw_line(a,b,Color("147eb7"),12*v,true)
		draw_line(a,b,Color("d8ffff"),5*v,true)
		draw_line(centre,a,Color("adf9ff"),3*v,true)
		for side in [-1,1]:
			var fork = centre.lerp(a,.46)
			draw_line(fork,fork+(a-centre).rotated(side*.84)*.21,Color.WHITE,3*v,true)
	halo(centre,58*v,Color("79f6ff"))
	var burst = clampf((t-1.42)/.55,0,1)
	for i in 21:
		var dir = Vector2.from_angle(i*2.4)
		var q = Vector2(710,374)+dir*burst*(90+i*4)
		var r = (6+i%8)*sin(PI*burst)
		if r>1.0: draw_colored_polygon(PackedVector2Array([q+dir*r*1.7,q-dir.orthogonal()*r*.5,q-dir*r,q+dir.orthogonal()*r*.5]),Color("c1faff"))

func fire(t):
	var u = clampf((t-1.04)/1.16,0,1)
	if u<=0 or u>=1: return
	var centre = Vector2(410,537)
	for j in 3:
		for i in 15:
			var a = j*TAU/3+u*5.7-i*.086
			var q = centre+Vector2(165*cos(a),53*sin(a)-174*u)
			var r = (20-i)*sin(PI*u)
			draw_circle(q,r,Color("ff6c26c0"))
			draw_circle(q,r*.57,Color("ffeb89"))
			if i==0: halo(q,47,Color("ffac36"))
	for i in 11:
		var k = fmod(u+i*.37,1.0)
		var pos = centre+Vector2(sin(i*2.4)*149,-270*k)
		var r = (13+i%6)*sin(PI*k)*sin(PI*u)
		if r<1: continue
		halo(pos,r*2,Color("ff902e"))
		for axis in [Vector2.RIGHT,Vector2.UP]:
			draw_line(pos-axis*r,pos+axis*r,Color("fff3a4"),r*.48,true)

func water(p,t):
	var end = Vector2(448,431)
	for i in 26:
		var u = (t-.45-i*.025)/.62
		if u<=0 or u>=1: continue
		var q = p.lerp(end,u)-Vector2(0,110*sin(u*PI)-16*sin(u*14+i))
		var r = (5+i%6)*sin(PI*u)+3
		halo(q,r*2.4,Color("3fc8ff"))
		draw_circle(q,r,Color("9eeeff"))
		draw_circle(q-Vector2(r,r)*.3,r*.28,Color.WHITE)
	var ring = clampf((t-1.0)/.55,0,1)
	if ring>0 and ring<1:
		for j in 3:
			draw_arc(end+Vector2(0,110-j*65),95*sin(PI*ring)+j*8,0,TAU,60,Color("7fe9ff",1-ring),5,true)

func storm(p,t):
	var u = clampf((t-.18)/.45,0,1)
	if u<=0 or t>1.2: return
	var end = Vector2(1230,461)
	var fade = 1-smoothstep(.85,1.2,t)
	for branch in 3:
		var line = PackedVector2Array([p])
		for i in range(1,19):
			var k = i/18.0
			var noise = sin(i*2.47+floor(t*20)*1.87+branch*5.13)
			line.append(p.lerp(end,k*u)+Vector2(0,(noise*36+42*(branch-1))*sin(PI*k)))
		draw_polyline(line,Color("903dff",.45*fade),18,true)
		draw_polyline(line,Color("e3a5ff",fade),6,true)
		draw_polyline(line,Color(1,1,1,fade),2,true)
	if u>=1:
		halo(end,110*fade,Color("c57bff"))
		for i in 3:
			var claw = end+Vector2(-55+i*48,-70)
			draw_line(claw,claw+Vector2(-42,135)*smoothstep(.62,.9,t),Color(1,.95,1,fade),9,true)

func light(t):
	var v = smoothstep(1.15,1.5,t)*(1-smoothstep(1.85,2.2,t))
	if v<.025: return
	var centre = Vector2(448,431)
	halo(centre,190*v,Color("ffd95c"))
	for j in 2:
		draw_arc(centre,(135+j*24)*v,0,TAU,90,Color("fff2b0",v),6-j*2,true)
	for i in 14:
		var dir = Vector2.from_angle(TAU*i/14.0+t*.7)
		draw_line(centre+dir*150*v,centre+dir*(185+28*(i%2))*v,Color("fff6c9",v),5,true)

func _draw():
	if age<=0: return
	var t = elapsed if amount>0 else 4.0
	var motion = 0.0
	var pos = Vector2(144,518)
	var angle = 0.0
	var facing = 1.0
	match kind:
		"dragon":
			motion = smoothstep(.01,.29,t)*(1-smoothstep(.83,1.35,t))
			pos += Vector2(44*motion,6*sin(clock*3)-143*motion)
			angle = -.22*sin(TAU*motion)
		"owl":
			motion = smoothstep(.53,1.06,t)*(1-smoothstep(1.57,2.13,t))
			pos += Vector2(12*motion,-43-97*motion+16*sin(clock*5))
			angle = .07*sin(clock*5)
		"fox":
			var u = clampf((t-.91)/1.23,0,1)
			motion = sin(PI*u)
			pos += Vector2(81*motion,17-133*motion+3*sin(clock*4))
			angle = -.32*sin(TAU*u)
			if u>.54 and u<.96: facing = -1.0
		"otter":
			var u = clampf((t-.25)/1.0,0,1)
			motion = sin(PI*u)
			pos += Vector2(48*motion,9-92*motion+4*sin(clock*4))
			angle = .26*sin(TAU*u)
		"lynx":
			motion = smoothstep(.02,.3,t)*(1-smoothstep(.85,1.3,t))
			pos += Vector2(105*motion,11-78*motion+2*sin(clock*3))
			angle = -.14*motion
		"unicorn":
			motion = smoothstep(.95,1.4,t)*(1-smoothstep(1.8,2.2,t))
			pos += Vector2(58*motion,5-105*motion+5*sin(clock*3))
			angle = -.12*motion
	draw_set_transform(Vector2(148,592),0,Vector2(1,.17))
	draw_circle(Vector2.ZERO,73-30*motion,Color("122a2690"))
	draw_set_transform(Vector2.ZERO)
	if motion>.02: halo(pos,125*motion,COLOURS[kind])
	var frame = pose if motion>.32 else rest
	var span = 116+age*24+motion*23
	var size_px = frame.get_size()*span/maxf(frame.get_width(),frame.get_height())
	if path!="": draw_aura(self,path,pos,span*.55,clock)
	draw_set_transform(pos,angle,Vector2(facing,1))
	draw_texture_rect(frame,Rect2(-size_px*.5,size_px),false)
	draw_set_transform(Vector2.ZERO)
	if path!="": draw_crest(self,path,pos-Vector2(0,size_px.y*.5+14),22,clock)
	if amount<=0 or t>DURATION: return
	match kind:
		"dragon": nature(pos,t)
		"owl": ice(t)
		"fox": fire(t)
		"otter": water(pos,t)
		"lynx": storm(pos,t)
		"unicorn": light(t)
	var onset = TEXT_AT[kind]
	var k = clampf((t-onset)/.66,0,1)
	if k<=0 or k>=1: return
	var point = Vector2(1210,267) if kind in ["dragon","lynx"] else Vector2(665,263)
	point.y -= k*50
	var text = {"dragon":"−%d HP","owl":"Blocked %d","fox":"+%d HP","otter":"+%d mana","lynx":"−%d HP","unicorn":"Saved! %d HP"}[kind] % amount
	if skill_text!="": text = skill_text
	draw_string_outline(ThemeDB.fallback_font,point-Vector2(148,0),text,HORIZONTAL_ALIGNMENT_CENTER,296,36,9,Color("112637"))
	draw_string(ThemeDB.fallback_font,point-Vector2(148,0),text,HORIZONTAL_ALIGNMENT_CENTER,296,36,COLOURS[kind])
