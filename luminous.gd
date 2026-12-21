extends RefCounted

const FX = preload("res://spell_fx.gd")
const TARGET = Vector2(1220,448)
const KEYS = ["ice","light","lightning"]
const DURATION = 1.86
const HIT = .58

static func halo(d,p,r,c):
	for i in range(6,0,-1):
		d.draw_circle(p,r*i/3.0,Color(c,c.a*(7-i)*.045))
	d.draw_circle(p,r*.44,Color(Color.WHITE,c.a))

static func orbit(d,p,r,angle,c):
	var points = PackedVector2Array()
	for i in 49:
		var a = TAU*i/48
		points.append(p+Vector2(cos(a),sin(a)*.32).rotated(angle)*r)
	d.draw_polyline(points,Color(c,c.a*.23),10,true)
	d.draw_polyline(points,c,2.5,true)
	d.draw_circle(points[4],5,c)

static func arc(d,a,b,seed,c,width):
	var path = PackedVector2Array([a])
	var norm = (b-a).normalized().orthogonal()
	for j in range(1,17):
		var off = sin(j*j*1.72+seed)*.6+sin(j*1.37+seed*3)*.4
		path.append(a.lerp(b,j/17.0)+norm*off*minf(43,a.distance_to(b)*.18))
	path.append(b)
	for w in [7,3,1]:
		d.draw_polyline(path,Color(Color.WHITE if w==1 else c,c.a*(.16 if w==7 else .7)),width*w,true)

# Draw in arena coordinates, above the apprentice, so arcs can wrap around the body.
static func draw_cast(d,key,t,a,body):
	if t<=.01 or t>=.96: return
	var charge = smoothstep(.01,.32,t)
	var travel = smoothstep(.45,HIT,t)
	var burst = smoothstep(HIT,.96,t)
	var fade = 1-smoothstep(.64,.96,t)
	var c = Color(FX.TINT[key],fade)
	var p = a.lerp(TARGET,travel)
	var seed = floor(t*32)*7.37
	var power = charge*(1-smoothstep(.56,.74,t))
	if key=="ice":
		p.y -= 55*sin(PI*travel)
		if travel>0 and travel<1:
			for i in 14:
				var q = p-Vector2(20*i,23*sin(i*3+t*43))*sin(PI*travel)
				d.draw_circle(q,48-i*2,Color("167aca",.24))
				d.draw_circle(q,32-i*2,Color(c,.36))
		if power>.01:
			d.draw_circle(p,62*power,Color("125f9c",.48))
			halo(d,p,54*power,c)
			d.draw_circle(p,39*power,Color("0871cb",.93))
			d.draw_arc(p,39*power,0,TAU,48,Color("eaffff"),4,true)
			for i in 10:
				var v = Vector2.from_angle(i*TAU/10+t*6)
				FX.crystal(d,p+v*34*power,v*(26+10*sin(i*7+t*23))*power,10*power,c)
			orbit(d,p,61*power,t*7,c)
			halo(d,p,24*power,c)
	elif key=="light":
		if power>.01:
			halo(d,a,64*power,c)
			for i in 3:
				orbit(d,a,(98+i*17)*power,t*5+i*PI/3,c)
			for i in 16:
				var v = Vector2.from_angle(i*PI/8+t)
				FX.crystal(d,a+v*36*power,v*(52+34*sin(i*17))*power,4*power,c)
		if travel>0 and power>.01:
			for w in [98,52,27,12]:
				d.draw_line(a,p,Color(Color.WHITE if w==12 else c,minf(1,14.0/w)),w*power,true)
			halo(d,p,65*power,c)
	elif key=="lightning":
		var electric = Color(c,power)
		if power>.01:
			var foot = Vector2(body.x,593)
			for side in [-1,1]:
				var elbow = body+Vector2(side*99,28*sin(seed+side))
				arc(d,a,elbow,seed+side,electric,2.7)
				arc(d,elbow,foot+Vector2(side*86,0),seed-side,electric,2)
			halo(d,a,40*power,electric)
		if travel>0 and t<.77:
			for i in 3:
				arc(d,a,p,seed+i*17,Color(c,1-smoothstep(.64,.77,t)),5 if i==0 else 2)
			for i in 7:
				var v = Vector2.from_angle(i*TAU/7+seed)
				arc(d,p,p+v*145*fade,seed+i,c,2)
			halo(d,p,76*fade,c)
	if burst<=0: return
	halo(d,TARGET,85*fade,c)
	d.draw_arc(TARGET,152*sqrt(burst),0,TAU,64,Color(c,fade*.65),5*fade,true)
	for i in 32:
		var dir = Vector2.from_angle(i*2.4)
		var q = TARGET+dir*sqrt(burst)*(80+i%7*24)+Vector2.DOWN*burst*burst*87
		if key=="ice":
			d.draw_circle(q,32*fade,Color(c,.13*fade))
			FX.crystal(d,q,dir.rotated(burst*4)*32*fade,10*fade,c)
		else:
			d.draw_line(q,q+dir*(10+i%6*8)*fade,c,4,true)
			d.draw_circle(q,4*fade,Color(Color.WHITE,fade))
