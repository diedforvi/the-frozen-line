extends RefCounted
## Вход ленты со стороны салазок. Расстояния рейса и вся физика остаются
## общими для сети. Визуальный настил доходит до выходного барабана.
const GREEN:=Color("#106b71")
const NAVY:=Color("#163339")
const TIN:=Color("#9aadb2")
const BRONZE:=Color("#b66c36")
const GOLD:=Color("#f8b634")
const RED:=Color("#db5228")
const CUT:=.231
const TIP:=.425

static func _distance(d:Vector2,r:float) -> float:
	# Наклонный подход. Обе боковины шириной 98 см заканчиваются
	# снаружи прямоугольника основания, даже при входе на угол.
	return minf((1.192+r*d.y)/maxf(d.x,.0001),(.968+r*d.x)/maxf(d.y,.0001))

static func mouth(belt,from:Vector3,target:Dictionary,length:float) -> float:
	if target.kind!=0:return .0
	var delta:Vector3=(from-target.pos).rotated(Vector3.UP,-target.rot)
	var axis:=Vector2(absf(delta.x),absf(delta.z)).normalized()
	var edge:=minf(_distance(axis,.469),maxf(.0,length-1.11))
	var center:=_distance(axis,.0)
	_draw(belt,edge-length*.5,maxf(.0,edge-center))
	return edge+CUT

static func cargo(length:float,trim:float,travel:float) -> Vector3:
	if trim<=.0:return Vector3(.0,.72,length*(.5-travel))
	# Ожидающий груз виден на последнем барабане. При обратном рейсе
	# из-за отказа приёмника проходит те же точки в обратном порядке.
	var z:=length*.5-travel*(length-trim+CUT-TIP)
	return Vector3(.0,.72-.061*smoothstep(.86,1.,travel),z)

static func _draw(belt,z:float,bridge:float):
	var p:=Vector3(.0,.0,z)
	# Узкая приёмная горловина идёт под площадку. Рукав закрывает
	# также промежуток при подходе конвейера под острым углом.
	var start:=p+Vector3(.0,.227,.162)
	var end:=p+Vector3(.0,.227,-bridge-.149)
	belt.tube(start,end,.131,-1.,NAVY,12)
	var n:=ceili((bridge+.209)/.077)
	for j in n:
		var rib:=start.lerp(end,(j+.46)/float(n))
		belt.tube(rib-Vector3.BACK*.015,rib+Vector3.BACK*.015,.144,-1.,TIN if j==n-1 else GREEN,10)
	belt.box(p+Vector3(.0,.31,.173),Vector3(.511,.252,.289),NAVY)
	belt.box(p+Vector3(.0,.46,.181),Vector3(.653,.143,.317),GREEN)
	belt.box(p+Vector3(.0,.544,.224),Vector3(.798,.063,.389),TIN)
	belt.box(p+Vector3(.0,.588,.232),Vector3(.824,.048,.347),NAVY)
	for i in 2:
		var q:=p+Vector3(.0,.566+i*.067,.133+i*.117)
		belt.tube(q-Vector3.RIGHT*.436,q+Vector3.RIGHT*.436,.073,-1.,TIN if i==1 else BRONZE,12)
		for x in [-.27,-.11,.11,.27]:
			var ring:Vector3=q+Vector3.RIGHT*x
			belt.tube(ring-Vector3.RIGHT*.023,ring+Vector3.RIGHT*.023,.081,-1.,NAVY,10)
	for sign in [-1.,1.]:
		var v:Vector3=Vector3.RIGHT*sign
		var side:=p+v*.424
		belt.box(side+Vector3(.0,.663,.192),Vector3(.087,.356,.313),GREEN)
		belt.box(side+Vector3(.0,.782,.249),Vector3(.097,.179,.182),GREEN)
		belt.box(side+Vector3(.0,.874,.241),Vector3(.101,.032,.205),GOLD)
		belt.box(side+Vector3(.0,.843,.082),Vector3(.107,.036,.129),GOLD)
		for index in 2:
			var q:=side+Vector3(.0,.578+.064*index,.119+.142*index)
			belt.tube(q,q+v*.058,.079,-1.,NAVY,12)
			belt.tube(q+v*.057,q+v*.068,.048,-1.,TIN,9)
			belt.tube(q+v*.068,q+v*.075,.027,-1.,RED,6)
		for j in 3:
			var q:=side+v*.046+Vector3(.0,.774,.087+.071*j)
			belt.rod(q+Vector3(.0,.033,.014),q-Vector3(.0,.031,.014),.018,GOLD)
	belt.box(p+Vector3(.0,.719,.08),Vector3(.822,.194,.079),NAVY)
	belt.box(p+Vector3(.0,.844,.062),Vector3(.832,.065,.114),RED)
	for j in 8:
		var q:=p+Vector3((j-3.5)*.094,.728,.144)
		belt.box(q,Vector3(.079,.193,.023),GREEN)
		belt.box(q+Vector3(.0,.045,.013),Vector3(.053,.028,.017),TIN)
