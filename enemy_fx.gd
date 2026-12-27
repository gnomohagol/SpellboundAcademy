extends Node2D
# The attack timeline is shared with the health bars and Frost Ward.
const CONTACT = 1.53
const END = 1.98
const CAST = preload("res://art/enemy_cast.png")
const REGIONS = [Rect2(),Rect2(64,9,487,580),Rect2(595,81,648,504),Rect2(2,740,582,482),Rect2(587,590,661,662)]
const CUES = [preload("res://ceremony/venom_attack.wav"),preload("res://ceremony/boulder_attack.wav"),preload("res://ceremony/glacier_attack.wav"),preload("res://ceremony/flame_attack.wav"),preload("res://ceremony/storm_attack.wav"),preload("res://ceremony/spell_water.wav"),preload("res://ceremony/spell_light.wav"),preload("res://ceremony/spell_earth.wav"),preload("res://ceremony/spell_nature.wav"),preload("res://ceremony/spell_lightning.wav")]
const TINT = [Color("b1fb36"),Color("f7ad5b"),Color("75ecff"),Color("ff7321"),Color("dd89ff"),Color("4efff2"),Color("ffe07a"),Color("ffbb68"),Color("e991fc"),Color("ff954e")]
var audio = AudioStreamPlayer.new()
var zone = 0
var active = false
var cue_played = false
var age = 3.0
var target = Vector2.ZERO
var damage = 0
var origin = Vector2.ZERO

func _ready():
	add_child(audio)
	audio.volume_db = -6

func reset():
	active = false
	cue_played = false
	age = 3.0
	audio.stop()
	hide()

func begin(fight):
	reset()
	if not fight.enemy_strikes: return
	active = true
	zone = fight.zone
	damage = fight.enemy_damage
	var ward = fight.pet_id=="owl" and fight.pet_effect>0
	target = Vector2(706,402) if ward else Vector2(448,431)
	if zone in [1,2]: target.y = 470 if ward else 555
	age = 0
	show()

func tick(seconds):
	if not active: return
	age = seconds
	if age>=END:
		active = false
		hide()
		return
	if age>=.88 and not cue_played:
		cue_played = true
		audio.stream = CUES[zone]
		audio.play()
	queue_redraw()

func window(a,b,c,d):
	return smoothstep(a,b,age)*(1.0-smoothstep(c,d,age))

func draw_foe(canvas,area,normal,region,span,hit,shrink,bob,optional=false,beast=-1):
	var base = Vector2(1268+hit*35,608)
	var squash = 0.0
	var tilt = 0.0
	var casting = false
	var force = window(.79,1.08,1.48,1.85) if active else 0.0
	var breathing = sin(bob*2.7)
	var size_px = Vector2(span,span)
	match area:
		0:
			var jump = sin(PI*clampf((age-.96)/.65,0,1)) if active else 0.0
			base += Vector2(-190*jump,-115*jump-18*maxf(0,sin(bob*3.8)))
			squash = .035*breathing+.20*window(.78,.93,.95,1.08)-.1*jump+.14*window(1.48,1.61,1.65,1.83)
			origin = base+Vector2(-56,-127)
		1:
			var raise_club = window(.79,1.03,1.07,1.24)
			var slam = window(1.06,1.24,1.35,1.8)
			base += Vector2(-156*slam,-48*raise_club)
			tilt = .21*raise_club-.33*slam
			casting = active and age>.85 and age<1.26
			size_px = Vector2(366,438)
			origin = Vector2(939,553)
		2:
			var smash = window(1.01,1.14,1.3,1.72)
			base += Vector2(-75*force,-45*window(.8,.96,1.0,1.14))
			squash = .085*smash
			casting = active and age>1.035 and age<1.66
			size_px = Vector2(472,378)
			origin = Vector2(1020,571)
		3:
			base.x -= 93*force
			tilt = .085*window(.77,1.0,1.02,1.18)-.04*force
			casting = active and age>.86 and age<1.69
			size_px = Vector2(438,363)
			origin = base+Vector2(-95,-262).rotated(tilt)
		4:
			base += Vector2(-66*force,-69*force-8*breathing)
			casting = active and age>.86 and age<1.79
			size_px = Vector2(461,440)
			origin = base+Vector2(-124,-269)
		5,6:
			base.x -= (120 if area==5 else 185)*force
			base.y -= 24*force+16*breathing
			tilt = -.18*force
			origin = base+Vector2(-106,-241)
		7,8,9:
			base.x -= (88 if area==9 else 141)*force
			var leap = sin(PI*clampf((age-.9)/.75,0,1)) if active else 0.0
			base.y -= 9*breathing+leap*(9 if area==9 else 50)
			tilt = -.13*force
			origin = base+Vector2(-105,-214)
	canvas.draw_set_transform(Vector2(base.x,588),0,Vector2(1,.17))
	canvas.draw_circle(Vector2.ZERO,178*shrink,Color("102c2280"),true,-1,true)
	if optional:
		casting = false
		size_px = region.size*(365.0/maxf(region.size.x,region.size.y))
		if (beast in [3,8,12] if beast>=0 else area in [3,4,6]): base.y -= 56+15*sin(bob*4)
	elif area>=7: size_px = region.size*(span/maxf(region.size.x,region.size.y))
	elif not casting: size_px = Vector2(span,span)
	var scale_xy = Vector2(1+squash+.12*hit,1-squash-.16*hit+.009*breathing)
	if shrink>.01:
		canvas.draw_set_transform(base,tilt,scale_xy*shrink)
		canvas.draw_texture_rect_region(CAST if casting else normal,Rect2(Vector2(-size_px.x*.5,-size_px.y),size_px),REGIONS[area] if casting else region,Color(1,1-hit*.55,1-hit*.6))
	canvas.draw_set_transform(Vector2.ZERO)

func glow(pt,r,col):
	if r<.5: return
	for i in 4:
		draw_circle(pt,r*(1.0-i*.22),Color(col,.10+i*.055))

func bubble(p,r):
	if r<1: return
	draw_circle(p,r,Color("2a6b27"))
	draw_circle(p,r*.86,Color("8fda21"))
	draw_circle(p-Vector2(0,r*.18),r*.64,Color("d4ff49"))
	draw_circle(p-Vector2(r*.28,r*.43),r*.21,Color.WHITE)

func splash():
	for i in 9:
		var u = (age-1.025-i*.026)/.505
		if u<0 or u>1: continue
		var point = origin.lerp(target,u)-Vector2(0,(86+42*sin(i*3.2))*sin(PI*u))
		bubble(point,32 if i==0 else 8+i%4*3)

func stone(p,r,spin):
	if r<1: return
	var pts = PackedVector2Array()
	for i in 7: pts.append(p+Vector2.from_angle(spin+TAU*i/7)*r*(.94+.08*cos(i*4)))
	draw_colored_polygon(pts,Color("542e22"))
	for i in 7:
		draw_colored_polygon(PackedVector2Array([p,pts[i].lerp(p,.1),pts[(i+1)%7].lerp(p,.1)]),Color("eaaa5d") if pts[i].y<p.y else Color("965334"))
	draw_line(p,pts[2],Color("ffdc86"),2,true)

func boulder():
	var u = clampf((age-1.14)/.39,0,1)
	if u>0 and u<1:
		var p = origin.lerp(target,u)-Vector2(0,148*sin(u*PI))
		stone(p,48*sin(u*PI*.72),-u*6)
		for i in 9:
			var q = p+Vector2(45+i*11,26*sin(i*3.7))
			stone(q,5+i%5,u*4+i)
	for i in 12:
		var k = (age-1.16-i*.027)/.32
		if k>0 and k<1:
			draw_circle(Vector2(951-i*28,572-34*k),28*sin(k*PI),Color("f4bd7077"))

func frost():
	for i in 8:
		var u = (age-1.07-i*.055)/.39
		if u<=0 or u>=1: continue
		var h = sin(PI*u)*(105+i*12)
		if h<2: continue
		var base = origin.lerp(target,i/7.0)+Vector2(0,25)
		var tip = base-Vector2(h*.38,h)
		var l = base+Vector2(-31,0)
		var r = base+Vector2(31,0)
		draw_colored_polygon(PackedVector2Array([l,tip,r]),Color("167aca"))
		draw_colored_polygon(PackedVector2Array([l,tip,base]),Color("a7faff"))
		draw_polyline(PackedVector2Array([l,tip,r]),Color("f4ffff"),3,true)
		glow(tip,23,Color("61f5ff"))

func breath():
	var front = clampf((age-1.04)/.49,0,1)
	var back = clampf((age-1.39)/.33,0,1)
	if front<=back: return
	for j in 3:
		for i in 42:
			var u = lerpf(back,front,i/41.0)
			var turbulence = sin(u*49-age*37)*sin(u*19-age*13)
			var p = origin.lerp(target,u)+Vector2(0,19*sin(u*13-age*17)*u+21*sin(u*PI)+18*turbulence*u)
			var r = (12+u*48)*(1.0-j*.32)*(.94+.26*sin(i*4+age*32))
			if j==0 and i%2==0:
				var tip = p+Vector2(20+u*26,-r*(1.55+.7*turbulence))
				draw_colored_polygon(PackedVector2Array([p-Vector2(r,0),tip,p+Vector2(r,0)]),Color("ff551dce"))
				draw_circle(p.lerp(tip,.54),r*.35,Color("ffae23"))
			draw_circle(p,r,[Color("d53217b5"),Color("ff8719"),Color("fff3a7")][j])
			if j==0 and i%3==0:
				draw_circle(p-Vector2(0,r+50*absf(sin(i+age*13))),5,Color("ffdf47"))

func lightning():
	var charge = window(.81,1.26,1.42,1.69)
	glow(origin,85*charge,Color("c54bff"))
	if charge>.01: draw_circle(origin,18*charge,Color("fff2ff"))
	for branch in 3:
		var u = clampf((age-1.23-.04*branch)/.30,0,1)
		if u<=0 or age>1.73: continue
		var line = PackedVector2Array([origin])
		for i in range(1,22):
			var k = i/21.0
			var noise = sin(i*2.47+floor(age*18)*1.87+branch*5.13)
			line.append(origin.lerp(target,k*u)+Vector2(0,(noise*43+58*(branch-1))*sin(PI*k)))
		draw_polyline(line,Color("903dff70"),21,true)
		draw_polyline(line,Color("ec8fff"),8,true)
		draw_polyline(line,Color.WHITE,3,true)

func _draw():
	if not active or age<.79: return
	match zone:
		0: splash()
		1: boulder()
		2: frost()
		3: breath()
		4: lightning()
		5,6:
			var progress = smoothstep(.94,CONTACT,age)
			var col = TINT[zone]
			for i in 18:
				var u = clampf(progress-i*.022,0,1)
				var p = origin.lerp(target,u)
				if zone==5: p.y += 65*sin(u*TAU*1.5)
				var strength = window(.79,1.05,1.5,1.72)*(1-i*.045)
				draw_circle(p,41*strength,Color(col,.3))
				if zone==5: draw_arc(p,32*strength,age*9,age*9+4,20,col,4,true)
				else:
					var v = Vector2.from_angle(age*9+i)*54*strength
					draw_line(p-v,p+v,col,5,true)
				draw_circle(p,12*strength,Color.WHITE)
		7,8,9:
			var travel = smoothstep(.92,CONTACT,age)
			var col = TINT[zone]
			for i in 12:
				var t = clampf(travel-i*.026,0,1)
				var p = origin.lerp(target,t)
				var r = (1.0-i*.06)*window(.82,1.03,1.5,1.72)
				var spin = age*13+i*2.4
				p.y -= sin(t*PI)*(88+38*sin(spin))
				if zone==7:
					var v = Vector2.from_angle(spin)*r
					draw_arc(p+v*27,r*59,spin,spin+3.8,20,col,6,true)
					draw_circle(p-v*39,r*8,Color("ffd792"))
				elif zone==8:
					p += Vector2.from_angle(spin)*r*38
					glow(p,r*48,col)
					draw_circle(p,r*17,col)
					draw_circle(p-Vector2(4,6),r*7,Color.WHITE)
				elif i%3==0:
					draw_arc(p,r*28,0,TAU,32,col,11,true)
					for k in 8:
						var v = Vector2.from_angle(spin+k*PI/4)*r
						draw_line(p+v*24,p+v*40,col,9,true)
					draw_circle(p,r*10,Color("ffe480"))
	var u = (age-CONTACT)/.44
	if u<=0 or u>=1: return
	glow(target,91*sin(u*PI),TINT[zone])
	for i in 20:
		var dir = Vector2.from_angle(i*2.4)
		var p = target+dir*u*(70+i*5)+Vector2(0,91*u*u)
		var r = (5+i%7)*sin(PI*u)
		if zone==0: bubble(p,r)
		elif zone==1: stone(p,r,i+u*5)
		else: draw_line(p,p+dir*r*2,TINT[zone],4,true)
	var msg = "−%d HP" % damage if damage>0 else "Blocked!"
	var point = Vector2(67,288-u*50)
	draw_string_outline(ThemeDB.fallback_font,point,msg,HORIZONTAL_ALIGNMENT_CENTER,192,33,8,Color("361526"))
	draw_string(ThemeDB.fallback_font,point,msg,HORIZONTAL_ALIGNMENT_CENTER,192,33,Color("fff0d4"))
