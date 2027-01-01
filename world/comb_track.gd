extends RefCounted
## Путевые рейки по обеим сторонам минусового хода. Короткие насечки
## стоят над каждой парой подземных цилиндров. Боковая магистраль проходит
## за габаритом колёс даже на самом узком месте моста.
const G=preload("res://world/geometry.gd")
const C=preload("res://core/catalog.gd")
const Tooth=preload("res://core/comb.gd")
const Project=preload("res://landmarks/restoration.gd")
const RUST=Color("#b35830")
const METAL=Color("#343935")
const ICE=Color("#d6e0d9")
const LINER=Color("#e9ac4b")
const LAMP=Color("#ffe397")
const MINT=Color("#75f3be")

static func decorate(car:Node3D,i:int,detail:bool)->void:
	var band:=Tooth.zone(i)
	if band<0:return
	var zone:Array=Tooth.LANES[band]
	var g:=G.new()
	var led:=G.new()
	var first:bool=i==zone[0]
	var final:bool=i==zone[1]
	var complete:bool=car.get_meta("comb_clear",false)
	var color:Color=MINT if complete else LAMP
	var z:float=-i*C.STEP
	for side in [-1,1]:
		var duct:=Vector3(11.13*side,1.31,.0)
		# На переходе к боковой ферме труба уходит под настил.
		# Точки срабатывания зубьев и изгиб рабочей колеи не меняются.
		var crossing:bool=side>0 and i==Project.SPOTS[3]
		if crossing:
			for s in [-1,1]:
				var elbow:Vector3=duct+Vector3.BACK*6.02*s
				g.tube(duct+Vector3.BACK*10.*s,elbow,.128,.128,METAL,8,false)
				g.box(duct+Vector3(0.,.13,8.01*s),Vector3(.119,.034,3.98),ICE)
				g.tube(elbow,elbow+Vector3.DOWN*1.49,.128,.128,METAL,8,false)
				g.tube(elbow,elbow+Vector3.DOWN*.23,.157,.157,RUST,8)
		else:
			g.tube(duct+Vector3.BACK*10.,duct+Vector3.FORWARD*10.,.128,.128,METAL,8,false)
			g.box(duct+Vector3.UP*.13,Vector3(.119,.034,C.STEP),ICE)
		for s in [-1,1]:
			var p:=duct+Vector3(.0,.0,9.79*s)
			g.tube(p+Vector3.BACK*.06,p+Vector3.FORWARD*.06,.156,.156,RUST,8)
		for q in Tooth.TEETH:
			var zz:=Tooth.tooth(i,q)-z
			var x:=Tooth.position(band,z+zz)
			var p:=Vector3(x*side,.055,zz)
			var m:=Vector3(duct.x,.0,zz)
			if crossing and absf(zz)<5.5:
				g.box(m+Vector3.UP*.044,Vector3(.457,.095,.478),RUST)
				led.box(m+Vector3.UP*.095,Vector3(.282,.019,.317),color)
			else:
				g.box(m+Vector3.UP*.92,Vector3(.18,1.85,.238),METAL)
				g.box(m+Vector3.UP*.61,Vector3(.207,.75,.30),RUST)
				g.box(m+Vector3.UP*1.81,Vector3(.302,.392,.37),METAL)
				g.box(m+Vector3.UP*2.03,Vector3(.384,.06,.432),RUST)
				led.box(m+Vector3.UP*1.82,Vector3(.321,.178,.385),color)
			var shoulder:=Vector3(duct.x-.14*side,.016,zz)
			g.rod(shoulder,p,.145,METAL,.082)
			g.box(p,Vector3(.72,.108,.41),METAL)
			for s in [-1,1]:
				g.box(p+Vector3(.27*s,.021,.0),Vector3(.12,.115,.39),LINER)
				if detail:g.drum(p+Vector3(.194*s,.055,.0),.037,.033,ICE,6)
			led.box(p+Vector3.UP*.064,Vector3(.23,.034,.21),color)
			# Сам рельс изгибается вместе с рабочей зоной прибора.
			var a:=Vector3(side*Tooth.position(band,z+zz+2.),.051,zz+2.)
			var b:=Vector3(side*Tooth.position(band,z+zz-2.),.051,zz-2.)
			for edge in [a,b]:
				g.rod(p,edge,.24,METAL,.12)
				led.rod(p+Vector3.UP*.063,edge+Vector3.UP*.063,.076,color,.012)
		if first or final:
			var dir:=1 if first else -1
			var sign_pos:=Vector3(9.75*side,4.35,dir*8.46)
			g.box(Vector3(duct.x,2.1,sign_pos.z),Vector3(.21,4.48,.21),METAL)
			g.box(sign_pos,Vector3(3.21,.815,.18),METAL)
			g.box(sign_pos-Vector3.UP*.404,Vector3(3.23,.085,.19),LINER)
			for j in [-1,1]:
				led.box(sign_pos+Vector3(1.38*j,.0,.0),Vector3(.117,.685,.21),color)
				var label:=G.caption(car,"ГРЕБЁНКА",sign_pos+Vector3(.0,.0,.11*j),.34,0. if j>0 else PI,LAMP)
				label.visibility_range_end=82.
	g.node(car)
	led.node(car,G.material(true),false)

