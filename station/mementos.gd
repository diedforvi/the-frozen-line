extends Node3D
## Маленькие изменения после сделки и полученной почты. Собираются
## при входе в район и при передаче, без зависимости от тиража отправлений.
const G=preload("res://world/geometry.gd")
var shown:=0
var fox:MeshInstance3D
var last_turn:=-1.

func sync(p:Dictionary,shop:Node3D)->void:
	var mask:=(1 if p.fox in ["sold","traded"] else 0)+(2 if p.deliveries[0]>0 else 0)+(4 if p.deliveries[1]>0 else 0)
	if mask==shown:return
	if (mask&1) and (shown&1)==0:_fox()
	if (mask&2) and (shown&2)==0:_wool(shop)
	if (mask&4) and (shown&4)==0:_note()
	shown=mask

func _fox()->void:
	var g:=G.new()
	var at:=Vector3(12.81,1.133,-2.323)
	g.box(at-Vector3(.056,.045,.0),Vector3(.422,.053,.59),Color("#8b4627"))
	g.node(self)
	fox=G.instance(self,preload("res://station/models/fox.res"),at-Vector3.UP*.018)
	fox.visibility_range_end=16.

func face_window(shutter:float)->void:
	if not fox or is_equal_approx(shutter,last_turn):return
	last_turn=shutter
	fox.rotation.y=lerpf(1.37,-1.47,smoothstep(.16,1.,shutter))

func _note()->void:
	var g:=G.new()
	var p:=Vector3(15.725,1.074,-.856)
	g.box(p,Vector3(.178,.005,.228),Color("#d3af80"))
	for i in 5:g.box(p+Vector3(-.052+i*.017,.003,.012),Vector3(.005,.002,.147 if i!=4 else .091),Color("#59534b"))
	g.box(p+Vector3(.049,.003,-.069),Vector3(.047,.004,.046),Color("#885045"))
	g.node(self)

func _wool(shop:Node3D)->void:
	var g:=G.new()
	var p:=Vector3(17.489,1.136,-12.742)
	g.ellipsoid(p,Vector3(.079,.067,.077),Color("#8e4533"),13,9)
	for i in 9:
		var x:=float(i-4)*.014
		var r:=sqrt(.00683-x*x)
		for j in 16:
			var a:=j*TAU/16.
			var b:=(j+1)*TAU/16.
			g.rod(p+Vector3(x,.84*r*cos(a),r*sin(a)),p+Vector3(x,.84*r*cos(b),r*sin(b)),.009,Color("#bf6440"))
	g.node(shop)
