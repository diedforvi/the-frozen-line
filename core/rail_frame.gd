extends RefCounted
## Местные путевые рамы. Над поездом ходит поперечная каретка с
## телескопическими соплами. Вакуумная магистраль вдоль рельса ведёт
## прямо в выбранный кузов. Нет промежуточного склада или своей продажи.
const C=preload("res://core/catalog.gd")
const Ch=preload("res://core/chapter.gd")
# Индекс пульта, радиус обычного пуска и длина соединённой магистрали.
const POSTS={
	76:[5,9], 138:[7,12], 228:[8,12], 256:[10,13],
	293:[8,12], 360:[8,12], 412:[9,15], 470:[10,14]
}
const PAIRED:=89
const RANGE_M:=33.
const CAB_REACH:=13.
const PUSH_ANGLE:=.618
const SLICE:=4.
const CUT:=Vector3(10.65,10.48,4.52)
const ATTACH:=Vector3(1.686,1.56,2.38)
const PITCH:=.547
const STOPS={"live":"Участок под током","stock":"Кузов полон","missing":"Подведите машину к магистрали","away":"Верните машину к магистрали","work":"В работе"}
const MODE={0:"Пуск",8:"Эхо  ·  дальняя линия",9:"Тайфун  ·  быстрый ход",PAIRED:"Эхо и Тайфун"}
var run
var target:Vector3
var flash:=.0
var voice:=.0
# Незавершённое нажатие не распоряжается грузом. Отпущенная рукоять
# возвращается на пружине. Записывается только работающая рама, как и прежде.
var _press_id:=-1
var _press_dir:=0
var _press_time:=-1.
var _press_value:=.0

func _init(session)->void:
	run=session
	if not valid(run.d.rail_frame):run.d.rail_frame={}

static func valid(a:Dictionary)->bool:
	if a.is_empty():return true
	if not a.has_all(["base","dir","mode","vehicle","step","slice","left","phase","kg","count","pos"]):return false
	for key in ["base","dir","mode","vehicle","step","slice","count"]:
		if not a[key] is int:return false
	for key in ["left","kg","pos"]:
		if typeof(a[key]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(a[key]):return false
	if a.base not in POSTS or a.dir not in [-1,1] or a.mode not in MODE or a.vehicle not in [4,5]:return false
	var steps:=reach(a.base,a.mode)
	return a.step>=0 and a.step<=steps and a.slice>=0 and a.slice<5 and a.count>=0 and a.count<=1+steps and a.left>=0. and a.left<4. and a.kg>=0. and a.phase in STOPS and absf(a.pos+C.STEP*a.base)<C.STEP*(steps+1)

static func reach(i:int,mode:int)->int:
	return POSTS[i][1 if mode in [8,PAIRED] else 0]

static func owner(i:int)->int:
	for home in POSTS:
		if absi(home-i)<=POSTS[home][1]:return home
	return -1

static func lever(sign_dir:int)->Vector3:
	return ATTACH+Vector3(.0,.0,-PITCH*sign_dir)

static func plate(i:int,sign_dir:int)->Vector3:
	return lever(sign_dir)+Vector3(.0,.0,-C.STEP*i)

static func tip(i:int,dir:int,pressure:float=.0)->Vector3:
	# Край резиновой рукоятки в координатах пути. Поворот такой же,
	# как у штанги в world/gantry.gd. Толкатель входит с борта +X.
	var angle:=-PUSH_ANGLE*dir*pressure
	var p:=Vector2(.262*dir,.18).rotated(angle)
	return plate(i,dir)+Vector3(.119,p.y-.072,-p.x)

func press_lever(i:int,dir:int,value:float)->void:
	_press_id=i
	_press_dir=dir
	_press_time=run.d.elapsed
	_press_value=clampf(value,.0,1.)

func lever_pose(i:int,dir:int)->float:
	var a:Dictionary=run.d.rail_frame
	if a.get("base",-1)==i and a.get("dir",0)==dir:return 1.
	if i!=_press_id or dir!=_press_dir:return .0
	return maxf(.0,_press_value-maxf(.0,run.d.elapsed-_press_time-.019)*6.)

static func tag(i:int,direction:int,mode:int)->String:
	var last:=i+reach(i,mode)*direction
	return ("Вперёд" if direction==1 else "Назад")+" до № %03d"%(last+1)

func needs(i:int,dir:int,mode:int)->int:
	var count:=0
	for k in range(reach(i,mode)+1):
		if run.clear_fraction(i+k*dir)<1.:count+=1
	return count

# Чистый вагон из старой партии можно проехать. Раму останавливает
# первая ещё не снятая оболочка за границей действующего допуска.
func permitted(i:int,dir:int,mode:int)->int:
	var count:=0
	for k in range(reach(i,mode)+1):
		var n:=i+k*dir
		if run.clear_fraction(n)>=1.:continue
		if Ch.locked(run.d,n):break
		count+=1
	return count

func connection(i:int)->Dictionary:
	# Когда на линии две машины, выбираем ближайший свободный приёмник.
	var best:={}
	var dist:=RANGE_M
	for v in run.d.vehicles:
		if v.kind not in [4,5] or not v.active or run.d.shift.get("kind",-1)==v.kind:continue
		var m:=absf(v.pos.z+C.STEP*i)
		if m>RANGE_M or v.pos.x<0.:continue
		if not best.is_empty():
			if run.intake_space(best)>=.001 and run.intake_space(v)<.001:continue
			if m>dist and (run.intake_space(best)>=.001 or run.intake_space(v)<.001):continue
		dist=m
		best=v
	return best

func blocker(route,i:int,dir:int)->Vector3:
	if not route.detailed.has(i):return Vector3.ZERO
	var ice=route.fields[i]
	if ice.is_clear():return Vector3.ZERO
	var p:=plate(i,dir)
	# Область перед рычагом до конца хода, без монтажного листа.
	if not ice.intersects_box(AABB(p-Vector3(.048,.15,.19),Vector3(.281,.30,.38))):return Vector3.ZERO
	var point:Vector3=ice.contact_point()
	return point if point.is_finite() else Vector3.ZERO

func lever_cut(route,hit:Dictionary,range_m:float,eye:Vector3)->Dictionary:
	if hit.is_empty() or hit.collider.get_meta("action","")!="rail_frame":return hit
	var body=hit.collider
	var i:int=body.get_meta("device_id")
	if not route.detailed.has(i) or route.fields[i].is_rebuilding():return hit
	var p:=blocker(route,i,body.get_meta("dir"))
	# Вплотную к ручке можно достать кромку. Если над ней реальный
	# пласт, первым по лучу будет сам лёд и сработает обычный замах.
	if p==Vector3.ZERO or eye.distance_to(p)>range_m or p.distance_to(hit.position)>.84:return hit
	return {"ramp_id":i,"position":p,"normal":Vector3.RIGHT}

func status(route,i:int,dir:int)->Dictionary:
	var res:={"label":"","ok":false}
	if i not in POSTS or dir not in [-1,1] or run.d.riding>=0:return res
	var a:Dictionary=run.d.rail_frame
	if a.get("base",-1)==i and a.get("dir",0)==dir:
		if a.mode in [8,9] and run.d.tool==17-a.mode and a.phase=="work" and run.d.tool in run.d.tools and not Ch.locked(run.d,a.base+a.step*a.dir):
			if not route.detailed.has(i) or blocker(route,i,dir)!=Vector3.ZERO:
				res.label="Снимите лёд с рукоятки"
				return res
			res.label=("Подключить «Эхо»   ·   "+tag(i,dir,PAIRED)) if a.mode==9 else "Подключить «Тайфун»   ·   Ускорить подачу"
			res.pair=true
		else:res.label="Остановить раму   ·   № %03d"%(i+dir*a.step+1)
		res.ok=true
		return res
	var mode:int=run.d.tool if run.d.tool in [8,9] else 0
	var n:=needs(i,dir,mode)
	if n==0:
		res.label="На этом плече чисто"
		if mode!=8 and needs(i,dir,8)>0:res.label+="   ·   Дальше достанет «Эхо»"
		return res
	if permitted(i,dir,mode)==0:
		res.label=STOPS.live
		return res
	var v:=connection(i)
	if v.is_empty():
		res.label="К пульту нужен «Борей» или «Вихрь»"
		return res
	if not route.detailed.has(i) or blocker(route,i,dir)!=Vector3.ZERO:
		res.label="Снимите лёд с рукоятки"
		return res
	if run.intake_space(v)<.001:
		res.label="Освободите кузов"
		return res
	res.vehicle=v.kind
	res.mode=mode
	res.ok=true
	res.label=("Сменить направление" if not a.is_empty() else MODE[mode])+"   ·   "+tag(i,dir,mode)+"   ·   %d во льду"%n
	return res

func toggle(game,i:int,dir:int)->bool:
	var info:=status(game.route,i,dir)
	if not info.ok:
		if not info.label.is_empty():run.notify(info.label)
		return false
	var a:Dictionary=run.d.rail_frame
	if info.get("pair",false):
		# Вторая рукоятка тянет в обратную сторону. Чтобы соединить
		# оба привода, повторно нажимаем ту же с другим инструментом.
		a.mode=PAIRED
		run.sound.emit("switch")
		game.audio.play("steam",1.24,-10.)
		run.notify("Оба привода   ·   "+tag(i,dir,PAIRED),"good")
		return true
	if not a.is_empty():
		var same:bool=a.base==i and a.dir==dir
		stop(game.route,false)
		if same:return true
	return _launch(game,i,dir,info.vehicle,info.mode)

func cab_mode()->int:
	var tool:int=run.d.tool
	return tool if tool in [8,9] and tool in run.d.tools else 0

static func lever_at(hit:Dictionary,i:int)->int:
	var part=hit.get("collider")
	if not is_instance_valid(part) or part.get_meta("action","")!="rail_frame" or part.get_meta("device_id",-1)!=i:return 0
	return part.get_meta("dir",0)

func launch_from_cab(game,i:int,dir:int)->bool:
	# Кабина достаёт один из двух настоящих рычагов. При конкуренции
	# за магистраль не прерываем уже отданное задание. На месте остаётся
	# возможность лично подключить к тому же рычагу второй привод.
	if i<100 or i not in POSTS or dir not in [-1,1] or not run.d.rail_frame.is_empty():return false
	if _press_id!=i or _press_dir!=dir or _press_value<1. or _press_time!=run.d.elapsed:return false
	if game.ui.page!="" or run.d.riding not in [4,5] or game.fleet.pilot.active():return false
	var v:Dictionary=run.vehicle(run.d.riding)
	if v.is_empty() or not v.active or v.pos.x<=.0 or absf(v.pos.z+C.STEP*i)>RANGE_M:return false
	if run.d.shift.get("kind",-1)==v.kind or run.intake_space(v)<.001 or absf(game.fleet.speed)>.26:return false
	var mode:=cab_mode()
	if permitted(i,dir,mode)==0 or not game.route.detailed.has(i) or game.route.fields[i].is_rebuilding():return false
	if blocker(game.route,i,dir)!=Vector3.ZERO or lever_at(game.player.look_ray(CAB_REACH),i)!=dir:return false
	return _launch(game,i,dir,v.kind,mode)

func _launch(game,i:int,dir:int,vehicle:int,mode:int)->bool:
	if permitted(i,dir,mode)<=0:return false
	run.d.rail_frame={"base":i,"dir":dir,"mode":mode,"vehicle":vehicle,"step":0,"slice":0,
		"left":.0,"phase":"work","kg":.0,"count":0,"pos":-i*C.STEP+8.*dir}
	run.sound.emit("switch")
	game.audio.play("steam",1.,-12.)
	run.notify("Рама   ·   "+tag(i,dir,mode)+"   →   «"+("Борей" if vehicle==4 else "Вихрь")+"»","good")
	return true

func stop(route,done:bool)->void:
	var a:Dictionary=run.d.rail_frame
	if a.is_empty():return
	route.retire_worker(a.base+a.dir*a.step)
	var msg:="Рама закончила" if done else "Рама остановлена"
	run.notify(msg+"   ·   "+C.mass(a.kg)+"   ·   Чисто "+str(a.count),"good" if done else "info")
	if done:run.sound.emit("done")
	run.car_data(a.base).rail_return={"z":a.pos,"time":run.d.elapsed}
	run.d.rail_frame={}
	flash=.0

static func rate(a:Dictionary)->float:
	return 33. if a.mode in [9,PAIRED] else (19.9 if a.mode==8 else 14.8)

# На каждый конец неподвижной магистрали выходит гибкая часть рукава.
# Удлинитель из цеха позволяет уехать вперёд ещё на несколько метров.
func slack(a:Dictionary,v:Dictionary)->float:
	var offset:float=-(v.pos.z+a.base*C.STEP)*a.dir
	return RANGE_M+run.value("transfer")+minf(offset,C.STEP*reach(a.base,a.mode)-offset)

func _condition(a:Dictionary,v:Dictionary)->String:
	if Ch.locked(run.d,a.base+a.dir*a.step):return "live"
	if v.is_empty() or not v.active:return "missing"
	if v.pos.x<0. or slack(a,v)<0.:return "away"
	if run.intake_space(v)<.001:return "stock"
	return "work"

func tick(game,dt:float)->void:
	var a:Dictionary=run.d.rail_frame
	flash=maxf(.0,flash-dt)
	voice=maxf(.0,voice-dt)
	if a.is_empty():return
	var v:Dictionary=run.vehicle(a.vehicle)
	if run.d.cleared==C.COUNT or a.phase!="work" and needs(a.base,a.dir,a.mode)==0:
		stop(game.route,true)
		return
	var reason:=_condition(a,v)
	if reason!=a.phase:
		a.phase=reason
		if reason!="work":run.notify("Рама   ·   "+STOPS[reason],"warn")
	if reason!="work":return
	var i:int=a.base+a.step*a.dir
	var goal:float=-C.STEP*i+a.dir*(8.-SLICE*a.slice)
	a.pos=move_toward(a.pos,goal,dt*rate(a))
	a.left=maxf(.0,a.left-dt)
	if a.left>.0001 or absf(a.pos-goal)>.001:return
	if run.clear_fraction(i)<1.:
		var route=game.route
		var ice=route.field_for_worker(i)
		var aim:=Vector3(0.,3.8,goal)
		# В конце хода добираем край пласта или то, что не вошло при
		# заполнении кузова. Новая порция всегда ограничена свободным местом.
		if a.slice==4 and not ice.is_clear() and absf(ice.next_target().z-goal)>SLICE:
			aim.z=ice.next_target().z
		var amount:float=route.mine(i,aim,CUT,run.intake_space(v),"line",Vector3.UP)
		if amount>.0:
			v.stock[run.ice_kind(i)]+=amount
			run.d.rail_kg+=amount
			a.kg+=amount
			target=aim
			flash=.16
			if voice<=.0 and absf(game.player.position.z-aim.z)<32.:
				game.audio.play("steam",1.24 if a.mode in [9,PAIRED] else .97,-16.-absf(game.player.position.z-aim.z)*.62)
				voice=.58
			if run.clear_fraction(i)>=1.:a.count+=1
		elif a.slice==4 and not ice.is_clear():
			# За мелкой крошкой возвращается головка, без выдачи за
			# невзятый объём. Сохраняем исходную продольную координату.
			var jump:float=(ice.next_target().z+C.STEP*i)*a.dir
			a.slice=clampi(roundi((8.-jump)/SLICE),0,3)
			a.left=.12
			return
	a.left=SLICE/rate(a)
	if a.slice<4:
		a.slice+=1
		return
	if run.clear_fraction(i)<1.:return
	game.route.retire_worker(i)
	if a.step>=reach(a.base,a.mode):
		stop(game.route,true)
		return
	a.step+=1
	a.slice=0
