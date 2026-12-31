extends MultiMeshInstance3D
## Неигровая взвесь у плафона и крошки, стряхнутые при вытирании.
## Положение каждой крупинки аналитическое и не зависит от порядка кадров.
const G=preload("res://world/geometry.gd")
const CAPACITY=22

func _ready() -> void:
	var geometry:=G.new()
	var a:=Vector3(.0,.54,.0)
	var b:=Vector3(.0,-.54,.0)
	var ring:=[Vector3(.93,.0,-.4),Vector3(-.2,.0,-.461),Vector3(-.547,.0,.724)]
	for i in 3:
		geometry.tri(a,ring[i],ring[(i+1)%3],Color.WHITE)
		geometry.tri(b,ring[(i+1)%3],ring[i],Color("#a8cfeb"))
	var salt:=StandardMaterial3D.new()
	salt.vertex_color_use_as_albedo=true
	salt.vertex_color_is_srgb=true
	salt.cull_mode=BaseMaterial3D.CULL_DISABLED
	salt.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=geometry.finish(salt)
	multimesh.instance_count=CAPACITY
	multimesh.visible_instance_count=0
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func shed(at:Vector3,time:float,push:Vector3,warmth:float,number:int) -> void:
	var n:=0
	var tint:=Color("#80a8cc").lerp(Color("#ffeec4"),warmth)
	for i in mini(number,CAPACITY):
		var phase:=float(i)*1.9161
		var age:=time-.063*fposmod(phase,.997)
		var total:=.28+.138*(1.+sin(phase*1.126))
		if age<.0 or age>total:continue
		var f:=age/total
		var drift:=Vector3(sin(phase),.34*cos(phase*1.44),sin(phase*1.241))*(.182+.475*fposmod(phase*.84,.97))
		var pos:=at+Vector3(sin(phase*3.2),.0,cos(phase))*.033+(push+drift)*age
		pos.y-=3.619*age*age
		var spin:=Basis(Vector3(sin(phase),1.,cos(phase)).normalized(),.3*phase+age*(8.+phase*.361))
		var radius:=(.0027+.0047*fposmod(phase*.82,1.))*(1.-smoothstep(.42,1.,f))
		multimesh.set_instance_transform(n,Transform3D(spin*maxf(.0001,radius),pos))
		multimesh.set_instance_color(n,tint.darkened(.281*f+.149*absf(sin(phase))))
		n+=1
	multimesh.visible_instance_count=n
