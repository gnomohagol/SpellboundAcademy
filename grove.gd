extends RefCounted

static func leaf(d,p,dir,size,col):
	if size<1: return
	var v = Vector2.from_angle(dir)*size
	var s = v.orthogonal()*.33
	d.draw_colored_polygon(PackedVector2Array([p,p+v*.45+s,p+v,p+v*.58-s]),col)
	d.draw_line(p,p+v*.85,col.lightened(.36),1.6,true)

static func staff(d,p,clock):
	var vine = PackedVector2Array()
	for i in 52:
		vine.append(Vector2(10*sin(i*.36),146-i*6))
	d.draw_polyline(vine,Color("3a2815"),8,true)
	d.draw_polyline(vine,Color("98ce45"),3,true)
	for side in [-1,1]:
		var branch = PackedVector2Array()
		for i in 23:
			var u = i/22.0
			var q = p+Vector2(side*30*sin(u*PI),44-81*u)
			branch.append(q)
			if i in [6,12,17]:
				leaf(d,q,-PI/2+side*(1.55-u)+.08*sin(clock*3+i),28,Color("50b84d"))
		d.draw_polyline(branch,Color("583415"),11,true)
		d.draw_polyline(branch,Color("e4ac52"),3,true)
	d.draw_circle(p,19+3*sin(clock*4),Color("5af59c66"))
	d.draw_circle(p,12,Color("69ffa3"))
	d.draw_circle(p-Vector2(3,3),5,Color("e3ffbd"))
	leaf(d,p+Vector2.UP*29,-1.45,30,Color("b1ed58"))

static func impact(d,origin,t,col):
	var u = clampf((t-.36)/.32,0,1)
	if u<=0 or u>=1: return
	var fade = sin(PI*u)
	for i in 12:
		var dir = Vector2.from_angle(i*2.4)
		dir.y *= .21
		var q = origin
		for j in 4:
			var end = q+dir*46*smoothstep(0,.35,u)+Vector2(4,8)*sin(i+j*3)*fade
			d.draw_line(q,end,Color("392617",fade),7-j,true)
			d.draw_line(q,end,Color(col,fade),3-j*.6,true)
			q = end
		var dust = origin+dir*190*u
		d.draw_circle(dust+Vector2.UP*20*fade,13+25*u,Color("c89d6f",.28*fade))
		var rock = dust-Vector2(0,4*u*(1-u)*(45+i%5*21))
		var v = Vector2.from_angle(i+u*5)*(4+i%6)*fade
		var s = v.orthogonal()
		d.draw_colored_polygon(PackedVector2Array([rock-v,rock+s,rock+v,rock-s*.6]),Color("906344"))
		d.draw_line(rock-v,rock+s,Color("f1be77"),2,true)

static func roots(d,origin,t):
	var fade = 1-smoothstep(.78,.97,t)
	if t<=.36 or fade<=0: return
	var green = Color("7cff89")
	var end = Vector2(1240,573)
	for branch in 3:
		var prev = origin
		for j in 41:
			var u = j/40.0
			if u>smoothstep(.36,.58+branch*.025,t): break
			var p = origin.lerp(end,u)+Vector2(0,sin(u*15+branch*2)*22*sin(PI*u))
			d.draw_line(prev,p,Color("392915",fade),16*fade,true)
			d.draw_line(prev,p,Color("80bd46",fade),7*fade,true)
			d.draw_line(prev,p,Color("d6ff9a",fade),2,true)
			prev = p
	for i in 7:
		var angle = i*2.4
		var base = end+Vector2(cos(angle)*146,23*sin(angle))
		var prev = base
		var growth = smoothstep(.49+i*.016,.78+i*.014,t)
		for j in range(1,37):
			var u = j/36.0
			if u>growth: break
			var a = angle+u*6.7
			var q = base+Vector2(sin(a)*65*u+sin(u*9)*30,-u*(215+i%4*53))
			q.x += (end.x-base.x)*u*.6
			var width = (24-19*u)*fade
			d.draw_line(prev,q,Color("312012",fade),width+3*fade,true)
			d.draw_line(prev,q,Color("876034",fade),width,true)
			d.draw_line(prev+Vector2(-3,0),q+Vector2(-3,0),Color(green,fade),width*.2,true)
			if j%4==0:
				leaf(d,q,-1.57+(-1 if j%8==0 else 1)*1.3,fade*(20+9*sin(i+j)),Color("70c747",fade))
			prev = q
		if growth>0:
			d.draw_circle(prev,13*fade,Color(green,.35*fade))
			d.draw_circle(prev,4*fade,Color("edffbb",fade))
	for i in 34:
		var v = fmod(t*1.6+i*.137,1)
		var q = end+Vector2(178*sin(i*2.4+v),-v*382)
		leaf(d,q,i+t*9,13*fade*sin(v*PI)*smoothstep(.5,.7,t),Color("b5f970",fade))
