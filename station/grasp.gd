extends "res://station/tailor.gd"
## Захват на зимней перчатке. Начало системы в сердцевине рукояти,
## +Y вдоль оси к указательному пальцу, +X к манжете. Обе позы
## имеют одну сетку. При захвате сходятся подушечки и большой палец.
const AX=Vector3.RIGHT
const AY=Vector3.UP
const AZ=Vector3.BACK
const SEAM=Color("#b79762")
const KNIT=Color("#24262a")
static var forms:={}

static func wrist(mm:int)->Vector3:
	return Vector3(.075+mm*.001,-.034,.009)

static func shape(tone:Color,mm:int)->ArrayMesh:
	var id:=tone.to_html(false)+str(mm)
	if forms.has(id):return forms[id]
	var mesh:=ArrayMesh.new()
	mesh.add_blend_shape("Открыть")
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var poses:=[]
	for opening:float in [.0,1.]:
		var form:=new()
		form._body(tone,mm,opening)
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=form.verts
		data[Mesh.ARRAY_NORMAL]=form.norms
		if opening==.0:
			data[Mesh.ARRAY_COLOR]=form.paint
			data[Mesh.ARRAY_INDEX]=form.tris
		poses.append(data)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,poses[0],[poses[1]])
	mesh.surface_set_material(0,cloth())
	forms[id]=mesh
	return mesh

# Контур от основания до подушечки. Изменяем сечение у суставов,
# оставляя узкий кант вдоль краёв кожи на внешней стороне.
func _curve(path:Array,radii:Array,hue:Color,thin:float,across:Vector3)->void:
	var rows:=path.size()
	var sides:=12
	var start:=verts.size()
	var piping:=[]
	for j in rows:
		var step:Vector3=(path[mini(rows-1,j+1)]-path[maxi(0,j-1)]).normalized()
		var lateral:=across.slide(step).normalized()
		var normal:=lateral.cross(step)
		var radius:float=radii[j]
		for k in sides:
			var a:=TAU*k/sides
			var dir:=lateral*sin(a)*thin+normal*cos(a)
			var mark:=.079 if k in [3,9] else .0
			_put(path[j]+dir*radius,dir,hue.lightened(mark))
		if j>0:_bridge(start+(j-1)*sides,start+j*sides,sides)
		if j>0 and j<rows-1:piping.append(path[j]+(.866*normal+.5*thin*lateral)*radius)
	var first:Vector3=path[0]
	var last:Vector3=path[-1]
	round_part(first,Vector3.ONE*radii[0],hue,10,5)
	round_part(last,Vector3.ONE*radii[-1],hue,10,6)
	for i in range(1,piping.size()):
		tube(piping[i-1],piping[i],.00078,.00078,SEAM.darkened(.29),5,false)

func _body(tone:Color,mm:int,open:float)->void:
	var r:=float(mm)*.001
	var w:=wrist(mm)
	var spine:=r+.018
	var warm:=tone.lightened(.039)
	var dark:=tone.darkened(.158)
	loft([
		[-.059,.018,.021,.008,r+.055],[-.05,.026,.031,.004,r+.044],
		[-.032,.023,.032,.002,r+.026],[-.012,.021,.034,-.001,r+.021],
		[.018,.02,.031,-.003,r+.021],[.033,.017,.024,-.004,spine],
		[.041,.013,.017,-.004,spine+.002],[.047,.005,.009,-.007,spine+.002]],tone,16,.00049,.82)
	# Ширина запястья уже, чем у шва на рукаве.
	round_part(w+Vector3(-.022,.014,-.003),Vector3(.048,.038,.038),dark,15,9,Basis(AZ,-.44))
	tube(w-AX*.014,w+AX*.028,.045,.045,KNIT,16)
	tube(w-AX*.015,w-AX*.008,.0458,.0459,dark,16)
	tube(w-AX*.007,w-AX*.005,.046,.046,SEAM.darkened(.23),16)
	for i in 4:
		var y:=.034-.0223*i
		var finger:Array=[Vector3(spine+.013,y,-.008),Vector3(r+.004,y,-r-.005)]
		var sizes:=[.012,.013]
		var power:=.91 if i==3 else 1.
		# Палец обходит цилиндр с поправкой на толщину варежки. При
		# приближении сгибаем первую фалангу раньше двух последних.
		for j in 9:
			var u:=float(j)/8.
			var a:=1.19+u*(2.55+.096*sin(i)-.21*float(i==3))
			var tube_r:float=[.0124,.0126,.0121,.0116,.0119,.0115,.0111,.0107,.0098][j]*power
			var radius:=tube_r+r+.00054
			var p:=Vector3(cos(a)*radius,y-.003*i*u,-sin(a)*radius)
			var out:=Vector3(.011-(.068-.004*i)*u,y+(.008-i*.0046)*u,-(r+.012)-(.006+.021*u)*sin(2.1*u))
			finger.append(p.lerp(out,open))
			sizes.append(tube_r)
		_curve(finger,sizes,warm.darkened(.019*i),.916,AY)
	var thumb:=[]
	for j in 9:
		var u:=j/8.
		var a:=.241+1.915*u
		var reach:=r+.016+.004*cos(a)+.002*open
		var v:=Vector3(reach*cos(a),-.021+.056*u,reach*sin(a))
		v+=Vector3(.026*(1.-u)*(1.-u),.0,.008*(1.-u))
		v+=Vector3(.027,.011,.036)*open*u
		thumb.append(v)
	_curve(thumb,[.018,.019,.018,.017,.016,.015,.015,.014,.0127],warm,.97,AY)
	for j in 3:
		var y:=.018-j*.017
		cord([Vector3(spine+.02,y-.008,-.012),Vector3(spine+.024,y,.0),
			Vector3(spine+.021,y-.006,.015)],.00093,SEAM.darkened(.258),5)


# Планшет лежит на четырёх пальцах. Большой прижимает лист сверху,
# в двух сантиметрах от бокового края. Координаты в системе доски.
const BOOK_WRIST:=Vector3(-.171,.018,.123)
static func board(tone:Color)->ArrayMesh:
	var id:=tone.to_html(false)+"book"
	if forms.has(id):return forms[id]
	var hand:=new()
	hand._board(tone)
	var mesh:=hand.finish(cloth())
	forms[id]=mesh
	return mesh

func _board(tone:Color)->void:
	var dark:=tone.darkened(.11)
	var hot:=tone.lightened(.03)
	var joint:=Vector3(-.157,-.012,.076)
	round_part(joint,Vector3(.026,.039,.065),dark,18,11,Basis(AX,.343))
	tube(BOOK_WRIST+AZ*.027,joint,.042,.034,KNIT,18)
	tube(BOOK_WRIST,BOOK_WRIST-AZ*.006,.043,.043,SEAM.darkened(.456),18)
	round_part(Vector3(-.131,-.036,.068),Vector3(.039,.022,.059),tone,19,10)
	for i in 4:
		var z:=.022+.024*i
		var b:float=[.987,1.,.959,.719][i]
		var start:=Vector3(-.143,-.035,z)
		var end:=Vector3(-.131+b*.081,-.022,z-(.019-i*.005)*b)
		_curve([start,start.lerp(end,.39)+AY*.002,start.lerp(end,.685)+AY*.003,end],
			[.013,.013,.012,.011],hot,.937,AZ)
	_curve([joint+Vector3(-.003,.009,.037),Vector3(-.151,.027,.085),
		Vector3(-.132,.04,.058),Vector3(-.111,.036,.034),Vector3(-.089,.032,.019)],
		[.017,.018,.017,.016,.014],hot,.991,AZ)


# Пальцы за лентой, большой поверх. Все размеры отсчитываются от её
# левого края. Ширина щели меняется до сведения подушечек к обеим сторонам.
const SLIP_WRIST:=Vector3(-.119,-.042,.024)
static func slip(tone:Color)->ArrayMesh:
	var id:=tone.to_html(false)+"slip"
	if forms.has(id):return forms[id]
	var mesh:=ArrayMesh.new()
	mesh.add_blend_shape("Подхват")
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var poses:=[]
	for opening:float in [.0,1.]:
		var form:=new()
		form._slip(tone,opening)
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=form.verts
		data[Mesh.ARRAY_NORMAL]=form.norms
		if opening==.0:
			data[Mesh.ARRAY_COLOR]=form.paint
			data[Mesh.ARRAY_INDEX]=form.tris
		poses.append(data)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,poses[0],[poses[1]])
	mesh.surface_set_material(0,cloth())
	forms[id]=mesh
	return mesh

func _slip(tone:Color,opening:float)->void:
	var knuckle:=Vector3(-.065,-.014,-.006)
	tube(SLIP_WRIST-AX*.014,knuckle,.045,.029,KNIT,20)
	tube(SLIP_WRIST,SLIP_WRIST+AX*.006,.045,.045,SEAM.darkened(.37),20)
	round_part(Vector3(-.065,-.01,-.008),Vector3(.054,.051,.026),tone,19,12,Basis(AZ,.19))
	for i in 4:
		var y:=.021-.024*i
		var b:float=[.997,1.,.853,.611][i]
		var start:=Vector3(-.044,y,-.014)
		var tip:=Vector3(-.035+.084*b,y+.006*(1.-i*.63),-.0148-opening*.027)
		_curve([start, start.lerp(tip,.42)-AZ*.003,start.lerp(tip,.71)-AZ*.001,tip],
			[.014,.013,.0123,.0119],tone,.97,AY)
	var tip:=Vector3(.026,.017,.016+opening*.047)
	_curve([knuckle-AX*.024+AZ*.02,Vector3(-.061,.014,.025),Vector3(-.034,.036,.034+opening*.01),
		Vector3(.006,.026,.023+opening*.034),tip],[.02,.022,.018,.016,.014],tone.lightened(.053),.96,AY)
