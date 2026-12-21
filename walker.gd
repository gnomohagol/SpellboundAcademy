extends Node2D
# Small travelling portraits, drawn on a four-pixel grid.
var model = 0
var relics = []
var heading = Vector2.DOWN
var stride = 0
const INK = "251c32"
const HAIR = ["633725","372032","a43d22","39233c","df9e33","e6dbbd"]
const CLOTH = ["593981","11568a","287566","604384","388150","3d4d8c"]

func walk(dir,phase):
	heading = dir
	stride = roundi(phase*2)
	queue_redraw()

func block(x,y,w,h,tint):
	draw_rect(Rect2(x,y,w,h),Color(tint))

func _draw():
	var i = clampi(model,0,5)
	var side = heading.x!=0
	var back = heading.y<0
	var hair = Color(HAIR[i])
	var robe = Color(CLOTH[i])
	var skin = "bd7550" if i==1 else "ffbf86"
	draw_set_transform(Vector2.ZERO,0,Vector2(-1 if heading.x<0 else 1,1))
	for sign_x in [-1,1]:
		var x = sign_x*2-2+(stride*sign_x if side else 0)
		var y = -5+mini(0,stride*sign_x)
		block(x,y,4,5,INK)
		block(x+1,y+2,2,2,"955139")
	var lift = -1 if abs(stride)==2 else 0
	draw_set_transform(Vector2(0,lift+(2 if i==5 else 0)),0,Vector2(-1 if heading.x<0 else 1,1))
	block(-5,-11,10,8,INK)
	block(-4,-10,8,6,robe)
	block(-4,-6,8,1,"eaaa42")
	block(-6,-11,12,3,INK)
	block(-5,-11,10,2,"f9b638")
	if back or side:
		block(-5,-9,6 if side else 10,6,INK)
		block(-4,-9,4 if side else 8,5,robe.lightened(.2))
		block(-4,-5,4 if side else 8,1,"ffca59")
	for s in [-1,1]:
		if side and s==-1: continue
		var x = (stride-1 if side else s*5-1)
		block(x-1,-9,4,5,INK)
		block(x,-9,2,3,robe.lightened(.23))
		block(x,-6,2,1,skin)
	block(-6,-18,12,8,INK)
	block(-5,-20,10,11,INK)
	block(-4,-21,8,2,INK)
	block(-5,-18,10,7,hair)
	block(-4,-20,8,4,hair)
	block(-3,-19,5,1,hair.lightened(.32))
	block(-6,-17,2,4,hair.darkened(.22))
	if i==4:
		for s in [-1,1]:
			block(s*6-1,-15,2,3,skin)
			block(s*7-1,-16,2,2,skin)
	if not back:
		block(-2 if side else -4,-15,8,5,skin)
		block(-1 if side else -3,-16,6,1,skin)
		for x in ([4] if side else [-3,2]):
			block(x,-14,1,2,INK)
			if i==3: draw_arc(Vector2(x+.5,-13),1.75,0,TAU,10,Color(INK),.5)
		block(3 if side else -1,-11,2,1,"ae533e")
		if i==5:
			block(-3,-11,8,3,"fff3d4")
			block(-2,-8,5,1,"d9c9ad")
	if i==5:
		for j in 6:
			block(-6+j/2,-17-j,12-j*2,1,"bd3038")
		block(-6,-18,12,1,"ffe37b")
		block(-5,-23,3,2,"ffd768")

	if 0 in relics: block(stride-1 if side else 4,-8,3,2,"61ed87")
	if 1 in relics: block(-6,-11,4,3,"90bfff")
	if 2 in relics and not back: block(2 if side else -1,-9,2,2,"57faff")
	if 3 in relics: block(-4,-6,8,2,"ff6923")
	if 4 in relics:
		block(-5,-20,10,2,"ffca52")
		for x in [-5,-1,3]: block(x,-22,2,3,"ffca52")
		block(-1,-20,2,2,"d846ff")
