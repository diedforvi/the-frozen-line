extends Node3D
## Телескопический толкатель открытого пульта. Опора закреплена на
## ближней стороне кабины. Вся выдвижная часть движется в сторону
## той же точки, до которой проверяет просвет механик.
const G=preload("res://world/geometry.gd")
const COAL=Color("#28323b")
const PALE=Color("#e2e4d7")
const ZINC=Color("#95a5a2")
const SIGNAL=Color("#f5a533")
const RED=Color("#d44a28")
const MINT=Color("#97facf")
const LENGTH:=.41
var _rods:Array[MeshInstance3D]=[]
var _pad:MeshInstance3D
var _lamp:MeshInstance3D
var _goal:Vector3
var _reach:=.0
var _seen:=false

static func joint(car:Node3D)->Vector3:
	var side:=-1. if car.global_basis.x.x>=.0 else 1.
	return car.to_global(Vector3(side*1.133,1.411,-1.587))

func _ready()->void:
	visible=false
	var bracket:=G.new()
	bracket.ellipsoid(Vector3.ZERO,Vector3(.158,.162,.126),COAL,12,8)
	bracket.tube(Vector3.UP*.171,Vector3.DOWN*.171,.103,.103,SIGNAL,14)
	bracket.drum(Vector3.UP*.175,.066,.028,ZINC)
	bracket.node(self)
	for i in 4:
		var r:=.099-.017*i
		var metal:=G.new()
		var tone:=SIGNAL if i==0 else ZINC
		metal.tube(Vector3.ZERO,Vector3.FORWARD,r,r,tone,12)
		for p in [.034,.12,.868,.97]:
			var band:=COAL if p<.85 or p>.9 else SIGNAL
			metal.tube(Vector3.FORWARD*(p-.018),Vector3.FORWARD*(p+.018),r+.005,r+.005,band,12)
		if i<2:
			for z in [.26,.31,.36]:
				metal.tube(Vector3.FORWARD*z,Vector3.FORWARD*(z+.028),r+.002,r+.002,COAL,12)
		_rods.append(metal.node(self))
	# Седло башмака идёт вперёд, когда подводится штанга, и затем
	# поворачивается к рукоятке, чтобы не продавить рабочую поверхность.
	var fork:=G.new()
	fork.tube(Vector3.BACK*.252,Vector3.BACK*.092,.071,.061,RED,12)
	fork.ellipsoid(Vector3.BACK*.091,Vector3(.079,.076,.059),COAL,12,7)
	fork.tube(Vector3.BACK*.088,Vector3.BACK*.019,.071,.096,SIGNAL,12)
	fork.tube(Vector3.BACK*.019,Vector3.ZERO,.097,.097,COAL,12)
	for d in [-1,1]:
		fork.rod(Vector3(.0,d*.075,.019),Vector3(.0,d*.109,-.067),.034,ZINC)
		fork.box(Vector3(.0,d*.106,-.063),Vector3(.056,.041,.046),COAL)
	_pad=fork.node(self)
	var diode:=G.new()
	diode.tube(Vector3.BACK*.206,Vector3.BACK*.169,.077,.077,MINT,12)
	_lamp=diode.node(_pad,G.material(true),false)

func touch(world_point:Vector3,fraction:float)->void:
	_goal=world_point
	_reach=clampf(fraction,.0,1.)
	_seen=true
	_pose()

func tick(dt:float,riding:bool)->void:
	if not riding:_reach=.0
	elif not _seen:_reach=move_toward(_reach,.0,dt*3.48)
	_seen=false
	if visible or _reach>.0:_pose()

func _pose()->void:
	visible=_reach>.001
	if not visible:return
	var car:Node3D=get_parent_node_3d()
	global_position=joint(car)
	var segment:=_goal-global_position
	var gap:=segment.length()
	if gap<.6:
		visible=false
		return
	var dir:=segment/gap
	var length:=lerpf(LENGTH,gap,_reach)
	global_basis=Basis.looking_at(dir,Vector3.UP)
	var part:=(length-.205)*.25
	for i in _rods.size():
		var rod:=_rods[i]
		rod.position=Vector3.FORWARD*part*i
		rod.scale.z=part+.028
	_pad.position=Vector3.FORWARD*length
	_lamp.visible=_reach>.9
