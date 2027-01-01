extends RefCounted
## Маленький план активного двора. По нему можно поставить ту же метку,
## что и из списка предметов. Правый край карты смотрит от поезда.
const H=preload("res://core/halts.gd")
const FLOOR=Color("#354b42")
const ROOF=Color("#326252")
const WALL=Color("#92a592")
const WALL_LIGHT=Color("#749080")
const SLIP=Color("#a8b7a556")
const SIZE:=Vector2(325.,184.)
const LOCAL:=Rect2(Vector2(5.,5.),SIZE-Vector2(10.,10.))
var signature:=[]
var panels:=[]
var ink:=[]
var origin:=Vector2.ZERO
var zoom:=.0
var numbers:=[]
var pins:=[]
var marker:=Vector2.ZERO
var people:=[]
var bounds:=PackedVector2Array()

func _xy(v:Vector3)->Vector2:
	return Vector2(v.x,v.z)

func _sheet(v:Vector3)->Vector2:
	return origin+_xy(v)*zoom

func _shape(points:PackedVector2Array,tone:Color)->void:
	for cut in Geometry2D.intersect_polygons(bounds,points):
		if cut.size()<3:continue
		panels.append(cut)
		ink.append(tone)

func _layout(yard,p:Vector3,n:int,contacts:Array)->void:
	var focus:=Rect2(Vector2(11.5,-28. if n==0 else -5.),Vector2(7.,6. if n==0 else 10.))
	for id in H.DEVICES[n]:focus=focus.expand(_xy(yard.props[id].position))
	for target in contacts:focus=focus.expand(_xy(target))
	if p.x>=1. and p.x<44. and absf(p.z+(25. if n==0 else .0))<21.:focus=focus.expand(_xy(p))
	zoom=minf(269./focus.size.x,134./focus.size.y)
	origin=SIZE*.5-focus.get_center()*zoom
	panels.clear()
	ink.clear()
	var corners:=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
	bounds.clear()
	for corner in corners:bounds.append(LOCAL.position+corner*LOCAL.size)
	# Основания, зоны укрытия и препятствия идут разными слоями.
	# Уклон пандуса и поворот стен берём из тех же тел, что у игрока.
	for layer in 3:
		if layer==1:
			for roof in yard.roofs:
				var patch:=PackedVector2Array()
				for dir in corners:patch.append(_sheet(roof.position)+dir*_xy(roof.size)*zoom)
				_shape(patch,ROOF)
			continue
		for body in yard.touch.get_children():
			if body is not CollisionShape3D or body.disabled or body.shape is not BoxShape3D:continue
			var w:Vector3=body.shape.size
			var high:float=body.position.y+.5*w.y
			if high<.035 or body.position.y-w.y*.5>1.82 or maxf(w.x,w.z)<.26:continue
			if (high<.51)!=(layer==0):continue
			var rect:=PackedVector2Array()
			for dir in corners:
				var spot:Vector3=body.transform*Vector3(w.x*(dir.x-.5),.0,w.z*(dir.y-.5))
				rect.append(_sheet(spot))
			_shape(rect,FLOOR if layer==0 else (WALL if high>1.6 else WALL_LIGHT))
	marker=_sheet(p).clamp(Vector2.ONE*13.,SIZE-Vector2.ONE*13.)
	people.clear()
	for target in contacts:people.append(_sheet(target))
	numbers.clear()
	pins.clear()
	for id in H.DEVICES[n]:
		var aim:=_sheet(yard.props[id].position)
		pins.append(aim)
		numbers.append(_place(aim))

func _place(aim:Vector2)->Vector2:
	# Если у одной скамьи несколько осмотров, у каждого остаётся
	# собственная читаемая цифра, а у игрока — видимая стрелка.
	var area:=LOCAL.grow(-13.)
	var drift:=aim-SIZE*.5
	var start:=drift.angle() if not drift.is_zero_approx() else .0
	for r in [0.,13.,19.,25.,32.,41.,53.,66.,80.]:
		for i in (1 if r==.0 else 16):
			var a:=start+PI/8.*ceili(i*.5)*(-1 if i%2 else 1)
			var p:Vector2=aim+Vector2.from_angle(a)*r
			if not area.has_point(p) or p.distance_squared_to(marker)<23.*23.:continue
			var free:=true
			for prev in numbers:
				var d:Vector2=(p-prev).abs()
				if maxf(d.x,d.y)<26.:
					free=false
					break
			if not free:continue
			for person in people:
				if p.distance_squared_to(person)<16.*16.:
					free=false
					break
			if free:return p
	return aim

func draw(u,pos:Vector2,halt)->void:
	var n:int=halt.zone
	var yard=halt.yard
	var player:Vector3=u.run.d.player-halt.global_position
	var residents:=[]
	for id in H.CONTACTS[n]:
		if halt.residents.has(id):residents.append(halt.residents[id].person.position)
	var data:=[yard.shell.get_instance_id(),player,residents]
	for id in H.DEVICES[n]:data.append(yard.props[id].position)
	if data!=signature:
		signature=data
		_layout(yard,player,n,residents)
	u.slab(Rect2(pos,SIZE),u.DARK,10,u.LINE)
	u.draw_set_transform(pos)
	# Сетка через два метра. Граница коридора техники у входа.
	for axis in 2:
		var step:=2.*zoom
		var point:=fposmod(origin[axis],step)
		while point<SIZE[axis]-5.:
			if point>5.:
				var start:=Vector2(5.,5.)
				var end:=SIZE-Vector2.ONE*5.
				start[axis]=point
				end[axis]=point
				u.draw_line(start,end,Color("#88b6b218"),1.)
			point+=step
	var entrance:=origin.x+11.5*zoom
	if entrance>9. and entrance<SIZE.x-9.:
		u.draw_dashed_line(Vector2(entrance,9.),Vector2(entrance,SIZE.y-9.),SLIP,1.5,6.)
	for j in panels.size():u.draw_colored_polygon(panels[j],ink[j])
	for point in people:
		u.draw_circle(point,5.,u.DARK,true,-1.,true)
		u.draw_circle(point,3.55,u.SILVER,true,-1.,true)
	for k in pins.size():
		if numbers[k]!=pins[k]:
			u.draw_line(pins[k],numbers[k],u.DARK,3.7,true)
			u.draw_line(pins[k],numbers[k],u.BRASS,1.4,true)
			u.draw_circle(pins[k],2.65,u.BRASS,true,-1.,true)
	for k in numbers.size():
		var id:String=H.DEVICES[n][k]
		var loc:Vector2=numbers[k]
		var hover:bool=u.clickable(Rect2(pos+loc-Vector2.ONE*12.5,Vector2.ONE*25.),"stop_pin",id)
		var pin:bool=u.run.d.halt_pin==[n,id]
		u.draw_circle(loc,12.5,u.DARK,true,-1.,true)
		u.draw_circle(loc,11.,u.AMBER if hover or pin else u.BRASS,true,-1.,true)
		u.middle(loc.x-11.,loc.y+5.,22.,str(k+1),14,u.INK,u.heavy)
	u.draw_circle(marker,10.,u.DARK,true,-1.,true)
	u.arrow(marker,-u.game.player.yaw-PI*.5,u.LIGHT)
	u.draw_set_transform(Vector2.ZERO)
	u.txt(pos.x+2.,pos.y+210.,"↑   Вы",14,u.LIGHT,u.heavy)
	u.txt(pos.x+84.,pos.y+210.,"●   Знакомые",14,u.SILVER,u.heavy)
	u.right(pos.x+188.,pos.y+210.,128.,"■   Под крышей",14,Color("#8acbb0"),u.heavy)
