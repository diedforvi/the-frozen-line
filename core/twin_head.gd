extends RefCounted
## Два раздвижных плеча над сцепкой. Противоположные сопла идут от
## стыка к краям вагонов. Одно смыкание рукояток даёт один проход.
## На двух озёрных отрезках оптика Зеркальной ловит сигнал до стыка.
const C=preload("res://core/catalog.gd")
const R=preload("res://core/route_line.gd")
# Индексы включительно, номер этапа связи после проверки обратной ветки.
const SECTORS:=[[128,137,4],[243,254,5],[346,359,8],[396,407,9]]
const WITH_MIRRORS=SECTORS+[[462,467,9],[481,484,9]]
const LEAD:=9.
const CUT:=Vector3(10.65,10.48,4.52)
const CABLE:=19.75
const LOOK:=42.
const BOREAL:=4
const DRIVE:=5
var down:=false
var info:={}
var flash:=.0
var report:=""
var finished:=false
var previous:=-1
var runs:=0
var amount:=.0
var pairs:=0

static func sectors(d:Dictionary)->Array:
	return WITH_MIRRORS if d.has("halts") and d.halts.has(7) and d.halts[7].get("done",false) else SECTORS

static func zone(i:int,d:Dictionary={})->int:
	return _zone(i,sectors(d))

static func _zone(i:int,lines:Array)->int:
	if i<lines[0][0] or i>lines[-1][1]:return -1
	for j in lines.size():
		if i<lines[j][0]:return -1
		if i<=lines[j][1]:return j
	return -1

static func link(i:int,d:Dictionary={})->int:
	var n:=zone(i,d)
	if n<0:return -1
	return i-(i-WITH_MIRRORS[n][0])%2

static func lit(base:int)->bool:
	return _zone(base,WITH_MIRRORS)>=SECTORS.size()

static func seam(i:int)->float:
	return -C.STEP*(float(i)+.5)

static func width(d:Dictionary)->float:
	# Фазовый датчик «Эха» раньше замечает скобу.
	return 8.6 if 8 in d.tools else 5.2

static func period(d:Dictionary,kind:int)->float:
	var x:=.215 if kind==DRIVE else .31
	# Ротор быстрее выдувает остатки из линии.
	return x*.87 if 9 in d.tools else x

static func turns(_i:int)->int:
	return 5

static func ready(d:Dictionary,base:int)->bool:
	var n:=zone(base,d)
	if n<0 or (base-WITH_MIRRORS[n][0])%2!=0:return false
	return (d.won or R.step(d)>=WITH_MIRRORS[n][2]) and not R.locked(d,base) and not R.locked(d,base+1)

static func work(d:Dictionary,i:int)->bool:
	return d.progress.get(i,.0)<1. or d.progress.get(i+1,.0)<1.

static func valid(a:Variant)->bool:
	if not a is Dictionary:return false
	if a.is_empty():return true
	for k in ["base","kind","step","initial"]:
		if not a.get(k) is int:return false
	if a.kind not in [BOREAL,DRIVE] or a.initial not in [1,2]:return false
	if a.step<1 or a.step>=turns(a.base):return false
	# В файле проверяется геометрия скобы. Разрешение на продолжение
	# проверяется отдельно в ready перед каждым импульсом.
	var n:=_zone(a.base,WITH_MIRRORS)
	if n<0 or (a.base-WITH_MIRRORS[n][0])%2!=0:return false
	for k in ["left","taken"]:
		if not a.get(k) is float or not is_finite(a[k]) or a[k]< -.03:return false
	return a.left<=.32 and a.taken>=.0

func cancel(d:Dictionary)->void:
	info={}
	down=false
	flash=.0
	report=""
	finished=false
	previous=-1
	d.tandem={}

func _in_view(d:Dictionary,v:Dictionary,dir:int)->int:
	var i:=C.index_at(v.pos.z)
	var lines:=sectors(d)
	if i<lines[0][0]-2 or i>lines[-1][1]+2:return -1
	var closest:float=LOOK+.01
	var result:=-1
	# Перед движущейся машиной сначала подсвечивается ближайшая
	# необработанная пара. При сдаче назад меняется и направление поиска.
	for lane in lines:
		if i<lane[0]-2 or i>lane[1]+2:continue
		var b:=clampi(i,lane[0],lane[1])
		b-=(b-lane[0])%2
		for j in [b,b+dir*2,b-dir*2]:
			if j<lane[0] or j>=lane[1] or not work(d,j):continue
			var shift:float=(v.pos.z-seam(j))*dir
			if shift< -width(d)-1.4 or absf(shift)>=closest:continue
			closest=absf(shift)
			result=j
	return result

func _read(d:Dictionary,v:Dictionary,i:int,dir:int,full:bool)->void:
	if i<0:
		info={}
		return
	var diff:float=(v.pos.z-seam(i))*dir
	# Отражатели дают девять метров только на подходе, с любого конца.
	# Длина рукава та же. Опоздав, приходится сбросить ход или вернуться.
	var lead:=LEAD if diff>=.0 and lit(i) else .0
	var reach:=width(d)+lead
	var sealed:=not ready(d,i)
	var active:bool=not d.tandem.is_empty()
	# На выходе из зоны пуска часть длины шланга уже выбрана.
	# Считаем оставшийся путь до последнего импульса с округлением по тактам.
	var hz:=float(Engine.physics_ticks_per_second)
	var interval:=ceilf(period(d,v.kind)*hz)/hz
	var seconds:=interval*(turns(i)-1)
	if active:seconds=ceilf(d.tandem.left*hz)/hz+interval*(turns(i)-1-d.tandem.step)
	var margin:=CABLE-1.+(diff if active else minf(diff,reach if lead>.0 else .0))
	var safe:=maxf(.0,margin)/maxf(1./hz,seconds)
	info={"base":i,"live":sealed,"working":active,"step":d.tandem.get("step",0),
		"distance":diff,"width":reach,"lead":lead,"full":full,"flashing":flash>.0,
		"previous":previous,"finished":finished,"message":report,"inside":absf(diff)<=reach and not sealed and not full and work(d,i),
		"left":d.progress.get(i,.0),"right":d.progress.get(i+1,.0),
		"paired":8 in d.tools,"quick":9 in d.tools,"limit":safe}

func _end(d:Dictionary,ok:bool,reason:String)->void:
	var job:Dictionary=d.tandem
	previous=job.base
	finished=ok
	if ok:
		if job.initial==2:pairs+=1
		report="Оба свободны   ·   "+C.mass(job.taken)
	else:report=reason
	flash=1.14
	d.tandem={}

func tick(fleet,v:Dictionary,dt:float,chord:bool,dir:int)->bool:
	var d:Dictionary=fleet.run.d
	var press:=chord and not down
	down=chord
	flash=maxf(.0,flash-dt)
	if v.kind<BOREAL or d.quarry.active or fleet.pilot.active():
		if not d.tandem.is_empty():cancel(d)
		info={}
		return false
	var active:bool=not d.tandem.is_empty()
	var base:int=d.tandem.base if active else _in_view(d,v,dir)
	if active and zone(base,d)<0:
		cancel(d)
		return true
	if not active and base<0:
		if flash>.0 and previous>=0 and absf(v.pos.z-seam(previous))<LOOK:_read(d,v,previous,dir,false)
		else:info={}
		return false
	var full:bool=fleet.run.intake_space(v)<.001
	_read(d,v,base,dir,full)
	if not active:
		if not press or not info.inside:
			return chord
		d.tandem={"kind":int(v.kind),"base":base,"step":0,"left":.0,"taken":.0,
			"initial":int(info.left<1.)+int(info.right<1.)}
		runs+=1
		flash=.0
		fleet.game.audio.play("clamp",1.3,-9.)
	var a:Dictionary=d.tandem
	if not ready(d,base) or v.kind!=a.kind or absf(info.distance)>CABLE or full:
		_end(d,false,"Заполнен кузов" if full else "Рукав отсоединён")
		_read(d,v,base,dir,full)
		return true
	a.left=maxf(.0,a.left-dt)
	if a.left>.0:return true
	var cut:=.0
	# В каждый момент это две независимые выемки. Место в кузове
	# измеряется снова между ними, в том числе у льда разных сортов.
	for k in 2:
		var j:int=base+k
		if d.progress.get(j,.0)>=1.:continue
		var space:float=fleet.run.intake_space(v)
		if space<.001:break
		var z:float=seam(base)+(1.-2.*k)*(2.+4.*a.step)
		var aim:=Vector3(.0,3.8,z)
		var kg:float=fleet.route.mine(j,aim,CUT,space,"line",Vector3.UP)
		if kg<=.0:continue
		v.stock[fleet.run.ice_kind(j)]+=kg
		a.taken+=kg
		amount+=kg
		d.rail_kg+=kg
		cut+=kg
		fleet.dial.changed(j,kg)
		if fleet.run.clear_fraction(j)>=1.:fleet.route.retire_worker(j)
	if cut>.0:
		fleet.game.audio.play("steam",1.09+float(a.step)*.06,-16.)
		fleet.target=Vector3(.0,3.8,seam(base))
		fleet.cooldown=.138
	a.step+=1
	if not work(d,base):_end(d,true,"")
	elif a.step>=turns(base):_end(d,false,"Остался лёд   ·   повторите проход")
	else:a.left=period(d,v.kind)
	_read(d,v,base,dir,fleet.run.intake_space(v)<.001)
	return true
