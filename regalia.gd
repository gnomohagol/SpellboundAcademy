extends RefCounted

# Sheet order is independent of the order in which the shop lists its spells.
const STAVES = preload("res://art/staves.png")
const MANTLES = preload("res://art/mantles.png")
const WEAPONS = ["","Bastón lunar","Bastón de fuego","Bastón de hielo","Bastón de tierra","Bastón de agua","Bastón de luz","Bastón de rayo","Bastón de naturaleza"]
const LIGHT = ["ffb144","83b8ff","ff6931","8dfaff","ffbb59","43eaee","ffdf69","cc9cff","93eb59"]
const CLOAKS = preload("res://progress.gd").CLOAKS

static func staff_cell(i):
	return Rect2(170*i,0,170,660)

static func cloak_cell(item):
	var i = 10 if item=="Capa de estrellas" else CLOAKS.find(item)
	return Rect2(320*(i%4),320*(i/4),320,320)

static func icon(item):
	var i = WEAPONS.find(item)
	var tex = AtlasTexture.new()
	if i>=0:
		tex.atlas = STAVES
		tex.region = Rect2(i*170,12,170,176)
	elif item in CLOAKS or item=="Capa de estrellas":
		tex.atlas = MANTLES
		tex.region = cloak_cell(item)
	else: return null
	tex.filter_clip = true
	return tex

static func staff(canvas,item,clock):
	var i = maxi(0,WEAPONS.find(item))
	var colour = Color(LIGHT[i])
	var centre = Vector2(0,-174)
	var pulse = sin(clock*3+i)
	for j in 3:
		canvas.draw_circle(centre,49-j*12+pulse*3,Color(colour,.08))
	canvas.draw_texture_rect_region(STAVES,Rect2(-49,-221,98,380),staff_cell(i))
	for j in 4:
		var t = fposmod(clock*.48+j*.25,1.0)
		var point = centre+Vector2(sin(j*11+t*4)*(24+j*5),32-76*t)
		var size = sin(t*PI)*3.1
		canvas.draw_line(point-Vector2(size,0),point+Vector2(size,0),colour,1.6,true)
		canvas.draw_line(point-Vector2(0,size*1.6),point+Vector2(0,size*1.6),colour.lightened(.5),1.6,true)

static func cloak(canvas,item,collar,dims):
	# The clasp sits at 78% of cell width and 16% of its height.
	canvas.draw_texture_rect_region(MANTLES,Rect2(collar-dims*Vector2(.78,.16),dims),cloak_cell(item))
