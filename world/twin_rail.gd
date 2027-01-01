extends Node3D
## Два расходящихся ползуна на рельсах старых навесов.
## Положение задаёт счётчик фактических проходов. Пауза и загрузка
## сохраняют настройку клапана и вылет штанг.
const T=preload("res://core/twin_head.gd")
const G=preload("res://world/geometry.gd")
const IRON=Color("#283337")
const PLATE=Color("#607174")
const OCHRE=Color("#dca037")
const WOOD=Color("#8c4827")
const POWDER=Color("#e6ebe3")
const GO=Color("#7affcd")
const WAIT=Color("#ffb951")
const RUN=Color("#ff6a46")
const H:=9.36
var pool:=[]
var frame:Mesh
var slide:Mesh
var plume:Mesh
var mirrors:Mesh
var lamps:=[]

static func nearby(z:float,d:Dictionary={})->bool:
	for lane in T.sectors(d):
		if z<T.seam(lane[0])+135. and z>T.seam(lane[1]-1)-135.:return true
	return false

func _models()->void:
	var g:=G.new()
	g.box(Vector3(.0,H+.39,.0),Vector3(13.45,.54,1.08),IRON)
	g.box(Vector3(.0,H+.69,.0),Vector3(13.5,.1,1.14),POWDER)
	for side in [-1,1]:
		var f:=Vector3(6.39*side,H,.0)
		g.box(f+Vector3(.0,.84,.0),Vector3(.82,1.38,1.46),WOOD)
		g.box(f+Vector3(.0,1.43,.0),Vector3(1.,.28,1.87),OCHRE)
		for j in 3:
			g.box(Vector3((5.75-j*.47)*side,H+.38,.0),Vector3(.16,.51,1.12),OCHRE,Basis(Vector3.BACK,-.44*side))
		g.rod(f+Vector3(.0,.19,.0),f+Vector3(-3.9*side,.36,3.8*side),.12,WOOD)
	g.box(Vector3(.0,H+.41,.0),Vector3(2.64,.98,1.76),OCHRE)
	g.drum(Vector3(.0,H+1.,.0),.72,.34,IRON)
	g.drum(Vector3(.0,H+1.23,.0),.53,.22,POWDER)
	# Подвес над дорогой оставляет свободным габарит самой высокой машины.
	g.box(Vector3(7.99,H+.44,.0),Vector3(3.62,.28,.36),PLATE)
	g.rod(Vector3(9.68,H+.59,.0),Vector3(6.47,H+1.46,.0),.12,WOOD)
	for x in [6.68,9.54]:
		g.box(Vector3(x,8.29,.0),Vector3(.09,3.1,.11),PLATE)
	g.box(Vector3(8.11,7.18,.0),Vector3(3.77,1.37,.37),IRON)
	g.box(Vector3(8.11,7.89,.0),Vector3(3.91,.09,.62),POWDER)
	g.box(Vector3(8.11,6.64,.0),Vector3(3.59,.1,.39),OCHRE)
	for x in [6.58,9.64]:
		g.box(Vector3(x,7.23,.0),Vector3(.44,.8,.42),PLATE)
	frame=g.finish()
	# Парные отражатели по краям табло видны в обоих направлениях.
	g=G.new()
	for x in [6.58,9.64]:
		for h in [8.14,8.65]:
			g.box(Vector3(x,h,.0),Vector3(.34,.34,.23),Color("#8fe3ff"),Basis(Vector3.BACK,PI/4.))
	mirrors=g.finish(G.material(true))
	for shade in [GO,WAIT,RUN,Color("#525e56")]:
		g=G.new()
		for x in [6.58,9.64]:
			g.tube(Vector3(x,7.22,-.244),Vector3(x,7.22,.244),.18,.18,shade,12)
		lamps.append(g.finish(G.material(true)))
	g=G.new()
	g.box(Vector3(.0,H,.0),Vector3(12.5,.23,.47),WOOD)
	g.tube(Vector3(-5.4,H-.22,.0),Vector3(5.4,H-.22,.0),.21,.21,PLATE)
	var jet:=G.new()
	for side in [-1,1]:
		g.box(Vector3(6.31*side,H+.34,.0),Vector3(.49,1.04,.71),IRON)
		g.box(Vector3(6.31*side,H+.72,.0),Vector3(.54,.17,.76),OCHRE)
	for j in 11:
		var x:=float(j-5)
		g.drum(Vector3(x,H-.52,.0),.14,.42,OCHRE,10,.21)
		jet.tube(Vector3(x,H-.71,.0),Vector3(x,5.25,.0),.046,.24,Color("#b7ede7"),6,false)
	slide=g.finish()
	plume=jet.finish(G.material(true))

func _make()->Dictionary:
	var post:=Node3D.new()
	add_child(post)
	G.instance(post,frame,Vector3.ZERO,false)
	var optics:=G.instance(post,mirrors,Vector3.ZERO,false)
	var indicator:=G.instance(post,lamps[0],Vector3.ZERO,false)
	var signs:=[]
	var arms:=[]
	var pipes:=[]
	for f in [1,-1]:
		var sign_text:=G.caption(post,"",Vector3(8.11,7.26,f*.208),.343,.0 if f>0 else PI,POWDER)
		sign_text.visibility_range_end=80.
		signs.append(sign_text)
		var bar:=G.instance(post,slide,Vector3.ZERO,false)
		arms.append(bar)
		pipes.append(G.instance(bar,plume,Vector3.ZERO,false))
	return {"body":post,"arms":arms,"steam":pipes,"labels":signs,"indicator":indicator,"optics":optics,"base":-1,"stowed":.0,"last_distance":1.1,"active":false}

func sync(d:Dictionary,p:Vector3)->void:
	visible=nearby(p.z,d)
	if not visible:return
	if not frame:_models()
	var count:=0
	var a:Dictionary=d.tandem
	for lane in T.sectors(d):
		if p.z>T.seam(lane[0])+131. or p.z<T.seam(lane[1]-1)-131.:continue
		for i in range(lane[0],lane[1],2):
			var z:=T.seam(i)
			if absf(p.z-z)>130.:continue
			if count==pool.size():pool.append(_make())
			var mount:Dictionary=pool[count]
			count+=1
			mount.body.visible=true
			if mount.base!=i:
				mount.body.position.z=z
				mount.base=i
				mount.optics.visible=T.lit(i)
				mount.stowed=-10.
				mount.active=false
				for sign_text in mount.labels:sign_text.text="%03d + %03d"%[i+1,i+2]
			var on:bool=a.get("base",-1)==i
			mount.indicator.mesh=lamps[2 if on else (3 if not T.work(d,i) else (0 if T.ready(d,i) else 1))]
			var dist:=1.1
			if on:
				dist=2.+4.*(float(a.step)-clampf(a.left/T.period(d,a.kind),.0,1.))
			else:
				if mount.active:
					mount.stowed=d.elapsed
					mount.last_distance=mount.arms[0].position.z
				dist=lerpf(mount.last_distance,1.1,smoothstep(.0,.68,d.elapsed-mount.stowed))
			mount.active=on
			for j in 2:
				mount.arms[j].position.z=dist*(1.-2.*j)
				mount.steam[j].visible=on
	for j in range(count,pool.size()):pool[j].body.visible=false
