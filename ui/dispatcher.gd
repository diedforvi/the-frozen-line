extends RefCounted
## Пульт связи. Левое поле предназначено для самой работы, справа
## реплики текущего сеанса и действие с предметом. В мир выходят только
## короткий вызов и местная подсветка реально задетой точки.
const Ch=preload("res://core/chapter.gd")
const Power=preload("res://core/power.gd")
const Jobs=preload("res://core/work_orders.gd")
const R=Ch.RouteLine
const W=Ch.LineWork
const T=preload("res://story/line_text.gd")
const C=preload("res://core/catalog.gd")
const Paper=preload("res://ui/line_samples.gd")
const Paths=preload("res://ui/line_paths.gd")
const Road=preload("res://ui/ink.gd").Road
const MILK=Color("#eee6d0")
const RUST=Color("#9a402b")
const WALL=Color("#101e1c")
var picture:=Paper.new()

# Если добытчик уже ушёл за следующим грузом, покажем, как сократить
# обратный путь. Напряжение у сцепки и выбранный наряд всегда важнее.
static func invite(d:Dictionary,i:int)->bool:
	return i>0 and not d.won and not d.chapter.panel and d.chapter.pinned and d.chapter.return_to<0 \
		and d.assignment<0 and (d.tools.size()>1 or d.trips>0 or d.chapter.ribbon \
		or d.cars.get(0,{}).get("open",false) or d.progress.get(0,.0)>=1.)

func hud(u,q)->bool:
	if not q.game:return false
	var d:Dictionary=q.data()
	var v:Dictionary=d.chapter
	var a:Dictionary=v.line
	var i:=C.index_at(q.game.player.position.z)
	var n:=R.step(d)
	if q.game.placement>=0 or v.reaction>0. or d.won:return false
	if not q.game.chapter.channel.caption.is_empty():return false
	var site:bool=i in R.OBJECTS and not a.pieces.has(i)
	var held:bool=R.waiting(d,i)
	var wanted:bool=q.line_needed()
	var direct:bool=i==q.destination()
	var called:bool=q.ping>0.
	var aids:bool=d.objective and u.prefs.opts.hints
	var here:bool=q.present() and (i==a.at or i==v.return_to)
	if not aids and not held:return false
	# В комбайне предупреждение уже находится рядом с полосами льда.
	if held and d.riding>=3:return true
	if d.assignment>=0 and Jobs.order(i)==d.assignment and not Jobs.has_site(d,i) and not held:return true
	# У щитка, телефонов и катушек сохраняем местное наведение.
	if n<3 and direct and d.riding<0 and (v.pinned or i in [0,31,99]) and not held:return false
	var offer:bool=n==0 and not held and not called and not site and invite(d,i) and q.highest_wait()<0
	if i<3 and q.game.player.position.x>10.9:offer=false
	if n<3 and not called and not wanted and not here and not site and not offer:return false
	if i==0 and q.game.player.position.x>10.9 and not here and not wanted:return false
	if n>=3 and not called and not wanted and not here and not site and d.assignment>=0:return false
	var note:=""
	var action:String=u.prefs.label("dispatch")+"    Связь"
	var tint:=Road.AMBER
	if n==R.LAST:
		if d.cleared==500 and a.doors:return false
		if not a.doors and q.gate_power():
			note="Оба привода готовы"
			action=u.prefs.label("dispatch")+"    Ворота"
		elif d.cleared<500 and not called and not here:return false
		else:note="Головная кабина № 500"
	elif offer:
		note="Щиток № 001   ·   Путь до № %03d"%R.END[1]
		action=u.prefs.label("dispatch")+"    Туда и обратно"
	elif held or (wanted and not direct):
		note="Кабель под током" if held else ("Секция до № %03d"%R.END[n])
		if n>=3 and R.ready(d):note=R.TITLES[n]
		action=u.prefs.label("dispatch")+"    "+("К бригаде" if n<3 else "Путевая связь")
	elif here and not direct:
		note="Осмотр закончен" if n>0 else "Бригада на линии"
		action=u.prefs.label("dispatch")+"    Назад к № %03d"%(v.return_to+1)
	elif called:note=q.notice
	elif n>=3 and R.ready(d):
		note=R.TITLES[n]
		tint=Road.LIGHT
	elif n>=3:note=R.title(d)
	else:note=Ch.objective(d)
	if site and d.riding<0 and (i in R.PARTS[n] or i==249 or q.game.player.position.distance_to(R.at(i))<7.5):
		if q.game.route.fields.has(i):
			var p:=R.obstruction(i,q.game.route.fields[i])
			if p!=Vector3.ZERO and q.game.player.position.x>1.55:
				u._wire_aim(p,R.OBJECTS[i])
				note="Лёд у прибора № %03d"%(i+1)
	if note=="":return false
	var w:=clampf(78.+u.length(note,16,u.heavy)+u.length(action,16,u.heavy),250.,493.)
	var x:float=u.size.x-w-28.
	var y:float=u.goal_y
	u.panel(x,y,w,40.,Color("#16171af9"),9)
	var t:float=u.clock if u.prefs.opts.motion else 0.
	for j in 4:
		var h:=5.+(j%3)*3.+(3.*sin(j+t*8.) if called else 0.)
		u.draw_line(Vector2(x+15.+4*j,y+20.-h*.5),Vector2(x+15.+4*j,y+20.+h*.5),tint,2.,true)
	var tagw:float=u.length(action,16,u.heavy)+4.
	u.txt(x+40.,y+26.,note,16,Road.PAPER,u.heavy,w-tagw-68.)
	u.right(x+w-tagw-16.,y+26.,tagw,action,16,tint,u.heavy)
	return true

func draw(u,q)->void:
	if q.projector.active() and q.kind() in ["motion","rewind","thanks"]:
		preload("res://ui/line_titles.gd").show(u,q)
		return
	var x:float=u.center.x-660.
	var y:float=u.center.y-400.
	var a:Dictionary=q.state()
	var d:Dictionary=q.data()
	var n:=R.step(d)
	u.panel(0,0,u.size.x,u.size.y,u.DARK,0)
	# Штампы и шкала телеграфного стола. Крупные поля не перекрывают улики.
	for j in range(0,ceili(u.size.x),28):
		u.draw_line(Vector2(j,0),Vector2(j,u.size.y),Color("#18302b56"))
	for j in range(0,ceili(u.size.y),28):u.rule(0,j,u.size.x,Color("#18302b56"))
	u.panel(x-24,y-12,1368.,824.,WALL,20,u.LINE)
	u.emblem(Vector2(x+31.,y+34.),22.,u.BRASS)
	u.txt(x+71.,y+41.,"ПУТЕВАЯ СВЯЗЬ",21,u.PAPER,u.title)
	var district:String=C.NAMES[C.zone(C.index_at(q.game.player.position.z))].to_upper()
	u.txt(x+332.,y+40.,"УЧАСТОК «"+district+"»",15,u.SUB,u.heavy,255.)
	if q.mode not in ["last","replay","call"]:u.btn(x+600.,y+11.,142.,45.,"Сводка","line_call",null,"",17)
	if q.replaying:u.pill(x+754.,y+20.,"ПОВТОР",u.AMBER)
	elif q.mode=="last":u.pill(x+754.,y+20.,"ПОСЛЕДНЯЯ ПЛЁНКА",u.AMBER)
	elif n>=4 and q.mode!="route":u.btn(x+753.,y+11.,202.,45.,"Лёд за спиной","line_route",null,"",17)
	else:u.pill(x+760.,y+20.,"№ %03d    —    %03d"%[1,R.limit(d)])
	if q.mode not in ["last","replay","archive"]:
		u.btn(x+969.,y+11.,177.,45.,"Материалы","line_archive",null,"",17)
	if q.mode=="last":
		u.btn(x+948.,y+11.,198.,45.,"Пропустить эпизод","line_skip_ending",null,"quiet",16)
	var exit_label:String="К записям" if q.replaying else u.prefs.label("dispatch")+"    Закрыть"
	u.btn(x+1159.,y+11.,158.,45.,exit_label,"line_close",null,"",17)
	u.rule(x+3.,y+73.,1314.,u.LINE)
	if q.active_board():
		_stage(u,q,x,y+92.)
		return
	if q.mode=="route":
		Paths.draw(u,q,x,y+92.)
		return
	if q.mode in ["archive","record"]:
		_library(u,q,x,y+92.)
		return
	if q.mode in ["gates","rescued"]:
		_gates(u,q,x,y+92.)
		return
	if q.mode=="sample" and a.pieces.has(a.get("sample",-1)):
		_card(u,q,x,y+92.,a)
	else:_sheet(u,q,x,y+92.,a,d,n)
	_service(u,q,x+851.,y+92.,n,a,d)

func _card(u,q,x:float,y:float,a:Dictionary)->void:
	var i:int=a.sample
	var collection:=R.OBJECTS.keys().filter(func(p):return a.pieces.has(p))
	var which:int=collection.find(i)
	u.panel(x,y,828.,681.,u.PANEL,13)
	picture.sample(u,q,x+16.,y+17.,i)
	u.txt(x+28.,y+583.,"НАХОДКИ    /    %02d ИЗ %02d"%[which+1,collection.size()],16,u.BRASS,u.heavy)
	u.right(x+395.,y+583.,409.,"Сохранено в материалах",16,u.SUB,u.heavy)
	if which>0:
		u.btn(x+22.,y+606.,246.,53.,"‹    № %03d"%(collection[which-1]+1),"line_sample",collection[which-1],"",18)
	if which+1<collection.size():
		u.btn(x+560.,y+606.,246.,53.,"№ %03d    ›"%(collection[which+1]+1),"line_sample",collection[which+1],"",18)
	u.btn(x+282.,y+606.,264.,53.,"К путевому листу","line_call",null,"",17)

func _sheet(u,q,x:float,y:float,a:Dictionary,d:Dictionary,n:int)->void:
	var proof:bool=q.mode=="result"
	var end:bool=n==R.LAST
	var section:int=q.filed if proof else n
	u._paper(x,y,828.,681.,false)
	u.txt(x+38.,y+53.,"УЧАСТОК    /    ПУТЕВОЙ ЛИСТ",16,u.PATINA,u.heavy)
	u.right(x+376.,y+53.,410.,"РАСЧИЩЕНО    %03d   /   500"%d.cleared,16,u.PATINA,u.heavy)
	u.rule(x+37.,y+73.,749.,Color(u.PATINA,.45))
	var heading:String=R.TITLES[section] if proof else ("Состав к отправке" if end else R.TITLES[n])
	u.txt(x+37.,y+130.,heading,31,u.INK,u.title,744.)
	if proof:
		u.lines(x+40.,y+173.,T.PAGES[section],738.,21,u.INK,31.)
	else:
		u.lines(x+40.,y+173.,T.way(d,n),738.,21,u.INK,31.)
	var gy:=y+290.
	var inherited:bool=d.cleared>R.limit(d)
	var strip:="СВЯЗЬ ВОССТАНОВЛЕНА ДО № %03d" if inherited else "МОЖНО ДОЧИСТИТЬ ДО № %03d"
	u.txt(x+40.,gy,strip%R.limit(d),16,u.PATINA,u.heavy)
	var scale:=733./500.
	var at:=x+48.
	for i in R.END.size():
		var from_place:int=R.END[i-1] if i>0 else 0
		var to_place:int=R.END[i]
		var col:Color=Color("#326049") if i<=n or d.won else Color("#bcac94")
		var place:float=at+from_place*scale
		var width:float=(to_place-from_place)*scale
		u.rule(place,gy+49.,width,col)
		for j in maxi(1,int(width/8.)):
			u.draw_line(Vector2(place+j*8,gy+45.),Vector2(place+j*8,gy+64.),col,1.5)
		u.draw_line(Vector2(place,gy+60.),Vector2(place+width,gy+60.),col,2.)
		if i==n:
			u.draw_circle(Vector2(at+to_place*scale,gy+55.),10.,RUST)
			u.draw_circle(Vector2(at+to_place*scale,gy+55.),4.,MILK)
	for i in [1,100,200,300,400,500]:
		u.middle(at+i*scale-24,gy+94,48,"%03d"%i,15,u.PATINA,u.heavy)
	var tip:String=""
	if n==R.LAST:tip="Кабель свободен по всей длине состава."
	elif inherited:tip="Расчищенные вагоны остались свободны. Бригада сохранила находки с вашего участка. Под напряжением только лёд, который ещё на месте."
	elif proof:tip="Красные огни погасли. Можно снять оставшийся у сцепок лёд. Машины на задании продолжат работу."
	else:tip="За № %03d под током узкая полоса у передней сцепки. Борт, двери и крыша доступны. Лёд можно сдавать как обычно."%R.limit(d)
	u.lines(x+40.,y+438.,tip,740.,19,u.INK,27.,u.heavy)
	u.rule(x+40.,y+508.,745.,Color(u.PATINA,.4))
	if proof:
		u.txt(x+40.,y+547.,"ДАЛЬШЕ ПО ЛИНИИ",16,u.PATINA,u.heavy)
		u.lines(x+40.,y+587.,T.way(d,n),742.,19,u.INK,27.)
	elif n>=3 and n<10:
		for j in R.PARTS[n].size():
			var i:int=R.PARTS[n][j]
			var got:bool=a.pieces.has(i)
			var col:Color=u.PATINA if got else RUST
			u.icon("ok" if got else "pin",Vector2(x+58.,y+552.+j*52.),col)
			u.txt(x+91.,y+560.+j*52.,"№ %03d   ·   "%(i+1)+R.OBJECTS[i],19,u.INK,u.heavy,430.)
			if got:
				u.btn(x+530.,y+532.+j*52.,253.,40.,"От бригады   ·   Осмотреть" if a.pieces[i] else "Осмотреть","line_sample",i,"",16)
			else:u.right(x+505.,y+560.+j*52.,280.,"Подо льдом",17,col,u.heavy)
	else:
		u.txt(x+40.,y+552.,"СВЯЗЬ С БРИГАДОЙ",16,u.PATINA,u.heavy)
		var text:="Если на месте уже работают, можно выехать к ним и вернуться в кабину. Машина с грузом останется на стоянке."
		if q.present():text="Ваш участок у № %03d. После осмотра снова вызовите связь клавишей %s и выберите возврат."%[d.chapter.return_to+1,u.prefs.label("dispatch")]
		elif n==0 and C.index_at(q.game.player.position.z)>0:
			var home:=C.index_at(q.game.player.position.z)+1
			var self_return:="в кабину" if d.riding>=0 else "к работе"
			text="Машина с грузом останется на месте. " if d.riding>=0 else "Рюкзак поедет с вами. "
			text+="Чтобы вернуться %s у № %03d, снова нажмите %s и выберите возврат."%[self_return,home,u.prefs.label("dispatch")]
		elif end:text="Первое положение ключа открывает ворота. Второе, после переклички и проверки габарита, даёт ход."
		u.lines(x+40.,y+593.,text,738.,19,u.INK,26.)

func _service(u,q,x:float,y:float,n:int,a:Dictionary,d:Dictionary)->void:
	u.panel(x,y,469.,681.,u.PANEL,13)
	u.txt(x+26.,y+49.,"БРИГАДА    /    НА СВЯЗИ",15,u.BRASS,u.heavy)
	var i:int=q.destination()
	var ready:bool=n>=3 and R.ready(d)
	var park:bool=q.present()
	var bench:int=q.inside_job()
	var local:bool=bench>=0 and d.assignment>=0 and q.mode=="call"
	var txt:String="Работа на месте"
	if local:txt=Jobs.TASKS[d.assignment].name
	elif q.mode=="result":txt="Можем идти дальше"
	elif ready:txt="Пришли материалы"
	elif park:txt="Место встречи"
	elif n==10 and d.cleared==500:txt="Перекличка"
	elif q.highest_wait()>=0:txt="Тимур на проводе"
	elif n==0 and q.mode=="call" and not park:txt="Вера   ·   Иней"
	if q.mode=="sample" and not ready and not park:txt="Дальше по линии"
	u.txt(x+26.,y+96.,txt,25,u.PAPER,u.title,416.)
	var line:="Достаточно снять лёд у прибора. Работу можно поручить технике."
	if n<3:line="Здесь понадобится сам Илья. Вера передаст всё, что уже нашла бригада."
	if n==0 and q.mode=="call" and not park:
		if Power.on(d,0):line="Илья, в почтовом светло, а у меня в трубке тишина. Заглянешь под крышку щитка?"
		elif q.game.logistics.port_station(0).is_empty():line="Илья, у меня лампочка не горит. Глянешь щиток в почтовом? Тогда сниму напряжение со сцепок до № %03d."%R.END[1]
		else:line="Илья, у двери в почтовом есть лоток. Дашь свет — и лёд можно отправлять прямо с порога."
	if n==10:line="Тимур на связи у второго привода. Дорога даст питание и второй ключ."
	if q.mode=="sample" and not ready and n<10:line="Находка в сохранности. Следующий вызов от № %03d. Можно продолжить расчистку."%(i+1)
	if q.mode=="result":line="Теперь можно вернуться к пропускам или продолжить путь со своей стоянки."
	if q.highest_wait()>=0 and q.mode=="call":
		var where:="У № %03d кабель под током. "%(q.highest_wait()+1)
		if n==0:line=where+"Илья, я тут покараулю. Глянь, в почтовом рыжая рукоятка на месте?"
		elif n==1 and i==31:line=where+"Я подожду. А ты послушай, до ресторана звонок доходит?"
		elif ready:line=where+"Материалы уже у тебя. Как разберёшься, дай знать. Я включу следующую секцию."
		elif i>=0:line=where+"Я за ним присмотрю. Ты пока проверь, что у нас у № %03d."%(i+1)
	if q.mode=="result" and q.filed==3:line="У № 129 включили парные скобы. Пропущенные вагоны в разделе «Лёд за спиной». Туда можно послать «Проводника»."
	if q.mode=="result" and q.filed==4:line="У № 244 включились скобы. В салоне у связиста осталась проба привода для второй машины."
	if q.mode=="result" and q.filed==6:line="До тоннеля можно пройти под кожухом. На верстаке резчика осталась вторая головка для «Эха»."
	if q.mode=="result" and q.filed in [7,8]:
		line="Заезжайте под парную скобу на комбайне. Нажмите "+u.prefs.label("primary")+" и "+u.prefs.label("secondary")+" вместе у метки. Освободите два вагона за проход."
	if q.mode=="result" and q.filed==5:
		line=("Почта принимает лёд из кузова у освобождённых приборов от № 236. Клавиша "+u.prefs.label("transfer")+".") if a.first==0 else "У приборов от № 236 на три вагона в обе стороны второй режим глубже снимает лёд с крыш."
	if q.mode=="feed":
		line="Почта принимает лёд из кузова. Прогрев усиливает второй режим на три вагона в обе стороны от вскрытых приборов." if a.side==2 else "У диспетчерской готов второй ввод. Его можно подключить с любого пульта."
	if local:
		match d.assignment:
			2:line="Сверьте метки на стекле в № 110 с рамой в № 127. Атлас покажет особые вагоны и почту."
			3:line="Для машины нужен пробный пуск. Полоска в № 180, пульт в № 203. Установку можно оплатить позже."
			5:line="Загляните в записи резчика в № 285. Его верстак в № 258. Вторая головка достанет до дальнего борта."
	u.lines(x+27.,y+142.,line,408.,19,u.SUB,27.)
	var yy:=y+236.
	# Самый плотный лист — два места работы, кабина, ворота, ввод и наряд.
	# Сохраняем крупные кнопки, когда свободных строк достаточно.
	var spacing:=54. if bench>=0 and park else 66.
	var bh:=minf(54.,spacing-8.)
	if local:
		u.btn(x+24.,yy,421.,bh,"Продолжить наряд   ·   № %03d"%(bench+1),"line_shop",bench,"focus",17)
		yy+=spacing
	if park:
		var text:="В кабину" if q.vehicle()>=0 else "Вернуться"
		u.btn(x+24.,yy,421.,bh,text+"   ·   № %03d"%(d.chapter.return_to+1),"line_back",null,"" if local else "focus")
		yy+=spacing
	if d.won and n==10 and a.old_run and not a.credits and q.mode=="call":
		u.btn(x+24.,yy,421.,bh,"Последняя плёнка","line_last",null,"focus")
		yy+=spacing
	elif ready:
		u.btn(x+24.,yy,421.,bh,"Продолжить" if not a.board.is_empty() or n==7 and not a.rescue.is_empty() else "Разобрать материалы","line_start",null,"" if park or local else "focus")
		yy+=spacing
	elif i>=0:
		var indices:=[i]
		if n==2 and i in [52,65]:indices.append(65 if i==52 else 52)
		elif n>=3:
			for car in R.missing(d):
				if car!=i:indices.append(car)
		for target in indices:
			var button:="К вагону № %03d"%(target+1) if q.known(target) else "Отметить № %03d"%(target+1)
			if n==2 and target in [52,65]:button+="   ·   "+("Обогрев" if target==52 else "Приём льда")
			u.btn(x+24.,yy,421.,bh,button,"line_visit",target,"focus" if not park and not local and i==target else "")
			yy+=spacing
	if (q.has_gate() or a.pieces.has(249) or n>=7) and yy<y+542.:
		u.btn(x+24.,yy,421.,bh,"Управление воротами" if not a.doors else "Ворота открыты","line_gate",null,"")
		yy+=spacing
	if a.first>=0 and a.side!=2 and yy<y+542.:
		u.btn(x+24.,yy,421.,bh,"Подключить "+("прогрев" if a.first==0 else "почту")+"   ·   Заречье","line_other",null,"")
		yy+=spacing
	if n<3 and yy<y+542.:
		u.btn(x+24.,yy,421.,bh,"Перечитать улики","line_log",null,"")
		yy+=spacing
	if not local and bench>=0 and yy<=y+506.:
		var job:Dictionary=Jobs.TASKS[Jobs.order(bench)]
		var fee:String="установка "+C.money(job.price) if job.price else "без оплаты"
		var caption:="Наряд в салоне   ·   № %03d"%(bench+1)
		u.txt(x+29.,yy+26.,job.option+"   ·   "+fee,16,u.BRASS,u.heavy,408.)
		u.btn(x+24.,yy+34.,421.,48.,caption,"line_shop",bench,"",17)
	u.rule(x+24.,y+598.,421.,u.LINE)
	u.txt(x+27.,y+639.,u.prefs.label("save")+"   Сохранить     ·     Мир на паузе",16,u.SUB,u.heavy,402.)
	if q.message!="":u.txt(x+27.,y+663.,q.message,15,u.BRASS,u.heavy,409.)

func _library(u,q,x:float,y:float)->void:
	var d:Dictionary=q.data()
	var a:Dictionary=q.state()
	var n:=R.step(d)
	var entries:=[]
	for i in range(n):entries.append(i)
	if a.call_done and 7 not in entries:entries.append(7)
	if a.credits:entries.append(10)
	var cursor:int=q.review if q.review in entries else entries.back() if entries else -1
	u.panel(x,y,469.,681.,u.PANEL,13)
	u.txt(x+22.,y+40.,"МАТЕРИАЛЫ С ЛИНИИ",16,u.BRASS,u.heavy)
	var yy:=y+60.
	for j in entries:
		u.btn(x+20.,yy,429.,43.,"%02d     %s"%[j+1,R.TITLES[j]],"line_note",j,"selected" if cursor==j else "",17)
		yy+=48.
	if cursor<0:u.lines(x+25.,yy+34.,"Записи появятся после первого включения в почтовом.",407.,18,u.SUB,26.)
	if a.pieces.is_empty():
		u.btn(x+20.,y+607.,429.,50.,"К работе","line_call",null,"focus")
	else:
		var photo:int=a.pieces.keys().back()
		u.btn(x+20.,y+607.,208.,50.,"Находки   ·   %d"%a.pieces.size(),"line_sample",photo,"",17)
		u.btn(x+238.,y+607.,211.,50.,"К работе","line_call",null,"focus",17)
	x+=493.
	u._paper(x,y,827.,681.,false)
	u.txt(x+44.,y+58.,"И. СЕРОВ      /      ПОЛЕВЫЕ ЗАПИСИ",16,u.PATINA,u.heavy)
	u.rule(x+43.,y+82.,737.,Color(u.PATINA,.45))
	var body:String=T.PAGES[cursor] if cursor>=0 else "На старой плёнке Павла — три окна. Я снова у того самого переезда."
	u.txt(x+42.,y+150.,R.TITLES[cursor] if cursor>=0 else "Дело Павла",31,u.INK,u.title,740.)
	yy=u.lines(x+44.,y+212.,body,735.,22,u.INK,33.)
	if cursor==5 and a.first>=0 and a.posts.has(235):
		u.rule(x+44.,yy+25.,737.,Color(u.PATINA,.3))
		if a.done>=7:
			u.txt(x+44.,yy+70.,"ПОД КРЫШКОЙ    /    %d"%[2015+a.posts.find(235)],16,RUST,u.heavy)
			u.lines(x+44.,yy+110.,T.slip(a.first),737.,21,u.PATINA,30.)
		else:
			u.txt(x+44.,yy+70.,"ЛЕНТА ЗАРЕЧЬЯ    /    14 ФЕВРАЛЯ %d"%[2015+a.posts.find(235)],16,RUST,u.heavy)
	if cursor>=3:
		u.btn(x+44.,y+567.,376.,60.,"Открыть запись","line_review",cursor,"",18)
		u.txt(x+446.,y+605.,"Повтор без изменения маршрута",16,u.PATINA,u.heavy,342.)
	else:u.btn(x+44.,y+567.,376.,60.,"Открыть дело Ильи","line_log",null,"",18)

func _gate_circuit(u,q,x:float,y:float,hot:bool,drive:bool)->void:
	u.txt(x+36.,y+54.,"АВАРИЙНОЕ ПИТАНИЕ    /    ТОННЕЛЬ № 7",17,u.BRASS,u.heavy)
	u.rule(x+36.,y+80.,739.,u.LINE)
	var offset:float=q.dial
	for idx in 2:
		var color:Color=u.BRASS if [hot,drive][idx] else u.AMBER
		var place:=x+88.+idx*466.
		var side:float=1. if idx==0 else -1.
		u.train_icon(Vector2(place+84.,y+191.),color)
		u.middle(place-16.,y+249.,200.,"№ %03d"%[250 if idx==0 else 500],29,u.PAPER,u.title)
		u.middle(place-16.,y+287.,200.,"Контакт есть" if [hot,drive][idx] else "Нет контакта",17,color,u.heavy)
		var cord:=Vector2(place+84.,y+332.)
		u.draw_line(cord,cord+Vector2(0,83.),color,3.,true)
		u.draw_line(cord+Vector2(0.,83.),cord+Vector2(side*195.,83.),color,3.,true)
		u.draw_circle(cord,14.,Color(color,.23))
		u.draw_circle(cord,7.,color)
	u.panel(x+302.,y+123.,207.,212.,u.DARK,6,u.LINE)
	for row in 5:
		for col in 8:
			var start_light:float=(row+col+1.)/14.
			u.panel(x+312.+col*24.,y+142.+row*34.,13.,20.,u.AMBER if offset>start_light else u.CONTROL,1)
	for side in [-1,1]:
		var place:float=x+405.+side*(54.+52.*offset)
		u.panel(place-53.,y+118.,106.,220.,u.CONTROL,5,u.BOUNDARY)
		for j in 6:u.rule(place-50.,y+135.+j*36.,100.,u.LINE)
	var center:=Vector2(x+405.,y+463.)
	for item in [[93.,u.DARK],[87.,u.LINE],[81.,u.PANEL],[63.,u.INK],[60.,u.CONTROL],[36.,u.AMBER],[31.,u.INK]]:u.draw_circle(center,item[0],item[1])
	var delta:=Vector2.UP.rotated(-1.22+offset*1.22)
	u.draw_line(center,center+delta*79.,u.AMBER,6.,true)
	u.draw_line(center-delta*20.,center+delta*43.,MILK,18.,true)
	u.middle(x+16.,y+598.,779.,"ВОРОТА   /   ХОД",18,MILK,u.heavy)
	u.bar(x+207.,y+624.,396.,offset,u.BRASS,6.)

func _gates(u,q,x:float,y:float)->void:
	var a:Dictionary=q.state()
	var power:bool=q.gate_power()
	var hot:bool=a.pieces.has(249) or a.doors
	var drive:bool=a.drive or a.doors
	var title:String="Ворота открыты" if a.doors else "Первое положение"
	u.panel(x,y,811.,681.,u.INK,12,u.LINE)
	if a.doors:
		u.txt(x+36.,y+54.,"ТОННЕЛЬ № 7    /    У ВОРОТ",17,u.BRASS,u.heavy)
		u.rule(x+36.,y+80.,739.,u.LINE)
		picture.gate_reunion(u,Vector2(x+8.,y+108.),R.gate_memory(a),q.timer if q.mode=="rescued" else 4.)
	else:
		_gate_circuit(u,q,x,y,hot,drive)
	x+=836.
	u.txt(x+15.,y+57.,title,27,u.PAPER,u.title,445.)
	var words:String
	if a.doors:
		words="Вера   ·   Ольховая, я «Иней». Как слышите?\nСоня   ·   Слышу вас, Вера. Как меня?\n\nЛена передаёт в щель тетрадь. Первыми выходят дети из четвёртой. "
		var memory:=R.gate_memory(a)
		if memory=="early":words+="Зоя кутает девочку в одеяло. Когда приезжает Борис, она выводит её к нему. Полицейские встречают всех у выхода."
		elif memory=="arrival":words+="Борис опускается на одно колено. Девочка бежит к нему в чужих носках. Он достаёт из коробки сапоги."
		else:words+="Борис опустился на одно колено. Соня просит полицейских подождать, пока он застегнёт второй сапог."
	elif not power:
		words="Илья   ·   А вторая лампа у вас где?\nТимур   ·   Да вот она, у меня под носом. Я-то думал, кто мне тут с утра щёлкает.\n\n"+("Откройте крышку на борту у № 250. Тимур у второго привода." if not hot else "Зайдите в кабину № 500. У ключа на стекле схема ворот.")
	elif not a.call_done:
		words="Тимур на связи из кабины № 250. Оба ввода готовы. Дежурная на линии. До включения убедитесь, что все отошли от створок."
	else:
		words="Борис   ·   "+T.BOOTS_REPLY+"\n\nЗоя подтвердила, что люди в стороне от створок. Тимур держит второй ключ. Открыть ворота можно отсюда. Состав останется на месте."
	u.lines(x+17.,y+123.,words,441.,20,u.SILVER,29.)
	if a.doors:
		var after:String="Габарит свободен. Второе положение — в кабине № 500." if q.data().cleared==500 else "Вера   ·   Илюш, из города спрашивают, с какой стороны встречать. Я им говорю, всех уже вывели. А они говорят, мы знаем. Мы поезд хотим встретить."
		u.lines(x+17.,y+430.,after,442.,17,u.AMBER,24.)
		u.btn(x+14.,y+561.,444.,52.,"Вернуться на линию","line_close",null,"focus")
	elif not power:
		var i:=249 if not hot else 499
		u.btn(x+14.,y+549.,444.,55.,("К вагону № %03d" if q.known(i) else "Отметить № %03d")%(i+1),"line_visit",i,"focus")
	elif not a.call_done:
		u.btn(x+14.,y+549.,444.,55.,"Вызвать дежурную","line_rescue",null,"focus")
	else:
		u.txt(x+16.,y+517.,u.prefs.label("interact")+"   Удерживайте клавишу или нажмите кнопку",16,u.AMBER,u.heavy,445.)
		u.btn(x+14.,y+549.,444.,55.,"Повернуть ключ","line_drive",null,"focus")
	u.btn(x+14.,y+615.,444.,50.,"К сводке","line_call",null,"quiet")

# У устройства реплики читают без таймера. Больше места отдаём
# тексту, если под ним не появится подсказка. В длинном разговоре
# сжимаем отбивки между строками до уменьшения размера букв.
static func speech_layout(u,words:Array,space:float)->Dictionary:
	var zoom:float=u.prefs.opts.get("caption_scale",1.)
	var sz:=roundi(19.*zoom)
	var tag:=roundi(15.*zoom)
	var n:=words.size()-3
	while true:
		var step:=ceilf(sz*1.28)
		var total:=0
		for i in range(3,words.size()):total+=u.paragraph(str(words[i]).get_slice("|",1),452.,sz).size()
		var height:float=(total-n)*step+n*(sz+6.)+sz*.31
		var gap:=minf(49.,(space-height)/maxi(1,n-1))
		if gap>=tag+9. or sz<=18:
			return {"font":sz,"tag":tag,"step":step,"gap":gap,"last":height+gap*maxi(n-1,0)}
		sz-=1
	return {}

func _stage(u,q,x:float,y:float)->void:
	var k:String=q.kind()
	var b:Dictionary=q.model
	var words:=T.card(q)
	var steps:int=W.ORDER[b.n].size()
	# Видовой стол со сменными вставками. Активные ручки располагаются
	# на одном уровне, ниже документа, в том числе в широком окне.
	u.panel(x,y,822.,681.,u.DARK,15,u.LINE)
	u.txt(x+29.,y+38.,words[0].to_upper(),15,u.SUB,u.heavy,673.)
	u.right(x+682.,y+38.,112.,"%02d   /   %02d"%[b.page+1,steps],16,u.BRASS,u.heavy)
	picture.paint(u,q,x+13.,y+59.)
	q.clip=Rect2(x+13.,y+59.,796.,526.)
	_tools(u,q,x+19.,y+603.)
	var px:=x+855.
	u.txt(px,y+47.,words[1],29,u.PAPER,u.title,460.)
	var line_y:=y+96.
	var track:bool=k in W.TRACKS
	var warning:bool=q.message!="" or (track and not q.replaying and q.help()>0) or k=="feed"
	var layout:=speech_layout(u,words,330. if warning else 428.)
	for i in range(3,words.size()):
		var pair:Array=words[i].split("|")
		u.txt(px+1.,line_y,pair[0].to_upper(),layout.tag,u.AMBER if pair[0]=="Илья" else u.BRASS,u.heavy)
		line_y=u.lines(px+1.,line_y+layout.font+6.,pair[1],452.,layout.font,u.PAPER,layout.step)
		line_y+=layout.gap-layout.step
	if q.message!="":
		u.lines(px+2.,y+462.,q.message,451.,17,u.WARN,23.,u.heavy)
	elif track and not q.replaying and q.help()>0:
		u.lines(px+2.,y+462.,T.SUPPORT[k][q.help()-1],451.,17,u.AMBER,23.,u.heavy)
	elif k=="feed" and not q.replaying:
		u.lines(px+2.,y+462.,"Почта принимает лёд из кузова. Катушка даёт прогрев для реза крыш. Позже можно подключить обе.",452.,17,u.AMBER,24.)
	var caption:String="Сверить дорожки" if k=="horn" and u.prefs.opts.sound<=.001 else words[2]
	if k=="feed" and q.replaying:caption="Дальше по записи"
	u.btn(px,y+549.,455.,57.,caption,"line_next",null,"focus",19)
	if track and not q.replaying:
		if q.help()<3:
			u.btn(px,y+618.,234.,45.,["На что смотреть?","С чем сравнить?","Показать решение"][q.help()],"line_help",q.help(),"",16)
		else:u.txt(px+3.,y+646.,"Подсказка   3 / 3",16,u.SUB,u.heavy)
		u.right(px+228.,y+646.,226.,u.prefs.label("interact")+"   Подтвердить",15,u.SUB,u.heavy)
	elif not track and k not in W.FIXED and q.mode!="last":
		u.btn(px,y+618.,204.,45.,"Пропустить реплики","line_skip",null,"quiet",16)
		u.right(px+207.,y+646.,244.,u.prefs.label("interact")+"   Дальше",16,u.SUB,u.heavy)
	else:u.txt(px+2.,y+647.,u.prefs.label("interact")+"   "+caption,16,u.SUB,u.heavy,444.)

func _tools(u,q,x:float,y:float)->void:
	var k:String=q.kind()
	var b:Dictionary=q.model
	var audible:bool=u.prefs.opts.sound>.001
	var move:String=u.prefs.label("west")+" • "+u.prefs.label("east")
	if k in ["tracing","bolts","horn","kettle","edge","rewind","clock","beam","reverse","years"]:
		var square:bool=k in ["tracing","bolts"]
		var info:String="Тяните мышью    "+u.prefs.label("north")+" • "+u.prefs.label("south")+" • "+move if square else "Сдвиг    "+move
		if k=="clock":info="Листайте плёнку    "+move
		if k=="rewind":info="Поворачивайте ручку    "+move
		if k=="edge":info="Двигайте рамку    "+move
		if k in ["beam","reverse"]:info="Настройка дальности    "+move
		if k=="years":info="Перемотка    "+move
		if k in ["horn","kettle"]:u.btn(x,y,191.,51.,"Слушать" if audible else "Пустить бегунок","line_audio",null,"",18)
		else:u.txt(x+14.,y+34.,info,17,u.SUB,u.heavy,371.)
		var left:="←" if square else "−"
		var right:="→" if square else "+"
		var items:=[[left,-1],["↑",-2],["↓",2],[right,1]] if square else [["Назад" if k not in ["horn","kettle"] else "Левее",-1],["Вперёд" if k not in ["horn","kettle"] else "Правее",1]]
		var width:=86. if square else 178.
		for j in items.size():
			var off:float=x+783.-(items.size()-j)*(width+8.)
			u.btn(off,y,width,51.,items[j][0],"line_move",items[j][1],"",21 if square else 17)
		if k=="years" and q.state().posts.has(235):u.btn(x+198.,y,182.,51.,"К Заречью","line_pick",q.state().posts.find(235),"",16)
		if k in ["horn","kettle"]:u.txt(x+222.,y+33.,"Сдвиг    "+move,16,u.SUB,u.heavy,151.)
	elif k=="telegraph":
		for item in [[0.,192.,"•    Короткий",0],[202.,181.,"—    Длинный",1],[392.,150.,"Стереть",-1]]:
			u.btn(x+item[0],y,item[1],51.,item[2],"line_pick",item[3],"",17)
		if audible:u.btn(x+551.,y,222.,51.,"Слушать ленту","line_audio",2,"",17)
		else:
			# Количество набранных знаков видно даже без щелчков ключа.
			# Неверные посылки учитываются наравне с верными.
			u.middle(x+551.,y+17.,222.,"Звук выключен",15,u.SUB,u.heavy)
			u.middle(x+551.,y+43.,222.,"Знаков   %d из %d"%[b.tap.length(),W.SIGNAL.length()],18,u.BRASS,u.heavy)
	elif k=="knock":
		u.btn(x,y,216.,51.,"Ударить ключом","line_pick",0,"",18)
		u.btn(x+226.,y,166.,51.,"Сначала","line_pick",-1,"",17)
		u.right(x+474.,y+36.,290.,"Ударов    "+str(b.tap.length()),19,u.AMBER,u.heavy)
	elif k=="feed":
		if q.replaying and q.state().first>=0:
			u.middle(x,y+31.,779.,"Первое включение   ·   "+["Почта","Поворот"][q.state().first],19,u.BRASS,u.heavy)
		else:
			for i in 3:u.btn(x+i*262.,y,253.,51.,["Почта","Поворот","Поручить Тимуру"][i],"line_pick",i,"selected" if b.a==i else "",17)
	elif k in ["manifest","jack","join"]:
		u.middle(x,y+31.,779.,{"manifest":"Отметьте по одной строке в каждом листе","jack":"Нажмите на номер для вызова","join":"Отметьте два гнезда. Повторный щелчок снимет провод."}[k],17,u.SUB,u.heavy)
	else:
		for i in W.ORDER[b.n].size():
			var w:float=740./W.ORDER[b.n].size()
			u.panel(x+20.+w*i,y+24.,w-6.,4.,u.BRASS if i<=b.page else u.LINE,2)

