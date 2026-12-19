extends RefCounted

const SERIF = preload("res://art/fonts/LiberationSerif-Bold.ttf")
const BRASS = Color("c7944f")
const GOLD = Color("ffdb88")

static func lettering(node):
	node.add_theme_font_override("font",SERIF)
	node.add_theme_color_override("font_shadow_color",Color("130b08b0"))
	node.add_theme_constant_override("shadow_offset_y",2)
	node.add_theme_constant_override("shadow_offset_x",1)

static func plaque(node,base,selected=false):
	lettering(node)
	for state in ["normal","hover","focus","pressed","disabled"]:
		var trim = StyleBoxFlat.new()
		var bright = selected or state in ["hover","pressed","focus"]
		trim.bg_color = Color(base).darkened(.23)
		if state=="disabled": trim.bg_color = Color("302e32")
		elif state=="hover": trim.bg_color = Color(base).lightened(.1)
		elif state=="pressed": trim.bg_color = Color("592329")
		elif state=="focus": trim.draw_center = false
		trim.border_color = GOLD if bright else BRASS
		if state=="disabled": trim.border_color = Color("786546")
		trim.set_border_width_all(3 if bright else 2)
		trim.corner_detail = 1
		trim.set_corner_radius_all(11)
		node.add_theme_stylebox_override(state,trim)
	for colour in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		node.add_theme_color_override(colour,Color("fff0cb"))
	node.add_theme_color_override("font_disabled_color",Color("c0b49e"))
	node.draw.connect(etch.bind(node))

static func etch(node):
	var w = node.size.x
	var h = node.size.y
	var ink = Color("e6b96c99")
	for y in [6,h-6]:
		node.draw_line(Vector2(15,y),Vector2(w-15,y),ink,1,true)
	if w<200: return
	for x in [11,w-11]:
		var p = Vector2(x,h/2)
		node.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*8,p+Vector2.RIGHT*4,p+Vector2.DOWN*8,p+Vector2.LEFT*4]),BRASS)
		node.draw_circle(p,1.8,GOLD)
