extends RefCounted

const TINT = {"nature":"72d66b","fire":"ff792b","ice":"94edff","water":"36bbff","earth":"a4e358","light":"ffdf69","lightning":"c492ff","heal":"60ffc1"}

static func crystal(d,p,axis,w,col):
	if w<.5 or axis.length_squared()<1: return
	var side = axis.normalized().orthogonal()*w
	d.draw_colored_polygon(PackedVector2Array([p-side,p+axis,p+side,p-axis*.2]),col)
	d.draw_colored_polygon(PackedVector2Array([p-side,p+axis,p]),col.lightened(.55))

static func cast(d,key,t,hero,tip):
	if t<=0 or t>=.69: return
	var c = Color(TINT[key])
	var a = tip
	var b = Vector2(1220,448)
	var u = clampf((t-.23)/.25,0,1)
	var burst = clampf((t-.38)/.31,0,1)
	var k = sin(PI*burst)
	var energy = sin(PI*t/.69)
	match key:
		"fire":
			for i in range(25,-1,-1):
				var v = clampf(u-i*.012,0,1)
				var q = a.lerp(b,v)-Vector2(0,115*sin(PI*v)+i*sin(i+t*28))
				d.draw_circle(q,(40-i)*energy,Color(c.lerp(Color("fff28a"),1-i/25.0),.82))
			for i in 18:
				d.draw_circle(b+Vector2.from_angle(i*2.4)*burst*165+Vector2.DOWN*60*burst*burst,9*k,c)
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
		"heal":
			for i in 9:
				var v = fmod(t*1.5+i*.11,1)
				var q = hero+Vector2((205+24*sin(v*5+i))*(1 if i%2==0 else -1),-35-390*v)
				for axis in [Vector2.UP,Vector2.RIGHT]:
					d.draw_line(q-axis*18,q+axis*18,Color(c,sin(v*PI)*energy),11,true)
