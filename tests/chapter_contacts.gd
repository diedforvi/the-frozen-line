extends SceneTree
## Точки опоры в реальных декорациях. Измеряется положение осей и манжет,
## а не пересечение треугольников. Все временные координаты от начала плана.
const Cuts=preload("res://story/sequence.gd")
const Grip=preload("res://station/grasp.gd")
const Outfit=preload("res://hands/outfit.gd")
const U=Vector3.UP
var viewport:SubViewport
var lens:Camera3D
var setpiece
var peak:={}
var errors:=0
var checks:=0
var at:=.0
var id:=""

func _initialize():
	go.call_deferred()

func _measure(label:String,dist:float,limit:=.0016)->void:
	checks+=1
	if not peak.has(label) or dist>peak[label][0]:peak[label]=[dist,id,at,limit]
	if not is_finite(dist) or dist>limit:errors+=1

func _axis(mesh:MeshInstance3D,where:Node3D,y:float,key:String)->void:
	var pos:=where.to_global(U*y)
	var delta:=mesh.global_position.distance_to(pos)
	_measure(key,delta)
	_measure(key+" / перекос",1.-absf(mesh.global_basis.y.dot(where.global_basis.y)),.0001)

func _fist(who,which:int,mm:int,label:String)->MeshInstance3D:
	var glove:MeshInstance3D=who.person.fists[which]
	var joint:Node3D=who.person.arm[which][2]
	_measure(label+" / запястье",glove.to_global(Grip.wrist(mm)).distance_to(joint.global_position),.005)
	return glove

func _hand(hands,i:int)->MeshInstance3D:
	var mesh:MeshInstance3D=hands.gloves[i]
	_measure("Игрок / манжета",mesh.to_global(Outfit.WRIST).distance_to(hands.sleeves[i].global_position))
	return mesh

func _test_platform(s):
	var m=s.timur
	if id=="trowel":
		if at>=.731 and at<=3.817:
			_axis(_fist(m,0,18,"Совок"),s.shovel,.121,"Тимур / совок")
		if at>3.817:
			_axis(_hand(s.tools,1),s.shovel,.0,"Илья / совок")
	else:
		if "diag" in OS.get_cmdline_user_args() and id=="ribbon" and roundi(at*60) in [91,300,340,371,377,430]:
			for i in 2:
				var upper=m.person.arm[i][0]
				var elbow=m.person.arm[i][1]
				var hand=m.person.arm[i][2]
				print("%.2f %d   "%[at,i],upper.global_position," → ",elbow.global_position," → ",hand.global_position," → ",m.person.fists[i].to_global(Grip.wrist(21)),"  хват ",m.grip[i],"  цель ",s.blade.to_global(U*(.044 if i==1 else -.235)),"   ",m.person.length)
		for j in 2:
			var key:="Скребок "+str(j)
			_axis(_fist(m,j,21,key),s.blade,.044 if j==1 else -.235,key)

func _test_switch(s):
	if id=="lid" and at>=1.614 and at<2.943 or id=="give" and at>.32:
		_axis(_hand(s.hands,1),s.hands.toy,.0,"Совок у щитка")
	if id=="give" and at>=2.788 and at<3.683:
		_axis(_fist(s.timur,1,18,"Возврат"),s.hands.toy,.119,"Передача обратно")
	if id=="lamp" and s.timur.person.props.spanner.visible:
		_axis(_fist(s.timur,1,18,"Ключ"),s.timur.person.props.spanner,.0,"Ключ")
	if id=="pull" and at>.24 and at<1.36:
		for j in 2:
			var center:Vector3=s.parts.lever.to_global(s.BOLT+Vector3.RIGHT*.063*(2*j-1))
			var palm:=_hand(s.hands,j)
			_measure("Рубильник",palm.global_position.distance_to(center))

func _test_receiver(s):
	if s.hall.visible:
		_axis(_fist(s.girl,0,22,"Микрофон"),s.mic,-.111,"Микрофон")
	elif id!="bell" or at>=1.58:
		_axis(_hand(s.hands,0),s.prop.handle,s.HOLD_Y,"Трубка")
		if s.passenger.visible:
			var rim:Vector3=s.prop.handle.to_global(U*.126+Basis(Vector3.RIGHT,-.21).z*.072)
			_measure("Посадка трубки",rim.distance_to(s.passenger.to_global(Vector3.LEFT*.094)))

func _test_plug(s):
	var deck=s.deck
	var p:Vector3=deck.plug.position
	if id=="patch":
		if at>=.82 and at<=2.54:
			var hand:=_hand(s.glove,1)
			var center:Vector3=deck.plug.to_global(Vector3.BACK*.091)
			_measure("Штекер",hand.global_position.distance_to(center),.0005)
			_measure("Штекер / ось",1.-absf(hand.global_basis.y.dot(deck.plug.global_basis.z)),.0001)
		if at<=1.09:_measure("Резерв",p.distance_to(deck.PARK))
		if at>1.45 and at<1.98:_measure("Переход над гайкой",maxf(.0,deck.RIGHT.z+.07-p.z))
	if id!="patch" or at>=2.32:
		_measure("Штекер / в гнезде",p.distance_to(deck.RIGHT))
	if p.z<deck.PARK.z+.053:
		var dx:=minf(absf(p.x-deck.PARK.x),absf(p.x-deck.RIGHT.x))
		_measure("Штекер / выравнивание",dx,.001)
	if id=="patch":
		var skin:PackedVector3Array=deck.cord.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var tail:Vector3=deck.plug.position+Vector3.BACK*.184
		_measure("Кабель / обжим",absf(skin[0].distance_to(tail)-.008),.0005)
		_measure("Кабель / розетка",absf(skin[-1].distance_to(deck.WIRE)-.008),.0005)

func go():
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	lens=Camera3D.new()
	viewport.add_child(lens)
	for k in ["platform","switchboard","receiver","exchange"]:
		setpiece=load("res://story/"+k+".gd").new()
		viewport.add_child(setpiece)
		if k=="platform":setpiece.configure("post",{},false)
		setpiece.install(lens)
		for a in Cuts.STAGES[k]:
			if a in ["windows","meter","tape"]:continue
			id=a
			var total:float=Cuts.TIME[a]
			for i in ceili(60.*total)+1:
				at=minf(i/60.,total)
				setpiece.sample(a,at/total,true)
				match k:
					"platform":_test_platform(setpiece)
					"switchboard":_test_switch(setpiece)
					"receiver":_test_receiver(setpiece)
					"exchange":_test_plug(setpiece)
		setpiece.free()
		lens.environment=null
	for k in peak:
		var p:Array=peak[k]
		print("%s  %.5f / %.5f   %s %.3f"%[k,p[0]*1000,p[3]*1000,p[1],p[2]])
	viewport.free()
	await process_frame
	print("Проверок %d   за пределом допуска %d"%[checks,errors])
	quit(1 if errors>0 else 0)
