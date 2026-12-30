extends "res://ui/linebook.gd"
## Восстановительные миниатюры размещены на одном деревянном столе. Все
## координаты локальны панели. Манипуляторы нижнего ряда всегда на одном месте.
const Cabinet=preload("res://core/rarities.gd")
var bench_id:=6
const LINEN=Color("#eedcb5")
const CHALK=Color("#a9dbca")

func _bench() -> void:
	var id:=bench_id
	if not id in Cabinet.LOTS:return
	var x:=bx
	var y:=by
	var book:Array=Cabinet.LOTS[id]
	var board:=Cabinet.board(run,id)
	var v:Array=board.state
	var done:bool=run.d.discoveries.has(id)
	right(bx+714.,ly+113.,547.,"Секция № %03d   /   %s   /   %s"%( [id+1,C.NAMES[C.zone(id)],"В работе" if not done else "Восстановлено"] ),17,LIGHT if done else SILVER,heavy)
	slab(Rect2(x,y,795.,620.),DARK,16,Color("#665841"),2)
	for dx in [22.,773.]:
		for dy in [22.,598.]:
			var p:=Vector2(x+dx,y+dy)
			draw_circle(p,6.,Color("#695e4a"),true,-1.,true)
			draw_line(p-Vector2(3,3),p+Vector2(3,3),INK,2.,true)
	for k in range(25):
		var m:=k-12
		var h:=12. if m%4==0 else 6.
		var a:=Vector2(x+397.+m*26.,y+53.)
		draw_line(a,a-Vector2(0.,h),BRASS if m%4==0 else LINE,1.8,true)
	match id:
		6,382,148:_gauge(x,y,id,v,done)
		52:_water_jars(x,y,v,board.selected,done)
		99:_letters(x,y,v,board.selected,done)
		185:_circuit(x,y,v,done)
		220,266:_sorting(x,y,id,v,done)
		343:_rescue(x,y,v,done)
		461:_film_cards(x,y,v,done)
		489:_observatory(x,y,v,done)
	x+=812.
	_paper(x,y,476.,620.,false)
	hatch(x+28.,y+31.,10,PATINA,5.,15.)
	right(x+179.,y+46.,265.,book[1]+"    /    %03d"%(id+1),17,PATINA,heavy)
	txt(x+28.,y+112.,book[0],26,INK,title,420.)
	lines(x+28.,y+163.,book[2],415.,19,VARNISH,28.)
	rule(x+28.,y+309.,418.,Color("#a08b69"))
	if done:
		emblem(Vector2(x+416.,y+355.),21.,PATINA)
		txt(x+28.,y+358.,"Готово   ·   +%d крист."%book[4],21,INK,title,330.)
	else:
		txt(x+28.,y+358.,"Награда   ·   %d крист."%book[4],20,PATINA,heavy)
	lines(x+28.,y+399.,book[3],409.,18,INK,26.,heavy)
	if done:
		btn(x+28.,y+530.,420.,58.,"Вернуться в вагон","back",null,"",19)
	else:
		txt(x+28.,y+511.,"Действий   %d"%board.turns,16,PATINA,heavy)
		btn(x+28.,y+535.,197.,51.,"Шаг назад","panel_turn",[-2,1],"" if not board.back.is_empty() or board.selected!=-1 else "muted",17)
		btn(x+237.,y+535.,211.,51.,"Сначала","panel_turn",[-1,1],"",17)

func _dial(x:float,y:float,number:int,k:int,done:bool,name_text:String) -> void:
	middle(x,y+21.,205.,name_text,17,SUB,heavy)
	btn(x,y+41.,49.,52.,"−","panel_turn",[k,-1],"muted" if done else "",21)
	btn(x+156.,y+41.,49.,52.,"+","panel_turn",[k,1],"muted" if done else "",21)
	middle(x+56.,y+75.,93.,str(number),24,LIGHT if done else PAPER,title)

func _gauge(x:float,y:float,id:int,v:Array,done:bool) -> void:
	var labels:=["По ширине","По высоте","Наклон"]
	var frame:=Rect2(x+65.,y+91.,665.,311.)
	slab(frame,PANEL,11)
	if id==148:
		labels=["Верхняя","Средняя","Нижняя"]
		var rows:=[["0","2","4","?","8"],["2","3","4","?","6"],["0","1","2","3","?"]]
		for k in range(3):
			for j in range(5):
				var r:=Rect2(frame.position+Vector2(23.+125.*j,17.+95.*k),Vector2(113.,82.))
				var hole:bool=rows[k][j]=="?"
				slab(r,DARK if hole else INK,8,BRASS if hole else LINE)
				middle(r.position.x,r.position.y+55.,113.,str(v[k]) if hole else rows[k][j],35,AMBER if hole else SILVER,title)
			labels[k]="Пломба %d"%(k+1)
	else:
		for k in range(16):
			var a:=frame.position+Vector2(32.+40.*k,13.)
			draw_line(a,a+Vector2(0.,282.),Color("#494338"),1.,true)
		for k in range(7):
			var a:=frame.position+Vector2(17.,35.+40.*k)
			draw_line(a,a+Vector2(631.,0.),Color("#494338"),1.,true)
		for j in range(2):
			var values:Array=([3,1,2] if id==6 else [3,2,3]) if j==0 else v
			var tone:=BRASS if j==0 else CHALK
			if id==6:
				var p:=frame.get_center()+Vector2((values[0]-2.)*45.,(2.-values[1])*34.)
				var tilt:float=(values[2]-2)*.18
				var pts:=PackedVector2Array()
				for q in [Vector2(-166,-24),Vector2(-101,11),Vector2(0,40),Vector2(101,11),Vector2(166,-24),Vector2(-166,-24)]:
					pts.append(p+q.rotated(tilt))
				if j==1:draw_colored_polygon(pts.slice(0,5),Color(CHALK,.18))
				draw_polyline(pts,tone,7. if j==0 else 3.,true)
				for k in [0,2,4]:draw_circle(pts[k],10. if j==0 else 5.,tone,true,-1.,true)
			else:
				labels=["Размах","Частота","Сдвиг"]
				var wave:=PackedVector2Array()
				for n in range(201):
					var phase:float=n*.005*TAU*(values[1]+1)+values[2]*PI*.333333
					wave.append(frame.get_center()+Vector2(3.*(n-100.),(values[0]+1.)*20.*sin(phase)))
				draw_polyline(wave,tone,6. if j==0 else 2.8,true)
		middle(x+69.,y+439.,323.,"●  Образец",17,BRASS,heavy)
		middle(x+407.,y+439.,323.,"●  Ваша настройка",17,CHALK,heavy)
	for k in range(3):_dial(x+60.+k*235.,y+476.,v[k],k,done,labels[k])

func _water_jars(x:float,y:float,v:Array,pick:int,done:bool) -> void:
	for j in range(3):
		var p:=Vector2(x+70.+223.*j,y+459.)
		var h:float=Cabinet.SIZE[j]*39.
		var r:=Rect2(p.x,p.y-h,194.,h)
		var tint:=BRASS if j==pick else SILVER
		slab(r,PANEL,13,tint,3)
		if v[j]>0:panel(p.x+8.,p.y-v[j]*39.+6.,178.,v[j]*39.-14.,Color("#446f5d"),9)
		for k in range(1,Cabinet.SIZE[j]):
			draw_line(p+Vector2(13.,-39.*k),p+Vector2(36.,-39.*k),SILVER,2.)
		middle(p.x,p.y-h-22.,194.,"%d / %d л"%[v[j],Cabinet.SIZE[j]],22,tint,title)
		btn(p.x,y+493.,194.,54.,"Выбрано" if pick==j else ("Перелить" if pick>=0 else "Из сосуда"),"panel_turn",[j,1],"muted" if done else ("selected" if pick==j else ""),17)
		if not done:clickable(r,"panel_turn",[j,1])

func _letters(x:float,y:float,v:Array,pick:int,done:bool) -> void:
	for j in range(4):
		var p:=Vector2(x+53.+(j%2)*353.,y+90.+floorf(j*.5)*246.)
		var r:=Rect2(p.x,p.y+45.,329.,178.)
		var h:=clickable(r,"panel_turn",[j,1]) if not done else false
		middle(p.x,p.y+23.,329.,C.NAMES[j].to_upper(),18,BRASS,heavy)
		slab(r,LINEN if not h else PAPER,6,AMBER if pick==j else (LIGHT if j==v[j] else LINE),5)
		for k in range(16):
			var u:=r.position+Vector2(10.+19.5*k,9.)
			draw_line(u+Vector2(6.,0.),u+Vector2(0.,9.),Color("#965540") if k%2==0 else PATINA,3.,true)
		middle(p.x,p.y+146.,329.,"Вагон № %03d"%Cabinet.ID[v[j]],23,INK,title)
		rule(p.x+38.,p.y+169.,252.,Color(PATINA,.34))
		var range_text:="Участок %03d–%03d"%[C.START[j]+1,C.START[j+1]]
		middle(p.x,p.y+199.,329.,range_text,15,PATINA,heavy)
		if j==pick:icon("pin",r.position+Vector2(25.,40.),INK)

func _circuit(x:float,y:float,v:Array,done:bool) -> void:
	var first:=Vector2(x+124.,y+273.)
	draw_line(first,first+Vector2(548.,0.),LINE,6.)
	for j in range(5):
		var p:=first+Vector2(137.*j,0.)
		var glow:=AMBER if v[j] else LINE
		if v[j]:
			for r in [55.,72.,85.]:draw_circle(p,r,Color(AMBER,.045),true,-1.,true)
		draw_circle(p,46.,INK,true,-1.,true)
		draw_circle(p,38.,glow,true,-1.,true)
		draw_circle(p-Vector2(8.,11.),17.,Color(PAPER,.69 if v[j] else .02),true,-1.,true)
		draw_line(p+Vector2(0.,47.),p+Vector2(0.,114.),glow,3.,true)
		btn(p.x-49.,p.y+114.,98.,73.,str(j+1),"panel_turn",[j,1],"muted" if done else ("selected" if v[j] else ""),24)
		if not done:clickable(Rect2(p-Vector2(50.,50.),Vector2(100.,100.)),"panel_turn",[j,1])
	middle(x,y+135.,795.,"Распределительный щит   /   36 В",20,BRASS,heavy)
	middle(x,y+543.,795.,"Под питанием   %d из 5"%v.count(1),19,SILVER,heavy)

func _sorting(x:float,y:float,id:int,v:Array,done:bool) -> void:
	var weight:=0
	var status:="Проб на ленте   %d из 6"%v.size()
	if id==266:
		for n in v:weight+=Cabinet.TEA[n]
		status="На весах    %d / 320 г      ·      %d из 3 пачек"%[weight,v.size()]
	middle(x,y+114.,795.,status,22,LINEN,title)
	for n in range(6):
		var r:=Rect2(x+65.+(n%3)*226.,y+158.+floorf(n/3.)*205.,208.,184.)
		var h:=clickable(r,"panel_turn",[n,1]) if not done else false
		slab(r,OVER if h else PANEL,12,BRASS if n in v else LINE,2)
		var p:=r.get_center()
		if id==266:
			var tone:Color=[Color("#b8734d"),Color("#c39047"),Color("#c8c0aa"),Color("#8b9b76"),Color("#93636a"),Color("#90a482")][n]
			panel(p.x-43.,p.y-62.,86.,98.,tone,5)
			for k in range(5):rule(p.x-32.,p.y-56.+k*3.,64.,Color(INK,.32))
			emblem(p-Vector2(0.,2.),25.,INK)
			middle(p.x-97.,p.y+72.,194.,"%d г"%Cabinet.TEA[n],19,PAPER,title)
		else:
			ice_chip(p-Vector2(0.,28.),Color.hex(C.TINT[n]),2.4)
			middle(p.x-97.,p.y+38.,194.,C.ICE[n],17,PAPER,heavy)
			middle(p.x-97.,p.y+68.,194.,decimal(C.PRICE[n],2)+" ₽/л",16,BRASS,heavy)
		if n in v:
			var center_pos:=r.position+Vector2(27.,27.)
			draw_circle(center_pos,16.,LIGHT if done else BRASS,true,-1.,true)
			middle(center_pos.x-15.,center_pos.y+6.,30.,str(v.find(n)+1),16,INK,heavy)
	if id==220 and v.size()==6 and not done:middle(x,y+579.,795.,"Проверьте порядок. Снимите пробу одним нажатием.",16,WARN,heavy)

func _rescue(x:float,y:float,v:Array,done:bool) -> void:
	var lit:=Cabinet.linked(v)
	for n in range(9):
		var p:=Vector2(x+242.+(n%3)*155.,y+161.+floorf(n/3.)*155.)
		var rect:=Rect2(p-Vector2(73.,73.),Vector2(146.,146.))
		var h:=clickable(rect,"panel_turn",[n,1]) if not done else false
		var m:=Cabinet.mask(v[n],Cabinet.PIPE[n])
		slab(rect,OVER if h else INK,14,LINE)
		var tint:=LIGHT if n in lit else SILVER
		for k in range(4):
			if m & (1<<k):
				var to:=p+Vector2.UP.rotated(k*PI*.5)*78.
				draw_line(p,to,Color("#73644d"),14.,true)
				draw_line(p,to,tint,6.,true)
		draw_circle(p,19.,tint,true,-1.,true)
		draw_circle(p,9.,DARK,true,-1.,true)
		if n in [0,8]:
			draw_line(p+Vector2(79.,0.)*signf(n-1),p+Vector2(136.,0.)*signf(n-1),AMBER,8.,true)
			draw_circle(p+Vector2(143.,0.)*signf(n-1),16.,AMBER,false,6.,true)

func _film_cards(x:float,y:float,v:Array,done:bool) -> void:
	for n in range(8):
		var r:=Rect2(x+48.+n%4*178.,y+102.+floorf(n/4.)*221.,165.,204.)
		var h:=clickable(r,"panel_turn",[n,1]) if not done else false
		var pos:=v.find(n)
		var lit:bool=pos>=0 and v.size()>(pos^1) and Cabinet.FILM[n]==Cabinet.FILM[v[pos^1]]
		slab(r,INK if pos>=0 else (OVER if h else PANEL),11,LIGHT if lit else (AMBER if pos>=0 else LINE),2)
		if pos<0:
			emblem(r.get_center(),35.,Color("#897659"))
		else:
			var path:="res://ui/relics/%d.png"%Cabinet.FILM[n]
			if not drawing.has(path) and ResourceLoader.exists(path):drawing[path]=load(path)
			if drawing.has(path):texture_fit(drawing[path],r.grow(-16.),Color.WHITE,true)
			else: middle(r.position.x,r.get_center().y+8.,165.,C.RELICS[Cabinet.FILM[n]],18,PAPER,heavy)
		for k in range(7):
			for side in [-1,1]:panel(r.position.x+k*21.+15.,r.get_center().y-4.+side*86.,9.,8.,LINE,2)

func _observatory(x:float,y:float,v:Array,done:bool) -> void:
	var c:=Vector2(x+397.,y+259.)
	var rng:=RandomNumberGenerator.new()
	rng.seed=7299
	for k in range(120):
		draw_circle(Vector2(x+rng.randf_range(42.,750.),y+rng.randf_range(78.,454.)),rng.randf_range(.6,1.8),Color(PAPER,rng.randf_range(.22,.75)),true,-1.,true)
	draw_line(c,c+Vector2(0.,-187.),BRASS,2.,true)
	for k in range(3):
		var radius:=174.-k*51.
		draw_circle(c,radius,LINE,false,1.8,true)
		for j in range(8):
			var p:=c+Vector2.UP.rotated(TAU*j/8.)*radius
			if j==v[k]:emblem(p,17.,AMBER if j!=0 else LIGHT)
			else: draw_circle(p,4.,LINEN,true,-1.,true)
		_dial(x+60.+k*235.,y+476.,v[k],k,done,["Наружное","Среднее","Внутреннее"][k])
	emblem(c,18.,LINEN)

