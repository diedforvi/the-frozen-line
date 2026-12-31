extends "res://ui/ink.gd"
## Разметка рабочей кромки и приборная лента. Указатель изображает
## пересечение с касательной плоскостью, не закрывая центр прицела.
func _laser(pl) -> void:
	var shape:Array=pl.optics.outline()
	if shape.is_empty():return
	var cam:Camera3D=pl.camera
	var basis:=cam.global_transform.affine_inverse()
	var a:Vector3=shape[0]
	var u:Vector3=shape[1]
	var v:Vector3=shape[2]
	var dots:=PackedVector2Array()
	var near:float=cam.near+.04
	var clip:=Rect2(Vector2(8.,85.),size-Vector2(16.,170.))
	for k in range(32):
		var angle:=float(k)*TAU/32.
		var p:=a+cos(angle)*u+sin(angle)*v
		angle+=.115
		var q:=a+cos(angle)*u+sin(angle)*v
		if (basis*p).z>-near or (basis*q).z>-near:continue
		var start:=cam.unproject_position(p)
		var stop:=cam.unproject_position(q)
		if not clip.has_point(start) or not clip.has_point(stop):continue
		dots.append(start)
		dots.append(stop)
	if not dots.is_empty():
		draw_multiline(dots,Color("#15161add"),3.65,true)
		draw_multiline(dots,Color("#ff796af0") if not pl.miner.alt else Color("#8dd6b6f0"),1.65,true)

func _bearing_dial(cam:Camera3D,reading:Dictionary,y:float,value:String,tint:Color) -> void:
	var width:=minf(length(value,15,heavy)+51.,324.)
	panel(28.,y-17.,width,33.,Color("#15161af6"),9,Color("#ff796a58"))
	var local:=cam.to_local(reading.point)
	var projected:=Vector2(signf(local.x)*size.x,0.)
	if local.z<-.01:projected=cam.unproject_position(reading.point)-center
	if projected.length_squared()<200.:
		draw_circle(Vector2(47.,y),3.35,tint,true,-1.,true)
	else:
		arrow(Vector2(47.,y),projected.angle(),tint)
	txt(65.,y+5.,value,15,tint,heavy,width-44.)

func _locator(pl,outlined:bool) -> void:
	var optical=pl.optics
	if not optical.visible:return
	var y:=size.y-100.
	if not optical.sample.is_empty():
		var label:String=pl.C.mass(optical.sample.left)+"    ≈    "+pl.C.money(optical.sample.revenue)
		var width:=length(label,15,heavy)+33.
		panel(28.,y-17.,width,33.,Color("#15161af6"),9,Color("#ff796a58"))
		txt(44.,y+5.,label,15,Road.PAPER,heavy)
		y-=38.
	var item:Dictionary=optical.item
	if not item.is_empty():
		_bearing_dial(pl.camera,item,y,("%s    ·    %.1f м"%[item.label,item.dist]).replace(".",","),Road.AMBER)
		y-=38.
		if not outlined and pl.camera.is_position_in_frustum(item.point):
			var p:Vector2=pl.camera.unproject_position(item.point)
			if p.distance_to(center)>22. and p.y>=168. and p.y<size.y-130.:
				var outline:=PackedVector2Array([p+Vector2.UP*9.,p+Vector2.RIGHT*7.,p+Vector2.DOWN*9.,p+Vector2.LEFT*7.,p+Vector2.UP*9.])
				draw_polyline(outline,Road.INK,4.,true)
				draw_polyline(outline,Road.AMBER,2.,true)
	var seam:Dictionary=optical.seam
	if not seam.is_empty():
		_bearing_dial(pl.camera,seam,y,"%s   № %03d   ·   %d м"%[seam.label,seam.i+1,roundi(seam.dist)],Road.BRASS)
