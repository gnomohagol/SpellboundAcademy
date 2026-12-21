extends RefCounted

# Stone, glacier, volcanic rock, moonlit lawn and the valley between regions.
const LAND = ["529642","696380","99d4ed","573749","364168","63af62"]
const ROAD = ["edc880","b6a48c","e0f6ff","ae7552","9285ac","eacd88"]
const WATER = ["378aae","304966","328cbb","ed5523","4562a6","339dba"]
const TRIM = ["9edd53","fac363","aefaff","ffac43","df9bff","fff0ac"]
const DARK = "252037"

static func box(d,x,y,w,h,c):
	d.draw_rect(Rect2(x,y,w,h),Color(c))

static func ground(d,z,ch,r,h,time):
	var land = Color(LAND[z])
	var road = Color(ROAD[z])
	var p = r.position
	var water = ch in "~="
	d.draw_rect(r,Color(WATER[z]) if water else land.lightened((h%4)*.017))
	if water:
		for i in 3:
			var x = 14+12*sin(h+i*3+time*1.6)
			d.draw_rect(Rect2(p+Vector2(x,10+i*18),Vector2(23,4)),Color("ffcc4a" if z==3 else "94ebfa",.7))
		if ch=="=":
			for i in 4:
				d.draw_rect(Rect2(p+Vector2(i*16,0),Vector2(15,64)),Color("c28248" if i%2 else "de9f5a"))
			for y in [0,54]:
				d.draw_rect(Rect2(p+Vector2(0,y),Vector2(64,10)),Color("673c38"))
				d.draw_rect(Rect2(p+Vector2(0,y),Vector2(64,4)),Color("ffcd77"))
	elif ch in ",012345":
		d.draw_rect(r,road)
		for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			var tile = d.world_to_tile(r.get_center())+Vector2i(v)
			if d.neighbour(tile.x,tile.y) not in ",012345=":
				var edge = r.get_center()+v*30
				d.draw_rect(Rect2(edge-Vector2(2,32) if v.x else edge-Vector2(32,2),Vector2(4,64) if v.x else Vector2(64,4)),road.darkened(.22))
		for k in 4:
			d.draw_rect(Rect2(p+Vector2(6+(h>>(2*k))%48,7+(h>>(k+1))%46),Vector2(7,4)),road.darkened(.12))
	else:
		for k in 3:
			var q = p+Vector2(7+(h>>(2*k))%48,7+(h>>(k+2))%46)
			d.draw_rect(Rect2(q,Vector2(4,8)),land.darkened(.18))
			d.draw_rect(Rect2(q+Vector2(4,-3),Vector2(4,7)),land.lightened(.17))
			if ch=="f" and h%3==0: d.draw_rect(Rect2(q-Vector2(2,4),Vector2(7,6)),Color(TRIM[z]))

static func pine(d,x,y,c):
	box(d,x-5,y-21,10,21,"57392e")
	for i in 3:
		var w = 29-i*5
		var b = y-12-i*17
		for j in 5:
			var a = w-j*4
			box(d,x-a-3,b-j*6-3,2*a+6,10,"193d41")
			box(d,x-a,b-j*6-3,a*2,7,c)
			box(d,x-a,b-j*6-3,a,5,c.lightened(.23))

static func border(d,z,h):
	if z in [2,5]:
		pine(d,0,0,Color("53a6af" if z==2 else "24764e").lightened(h%5*.037))
		return
	var c = Color(LAND[z]).darkened(.32)
	box(d,-32,-53,64,55,c.darkened(.4))
	for j in 3:
		for k in 2:
			box(d,-31+k*32,-51+j*17,30,15,c.lightened(.04*((h+j+k)%5)))
	box(d,-32,-59,64,10,c.lightened(.35))
	for k in [-28,5]: box(d,k,-69,23,11,c.lightened(.23))
	if z==3:
		box(d,-14,-44,4,18,"fb7030")
		box(d,-10,-30,10,4,"ffd365")

static func tower(d,x,y,tint):
	box(d,x-24,y-73,48,73,DARK)
	box(d,x-20,y-68,40,65,"b3a5ab")
	for i in 4: box(d,x-20,y-60+14*i,40,3,"817687")
	for i in 7:
		var w = 30-4*i
		box(d,x-w,y-72-i*6,w*2,7,tint)
		box(d,x-w,y-72-i*6,w,4,Color(tint).lightened(.28))
	box(d,x-6,y-54,12,22,DARK)
	box(d,x-3,y-51,6,15,"ffda74")
	box(d,x-3,y-118,6,8,"ffdc7f")

static func landmark(d,i):
	if i==0:
		for x in [-36,36,0]: pine(d,x,-16 if x==0 else 0,Color("317c44"))
	elif i in [1,4]:
		if i==4:
			for x in [-40,40]: tower(d,x,6,"684394")
		tower(d,0,0,"a4403d" if i==1 else "4e3b94")
	else:
		for j in 12:
			var w = 70-5*j
			box(d,-w,-j*8-8,w*2,9,"623843" if i==3 else "438bbd")
			box(d,-w,-j*8-8,w,9,"ae5241" if i==3 else "85dbea")
			if j>=7: box(d,-w,-j*8-8,w*2,9,"ff7930" if i==3 else "edfaff")
		if i==3:
			for k in 5: box(d,-10+k*4,-83+k*10,8,13,"ffcd45")
	box(d,-17,-30,34,32,DARK)
	box(d,-12,-36,24,10,DARK)
	box(d,-12,-4,24,5,"ffdb79")

static func site(d,z,i):
	if z==1 and i==1:
		box(d,-40,-62,80,62,"492c33")
		for row in 2:
			for j in 8: box(d,-35+9*j,-56+row*27,7,21,["eaaf57","7dbee2","b1454a"][(j+row)%3])
	elif z==1 and i==2:
		for j in 6: box(d,-35+j*4,-j*10,70-j*8,9,"d6c6b7")
	elif z==1: tower(d,0,0,"a4403d")
	elif z==3 and i!=2:
		box(d,-9,-41,18,42,DARK)
		box(d,-26,-46,52,16,"dda052")
		for j in 5: box(d,-19+j*4,-53-j*8,38-7*j,9,"ffb732" if j<3 else "ff6827")
	elif z==4:
		for j in 3: box(d,-34+j*6,-j*10,68-j*12,9,"c3a9d8")
		d.draw_circle(Vector2(0,-52),24,Color("ffdfa3"))
		d.draw_circle(Vector2(10,-60),21,Color("574986"))
		for j in i: box(d,-12+10*j,-23,5,5,"fff3bf")
	elif z==2 and i==1:
		d.draw_set_transform(Vector2(0,-12),0,Vector2(1,.45))
		d.draw_circle(Vector2.ZERO,51,Color("f1ffff"))
		d.draw_circle(Vector2.ZERO,44,Color("36a5cd"))
	else: landmark(d,z)

static func details(d,z,h):
	match z:
		1:
			box(d,-14,-13,28,12,"3e344a")
			box(d,-10,-44,20,32,"aa9687")
			box(d,-14,-52,28,11,"e2c697")
			box(d,-4,-38,5,21,"e2c697")
		2:
			for k in [-1,0,1]:
				var p = Vector2(k*13,-6)
				var axis = Vector2(k*9,-53+abs(k)*22)
				preload("res://spell_fx.gd").crystal(d,p,axis,12,Color("3d94da"))
		3:
			for k in [-1,0,1]:
				box(d,11*k-10,-24+abs(k)*9,20,26,"372539")
				box(d,11*k-7,-23+abs(k)*9,14,7,"885051")
			box(d,-4,-22,5,16,"ff8338")
		4:
			box(d,-12,-12,24,12,DARK)
			box(d,-4,-47,8,38,"af8191")
			box(d,-13,-57,26,23,DARK)
			box(d,-9,-53,18,14,"ffd696")
			box(d,-5,-63,10,7,"ffaf55")
		5:
			for k in [-1,0,1]:
				box(d,k*13-10,-17+abs(k)*5,20,14,"216445")
				box(d,k*13-8,-21+abs(k)*5,16,12,"36914c")
				box(d,k*13-6,-20+abs(k)*5,9,4,"97ca54")
				box(d,k*13,-15+abs(k)*5,4,4,"ffa553" if h%2 else "fcdec4")
