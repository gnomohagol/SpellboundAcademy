extends RefCounted

var torso = Transform2D.IDENTITY
var arm = Transform2D.IDENTITY
var wrist = Transform2D.IDENTITY
var legs = Transform2D.IDENTITY
var cape = Transform2D.IDENTITY
var neck = Transform2D.IDENTITY
var grip = Vector2.ZERO
var tip = Vector2.ZERO
var action = ""
var time = 0.0
var lift = 0.0
var strike = 0.0
var bend = 0.0

static func pivot(point,angle,shift=Vector2.ZERO):
	var m = Transform2D(angle,Vector2.ZERO)
	m.origin = point-m*point+shift
	return m

func sample(model,key,t):
	action = key
	time = t
	var elf = model==4
	var gnome = model==5
	var short = .73 if gnome else 1.0
	var slam = key in ["nature","earth"]
	var raise_end = .23 if slam else .15
	var release = .39 if slam else .285
	var recover = smoothstep(.60 if slam else .44,.95 if slam else .79,t)
	var charged = key in preload("res://luminous.gd").KEYS
	if charged:
		raise_end = .32
		release = .46
		recover = smoothstep(.60,.94,t)
	lift = smoothstep(0,raise_end,t)*(1-smoothstep(raise_end,release,t))
	strike = smoothstep(raise_end,release,t)*(1-recover)
	bend = strike*(1.0 if slam else .38)
	if charged: bend = strike*(.65 if key=="lightning" else .48)
	var hip = Vector2(0,-122 if gnome else -174)
	var shoulder = Vector2(35,-205) if gnome else (Vector2(35,-286) if elf else Vector2(22,-273))
	var hand = Vector2(115,-211) if gnome else (Vector2(135,-298) if elf else Vector2(133,-290))
	var drop = Vector2(27*bend-10*lift,48*bend-6*lift)*short
	torso = pivot(hip,.32*bend-.14*lift,drop)
	# Plant both boots on the floor while the hips drop and move forwards.
	legs = Transform2D(Vector2.RIGHT,Vector2.DOWN+drop/hip.y,Vector2.ZERO)
	neck = torso*pivot(Vector2(0,shoulder.y-16),.08*lift-.14*bend)
	var angle = -.58*lift+(.65 if slam else .14)*strike
	if charged:
		angle = {"ice":-.32,"light":-.46,"lightning":-.67}[key]*lift-.09*strike
	arm = torso*pivot(shoulder,angle)
	grip = arm*hand
	var rotation = .34-.10*lift+(2.59 if slam else 1.02)*strike
	if charged:
		rotation = .34+{"ice":.38,"light":.23,"lightning":-.14}[key]*lift+1.17*strike
	var length_factor = lerpf(1.0,clampf(-grip.y/174.0,.62,1.12),strike) if slam else 1.0
	wrist = Transform2D(rotation,Vector2(1,length_factor),0,grip)
	tip = wrist*Vector2(0,-174)
	var gust = sin(PI*clampf((t-.1)/.75,0,1))
	cape = torso*pivot(Vector2(-54,shoulder.y+10),.28*gust+.04*sin(t*24)*gust)
