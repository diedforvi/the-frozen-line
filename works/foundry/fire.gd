extends "res://works/foundry/drawing.gd"
## Объёмные языки с независимыми сердцевинами. Высота, изгиб и искры
## следуют локальному времени топки. Геометрия общая для всех экземпляров.
func construct() -> ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed = 33019
	for i in 18:
		var phase:=TAU*i/13.
		var r:=.26 if i<13 else .131
		var pos:=Vector3(cos(phase)*r,.0,sin(phase)*r)
		var width:=rng.randf_range(.046,.106)
		var height:=rng.randf_range(.26,.538) if i<13 else rng.randf_range(.252,.389)
		var start:=_v.size()
		paint(Color(float(i)/18.,.0,rng.randf(),1.))
		loft(pos,[[.0,.38*width,.38*width],[height*.11,.89*width,width],
			[height*.25,width,width],[height*.45,.68*width,.67*width],[height*.58,.56*width,.44*width],
			[height*.76,.31*width,.32*width],[height*.89,.14*width,.14*width],
			[height,.003,.003]],9)
		for j in range(start,_v.size()):
			var q:=_v[j]-pos
			_u[j]=Vector2(q.x,q.z)
			_d[j]=Vector2(q.y/height,height)
	for i in 12:
		var r:=rng.randf_range(.195,.411)
		var p:=Vector3(cos(2.4*i)*r,.016,sin(2.4*i)*r)
		var start:=_v.size()
		paint(Color(i/12.,1.,rng.randf(),1.))
		bulb(p,Vector3(.003,.012,.003)*rng.randf_range(.66,1.35),Basis.IDENTITY,4,3)
		for j in range(start,_v.size()): _u[j]=Vector2(p.x,p.z)
	return mesh()
