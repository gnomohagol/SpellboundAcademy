extends RefCounted

const TINT = {"nature":"72d66b","fire":"ff792b","ice":"94edff","water":"36bbff","earth":"a4e358","light":"ffdf69","lightning":"c492ff","heal":"60ffc1"}

static func crystal(d,p,axis,w,col):
	if axis.length_squared()<.001: return
	var side = axis.normalized().orthogonal()*w
	d.draw_colored_polygon(PackedVector2Array([p-side,p+axis,p+side,p-axis*.2]),col)
	d.draw_colored_polygon(PackedVector2Array([p-side,p+axis,p]),col.lightened(.55))

static func bolt(d,a,b,seed,col):
	var path = PackedVector2Array([a])
	for j in range(1,12):
		path.append(a.lerp(b,j/12.0)+(b-a).normalized().orthogonal()*sin(j*41.7+seed)*23)
	path.append(b)
	for w in [28,10,4]:
		d.draw_polyline(path,Color.WHITE if w==4 else Color(col,.22 if w==28 else .94),w,true)

static func cast(d,key,t,hero,tip):
	if t<=0 or t>=.69: return
	var c = Color(TINT[key])
	var a = tip
	var b = Vector2(1220,448)
	var u = clampf((t-.23)/.25,0,1)
	var burst = clampf((t-.38)/.31,0,1)
	var k = sin(PI*burst)
	var p = a.lerp(b,u)-Vector2(0,115*sin(PI*u))
	var energy = sin(PI*t/.69)
	match key:
		"fire":
			for i in range(25,-1,-1):
				var v = clampf(u-i*.012,0,1)
				var q = a.lerp(b,v)-Vector2(0,115*sin(PI*v)+i*sin(i+t*28))
				d.draw_circle(q,(40-i)*energy,Color(c.lerp(Color("fff28a"),1-i/25.0),.82))
			for i in 18:
				d.draw_circle(b+Vector2.from_angle(i*2.4)*burst*165+Vector2.DOWN*60*burst*burst,9*k,c)
		"ice":
			for i in range(-2,3):
				var q = p+Vector2(-abs(i)*29,i*62*sin(PI*u))
				crystal(d,q,Vector2(64,20)*energy,15*energy,c)
			for i in 12:
				crystal(d,b,Vector2.from_angle(i*PI/6)*132*k,13*k,c)
		"earth":
			for i in 7:
				var h = sin(PI*clampf((t-i*.061)/.315,0,1))
				var q = Vector2(622+i*102,573)
				if h>.001:
					crystal(d,q,Vector2(24,-h*(100+i*18)),54,Color("94613e"))
					crystal(d,q+Vector2(14,-h*(70+i*11)),Vector2(10,-65*h),26,c)
					d.draw_circle(q+Vector2(-43,-122*h),11*h,Color("cb955f"))
		"water":
			for i in 42:
				var v = clampf((t-.23-i*.003)/.25,0,1)
				var q = a.lerp(b,v)+Vector2(0,sin(v*TAU*1.6)*78)
				d.draw_circle(q,(38-i*.63)*energy,Color(c,.6))
				d.draw_arc(q,23*energy,-2.8,-.4,12,Color("ceffff"),3,true)
			for i in 15:
				d.draw_circle(b+Vector2((i-7)*21*burst,-k*(80+i%4*36)),8*k,c)
		"light":
			for i in 12:
				var ray = Vector2.from_angle(i*TAU/12+t*2)
				crystal(d,p+ray*35*energy,ray*(68+90*k)*energy,12*energy,c)
			d.draw_circle(p,44*energy,Color("fffbe4"))
			d.draw_arc(b,170*burst,0,TAU,64,Color(c,1-burst),6,true)
		"lightning":
			if u>.001: bolt(d,a,a.lerp(b,u),floor(t*30),c)
			if k>.01:
				for i in [-1,1]:
					bolt(d,b+Vector2(i*110,-310)*k,b,i*floor(t*35),c)
		"heal":
			for i in 9:
				var v = fmod(t*1.5+i*.11,1)
				var q = hero+Vector2((205+24*sin(v*5+i))*(1 if i%2==0 else -1),-35-390*v)
				for axis in [Vector2.UP,Vector2.RIGHT]:
					d.draw_line(q-axis*18,q+axis*18,Color(c,sin(v*PI)*energy),11,true)

static func staff(d,element,clock):
	var c = Color(TINT[element])
	var p = Vector2(0,-164)
	var shaft = {"nature":"79482a","fire":"752928","ice":"46769c","earth":"70442a","water":"166483","light":"a16c24","lightning":"49346d"}[element]
	d.draw_line(Vector2(0,151),p,Color("291d2c"),19,true)
	d.draw_line(Vector2(0,151),p,Color(shaft),14,true)
	d.draw_line(Vector2(-4,147),p,Color(c,.7),3,true)
	for y in [-127,-116,130,142]:
		d.draw_line(Vector2(-11,y),Vector2(11,y),Color("ffcf78"),6,true)
	d.draw_circle(p,50+4*sin(clock*3),Color(c,.14))
	match element:
		"nature": preload("res://grove.gd").staff(d,p,clock)
		"fire":
			for i in [-1,1,0]:
				var q = p+Vector2(i*17,13)
				d.draw_circle(q,17,c)
				crystal(d,q,Vector2(i*12+sin(clock*5)*5,-72+abs(i)*28),17,c)
			crystal(d,p+Vector2.DOWN*23,Vector2(3,-46),13,Color("fff097"))
		"ice":
			for i in 6:
				var v = Vector2.from_angle(i*PI/3+PI/6)
				crystal(d,p,v*48,9,c)
				for s in [-1,1]:
					d.draw_line(p+v*22,p+v*22+v.rotated(s*.72)*18,Color.WHITE,4,true)
		"earth":
			for i in [-1,1]:
				d.draw_arc(p,30,0,PI,24,Color("d49650"),8,true)
				crystal(d,p+Vector2(0,11),Vector2(42*i,-30),15,c)
				crystal(d,Vector2(0,-57+i*18),Vector2(25*i,-25),10,c)
			crystal(d,p,Vector2.UP*52,17,Color("5bb669"))
		"water":
			d.draw_circle(p,28,c)
			crystal(d,p,Vector2.UP*57,27,c)
			d.draw_arc(p,20,.4,2.4,22,Color("cbffff"),5,true)
			d.draw_arc(p,40,-.4,3.54,32,c,6,true)
			for i in 3:
				d.draw_circle(p+Vector2(32,-19-i*13),6-i,Color("afffff"))
		"light":
			for i in 12:
				var v = Vector2.from_angle(i*PI/6+clock*.25)
				crystal(d,p+v*24,v*(29 if i%2==0 else 17),6,c)
			d.draw_circle(p,25,c)
			d.draw_circle(p,17,Color("fffbe6"))
		"lightning":
			d.draw_arc(p,35,.18,2.95,24,c,7,true)
			d.draw_colored_polygon(PackedVector2Array([p+Vector2(26,-54),p+Vector2(-30,4),p+Vector2(-4,4),p+Vector2(-19,40),p+Vector2(31,-10),p+Vector2(6,-10)]),c)
			d.draw_polyline(PackedVector2Array([p+Vector2(15,-37),p+Vector2(-16,-3),p+Vector2(10,-3),p+Vector2(-10,22)]),Color.WHITE,4,true)
