extends RefCounted
## Местные путевые рамы. Над поездом ходит поперечная каретка с
## телескопическими соплами. Вакуумная магистраль вдоль рельса ведёт
## прямо в выбранный кузов. Нет промежуточного склада или своей продажи.
const C=preload("res://core/catalog.gd")
# Индекс пульта, радиус обычного пуска и длина соединённой магистрали.
const POSTS={
	76:[5,9], 138:[7,12], 228:[8,12], 256:[10,13],
	293:[8,12], 360:[8,12], 412:[9,15], 470:[10,14]
}
const PAIRED:=89
const RANGE_M:=33.
const SLICE:=4.
const CUT:=Vector3(10.65,10.48,4.52)
const ATTACH:=Vector3(1.686,1.56,2.38)
const PITCH:=.547
const STOPS={"stock":"Кузов полон","missing":"Подведите машину к магистрали","away":"Верните машину к магистрали","work":"В работе"}
const MODE={0:"Пуск",8:"Эхо  ·  дальняя линия",9:"Тайфун  ·  быстрый ход",PAIRED:"Эхо и Тайфун"}
var run
var target:Vector3
var flash:=.0
var voice:=.0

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

static func tag(i:int,direction:int,mode:int)->String:
	var last:=i+reach(i,mode)*direction
	return ("Вперёд" if direction==1 else "Назад")+" до № %03d"%(last+1)

func needs(i:int,dir:int,mode:int)->int:
	var count:=0
	for k in range(reach(i,mode)+1):
		if run.clear_fraction(i+k*dir)<1.:count+=1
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
		if a.mode in [8,9] and run.d.tool==17-a.mode and a.phase=="work" and run.d.tool in run.d.tools:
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
	var v:Dictionary=run.vehicle(info.vehicle)
	run.d.rail_frame={"base":i,"dir":dir,"mode":info.mode,"vehicle":v.kind,"step":0,"slice":0,
		"left":.0,"phase":"work","kg":.0,"count":0,"pos":-i*C.STEP+8.*dir}
	run.sound.emit("switch")
	game.audio.play("steam",1.,-12.)
	run.notify("Рама   ·   "+tag(i,dir,info.mode)+"   →   «"+("Борей" if v.kind==4 else "Вихрь")+"»","good")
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
