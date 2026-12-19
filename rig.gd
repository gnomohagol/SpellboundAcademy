extends Node2D
# Contornos en coordenadas del lienzo. Los pivotes son locales al padre.
const PAINT = preload("res://art/academy.png")
const ROOM = preload("res://classroom.png")
var joints := {}
var action := 0.0
var sway := 0.0
var velocity := 0.0

func points(coords: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(0,coords.size(),2):
		pts.append(Vector2(coords[i],coords[i+1]))
	return pts

func layer(label_name, coords, texture=PAINT, parent=self):
	var part := Polygon2D.new()
	part.name = label_name
	part.polygon = points(coords)
	part.uv = part.polygon
	part.texture = texture
	part.antialiased = true
	parent.add_child(part)
	part.show_behind_parent = true if parent == self else false
	joints[label_name] = part
	return part

func turn(key, pivot, angle, shift=Vector2.ZERO):
	var basis := Transform2D(angle,Vector2.ZERO)
	basis.origin = pivot - basis*pivot + shift
	joints[key].transform = basis

func _ready():
	# La placa cubre sólo la región detrás de cada articulación.
	layer("RoomLeft",[129,164,215,132,279,125,364,138,430,168,509,172,522,264,645,269,681,283,742,308,742,372,624,386,582,393,566,410,545,410,486,397,427,393,380,386,316,381,257,392,194,399,123,390],ROOM)
	layer("RoomRight",[1180,234,1259,177,1360,180,1436,260,1443,304,1480,312,1552,358,1552,425,1494,426,1458,416,1410,400,1372,407,1338,401,1280,393,1208,393,1164,343],ROOM)
	layer("Sleeve",[450,397,485,373,514,368,542,352,570,343,589,341,574,411,568,459,556,483,527,470,527,428,486,419])
	layer("Arm",[518,402,537,360,564,345,588,341,600,330,605,314,620,305,651,278,658,283,656,296,639,322,669,323,697,317,713,318,717,323,728,321,733,327,728,332,721,333,728,336,726,342,712,345,713,351,706,356,694,358,689,364,669,370,644,375,606,374,588,391,568,417,561,449,549,462,529,455])
	layer("Cuff",[547,424,562,389,569,412,577,400,579,427,570,463,559,488,539,497])
	var head = layer("Wizard",[136,271,137,225,146,209,157,191,173,179,191,160,218,156,244,142,276,134,310,137,355,150,393,167,419,182,460,177,490,184,504,200,508,226,488,275,471,293,481,300,478,323,488,329,480,338,497,346,502,365,493,383,478,399,459,411,439,419,408,432,373,423,338,393,316,382,284,390,243,403,203,416,175,396,158,400,168,382,157,369,161,352,176,336,200,333,192,314,186,294,194,257,205,245,219,230,218,206,188,207,167,216,151,248,163,260,163,273,151,280])
	layer("Beard",[343,359,379,365,408,385,442,370,461,338,482,345,499,357,491,384,507,398,504,419,494,426,499,449,487,463,485,478,476,493,474,474,462,487,443,480,431,467,412,464,395,447,373,426,356,412],PAINT,head)
	layer("Scarf",[1253,404,1266,384,1280,380,1292,372,1362,358,1395,392,1439,406,1462,421,1474,445,1440,452,1401,432,1362,416,1303,436,1262,421])
	layer("Apprentice",[1193,279,1200,266,1196,249,1206,234,1213,245,1226,244,1234,222,1257,213,1263,195,1275,187,1275,198,1305,193,1327,200,1346,193,1365,200,1378,214,1384,232,1402,238,1411,257,1408,269,1428,285,1432,307,1422,320,1396,327,1382,341,1373,357,1354,377,1350,398,1328,406,1292,396,1283,376,1260,375,1243,355,1235,338,1236,317,1224,320,1214,316,1214,300,1197,295])
	layer("Wing",[1430,390,1450,381,1465,370,1472,345,1468,342,1475,337,1483,344,1502,347,1518,357,1534,373,1543,393,1546,420,1533,405,1520,399,1507,400,1495,410,1492,421,1484,408,1473,404,1457,403,1444,407])
	layer("PetBody",[1374,418,1376,407,1391,393,1392,368,1429,355,1448,364,1453,400,1479,448,1454,439,1434,429,1420,427,1400,422,1401,412,1390,416])
	layer("Dragon",[1373,353,1379,343,1390,340,1398,326,1410,322,1422,322,1435,315,1454,309,1445,324,1452,326,1477,318,1460,337,1451,342,1456,349,1468,353,1455,363,1460,372,1444,373,1446,380,1427,386,1404,380,1388,375,1382,366])

func pose(dt:float, time:float, cheer:float, speaking:bool):
	action = lerpf(action,float(speaking),1-exp(-dt*(6.0 if speaking else 3.8)))
	var breath := sin(time*2.15)
	var joy := sin(minf(cheer,0.65)*TAU/0.65)*exp(-cheer*2.7)
	var nod := sin(time*3.4)*action
	turn("Wizard",Vector2(350,390),0.012*breath+0.026*nod+0.05*joy,Vector2(0,-2*breath))
	# Respuesta amortiguada del extremo de la barba al movimiento de la cabeza.
	var h := minf(dt,0.033)
	velocity += h*(105*(0.012*breath-0.032*nod-sway)-15*velocity)
	sway += velocity*h
	turn("Beard",Vector2(414,379),sway)
	turn("Arm",Vector2(542,416),-0.025*breath-action*(0.064+0.042*sin(time*3.4-0.42))-0.09*joy)
	turn("Apprentice",Vector2(1330,384),-0.019*sin(time*1.95)+0.025*action+0.095*joy,Vector2(0,1.8*breath-6*joy))
	var flutter := exp(-cheer*2.15)*(0.5-0.5*cos(cheer*24))
	turn("Wing",Vector2(1450,392),-0.06*sin(time*3)-0.58*flutter)
	turn("Dragon",Vector2(1418,377),0.04*sin(time*2.8)-0.13*joy,Vector2(0,-1.7*breath-4*joy))
