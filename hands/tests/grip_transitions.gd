extends "res://hands/tests/grip_check.gd"
## Край кадра в момент подмены модели. Проверяем не только центр кисти,
## но и самый длинный конец лезвия, переднюю рукоять и украшения манжеты.
const Duration=preload("res://core/mining.gd")
var silhouettes:=0
var swaps:=0

func _visible(mesh:Mesh,xform:Transform3D,ratio:float) -> bool:
	var a:=mesh.surface_get_arrays(0)
	var xyz:PackedVector3Array=xform*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var aperture:=tan(deg_to_rad(m._camera.fov*.5))
	for vertex in xyz:
		if vertex.z>=-m._camera.near:continue
		if absf(vertex.y)<-vertex.z*aperture and absf(vertex.x)<-vertex.z*aperture*ratio:
			return true
	return false

func _clear(node:MeshInstance3D,ratio:float,tag:String) -> void:
	if not node or not node.is_visible_in_tree() or node.mesh==null:return
	silhouettes+=1
	expect(not _visible(node.mesh,node.global_transform,ratio),"Осталась в кадре "+tag)

func _test_edge(id:int,ratio:float) -> void:
	m.equip(posmod(id-1,10),true)
	m.equip(id)
	m.pose(.16,.0,false,Vector2.ZERO,true)
	var tag:="%d, ширина/высота %.2f"%[id,ratio]
	expect(m._current==id and absf(m._switch-.5)<.00001,"Нет смены "+tag)
	_clear(m._body,ratio,"корпус "+tag)
	_clear(m._rotor,ratio,"привод "+tag)
	for i in 2:
		_clear(m._gloves[i],ratio,"кисть %d "%i+tag)
		_clear(m._sleeves[i],ratio,"рукав %d "%i+tag)
	for i in m._fittings.size():
		_clear(m._fittings[i],ratio,"оснастка %d "%i+tag)

func _reverse(id:int) -> void:
	m.equip(id,true)
	m.equip((id+1)%10)
	m.pose(.079,.0,false,Vector2.ZERO,true)
	var pos:=m._held.position
	m.equip(id)
	m.pose(.0,.0,false,Vector2.ZERO,true)
	expect(pos.distance_to(m._held.position)<.001 and m._current==id,"При быстрой прокрутке скачок "+str(id))
	m.pose(.1,.0,false,Vector2.ZERO,true)
	expect(m._switch==1. and m._current==id,"Повторный выбор "+str(id))

func _interruptions() -> void:
	for rate in [24,30,60,120]:
		var dt:=1./float(rate)
		for id in 10:
			for pause in [.0,.04,.12,.17,.22,.29]:
				m.equip(posmod(id-1,10),true)
				m.strike(.75,false)
				m.pose(.205,.0,false,Vector2.ZERO,true)
				m.equip(id)
				m.pose(pause,.0,false,Vector2.ZERO,true)
				var length:=Duration.duration(id,true)
				m.strike(length,true)
				for k in ceili(length*.4/dt):
					m.pose(dt,.7,true,Vector2(12.,-8.),false)
				expect(m._switch>=.999 and m._current==id,"Смена до удара "+str(id))
				for side in 2:
					if not m._gloves[side].visible:continue
					var hand:Transform3D=m._gloves[side].global_transform
					var joint:Transform3D=m._held.transform*Model.grip_frame(id,side)
					expect(hand.origin.distance_to(joint.origin)<.00002,"Отрыв "+str(id))
					expect(hand.basis.y.dot(joint.basis.y)>.9999,"Перекос "+str(id))
				swaps+=1

func _start() -> void:
	var camera:=Camera3D.new()
	root.add_child(camera)
	m=Model.new()
	camera.add_child(m)
	m.sync_mods(3,3,1,2,true)
	for ratio:float in [21./9.,16./9.,1.6,4./3.,1.,.84]:
		var scale:=clampf(1.43/ratio,1.,1.7)
		m._camera.fov=rad_to_deg(2.*atan(tan(deg_to_rad(29))*scale))
		for id in 10:
			_test_edge(id,ratio)
			_reverse(id)
	m._camera.fov=58.
	_interruptions()
	for id in 10:
		m.equip(id,true)
		m.strike(.5,false)
		m.pose(.14,.0,false,Vector2.ZERO,true)
		m.show_hands(false)
		var hidden:=m._held.transform
		m.pose(.35,.8,true,Vector2(12.,44.),false)
		expect(hidden==m._held.transform and not m._panel.visible,"Кисть двигается в меню")
		m.show_hands(true)
		expect(m._phase==1. and m._current==id,"Доигрывается отменённый удар")
		m.show_hands(false)
		var next:=(id+3)%10
		m.equip(next)
		m.show_hands(true)
		expect(m._current==next and m._switch>=.999,"Видна прежняя кисть после покупки")
		expect(m._gloves[1].visible==(next==2 or next>=4),"Появилась лишняя рука")
	camera.queue_free()
	await process_frame
	print("Проверено сеток за кадром ",silhouettes,", смен с первым ударом ",swaps,", ошибок ",failures.size())
	quit(mini(failures.size(),1))
