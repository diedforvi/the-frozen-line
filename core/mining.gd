extends RefCounted
const C=preload("res://core/catalog.gd")
const W=preload("res://core/wire.gd")
const Technique=preload("res://core/special_tools.gd")

signal start(seconds:float, alternate:bool)
signal contact(alternate:bool)
var run
var rest:=0.0
var windup:=-1.0
var alt:=false
var queued:=-1
var streak:=0
var last_point:=Vector3(0.,900.,0.)
var idle:=0.
var overheat:=0.
var reflected:=0.
var special:Dictionary={}
var _technique:Technique
var _series:=Vector2i(-1,-1)

func bind(player) -> void:
	_technique=Technique.new(player)

func preview() -> Dictionary:
	return _technique.preview() if _technique else {}

func _same_job(plan:Dictionary) -> bool:
	return _series.x<0 or (_series.x==plan.get("index",-1) and _series.y==plan.get("vehicle",-2))

func special_hint() -> String:
	if not _technique:return ""
	if rest<=.0 and not _same_job(preview()):
		return "Отпустите "+_technique.player.prefs.label("secondary")+" для смены режима"
	return _technique.hint()

func _init(session) -> void:
	run=session

func cancel() -> void:
	special={}
	_series=Vector2i(-1,-1)
	if _technique:_technique.cancel()
	rest=0.
	windup=-1.
	queued=-1
	streak=0

func press(alternate:bool=false) -> void:
	if rest<=0.: _begin(alternate)
	else: queued=int(alternate)

func _begin(alternate:bool,repeat:=false) -> void:
	var direct:=_technique!=null and _technique.start(alternate)
	var choice:Dictionary=_technique.selected if _technique else {}
	if repeat and not _same_job(choice):
		_technique.selected={}
		return
	if not direct and run.weight(run.d.bag)>=run.value("bag")-.0001:
		# Полный рюкзак — текущее состояние. Статическая подсказка
		# переживала разгрузку и оставалась висеть над пустой сумкой.
		return
	# Удерживаемая клавиша не переводит рез в поперечную выемку,
	# когда заполняется кузов или под прицелом кончается лёд.
	_series=Vector2i(choice.get("index",-1),choice.get("vehicle",-1))
	alt=alternate
	var id:int=run.d.tool
	var length:float=duration(id,alt)
	if run.Power.nearby(run.d,run.d.player,6): length*=.82
	rest=length+run.value("tempo")
	windup=length*.4
	start.emit(length,alt)

static func duration(id:int,alternate:bool) -> float:
	var length:float=C.TOOLS[id][2]
	if alternate: length*=[.82,1.,1.04,1.3,1.21,1.42,.94,1.16,1.4,1.27][id]
	return length

func tick(dt:float,left:bool,right:bool) -> void:
	if not right:_series=Vector2i(-1,-1)
	if _technique:_technique.tick(dt)
	idle+=dt
	if idle>1.3: streak=0
	if windup>=0.:
		windup-=dt
		if windup<=0.:
			windup=-1.
			contact.emit(alt)
	rest=maxf(0.,rest-dt)
	if rest<=0.:
		if queued>=0:
			var mode:=queued
			queued=-1
			_begin(mode==1)
		elif (left or right) and run.value("hold")>0. and (run.weight(run.d.bag)<run.value("bag")-.0001 or (right and run.d.tool==9 and preview().get("mode","")=="rotor")):
			if _same_job(preview()):_begin(right,true)

## Размеры в локальном базисе инструмента, X вдоль направления удара.
func head(id:int,kind:int,alternate:bool,chain:int=-1) -> Vector3:
	var h:float=C.HARD[kind]
	var r:Vector3=C.TOOLS[id][4]
	if alternate:
		r=[
			Vector3(.24,.18,.18),Vector3(.32,.68,.35),Vector3(1.,.34,1.13),Vector3(.84,.9,.42),
			Vector3(.73,.84,1.48),Vector3(.82,1.17,1.1),Vector3(1.59,1.36,1.45),Vector3(1.43,.68,2.4),
			Vector3(4.85,2.3,2.3),Vector3(4.,2.,4.5)
		][id]
	if kind==1 and id==2: r*=1.34
	if kind==4 and id in [1,4]: r*=1.27
	if kind==2 and id in [3,6]: h=.86
	if kind==3 and id==7: r*=1.43
	if kind==5 and id==8: h=.82
	if id==4: h=minf(h,1.)
	if id==5 and not alternate: r.x*=1.+.29*(streak if chain<0 else chain)
	var k:float=run.value("width")
	r*=Vector3(run.value("power")/h,k/pow(h,.21),k/pow(h,.21))
	if run.d.mods.has("steel") and id<=4: r*=1.18
	if alternate and id in [0,1,3]: r.x*=run.amount("field_sharp")
	if id in [1,2] and kind in [0,3]: r.x*=run.amount("field_frost")
	if run.d.mods.has("sonar") and id in [8,9]: r.z*=1.33
	# Правка кромки в «Инее» меняет пропорции выемки без надбавки
	# к объёму. Прицел и реальный удар получают одну форму.
	if id<=5 and run.d.get("restored",{}).get(0,false):
		match int(run.d.get("outposts",{}).get(0,{}).get("jig",0)):
			1:r*=Vector3(.8,1.,1.25)
			2:r*=Vector3(1.25,1.,.8)
	return r

## Разметка и выемка имеют общую геометрию. Просмотр не начинает
## новую серию и не уменьшает свободное место в рюкзаке.
func blade(hit:Dictionary,direction:Vector3,alternate:bool) -> Dictionary:
	# У продольного реза собственная разметка. Убираем ложный эллипс
	# широкой поперечной выемки. Для обычного ЛКМ он возвращается с замахом.
	if run.d.tool==9 and (alternate or rest<=.0) and preview().get("mode","")=="rotor":return {}
	return _ordinary(hit,direction,alternate)

func _ordinary(hit:Dictionary,direction:Vector3,alternate:bool) -> Dictionary:
	if hit.is_empty():return {}
	var i:int=hit.get("ramp_id",-1)
	if i<0:
		if not hit.collider.has_meta("ice_id"):return {}
		i=hit.collider.get_meta("ice_id")
	var id:int=run.d.tool
	var point:Vector3=hit.position
	var chain:=0 if point.distance_to(last_point)>1.65 else streak
	var cut:=form(id,run.ice_kind(i),i,point,hit.normal,direction,alternate,chain,hit.get("stair",false))
	# Трубка с теплоносителем размягчает только тамбур. Влияет и
	# на разметку удара. Самого скола без руки и места в сумке нет.
	if i==W.OFFICE and W.heated_hit(run.d.chapter,i,point):
		var r:Vector3=cut.radius
		r.x+=minf(r.x*.81,.38)
		r.y+=minf(r.y*.19,.12)
		cut.radius=r
	if alternate and i>=232 and preload("res://core/route_line.gd").warm(run.d,i):
		# Подогрев не снимает массу сам. Видимый размах второго
		# приёма и реальный надрез получают один и тот же множитель.
		cut.radius*=Vector3(1.33,1.,1.24)
	return cut

## Геометрия ровно одного взмаха. Такую же пробу можно снять в депо,
## без подмены оружия, льда, веса в рюкзаке или активной серии.
func form(id:int,kind:int,i:int,point:Vector3,normal:Vector3,direction:Vector3,alternate:bool,chain:=0,on_step:=false)->Dictionary:
	var r:=head(id,kind,alternate,chain)
	var axis:=direction.normalized()
	var center:=point
	# У направляющей можно положить ковш на ребро и провести поперёк.
	# Проверяется и вырезается одна обычная эллипсоидная выемка.
	if id==0 and alternate and on_step:
		r=head(0,kind,false)*Vector3(1.,.84,1.66)
		axis=-normal
	match id:
		1,2:
			axis=-normal
			if id==2: center.y-=.14
		3,5,6:
			center+=axis*r.x*.33
		4: center+=axis*.12
		7: center+=axis*.24
		8: center+=axis*r.x*.41
		9:
			if alternate: center.y=maxf(point.y,4.14)
			center+=axis*.66
	return {"index":i,"origin":center,"radius":r,"axis":axis,"chain":chain,"point":point,"normal":normal}

func strike(route,hit:Dictionary,direction:Vector3,alternate:bool) -> float:
	reflected=.0
	special={}
	if is_instance_valid(hit.get("collider")) and hit.collider.has_meta("yard_ice"):
		var halt=route.land.halt
		if not halt or hit.collider.collision_layer!=2:return .0
		special=halt.chip(hit.collider)
		if special.is_empty():return .0
		streak=1
		idle=.0
		last_point=hit.position
		return special.amount
	if alternate and _technique and not _technique.selected.is_empty():
		special=_technique.resolve(route,hit,direction)
		if special.is_empty():return .0
		streak=1
		idle=.0
		last_point=special.point
		return special.amount
	var form:=_ordinary(hit,direction,alternate)
	if form.is_empty():return .0
	var space:float=run.value("bag")-run.weight(run.d.bag)
	var kg:float=route.mine(form.index,form.origin,form.radius,space,"player",form.normal,form.axis)
	if kg>.00001 and space-kg>.001 and alternate and form.index>=0 and run.d.tool in [8,9] and run.d.get("permits",{}).get("echo",false) and run.clear_fraction(form.index)<1.:
		var mirror:Vector3=Vector3(-1.,1.,1.)
		reflected=route.mine(form.index,form.origin*mirror,form.radius,space-kg,"wave",form.normal*mirror,form.axis*mirror)
		if reflected>.0:run.d.manual+=reflected
		kg+=reflected
	streak=form.chain
	# Даже последние миллиграммы в почти полном рюкзаке уже сняты
	# с поля. Порог значимого удара относится только к серии.
	if kg>.0:run.d.bag[run.ice_kind(form.index)]+=kg
	if kg>.00001:
		streak=mini(4,streak+1)
		idle=0.
		last_point=form.point
	return kg

