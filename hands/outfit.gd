extends "res://hands/forge.gd"
## Кожаная рабочая перчатка и утеплённый рукав. Единица длины — метр.
## Ось черенка +Y. Левая рука использует зеркальную копию правого хвата.

const INK := Color("#161e24")
const RUBBER := Color("#282e33")
const SUEDE := Color("#8c4928")
const LEATHER := Color("#bd773e")
const HONEY := Color("#d99b55")
const THREAD := Color("#ffde99")
const COAT := Color("#245566")
const LIGHT := Color("#ccd4d4")
const ORANGE := Color("#e05b28")
const WRIST := Vector3(0.060,-0.052,0.035)

## Ось ручки проходит через начало координат вдоль +Y. Радиус в метрах.
## opening = 0 — крепко держим, 1 — свободный подход. load_fraction = усилие 0…1.
## Независимо для каждой руки, в том числе при общем материале finish.gdshader.
static func fit(glove:MeshInstance3D, radius:float=.016, opening:float=.0, load_fraction:float=.45, radius_z:float=.0) -> void:
	var a:=clampf(radius,.014,.024)
	var b:=clampf(radius_z,.014,.024) if radius_z>.0 else a
	glove.set_instance_shader_parameter(&"palm_fit",Vector4(a,clampf(opening,.0,1.),clampf(load_fraction,.0,1.),b))
	if glove.extra_cull_margin<.095:glove.extra_cull_margin=.095

func glove() -> ArrayMesh:
	_group=32
	# У запястья кожа подвёрнута под резинку. Основание ладони, пясть,
	# тенар и подушечка у мизинца образуют опору вокруг черенка.
	paint(SUEDE,.84,.0,SURFACE_LEATHER_GRAIN)
	loft(Vector3.ZERO,[
		[-.071,.017,.017,.058,.035,.56],
		[-.066,.023,.023,.057,.034,.69],
		[-.057,.027,.027,.053,.028],
		[-.048,.029,.031,.046,.021],
		[-.041,.028,.034,.042,.013],
		[-.030,.025,.035,.038,.006],
		[-.024,.025,.034,.0375,.0045],
		[-.016,.025,.033,.037,.003],
		[-.004,.0245,.033,.037,.001],
		[.007,.0235,.033,.037,-.001],
		[.023,.022,.030,.035,-.003],
		[.041,.020,.025,.033,-.006],
		[.048,.011,.016,.034,-.010],
		[.050,.003,.006,.035,-.011],
	],68,.82)
	paint(LEATHER,.79,.0,SURFACE_LEATHER_GRAIN)
	bulb(Vector3(.052,-.004,-.007),Vector3(.013,.044,.027),Basis(Vector3.BACK,.17),18,10,.80)
	paint(Color("#75412b"),.86,.0,SURFACE_LEATHER_GRAIN)
	bulb(Vector3(.029,-.023,.021),Vector3(.0192,.030,.0156),Basis(Vector3.BACK,.14),20,14,.86)
	paint(LEATHER,.76,.0,SURFACE_LEATHER_GRAIN)
	bulb(Vector3(.039,-.005,.028),Vector3(.024,.043,.018),Basis(Vector3.BACK,.45),22,14,.85)
	_panel(0,1)
	for i in 4:
		finger(i)
	_thumb()
	return mesh()

# При закрытом хвате мягкая кожа сплющена у цилиндра диаметром 32 мм.
# Обводка и строчка получают те же веса, что и ближайшая фаланга.
func _seat(p:Vector3) -> Vector3:
	var distance:=Vector2(p.x,p.z).length()
	var d:=distance
	var edge:=.01595
	d-=.00055*(1.-smoothstep(.017,.024,d))
	var blend:=maxf(.0,.0016-absf(d-edge))
	var r:=(maxf(d,edge)+blend*blend/.0064)/maxf(distance,.00001)
	return Vector3(p.x*r,p.y,p.z*r)

func _pad(p:Vector3,thumb:bool) -> Vector3:
	# Сопряжённые лекала в зоне замка. Изнанка большого пальца и подушечки
	# двух верхних слегка уплощены по общей дуге. Сохраняем объём у шва.
	var lock:=.0386-.0108*smoothstep(.004,.033,-p.x)
	var w:=(1.-smoothstep(.009,.026,p.x))*smoothstep(-.004,.010,p.y)
	if thumb:
		p.z+=w*maxf(.0,lock-.0007-p.z)*smoothstep(.011,.026,p.z)*.90
	else:
		p.z-=w*maxf(.0,p.z-lock)*.93
	return _seat(p)

func _panel(begin:int,part:int,spine:Array=[]) -> void:
	for i in range(begin,_v.size()):
		_v[i]=_seat(_v[i])
		var best:=INF
		var station:=.0
		for j in spine.size()-1:
			var start:Vector3=spine[j]
			var axis:Vector3=spine[j+1]-start
			var along:=clampf((_v[i]-start).dot(axis)/axis.length_squared(),.0,1.)
			var dist:=_v[i].distance_squared_to(start+along*axis)
			if dist<best:
				best=dist
				station=(j+along)/float(spine.size()-1)
		_d[i]=Vector2(_d[i].x,-part-.85*station)

# Нити сплюснуты при шитье, пересечения спрятаны под кантом.
func _sew(points:Array,radius:float,color:Color,step:=.0041) -> void:
	paint(color,.83,0.,SURFACE_TWILL)
	var meter:=.0
	var mark:=.0
	var first:=true
	var foot:=Vector3.ZERO
	for k in points.size()-1:
		var a:Vector3=points[k]
		var b:Vector3=points[k+1]
		var length:=a.distance_to(b)
		var axis:=(b-a).normalized()
		while mark<meter+length:
			var needle:=a+axis*(mark-meter)
			if first: foot=needle
			elif foot.distance_to(needle)>radius: _loop_stitch(foot,needle,radius)
			mark+=step*(.66 if first else .34)
			first=not first
		meter+=length

func _loop_stitch(a:Vector3,b:Vector3,radius:float) -> void:
	# Нить уходит в полотно. Её срез не виден, поэтому достаточно восьми вершин.
	var axis:=basis(b-a)
	var start:=_v.size()
	for n in [axis.x,axis.z,-axis.x,-axis.z]:
		_vertex(a+n*radius,n)
		_vertex(b+n*radius,n)
	for i in 4:
		var left:=start+2*i
		var right:=start+2*((i+1)%4)
		_face(left,left+1,right)
		_face(right,left+1,right+1)

func _cord(points:Array,radius:float,color:Color) -> void:
	paint(color,.83,0.,SURFACE_LEATHER_GRAIN)
	path(points,radius,6,Vector3.UP)

# Утеплённая выкройка огибает рукоятку. У краёв фаланг меняются сечение,
# давление и угол захвата. Две части кроя сшиты поверх общего профиля.
func _digit(nodes:Array,sizes:Array,anchor:Vector3,aspect:float,start:int,thumb:bool,shade:float,part:int) -> void:
	var seam_start:=_v.size()
	const SIDES=20
	const SUB=3
	var rings:=[]
	var offsets:=[]
	var centers:=[]
	var last:=(nodes.size()-1)*SUB
	for j in last+1:
		var k:=mini(nodes.size()-2,floori(j/float(SUB)))
		var t:=float(j)/SUB-k
		var point:Vector3=nodes[k].cubic_interpolate(nodes[k+1],nodes[maxi(0,k-1)],nodes[mini(nodes.size()-1,k+2)],t)
		centers.append(point)
	for j in centers.size():
		var a:Vector3=centers[maxi(0,j-1)]
		var b:Vector3=centers[mini(last,j+1)]
		var along:=(b-a).normalized()
		var up:=anchor.slide(along).normalized()
		var outer:=along.cross(up)
		var k:=mini(nodes.size()-2,floori(j/float(SUB)))
		var t:=float(j)/SUB-k
		var radius:=lerpf(sizes[k],sizes[k+1],t)
		var row:=PackedVector3Array()
		var rim:=PackedVector3Array()
		for q in SIDES:
			var angle:=TAU*q/SIDES
			var grain:=angle+.037*sin(float(j)*.41)
			var pinch:=1.-.044*cos((j+sin(angle*2.7))*.95)*smoothstep(3.,10.,j)
			pinch-=.060*smoothstep(.0,1.,1.-absf(j-start)*.50)
			var delta:=up*_exp(cos(grain),.76)+outer*_exp(sin(grain),.77)*aspect
			delta*=radius*pinch
			var welt:=.00046*sin(2.*angle+.36*j)
			row.append(_pad(centers[j]+delta+along*welt,thumb))
			rim.append(delta.normalized())
		rings.append(row)
		offsets.append(rim)
	paint((HONEY if thumb else LEATHER).darkened(shade),.79,0.,SURFACE_LEATHER_GRAIN)
	skin(rings.slice(0,start+1),-1.)
	_cap(rings[0],(centers[0]-centers[1]).normalized())
	paint(RUBBER.lightened(shade*.44),.84,0.,2)
	skin(rings.slice(start),-1.)
	_cap(rings.back(),(centers[-1]-centers[-2]).normalized())
	# Окантовка и строчка на стыке усиленного кончика с лицевой кожей.
	var binding:=[]
	var thread:=[]
	for q in SIDES+1:
		var i:=q%SIDES
		binding.append(rings[start][i]+offsets[start][i]*.00014)
		thread.append(rings[start+1][i]+offsets[start+1][i]*.00018)
	_cord(binding,.00059,Color("#412d20"))
	_sew(thread,.00041,Color("#d0aa77"),.0048)
	# Защитный кант вдоль бокового клина и изогнутые швы на подушечке.
	for side in [-1,1]:
		var aim:=0 if thumb else 5
		var i:=posmod(aim+side*3,SIDES)
		var j:=posmod(aim+side*2,SIDES)
		var rim:=[]
		var seam:=[]
		for k in range(2,last):
			rim.append(rings[k][i]+offsets[k][i]*.00017)
			if k>start or thumb: seam.append(rings[k][j]+offsets[k][j]*.00027)
		_cord(rim,.00067,INK.darkened(.16) if not thumb else Color("#654124"))
		_sew(seam,.00038,Color("#ad9071") if not thumb else Color("#f0c687"),.0042)
	# Две гибкие складки в зоне сгиба. Над ними повторяется радиус фаланги.
	var apex:=0 if thumb else 5
	for l in 2:
		var index:=(start-4+l*1) if thumb else (start+6+l*2)
		var pleat:=[]
		for x in range(-2,3):
			var q:=posmod(apex+x,SIDES)
			var layer:=index+(1 if abs(x)==2 else 0)
			pleat.append(rings[layer][q]+offsets[layer][q]*.00007)
		_cord(pleat,.00056,Color("#9c6236") if thumb else Color("#161e21"))
	_panel(seam_start,part,centers)

func finger(i:int) -> void:
	# Высота костяшек, длина, наклон последних фаланг и толщина меняются
	# отдельно. При замыкании два крайних пальца сходятся к центру ладони.
	var y:float=[.0374,.0120,-.0130,-.0346][i]
	var spread:float=[.0019,.0013,-.00015,-.0024][i]
	var gather:float=[-.0035,-.0018,.0016,.0048][i]
	var k:float=[1.,1.043,.976,.854][i]
	var reach:float=[.0006,.0023,.0013,-.0025][i]
	var delta:float=[.0,-.00075,.00041,.0020][i]
	var nodes:=[
		Vector3(.048,y,-.008),Vector3(.033,y,-.023),Vector3(.013,y+spread*.6,-.029+delta),
		Vector3(-.004,y+spread,-.0298+delta),Vector3(-.016,y+spread,-.0248+delta*.55),
		Vector3(-.026+delta*.8,y+spread,-.0146),Vector3(-.0292+delta,y+spread*.8,-.003),
		Vector3(-.0276+delta,y,.0091),Vector3(-.0218+delta*.7,y+gather*.42,.0178),
		Vector3(-.013+reach*.34,y+gather*.78,.0233-delta*.43),
		Vector3(-.004+reach*.72,y+gather,.0265-delta*.73),
		Vector3(.0033+reach,y+gather,.0272-delta*.71),
		Vector3(.0078+reach,y+gather,.0268-delta*.64),
		Vector3(.0104+reach,y+gather,.0262-delta*.56)]
	var widths:=[.010,.014,.0141,.0133,.0136,.0133,.0129,.0132,.0123,.0124,.0123,.0113,.0086,.0031]
	for j in widths.size(): widths[j]*=k
	_digit(nodes,widths,Vector3.UP,1.103,15+(i%2),false,i*.016,i+2)

func _thumb() -> void:
	# Корень противопоставлен остальным четырём пальцам. Последняя фаланга
	# идёт наискось поверх указательного и упирается в бок среднего.
	var nodes:=[
		Vector3(.055,-.036,.028),Vector3(.047,-.021,.034),Vector3(.040,-.007,.038),
		Vector3(.034,.009,.041),Vector3(.024,.023,.044),Vector3(.013,.032,.049),
		Vector3(.002,.034,.052),Vector3(-.009,.032,.052),Vector3(-.019,.027,.049),
		Vector3(-.026,.022,.045),Vector3(-.030,.019,.040),Vector3(-.0316,.017,.037)]
	var widths:=[.014,.017,.018,.0189,.0171,.0169,.0166,.0160,.0159,.0144,.0108,.0040]
	_digit(nodes,widths,Vector3.BACK,1.046,17,true,.0,6)

func sleeve() -> ArrayMesh:
	_group=64
	_knitted_cuff()
	_jacket()
	_buckle()
	return mesh()

# Мягкая резинка под манжетой собрана одним профилем. Ворс и рубчик
# проходят по всему запястью, у основания складки слегка сплющены.
func _knitted_cuff() -> void:
	var rings:=[]
	var values:=[]
	var form:=[
		[-.025,.035,.43],[-.024,.039,.64],[-.021,.043,.94],[-.017,.044,.98],
		[-.011,.0446,1.],[-.004,.043,.90],[.007,.043,.72],[.022,.044,.43]]
	for point in form:
		var row:=PackedVector3Array()
		for q in 176:
			var a:=TAU*q/176
			var wave:=cos(a*44.+point[0]*12.)
			var tuck:=.00075*sin(a*7.+.3)+.00060*cos(a*3.1)
			var radius:float=point[1]+.00078*wave+tuck
			row.append(Vector3(cos(a)*radius,point[0]+.00125*sin(3.*a),sin(a)*radius*.952))
		rings.append(row)
		values.append(point[2])
	paint(Color("#3a4042"),.94,.0,SURFACE_KNIT)
	skin(rings,1.,true,values)
	_cap(rings[0],Vector3.DOWN,.44)
	paint(INK,.84,.0,SURFACE_TWILL)
	loft(Vector3.ZERO,[[-.004,.043,.043],[-.001,.048,.045],[.003,.050,.048],
		[.009,.051,.049],[.037,.055,.053],[.043,.051,.050]],32)
	paint(Color("#8d5132"),.80,.0,SURFACE_LEATHER_GRAIN)
	torus(Vector3.UP*.004,Vector3.UP,.0495,.00245,48,8,.963)
	paint(Color("#131a1f"),.73,.0,2)
	torus(Vector3.UP*.009,Vector3.UP,.051,.00132,44,7,.965)

# Стёганая оболочка. Местами ткань собирается под утяжкой, у отвода
# локтя заломы прерывают ровную окружность. Лента пришита к тому же крою.
func _jacket() -> void:
	const COUNT=48
	var control:=[
		[.029,.048,.51],[.033,.056,.61],[.041,.061,.92],[.048,.0635,1.],
		[.051,.064,.91],[.052,.065,.97],[.0635,.0665,1.],[.0655,.065,.94],
		[.068,.0655,.96],[.074,.065,1.],[.080,.0615,.79],[.085,.063,.87],
		[.095,.068,1.],[.109,.070,1.],[.115,.067,.89],[.122,.064,.70],
		[.129,.068,.95],[.144,.0745,1.],[.156,.075,.99],[.175,.078,.99],
		[.194,.077,.90],[.204,.073,.82],[.216,.079,.96],[.240,.083,1.],
		[.269,.084,1.],[.284,.082,.92],[.302,.074,.72],[.317,.077,.95],
		[.341,.083,1.],[.364,.086,.99],[.404,.086,.97],[.461,.079,.89],
		[.488,.089,.98],[.80,.097,.96]]
	var shell:=[]
	var grades:=[]
	for row in control:
		var ring:=PackedVector3Array()
		var t:float=row[0]
		var gather:=smoothstep(.043,.124,t)
		var wrinkle:=smoothstep(.055,.108,t)
		for j in COUNT:
			var theta:=TAU*j/COUNT
			var a:=theta+.08*sin(t*19.)*gather
			var folds:=.00175*sin(theta*5.+t*20.)+.00132*cos(theta*8.-t*21.)+.00095*sin(theta*11.+t*35.)
			var drape:=.00315*cos(theta*2.-t*7.)+.00158*sin(theta*7.+t*47.)
			var width:float=row[1]+folds*(.87+.28*gather)+drape*gather
			var dy:=(.0023+.0083*wrinkle)*sin(theta*2.+t*4.)+.0018*sin(theta*4.-t*9.)
			var offset:=Vector3(.0036*sin(t*9.),.0,.0036*cos(24.*t))*wrinkle
			ring.append(offset+Vector3(width*cos(a),t+dy,width*sin(a)*.972))
		shell.append(ring)
		grades.append(row[2])
	paint(COAT,.86,.0,SURFACE_TWILL)
	skin(shell.slice(0,5),1.,true,grades.slice(0,5))
	skin(shell.slice(7),1.,true,grades.slice(7))
	paint(LIGHT,.53,.21,SURFACE_REFLECTOR)
	skin(shell.slice(4,8),1.,true,grades.slice(4,8))
	for edge in [4,7]:
		var binding:=[]
		var stitching:=[]
		for j in COUNT+1:
			var p:Vector3=shell[edge][j%COUNT]
			var radial:=Vector3(p.x,0.,p.z).normalized()
			binding.append(p+radial*.00032)
			var board:Vector3=shell[5 if edge==4 else 6][j%COUNT]
			stitching.append(board+radial*.00031)
		_cord(binding,.00078,Color("#253b43"))
		_sew(stitching,.00036,Color("#869193"),.0059)
	for id in [8,17,37]:
		var seam:=[]
		var lock:=[]
		for j in range(8,24):
			var p:Vector3=shell[j][id]
			var radial:=Vector3(p.x,0.,p.z).normalized()
			seam.append(p+radial*.00014)
			lock.append(p.lerp(shell[j][id+1],.32)+radial*.00025)
		_cord(seam,.00111,Color("#183844"))
		_sew(lock,.00047,Color("#4f767d"),.0066)

# s задаёт расстояние вдоль обхвата, h — вдоль руки.
func _strap(s:float,h:float,offset:=0.) -> Vector3:
	var t:=s/.057
	var r:=.057+(h-.024)*.17+offset
	return Vector3(sin(t)*r,h,cos(t)*r*.971)

func _trim(from:float,to:float,h:float,offset:=.0003) -> Array:
	var row:=[]
	var count:=maxi(2,ceili(absf(to-from)/.006))
	for i in count+1: row.append(_strap(lerpf(from,to,float(i)/count),h,offset))
	return row

func _buckle() -> void:
	paint(Color("#16252b"),.78,.0,2)
	rod(Vector3.UP*.011,Vector3.UP*.037,.055,.059,.002,48,.975)
	var braid:=[]
	for h in [.016,.017,.031,.033]:
		var line:=PackedVector3Array()
		for i in 64:
			line.append(_strap(.057*TAU*i/64.,h,.00027 if h in [.016,.033] else .0012))
		braid.append(line)
	paint(ORANGE,.81,.0,SURFACE_TWILL)
	skin(braid,-1.,true,[.63,.98,1.,.63])
	for level in [.0185,.0302]:
		_sew(_trim(-.109,.108,level,.00167),.00041,Color("#ffc586"),.0052)
	# Две металлические скобы охватывают тесьму по бокам мягкого ярлыка.
	for s in [-.034,.034]:
		paint(Color("#302218"),.82,.0,SURFACE_LEATHER_GRAIN)
		var back:=[]
		for height in [.0115,.013,.036,.0375]:
			back.append(PackedVector3Array(_trim(s-.006,s+.006,height,.00116)))
		skin(back,-1.,false)
		var wire:=[]
		for p in [Vector2(-.004,-.007),Vector2(-.004,-.010),Vector2(-.002,-.011),
			Vector2(.002,-.011),Vector2(.004,-.010),Vector2(.004,-.007),
			Vector2(.004,.007),Vector2(.004,.010),Vector2(.002,.011),
			Vector2(-.002,.011),Vector2(-.004,.010),Vector2(-.004,.007),Vector2(-.004,-.007)]:
			wire.append(_strap(s+p.x,.0245+p.y,.00255))
		paint(Color("#83929b"),.32,.81,4)
		path(wire,.00133,8,Vector3.BACK,1.,2)
		paint(INK,.48,.46,4)
		rod(_strap(s,.014,.002),_strap(s,.035,.002),.0014,-1.,.0004,10)
	# Края нашивки повторяют форму запястья.
	var patch:=[]
	var rim_l:=[]
	var rim_r:=[]
	for item in [[.011,.018,.0012],[.012,.020,.0031],[.014,.021,.0037],
			[.035,.021,.0037],[.037,.020,.0031],[.038,.018,.0012]]:
		var row:=PackedVector3Array()
		for i in 13:
			var s:float=(float(i)/6.-1.)*item[1]
			row.append(_strap(s,item[0],item[2]))
		rim_l.append(PackedVector3Array([_strap(-item[1],item[0],-.001),row[0]]))
		rim_r.append(PackedVector3Array([row[12],_strap(item[1],item[0],-.001)]))
		patch.append(row)
	paint(Color("#1a2934"),.83,.0,SURFACE_TWILL)
	skin(patch,-1.,false,[.41,.63,1.,1.,.72,.47])
	skin(rim_l,-1.,false)
	skin(rim_r,-1.,false)
	for h in [.0145,.0345]:
		_sew(_trim(-.018,.018,h,.004),.00041,Color("#77807f"),.004)
	for x in [-.018,.018]:
		_sew([_strap(x,.014,.004),_strap(x,.035,.004)],.00043,Color("#77807f"),.004)
	paint(Color("#e2e4d7"),.70,.03,SURFACE_TWILL)
	for x in [-.008,.001]:
		path([_strap(x-.0055,.027,.00432),_strap(x,.020,.00432),
			_strap(x+.0055,.027,.00432)],.00125,6,Vector3.BACK)
	paint(Color("#f09b43"),.72,.0,SURFACE_TWILL)
	rod(_strap(.010,.019,.0044),_strap(.010,.029,.0044),.00092,-1.,.0003,6)
	rod(_strap(.013,.019,.0044),_strap(.013,.025,.0044),.00092,-1.,.0003,6)
