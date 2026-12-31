extends "res://ui/scope.gd"
## Прибор комбайна. Десять участков по 2 м идут в сторону локомотива.
## Мятный штрих означает отсутствие поверхности. Вертикальная метка —
## положение рабочего места. Взвешивание отдельно от профиля.
const RouteBook=preload("res://core/catalog.gd")
const SPOTS=["Крыша","Ближний","Дальний"]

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
		var next:String="Ключ в кабине № 500" if not host.run.d.won else "Состав свободен"
		if not host.run.d.won and not host.run.d.chapter.answer:next=labels.label("worklog")+"   Дело Ильи"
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
		txt(x+15.,y+130.,ice,16,Road.LIGHT if clean else Road.PAPER,heavy,w-29.)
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
			if comb.feedback>.0:info="Пропуск   ·   Проверьте полосы"
		var hold:bool=data.index==499 and host.run.d.chapter.crew_hold
		if hold:
			info="У ограждения   ·   "+labels.label("worklog")+"   Дело Ильи"
			tint=Road.AMBER
		if hold or show or clean or missed or equipped or data.state in ["pass","full","stop"]:
			txt(x+15.,y+156.,info,15,Road.AMBER if missed else tint,heavy,w-28.)
	if not comb.is_empty() and not auto and not end and (show or equipped):
		_guide(comb,x,y-94.,w,labels,host.run)
	elif tracking:token(x,y-37.,labels.label("map"),"Проводник")

func _guide(c:Dictionary,x:float,y:float,w:float,labels,run)->void:
	panel(x,y,w,85.,Color("#15161af5"),12,Color("#dce4ef29"))
	var tint:=Road.LIGHT if c.linked else Road.AMBER
	if c.held and c.feedback>.0:tint=Road.WARN
	var title_line:="Гребёнка   ·   до № %03d"%(c.last+1)
	txt(x+15.,y+23.,title_line,16,tint,heavy,w-32.)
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
	panel(low,y+34.,high-low,13.,Road.LINE,4)
	panel(left,y+34.,end-left,13.,Color(tint,.51 if c.pulse<.09 else .91),3)
	draw_line(Vector2(guide,y+36.),Vector2(next,y+28.),tint,2.,true)
	draw_circle(Vector2(next,y+28.),2.5,tint,true,-1.,true)
	panel(pin-3.5,y+29.,7.,23.,Road.INK,3)
	panel(pin-2.,y+29.,4.,23.,Road.PAPER,2)
	var hint:String=labels.label("jump")+" + "+labels.label("secondary")+"     По рейке"
	if c.held:
		if absf(c.aim)>.49:
			hint=labels.label("east")+"    Правее" if c.aim>.0 else labels.label("west")+"    Левее"
		elif run.enabled("heat_reserve") and not c.steam:
			hint=labels.label("sprint")+"    Расширить паром"
		else:hint="Держите метку в полосе"
	txt(x+15.,y+72.,hint,15,Road.PAPER,heavy,w-31.)

