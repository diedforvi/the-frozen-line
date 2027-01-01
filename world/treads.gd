extends RefCounted
## Следы хранятся как короткие записи о проходах, а не как изображения.
## Грубый слой задаёт спрессованный снег, колеи, проталины и опоры.
## Мелкий — отпечаток подошвы. Обе карты лежат на самом рельефе.

const STEP:=20.
const LEFT:=-16.
const LOW:=8
const HIGH:=56
const HALF:=10.
const LIMIT:=224
const KEEP:=21
const KEEP_INEY:=[-1,0,1,2]
const BLACK:=Color(0,0,0,0)
var index:int
var span:int
var mat:ShaderMaterial
var presses:Image
var soles:Image
var base:ImageTexture
var imprint:ImageTexture
var dirty:=false
var fine_dirty:=false
var layout:=[]
var last_carve:=-2
var now_near:=false
# Постепенная сборка на чистом слое. Уже показанные следы остаются на
# месте до обмена слоёв. Настоящие новые шаги видны без задержки.
var replay:RefCounted
var records:=PackedVector4Array()
var cursor:=0

static func clean(state:Variant)->bool:
	if not state is Dictionary or state.size()>KEEP:return false
	for i in state:
		if not i is int or i< -2 or i>506:return false
		var arr=state[i]
		if not arr is PackedVector4Array or arr.size()>LIMIT:return false
		for e in arr:
			if not e.is_finite() or absf(e.x)>52. or absf(e.y+i*STEP)>11.25 or absf(e.w)>3.:return false
	return true

static func add(state:Dictionary,i:int,mark:Vector4)->bool:
	if not state.has(i):
		if state.size()>=KEEP:
			for old in state.keys():
				if old not in KEEP_INEY:
					state.erase(old)
					break
		state[i]=PackedVector4Array()
	var reset:bool=state[i].size()>=LIMIT
	if reset:state[i]=state[i].slice(72)
	state[i].append(mark)
	return reset

func _init(car:int,material:ShaderMaterial,yard:bool=false):
	index=car
	span=60 if yard or car in KEEP_INEY else 32
	mat=material
	if mat:mat.set_shader_parameter("map_span",float(span))

func _canvas():
	if presses:return
	presses=Image.create_empty(span*LOW,int((STEP+2.)*LOW),false,Image.FORMAT_RGBA8)
	presses.fill(BLACK)

func update_layout(anchors:Array):
	if anchors==layout:return
	_canvas()
	for a in layout:_base_of(a,true)
	layout=anchors
	# Переезд установки не стирает пройденный путь.
	# Убираем только её прежние следы и наносим новые на соседнюю секцию.

	for a in anchors:_base_of(a)
	dirty=true

func _base_of(a:Vector4,removing:bool=false):
	var px:=(a.x-LEFT)*LOW
	var py:=(a.y+index*STEP+HALF+1.)*LOW
	var heater:=a.w>=1.
	var c:=cos(a.z)
	var s:=sin(a.z)
	for yi in range(maxi(0,int(py)-21),mini(presses.get_height(),int(py)+22)):
		for xi in range(maxi(0,int(px)-21),mini(span*LOW,int(px)+22)):
			var dx:=(xi+.5-px)/LOW
			var dy:=(yi+.5-py)/LOW
			var x:=dx*c-dy*s
			var y:=dy*c+dx*s
			var u:=absf(x)-(1.11 if heater else .69)
			var v:=absf(y)-(.942 if heater else .56)
			var gap:=Vector2(maxf(u,0.),maxf(v,0.)).length()
			if gap>1.45:continue
			var data=presses.get_pixel(xi,yi)
			if removing:
				data.a=0.
				data.b=0.
				presses.set_pixel(xi,yi,data)
				continue
			data.a=maxf(data.a,1.-smoothstep(.0,.54,gap))
			if heater:
				var heat:=1.-smoothstep(.085,1.30,gap)
				heat*=.73+.27*(1.-smoothstep(.18,1.66,absf(x-.36)))
				data.b=maxf(data.b,heat*(1. if a.w>=2. else .71))
			presses.set_pixel(xi,yi,data)

func refresh(entries:PackedVector4Array):
	# Старые и новые шаги записаны в метрах. При восстановлении
	# растеризуем их с той же шириной, что и у действующей карты.
	replay=get_script().new(index,null,span>32)
	cursor=0
	records=entries.duplicate()
	if entries.size()<=4:continue_refresh(4)

func continue_refresh(budget:int)->bool:
	if not replay:return false
	var stop:=mini(cursor+budget,records.size())
	while cursor<stop:
		replay.press(records[cursor])
		cursor+=1
	if cursor<records.size():return true
	presses=replay.presses
	soles=replay.soles
	replay=null
	records=PackedVector4Array()
	cursor=0
	if not layout.is_empty():_canvas()
	for a in layout:_base_of(a)
	dirty=presses!=null
	fine_dirty=soles!=null
	if mat and not fine_dirty:
		imprint=null
		mat.set_shader_parameter("sole",null)
		mat.set_shader_parameter("footprints",false)
	return false

func press(v:Vector4):
	if replay:records.append(v)
	_canvas()
	var along:=Vector2(-sin(v.z),-cos(v.z))
	var side:=Vector2(-along.y,along.x)
	var local:=Vector2(v.x-LEFT,v.y+index*STEP+HALF+1.)
	var tire:=v.w>1.1
	if tire:
		# Полоса покрывает и отрезок от предыдущего положения колеса.
		for signum in [-1,1]:
			var center:=local+side*float(signum)*.591-along*(v.w-1.25)*.5
			_weight(center,side,.225,.30+maxf(.0,v.w-1.25)*.52,true)
	else:
		_weight(local,side,.618,.972,false)
		_boot(local,side,v.w)
	dirty=true

func _weight(p:Vector2,right:Vector2,w:float,h:float,tyre:bool):
	var c:=p*LOW
	var edge:=ceili((maxf(w,h)+.09)*LOW)
	var f:=Vector2(-right.y,right.x)
	for y in range(maxi(0,int(c.y)-edge),mini(presses.get_height(),int(c.y)+edge+2)):
		for x in range(maxi(0,int(c.x)-edge),mini(presses.get_width(),int(c.x)+edge+2)):
			var offset:=Vector2(x+.5,y+.5)-c
			var r:=offset.dot(right)/(w*LOW)
			var t:=offset.dot(f)/(h*LOW)
			var d:=r*r+t*t
			if tyre:d=r*r+pow(absf(t),4.)
			if d>=1.:continue
			var s:=1.-smoothstep(.09,1.,d)
			var sample:=presses.get_pixel(x,y)
			if tyre:sample.g=maxf(sample.g,s)
			else:sample.r=minf(1.,sample.r+s*.254)
			presses.set_pixel(x,y,sample)

func _boot(p:Vector2,right:Vector2,foot:float):
	if not soles:
		# У R8 нейтральная высота равна 128. Заполняем массив байт
		# целиком, без преобразования RGBA для каждого пикселя.
		var size:=Vector2i(span*HIGH,int((STEP+2.)*HIGH))
		var blank:=PackedByteArray()
		blank.resize(size.x*size.y)
		blank.fill(128)
		soles=Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,blank)
	var c:=p*HIGH
	var front:=Vector2(right.y,-right.x)
	for y in range(maxi(0,int(c.y)-13),mini(soles.get_height(),int(c.y)+14)):
		for x in range(maxi(0,int(c.x)-13),mini(soles.get_width(),int(c.x)+14)):
			var offset:=(Vector2(x+.5,y+.5)-c)/HIGH
			var t:=offset.dot(front)
			var r:=offset.dot(right)*foot+.011*sin(19.*t)
			# Раздельные каблук, свод, носок и рубчики зимнего протектора.
			var heel:=Vector2(r/.062,(t+.118)/.074).length()
			var toe:=Vector2(r/.081,(t-.067)/.123).length()
			var d:=minf(heel,toe)
			if d>1.38:continue
			var rim:=smoothstep(.84,1.03,d)*(1.-smoothstep(1.05,1.37,d))
			var grooves:=smoothstep(.0,.5,cos(t*122.+absf(r)*42.))
			var value:=.50+.32*rim-(1.-smoothstep(.74,1.02,d))*(.468-.136*grooves-.051*r/.08)
			soles.set_pixel(x,y,Color(value,0.,0.))
	fine_dirty=true

func upload():
	if dirty:
		if base:base.update(presses)
		else:
			base=ImageTexture.create_from_image(presses)
			mat.set_shader_parameter("pressure",base)
			mat.set_shader_parameter("pressed",true)
		dirty=false
	if fine_dirty:
		if imprint:imprint.update(soles)
		else:
			imprint=ImageTexture.create_from_image(soles)
			mat.set_shader_parameter("sole",imprint)
			mat.set_shader_parameter("footprints",true)
		fine_dirty=false

func release():
	replay=null
	records=PackedVector4Array()
	cursor=0
	presses=null
	soles=null
	base=null
	imprint=null
	layout=[]
	now_near=false
	dirty=false
	fine_dirty=false
	mat.set_shader_parameter("footprints",false)
	mat.set_shader_parameter("pressed",false)
	mat.set_shader_parameter("pressure",null)
	mat.set_shader_parameter("sole",null)
