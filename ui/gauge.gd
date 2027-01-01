extends "res://ui/scope.gd"
## Прибор комбайна. Десять участков по 2 м идут в сторону локомотива.
## Мятный штрих означает отсутствие поверхности. Вертикальная метка —
## положение рабочего места. Взвешивание отдельно от профиля.
const RouteBook=preload("res://core/catalog.gd")
const SteamHood=preload("res://core/steam_hood.gd")
const Plate=preload("res://core/rail_frame.gd")
const CabChapter=preload("res://core/chapter.gd")
const SPOTS=["Крыша","Ближний","Дальний"]

static func cab_finish_text(d:Dictionary,channel:String)->String:
	if d.won:return "Состав свободен"
	return "Ключ в кабине № 500" if CabChapter.may_start(d) else channel+"   Связь с бригадой"

func _cabinet(host:Node,labels,show:bool)->void:
	var data:Dictionary=host.reading()
	if data.is_empty():return
	var auto:bool=host.pilot.active()
	var end:bool=data.state=="finished"
	var w:=300.
	var x:=28.
	var y:=size.y-202.
	var h:=173.
	var bg:=Color("#15161af5")
	var tint:=Road.AMBER if data.state in ["pass","full","stop"] else Road.PAPER
	var clean:bool=data.state in ["clear","finished"]
	var missed:bool=data.missed>=0 and not end
	var tracking:bool=show and host.run.enabled("pilot") and not auto
	var hot:Dictionary=host.comb.hood.info
	var steaming:bool=hot.get("engaged",false)
	var comb:Dictionary=data.comb
	var equipped:bool=not comb.is_empty() and comb.held
	if equipped:tint=Road.LIGHT if comb.linked else Road.AMBER
	if end:
		h=88.
		y=size.y-h-29.
	panel(x,y,w,h,bg,12,Color("#dce4ef29"))
	var count:="№ %03d"%(data.index+1)
	txt(x+15.,y+26.,count,18,Road.PAPER,heavy)
	var velocity:="%d км/ч"%roundi(absf(data.speed)*3.6)
	right(x+180.,y+26.,w-195.,velocity,17,tint,heavy)
	var mark:String=["Рысь","Борей","Вихрь"][host.run.d.riding-3]
	middle(x+82.,y+25.,110.,mark,15,Road.SUB,heavy)
	draw_line(Vector2(x+15.,y+36.),Vector2(x+w-15.,y+36.),Road.LINE)
	if end:
		var next:=cab_finish_text(host.run.d,labels.label("dispatch"))
		txt(x+15.,y+68.,next,17,Road.LIGHT,heavy,w-30.)
	else:
		var u:=x+104.
		for j in 3:
			var bits:int=data.zones[j]
			var row:=y+54.+j*23.
			txt(x+15.,row+5.,SPOTS[j],15,Road.SILVER,heavy,84.)
			for k in 10:
				var patch:bool=(bits&(1<<k))!=0
				var xx:=u+k*18.3
				if patch:
					slab(Rect2(xx,row-5.5,15.,11.),Road.PAPER,2)
				else:
					draw_line(Vector2(xx,row),Vector2(xx+15.,row),Road.LIGHT if data.state!="loading" else Road.LINE,2.4,true)
		var pin:float=u+180.*data.pos
		for stroke in [5.,2.]:
			draw_line(Vector2(pin,y+45.),Vector2(pin,y+109.),Road.INK if stroke>2. else Road.AMBER,stroke,true)
		draw_colored_polygon(PackedVector2Array([Vector2(pin-5.,y+42.),Vector2(pin+5.,y+42.),Vector2(pin,y+49.)]),Road.AMBER)
		var ice:="Осталось   "+RouteBook.mass(data.kg)
		if clean:ice="Вагон чист"
		elif data.state=="loading":ice="Осмотр…"
		elif data.state=="loose":ice="Крошка   "+RouteBook.mass(data.kg)
		var info:=""
		match data.state:
			"pass":info="На ходу   ·   "+labels.label("jump")+"  малый ход"
			"full":info=labels.label("transfer")+"   Разгрузите кузов"
			"stop":info="Отпустите газ до конца реза"
			"roof":info=labels.label("secondary")+"   Осталась крыша"
			"clear":info="До пуска ещё %d из 500"%(500-host.run.d.cleared)
			"feed":info="Рабочий ход" if data.geared else "Расчистка"
			"loose":info=labels.label("primary")+"   Собрать остаток"
			_:info=labels.label("jump")+"   Малый ход"
		if auto:info="Ведёт «Проводник»"
		if missed:
			info="Пропусков  %d   ·   с № %03d"%[data["pass"],data.missed+1]
			if data.state=="pass" and not data.geared and not auto:
				info="С остатком  %d   ·   "%data["pass"]+labels.label("jump")+"  медленно"
		if data.geared and data.state=="ready":info="Включён малый ход"
		if equipped and not data.state=="full":
			info="Подведите головку к рейке"
			if absf(data.speed)>comb.limit+1.2:info="Снижайте скорость"
			elif comb.linked:info="Подача   ·   "+("С паром" if comb.steam else "По рейке") if absf(data.speed)>.1 else "Дайте газ"
			if comb.ahead>.0 and absf(data.speed)<=comb.limit+1.2:info="Подводите машину к рейке"
			if comb.retake>=0:
				info="Остался лёд  ·  № %03d"%(comb.retake+1)
				if comb.feedback>.0:info=("Быстро  ·  " if comb.fast else "Мимо  ·  ")+"Пропуск № %03d"%(comb.retake+1)
		if steaming and data.state!="full":
			info="Кожух   ·   "+RouteBook.mass(hot.kg)+" снято" if absf(data.speed)>.1 else "Дайте газ"
			if hot.skipped>=0:info="Пропуск   ·   № %03d"%(hot.skipped+1)
		var hold:=CabChapter.waiting(host.run.d,data.index)
		if hold:
			ice="Кабель под током"
			info=_dispatch_key(labels)
			tint=Road.AMBER
		txt(x+15.,y+130.,ice,16,Road.AMBER if hold else (Road.LIGHT if clean else Road.PAPER),heavy,w-29.)
		if hold or show or clean or missed or equipped or steaming or data.state in ["pass","full","stop"]:
			txt(x+15.,y+156.,info,15,Road.AMBER if missed or equipped and comb.retake>=0 else tint,heavy,w-28.)
	if auto or end:return
	var signal_box:Dictionary=host.comb.selector.info
	var preview:Dictionary=host.comb.sign_ahead()
	var pair:Dictionary=host.tandem.info
	if not pair.is_empty() and (pair.working or show and not equipped and not steaming):
		_pair_meter(pair,x,y-104.,w,labels,host.tandem.down,absf(host.speed))
	elif not comb.is_empty() and (equipped or show and comb.left>0):
		_guide(comb,x,y-126.,w,labels,host.run)
	elif not hot.is_empty():
		if steaming or show:_pressure_profile(hot,x,y-129.,w,labels)
		else:_pressure_meter(hot,x,y-76.,w,labels)
	elif not signal_box.is_empty() and (show or signal_box.state=="push"):
		_lever(signal_box,host.game.player.camera,x,y-99.,w,labels)
	elif show and not preview.is_empty():
		_passage(preview,x,y-99.,w,labels,data.speed)
	elif tracking:token(x,y-37.,labels.label("map"),"Проводник")

func _pair_meter(p:Dictionary,x:float,y:float,w:float,labels,held:bool,speed:float)->void:
	panel(x,y,w,97.,Color("#15161af5"),12,Color("#dce4ef29"))
	var on:bool=p.inside or p.working
	var overspeed:bool=on and speed>p.limit
	var recap:bool=p.flashing and p.previous>=0 and p.previous!=p.base and not on
	var tint:=Road.LIGHT if on and not overspeed else Road.AMBER
	var name_tag:="Скоба   %03d + %03d"%[p.base+1,p.base+2]
	var early:bool=p.get("lead",.0)>.0 and not p.working
	var distance:float=p.distance
	var label:="В зоне" if p.inside else ("%.1f м"%absf(distance)).replace(".",",")
	if early and p.inside:label="Пуск"
	if p.live:label="Под током"
	elif p.working:label="Ход %d / 5"%p.step
	elif overspeed:label="Быстро"
	elif p.full:label="Кузов полон"
	elif p.flashing and p.left>=1. and p.right>=1.:label="Чисто"
	txt(x+15.,y+26.,name_tag,16,Road.PAPER,heavy,164.)
	right(x+180.,y+26.,w-194.,label,16,tint,heavy)
	var center_pos:=x+.5*w
	var mid:=y+47.
	var scale_x:float=(.5*w-17.)/42.
	draw_line(Vector2(x+16.,mid),Vector2(x+w-16.,mid),Road.LINE,4.)
	var extent:float=p.width*scale_x
	slab(Rect2(center_pos-extent,mid-6.,2.*extent,12.),Color(tint,.41),3)
	if early and not p.live and not p.full:
		var advance:float=p.lead*scale_x
		for side in [-1,1]:
			var edge:float=center_pos+side*extent
			slab(Rect2(edge-(advance if side>0 else .0),mid-6.,advance,12.),Color("#8fe3ffab"),3)
	for j in range(-4,5):
		var spot:=Vector2(center_pos+scale_x*10.*j,mid)
		draw_line(spot-Vector2(0,4),spot+Vector2(0,4),Road.SUB,1.)
	var offset:float=clampf(distance*scale_x,-.5*w+16.,.5*w-16.)
	if p.working:offset=p.step*20.
	for sign_i in [-1,1]:
		var pin:=Vector2(center_pos+sign_i*offset,mid)
		draw_circle(pin,7.,Road.INK)
		draw_circle(pin,5.,tint if sign_i>0 else Road.PAPER)
	var hint:String=labels.label("primary")+" + "+labels.label("secondary")+"    Вместе у метки"
	if early:hint=labels.label("primary")+" + "+labels.label("secondary")+"    У края полосы"
	if p.live:hint=labels.label("dispatch")+"    Нужна обратная линия"
	elif p.full:hint=labels.label("transfer")+"    Сдайте лёд"
	elif overspeed:hint=labels.label("jump")+"    Малый ход   ·   Рукав натянут" if p.working else labels.label("jump")+"    Снизьте до %d км/ч"%floori(p.limit*3.6)
	elif p.working:hint="Подача в оба вагона"
	elif recap:
		var cleared:bool=p.finished
		hint="%03d + %03d   ·   "%[p.previous+1,p.previous+2]+("Чисто" if cleared else "Пропуск")
		tint=Road.LIGHT if cleared else Road.AMBER
	elif p.flashing and p.message!="" and p.previous==p.base and not p.inside:hint=p.message
	elif speed>p.limit and distance>p.width:hint="Снизьте до %d км/ч"%floori(p.limit*3.6)
	elif p.inside and held:hint="Отпустите и нажмите снова"
	elif p.inside:hint=labels.label("primary")+" + "+labels.label("secondary")+"    Нажмите вместе"
	elif distance<.0:hint="Сдайте назад до муфты"
	txt(x+15.,y+82.,hint,16,tint,heavy,w-30.)

func _wagons(n:int)->String:
	if n%10==1 and n%100!=11:return "%d вагон"%n
	if n%10 in [2,3,4] and n%100 not in [12,13,14]:return "%d вагона"%n
	return "%d вагонов"%n

func _driver_prompt(x:float,y:float,w:float,title_line:String,end_label:String,what:String,action:String,tint:Color)->void:
	panel(x,y,w,90.,Color("#15161af5"),12,Color("#dce4ef29"))
	panel(x+14.,y+13.,5.,14.,tint,2)
	txt(x+28.,y+25.,title_line,17,Road.PAPER,heavy,w-145.)
	right(x+w-116.,y+24.,101.,end_label,15,tint,heavy)
	txt(x+15.,y+50.,what,15,Road.SILVER,heavy,w-30.)
	txt(x+15.,y+74.,action,16,tint,heavy,w-30.)

# При выключенных подсказках оставляем только компактный индикатор
# местного оборудования на панели. Активный манометр нужен водителю.
func _pressure_meter(c:Dictionary,x:float,y:float,w:float,labels)->void:
	panel(x,y,w,67.,Color("#15161af5"),12,Color("#dce4ef29"))
	var tone:=Road.AMBER if c.locked else Color("#7ad7db")
	txt(x+15.,y+26.,"Паровой кожух",16,Road.PAPER,heavy,w-133.)
	var span:="до № %03d"%(c.last+1)
	if c.entry>1.:span="через %d м"%ceili(c.entry)
	right(x+w-120.,y+26.,105.,span,15,tone,heavy)
	var legend:String=labels.label("jump")+" + "+labels.label("secondary")+"    ·    "+_wagons(c.count)
	if c.locked:legend=_dispatch_key(labels)
	elif c.next<0:legend="Остался лёд у № %03d"%(c.skipped+1)
	elif not c.facing:legend="Посмотрите вдоль пути"
	txt(x+15.,y+51.,legend,16,tone,heavy,w-30.)

func _pressure_profile(c:Dictionary,x:float,y:float,w:float,labels)->void:
	var snow:=Color("#7ad7db")
	var hill:=Color("#ffb76a")
	var color:Color=hill if c.ask else snow
	var right_text:="до № %03d"%(c.last+1)
	if c.entry>1.:right_text="через %d м"%ceili(c.entry)
	if c.locked:
		_driver_prompt(x,y+30.,w,"Паровой кожух",right_text,"Участок под током",_dispatch_key(labels),Road.AMBER)
		return
	var key:String=labels.label("sprint")
	var title:="Паровой кожух"
	var line:="Без остановок   ·   "+_wagons(c.count)
	var action:String=labels.label("jump")+" + "+labels.label("secondary")+"    Подать пар"
	if not c.facing:action="Посмотрите вдоль пути"
	if c.engaged:
		line="Глубокий рез" if c.slow else "Широкая струя"
		line+="   ·   до %d км/ч"%roundi(c.limit*3.6)
		if c.ask:
			if not c.slow:action=key+"   Усилить напор"
			elif c.pressure<.61:action="Растёт давление…"
			else:action="Держите "+key+"   ·   Плотный лёд"
		elif c.slow:action="Отпустите "+key+"   ·   Разгон"
		elif c.first_heavy>=0:action="Нанос через %d м   ·   Готовьте "%ceili(c.thick)+key
		else:action="Тонкая корка   ·   Держите ход"
		if c.entry>.0:line="Подход   ·   "+line
	if c.full:
		color=Road.AMBER
		line="Кузов полон"
		action=labels.label("transfer")+"    Разгрузите машину"
	elif c.skipped>=0:
		color=Road.AMBER
		line="Остался лёд   ·   № %03d"%(c.skipped+1)
		if c.next<0:action="Вернитесь с зажатым "+key
	panel(x,y,w,120.,Color("#15161af5"),12,Color("#dce4ef29"))
	panel(x+14.,y+13.,5.,14.,color,2)
	txt(x+28.,y+25.,title,17,Road.PAPER,heavy,w-145.)
	right(x+w-116.,y+24.,101.,right_text,15,color,heavy)
	txt(x+15.,y+49.,line,15,Road.SILVER,heavy,w-30.)
	var stride:float=(w-30.)/c.bars.size()
	for n in c.bars.size():
		var coating:float=c.bars[n]
		var bar_height:=3. if coating<.0 else 4.+coating*6.86
		var shade:=Road.LINE if coating<.0 else (hill if coating>=SteamHood.THICK else snow)
		panel(x+15.+n*stride,y+82.-bar_height,stride-2.,bar_height,shade,2)
	if c.car>=0:
		var step:float=absi(c.car-c.start)+c.fraction
		var at:=x+15.+step*stride
		for width in [4.5,2.4]:
			draw_line(Vector2(at,y+56.),Vector2(at,y+84.),Road.INK if width>3. else Road.PAPER,width,true)
		draw_colored_polygon(PackedVector2Array([Vector2(at-4.,y+53.),Vector2(at+4.,y+53.),Vector2(at,y+58.)]),Road.PAPER)
	txt(x+15.,y+106.,action,16,color,heavy,w-30.)

func _dispatch_key(labels)->String:
	return labels.label("dispatch")+"    Связь с бригадой"

func _passage(c:Dictionary,x:float,y:float,w:float,labels,speed:float)->void:
	if c.locked:
		_driver_prompt(x,y,w,"Гребёнка","через %d м"%ceili(c.distance),"Участок под током",_dispatch_key(labels),Road.AMBER)
		return
	var brake:bool=c.distance<c.brake+absf(speed)*.63+5.
	var chord:String=labels.label("jump")+" + "+labels.label("secondary")
	var instruction:=chord+"    Выпустить гребёнку" if c.ready else "Посмотрите вдоль рейки"
	if brake:instruction=chord+"    Сбавить ход" if c.ready else labels.label("jump")+"   Сбавить ход"
	_driver_prompt(x,y,w,"Гребёнка","через %d м"%ceili(c.distance),_wagons(c.count)+" без остановок",instruction,Road.AMBER if brake else Road.LIGHT)

func _lever(c:Dictionary,cam:Camera3D,x:float,y:float,w:float,labels)->void:
	var tint:=Road.LIGHT if c.state in ["push","ready"] else Road.AMBER
	var label:="Рама № %03d"%(c.home+1)
	var end_label:="до № %03d"%(c.last+1)
	var drive:String={0:"Пуск",8:"«Эхо»",9:"«Тайфун»"}[c.mode]
	var what:=_wagons(c.count)+" за пуск из кабины"
	var action:="Подведите машину к метке"
	match c.state:
		"approach":
			if not c.near:end_label="%d м"%ceili(absf(c.z))
		"brake":action="Остановитесь у пульта"
		"live":
			what="Участок под током"
			action=_dispatch_key(labels)
		"off":action="Включите приём в кузов"
		"full":action=labels.label("transfer")+"   Разгрузите кузов"
		"empty":
			what="В этом направлении чисто"
			action="Выберите второй рычаг"
		"loading":action="Открывается пульт…"
		"ice":action=labels.label("primary")+"   Снимите лёд с рычага" if c.focused else "Наведитесь на метку во льду"
		"aim":action="Наведитесь на рукоятку"
		"stop":action="Остановитесь для пуска"
		"blocked":action="Освободите путь для штока"
		"release":action="Отпустите кнопку и повторите"
		"ready","push":
			what=drive+"   ·   "+_wagons(c.count)+" за пуск"
			action=labels.label("jump")+" + "+labels.label("secondary")+"    Удержать рычаг" if c.state=="ready" else "Удерживайте до щелчка"
	if c.waits and c.count>0:end_label="До границы"
	_driver_prompt(x,y,w,label,end_label,what,action,tint)
	if c.state not in ["off","full","live"]:
		_target_ring(c,cam,tint)

func _target_ring(c:Dictionary,cam:Camera3D,tint:Color)->void:
	# Положение реальной рукоятки остаётся в координатах камеры при любом размере прибора.
	draw_set_transform(Vector2.ZERO)
	var v:Vector3=cam.to_local(c.point)
	var local:=Vector2(signf(v.x),.0)
	var pos:=Vector2.ZERO
	if v.z<-.01:
		pos=cam.unproject_position(c.point)
		local=pos-center
	var clip:=Rect2(Vector2(51.,164.),size-Vector2(102.,304.))
	if v.z>=-.01 or not clip.has_point(pos):
		if c.near:
			var side:=1. if local.x>=.0 else -1.
			var at:=center+Vector2((center.x-46.)*side,.0)
			draw_circle(at,16.,Road.INK,true,-1.,true)
			arrow(at,.0 if side>.0 else PI,tint)
		return
	if c.near and c.state!="push":
		var reverse:Vector3=Plate.plate(c.home,-c.direction)
		if cam.is_position_in_frustum(reverse):
			var other:=cam.unproject_position(reverse)
			if other.distance_to(pos)>38. and other.distance_to(center)>19. and clip.has_point(other):
				draw_arc(other,9.,.0,TAU,24,Road.INK,5.,true)
				draw_arc(other,9.,.0,TAU,24,Road.SILVER,2.,true)
	var radius:=clampf(175./maxf(1.,c.distance),12.,27.)
	if c.focused:radius=maxf(20.,radius)
	for j in 4:
		var start:=PI*.5*j+.29
		draw_arc(pos,radius,start,start+.99,13,Road.INK,5.,true)
		draw_arc(pos,radius,start,start+.99,13,tint,2.2,true)
	if c.progress>.001:
		draw_arc(pos,radius+6.,.0,TAU,48,Road.INK,5.,true)
		draw_arc(pos,radius+6.,-PI*.5,-PI*.5+TAU*c.progress,48,tint,3.,true)

func _guide(c:Dictionary,x:float,y:float,w:float,labels,run)->void:
	if c.locked:
		_driver_prompt(x,y+27.,w,"Гребёнка","до № %03d"%(c.last+1),"Участок под током",_dispatch_key(labels),Road.AMBER)
		return
	panel(x,y,w,117.,Color("#15161af5"),12,Color("#dce4ef29"))
	var tint:=Road.LIGHT if c.linked or not c.held else Road.AMBER
	if c.held and c.feedback>.0:tint=Road.WARN
	var title_line:="Гребёнка   ·   № %03d"%(c.car+1) if c.car>=0 and c.held else "Гребёнка"
	txt(x+15.,y+24.,title_line,16,Road.PAPER,heavy,w-131.)
	var distance:="до № %03d"%(c.last+1)
	right(x+w-108.,y+24.,93.,distance,15,tint,heavy)
	if c.held and c.car>=0:
		for j in 5:
			var q:int=j if c.first<c.last else 4-j
			var tone:=Road.LIGHT if (c.marks&(1<<q))!=0 else (Road.AMBER if (c.missed&(1<<q))!=0 else Road.LINE)
			panel(x+15.+j*23.,y+36.,19.,8.,tone,2)
		right(x+131.,y+46.,w-146.,RouteBook.mass(c.kg)+" снято",15,Road.PAPER,heavy)
	else:
		var result:="Без остановок   ·   "+_wagons(c.count)
		if c.count==0:result="По ходу чисто"
		if c.retake>=0:result="Остался лёд у № %03d"%(c.retake+1)
		txt(x+15.,y+46.,result,15,Road.SILVER,heavy,w-30.)
	var origin:=x+w*.5
	var scale_m:=(w-39.)/4.5
	var low:=x+17.
	var high:=x+w-17.
	# Все отсчёты показаны в направлении поворота руля. Узкий
	# светлый штрих — сама машина, наклонная метка — линия через 16 м.
	var pin:=clampf(origin+(c.x-8.5)*c.delta*scale_m,low,high)
	var guide:float=origin+(c.track-8.5)*c.delta*scale_m
	var next:float=clampf(origin+(c.lead-8.5)*c.delta*scale_m,low,high)
	var left:=maxf(guide-c.width*scale_m,low)
	var end:=minf(guide+c.width*scale_m,high)
	panel(low,y+61.,high-low,13.,Road.LINE,4)
	panel(left,y+61.,end-left,13.,Color(tint,.51 if c.pulse<.09 else .91),3)
	draw_line(Vector2(guide,y+63.),Vector2(next,y+55.),tint,2.,true)
	draw_circle(Vector2(next,y+55.),2.5,tint,true,-1.,true)
	panel(pin-3.5,y+56.,7.,23.,Road.INK,3)
	panel(pin-2.,y+56.,4.,23.,Road.PAPER,2)
	var hint:String=labels.label("jump")+" + "+labels.label("secondary")+"     По рейке"
	if c.held:
		if c.ahead>.0 and absf(c.aim)<=.49:
			hint="До зацепления   ·   %d м"%ceili(c.ahead)
		elif absf(c.aim)>.49:
			hint=labels.label("east")+"    Правее" if c.aim>.0 else labels.label("west")+"    Левее"
		elif c.metres>0 and c.metres<=32:
			hint=("Изгиб вправо" if c.turn>.0 else "Изгиб влево")+"   ·   %d м"%c.metres
		elif run.enabled("heat_reserve") and not c.steam:
			hint=labels.label("sprint")+"    Расширить паром"
		else:hint="Держите метку в полосе"
	txt(x+15.,y+101.,hint,15,Road.PAPER,heavy,w-31.)
