extends Node3D
## Трубопровод и попарные сопла парового кожуха. Струя выпускается
## только в месте фактического скола. Её возраст берётся из часов партии.
const G=preload("res://world/geometry.gd")
const C=preload("res://core/catalog.gd")
const Hood=preload("res://core/steam_hood.gd")
const IRON=Color("#334451")
const PIPE=Color("#876349")
const BLUE=Color("#207579")
const SIDE=Color("#47545b")
const BRASS=Color("#ec9a48")
const FROST=Color("#c1d1d6")
const FOG=Color("#eaf5fa")
const ALARM=Color("#ffb157")
const READY=Color("#81f2dc")
const TOP:=10.86
const EDGE:=11.99
const PUFFS:=56
const GROUPS:=4
const STREAM:=22
var _stone:Mesh
var _bridge:Mesh
var _bright:=[]
var _visible:={}
var _cell:=-999
var _blocks:=0
var _fog:MultiMeshInstance3D
var _heads:=[]
var _hits:=[]
var _clock:=.0
var _steam:=FOG
var _last:=0

static func nearby(z:float,d:Dictionary={})->bool:
	var n:=C.index_at(z)
	for block in Hood.halls(d):
		if n<block[0]-10:return false
		if n<=block[1]+10:return true
	return false

func _ready()->void:
	var frame:=G.new()
	var bundle:=G.new()
	frame.box(Vector3(.0,TOP+.51,.0),Vector3(24.24,.22,.38),SIDE)
	frame.box(Vector3(.0,TOP+.68,.0),Vector3(24.29,.116,.42),FROST)
	for d in [-1,1]:
		var edge:=Vector3(EDGE*d,.0,.0)
		var upper:=edge+Vector3.UP*(TOP+.46)
		frame.rod(edge,upper,.218,IRON,.272)
		frame.box(edge+Vector3.UP*.58,Vector3(.51,1.16,.62),SIDE)
		frame.rod(upper+Vector3.DOWN*2.15,upper+Vector3.LEFT*(2.14*d),.138,BLUE)
		frame.box(edge+Vector3.UP*2.,Vector3(.37,1.43,.34),BLUE)
		for y in [1.32,1.72,2.38]:
			frame.box(edge+Vector3.UP*y,Vector3(.38,.15,.38),BRASS)
		frame.box(edge+Vector3.UP*4.82,Vector3(.52,1.05,.48),IRON)
		frame.box(edge+Vector3.UP*4.82,Vector3(.61,.95,.49),BLUE)
		frame.box(upper+Vector3.LEFT*(3.28*d),Vector3(.22,.96,.29),IRON)
		var pipe:=Vector3(5.58*d,TOP,.0)
		bundle.tube(pipe+Vector3.FORWARD*10.,pipe+Vector3.BACK*10.,.21,.21,PIPE,10,false)
		bundle.box(pipe+Vector3.UP*.178,Vector3(.256,.078,20.),FROST)
		bundle.tube(pipe+Vector3(.38*d,.21,-10.),pipe+Vector3(.38*d,.21,10.),.081,.081,IRON,8,false)
		for j in 4:
			var p:=pipe+Vector3.BACK*(7.5-j*5.)
			bundle.tube(p+Vector3.FORWARD*.297,p+Vector3.BACK*.297,.279,.279,SIDE,10)
			bundle.tube(p+Vector3.FORWARD*.17,p+Vector3.BACK*.17,.29,.29,BLUE,10)
			var nozzle:=p+Vector3(-.32*d,-.52,.0)
			bundle.tube(p,nozzle,.15,.26,IRON,9)
			bundle.tube(nozzle,nozzle+Vector3.DOWN*.133,.282,.289,BRASS,9)
			bundle.tube(nozzle+Vector3.DOWN*.13,nozzle+Vector3.DOWN*.17,.261,.232,IRON,9)
			if d==1:bundle.box(Vector3(.0,TOP+.18,p.z),Vector3(11.57,.14,.15),IRON)
	_bridge=frame.finish()
	_stone=bundle.finish()
	for grade in 2:
		var g:=G.new()
		var tint:Color=ALARM if grade==1 else READY
		for d in [-1,1]:
			for j in grade+1:
				g.box(Vector3(EDGE*d,4.62+.31*j,.0),Vector3(.44,.16,.51),tint)
			for j in 4:
				g.box(Vector3(5.58*d,TOP-.30,7.5-5*j),Vector3(.62,.094,.142),tint)
		_bright.append(g.finish(G.material(true)))

func _place(i:int,block:Array)->Node3D:
	var root:=Node3D.new()
	add_child(root)
	root.position.z=-C.STEP*i
	G.instance(root,_stone,Vector3.ZERO,false)
	G.instance(root,_bridge,Vector3.ZERO,false)
	G.instance(root,_bright[1 if Hood.dense(i) else 0],Vector3.ZERO,false)
	if i in block:
		var plate:=G.new()
		for d in [-1,1]:
			var p:=Vector3(9.3*d,6.42,.0)
			plate.box(p,Vector3(3.64,1.24,.20),BLUE)
			plate.box(p,Vector3(3.48,1.09,.225),IRON)
			plate.box(p+Vector3.UP*.61,Vector3(3.76,.11,.25),FROST)
			plate.box(p+Vector3(2.07*d,.16,.0),Vector3(1.15,.22,.14),SIDE)
			plate.box(p+Vector3(2.07*d,-.27,.0),Vector3(1.15,.22,.14),SIDE)
			for side in [-1,1]:
				var shift:=Vector3(.0,.0,.131*side)
				var rot:=.0 if side>0 else PI
				var title:=G.caption(root,"КОЖУХ",p+shift+Vector3.UP*.13,.47,rot,READY)
				title.visibility_range_end=85.
				var a:int=block[0]+1
				var b:int=block[1]+1
				var sub:=G.caption(root,"%03d   –   %03d"%[a,b],p+shift+Vector3.DOWN*.30,.22,rot,FROST)
				sub.visibility_range_end=52.
		plate.node(root)
	return root

func _puffs()->void:
	# Все клубы из нескольких последних форсунок рисуются одним мешем.
	# Привязка к миру удерживает след на месте при движении техники.
	var m:=StandardMaterial3D.new()
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale=true
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo=true
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance=1.1
	m.distance_fade_max_distance=2.8
	var tx:=GradientTexture2D.new()
	tx.fill=GradientTexture2D.FILL_RADIAL
	tx.fill_from=Vector2(.5,.5)
	tx.fill_to=Vector2(1.,.5)
	tx.gradient=Gradient.new()
	tx.gradient.offsets=PackedFloat32Array([.0,.22,.56,.81,1.])
	tx.gradient.colors=PackedColorArray([Color(1.,1.,1.,.89),Color(1.,1.,1.,.70),Color(1.,1.,1.,.30),Color(1.,1.,1.,.083),Color(1.,1.,1.,.0)])
	m.albedo_texture=tx
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	quad.material=m
	var mult:=MultiMesh.new()
	mult.transform_format=MultiMesh.TRANSFORM_3D
	mult.use_colors=true
	mult.mesh=quad
	mult.instance_count=(PUFFS+2*STREAM)*GROUPS
	mult.visible_instance_count=0
	_fog=MultiMeshInstance3D.new()
	_fog.multimesh=mult
	_fog.custom_aabb=AABB(Vector3(-9.,-4.,-57.),Vector3(18.,21.,114.))
	_fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fog)
	for n in GROUPS:
		var g:=G.new()
		for d in [-1,1]:
			var p:=Vector3(d*5.26,TOP-.691,.0)
			g.tube(p,p+Vector3(-.114*d,-.26,.0),.142,.265,READY,10)
		var head:=g.node(self,G.material(true),false)
		head.visible=false
		_heads.append(head)
		_hits.append(Vector4(.0,.0,.0,-999.))

func shot(z:float,deep:float,x:float)->void:
	if not _fog:_puffs()
	_hits[_last]=Vector4(z,deep,signf(x),_clock)
	_last=(_last+1)%GROUPS

func _animate()->void:
	var count:=0
	var mult:=_fog.multimesh
	for j in GROUPS:
		var p:Vector4=_hits[j]
		var age:=_clock-p.w
		var strength:=p.y
		var nozzle:MeshInstance3D=_heads[j]
		nozzle.visible=age>=.0 and age<.19
		if age<.0 or age>.53:continue
		nozzle.position.z=p.x
		nozzle.scale.z=1.2+strength+sin(age*26.)
		# У сопла струя узкая и плотная. По мере падения её сносит
		# вбок, на границе ледяного кожуха она расходится облаком.
		if age<.225:
			var strength_now:=.62*(1.-smoothstep(.096,.225,age))
			for d in [-1,1]:
				for k in STREAM:
					var u:=float(k)/STREAM
					var xi:=sin(k*32.1+age*29.1)
					var zi:=cos(k*63.3-age*27.)
					var x:float=d*(5.26-u*2.03+u*xi*.16)
					var y:=TOP-.8-u*7.0
					var z:=p.x-_fog.position.z+zi*.33*u
					var width:=.52+u*(1.15+.41*strength)
					var skew:=Basis.from_scale(Vector3.ONE*width)
					mult.set_instance_transform(count,Transform3D(skew,Vector3(x,y,z)))
					mult.set_instance_color(count,Color(_steam,strength_now*(1.-smoothstep(.38,1.,u))))
					count+=1
		for q in PUFFS:
			var t:=age-(q%14)*.009+(.163 if (q%7)<3 else .018)
			if t<=.0:continue
			var side:=1. if q<PUFFS/2 else -1.
			var drift:=(1.-strength*.37)*sin(q*18.31)
			var jet:=minf(1.,t*(4.32+strength*.9))
			var fall:=maxf(.0,t-.2)
			var px:=side*(5.26-jet*(1.46+float(q%2)*2.21)+drift*jet*.83)+fall*p.z*3.4
			var py:=TOP-.79-jet*(6.31-2.12*(q%2))+cos(q*8.15)*jet*.92+fall*2.1
			var pz:=p.x-_fog.position.z+t*3.31*sin(q*51.31)
			var a:float=.64*(1.-smoothstep(.157,.48,t))
			if a<.005:continue
			var basis:=Basis.from_scale(Vector3.ONE*(.64+t*6.92)*(.94+strength*.47))
			mult.set_instance_transform(count,Transform3D(basis,Vector3(px,py,pz)))
			mult.set_instance_color(count,Color(_steam,a))
			count+=1
	mult.visible_instance_count=count
	_fog.visible=count>0

func sync(pos:Vector3,time:float,daylight:float=1.,d:Dictionary={})->void:
	_clock=time
	_steam=Color("#b2c2d5").lerp(FOG,daylight)
	if _fog:
		_fog.position.z=pos.z
		_animate()
	var index:=C.index_at(pos.z)
	var blocks:=Hood.halls(d)
	if index==_cell and _blocks==blocks.size():return
	_cell=index
	_blocks=blocks.size()
	for key in _visible.keys():
		if absi(index-key)>9 or Hood.zone(key,d)<0:
			_visible[key].queue_free()
			_visible.erase(key)
	if not nearby(pos.z,d):
		visible=false
		return
	visible=true
	for i in range(index-9,index+10):
		if _visible.has(i):continue
		var section:=Hood.zone(i,d)
		if section>=0:_visible[i]=_place(i,blocks[section])
