extends "res://ui/hud.gd"
## Витрина и навигация. Модель и пробы льда пересчитываются для реального
## снаряжения, в том числе для уже купленных модификаций.
const Preview=preload("res://ui/preview.gd")
const Stand=preload("res://ui/strike_stand.gd")
const SCOPE={"pack":"pack","tools":"tools","upgrades":"tools","vehicles":"tools","factory":"factory","network":"factory",
	"workbench":"workbench","docket":"docket","orders":"archive","casebook":"archive","station_book":"archive","map":"map","archive":"archive","stats":"archive","settings":"settings","help":"help"}
const HEADINGS={"docket":"Работа в вагоне","workbench":"Особый вагон","pack":"Рюкзак","tools":"Депо","factory":"Цех","map":"Карта","archive":"Журнал","settings":"Настройки","help":"Как играть"}
const STRIP={
	"tools":[["Инструменты","tools"],["Улучшения","upgrades"],["Транспорт","vehicles"]],
	"factory":[["Строительство","factory"],["Управление","network"]],
	"archive":[["Дело Ильи","casebook"],["Коллекция","archive"],["Наряды","orders"],["Иней","station_book"],["Статистика","stats"]]
}
const SHORTS={
	"tools":["Лучик","Кромка","Лопата","Клюв","Рудник","Ритм","Нарвал","Луч","Эхо","Тайфун"],
	"vehicles":["Сани","Снегоход","С прицепом","Рысь","Борей","Вихрь"],
	"factory":["Плавильня","Контейнер","Конвейер","Буровой робот","Курьер","Паук"]
}
const FIELD_NOTES=[
	"Аккуратно снимайте корку с ручек и краёв окон. Маленький ковш удобно направлять в щели.",
	"Снимает широкую полосу вдоль стенки. Поверните лезвие, чтобы срезать лёд по краям двери.",
	"Поддевает снег снизу. В рыхлом фирне выемка заметно больше. Вторым приёмом вырежьте ступень.",
	"Пробивает плотный озёрный лёд. Работайте по одной точке, чтобы сделать глубокое отверстие.",
	"Дробит твёрдые жилы без потери глубины. Взмах сбоку подойдёт для широкой трещины у колёс.",
	"Бейте рядом с прошлым ударом. Каждое попадание в серии увеличивает глубину выемки.",
	"Сверлит тоннель вдоль взгляда. Начните проход с широкой воронки, затем бурите вглубь.",
	"Режет лёд с расстояния до 11 м. Особенно быстро плавит розовые прожилки солёного льда.",
	"Ударьте по голой стали даже внутри вагона. Волна найдёт до пяти наростов. Поднимите прицел для крыши.",
	"На крыше ведите фрезу вдоль вагона. Лёд летит прямо в стоящий рядом кузов, даже с полным рюкзаком."
]
var preview:=Preview.new()
var sample_stand:Stand
var sample_box:=Rect2()
var selected:=0
var group:=0
var offset:=0
var bx:=0.
var by:=0.
var lx:=0.
var ly:=0.
var ice_sample:=0
var hero:=Rect2()
var hint_rect:=Rect2()
var hover_note:=""
var big_glow:=GradientTexture2D.new()
var paper_glow:=GradientTexture2D.new()

func _ready() -> void:
	super()
	add_child(preview)
	for item in [big_glow,paper_glow]:
		item.width=512
		item.height=360
		item.fill=GradientTexture2D.FILL_RADIAL
		item.fill_from=Vector2(.44,.49)
		item.fill_to=Vector2(.92,.9)
		item.gradient=Gradient.new()
	big_glow.gradient.colors=PackedColorArray([Color("#70d3a627"),Color("#214e4300")])
	paper_glow.gradient.colors=PackedColorArray([Color("#ffffffc9"),Color("#e3dacb00")])

func _paper(x:float,y:float,w:float,h:float,grid:bool=true) -> void:
	panel(x,y+5.,w,h,SHADOW,16)
	panel(x,y,w,h,FOG,16)
	draw_texture_rect(paper_glow,Rect2(x,y,w,h),false)
	if not grid: return
	var ink:=Color("#4d3e2817")
	for k in range(1,ceili(w/32.)):
		draw_line(Vector2(x+32.*k,y+2.),Vector2(x+32.*k,y+h-2.),ink)
	for k in range(1,ceili(h/32.)): rule(x+2.,y+k*32.,w-4.,ink)
	for k in range(1,ceili(w/96.)):
		for j in range(1,ceili(h/96.)):
			var v:=Vector2(x+k*96.,y+j*96.)
			draw_line(v-Vector2(3,0),v+Vector2(3,0),Color("#79674742"))
			draw_line(v-Vector2(0,3),v+Vector2(0,3),Color("#79674742"))

func _backdrop() -> void:
	# Форма путевого планшета. Края экрана свободны при любой ширине.
	lx=center.x-658.
	ly=center.y-408.
	# Матовая подложка и две латунные дорожки у кромки путевого листа.
	panel(0.,0.,size.x,size.y,DARK,0)
	var trim:=Color("#53796b65")
	for x in [lx-43.,lx+1359.]:
		draw_line(Vector2(x,0.),Vector2(x,size.y),trim,1.,true)
		draw_line(Vector2(x+5.,0.),Vector2(x+5.,size.y),trim,1.,true)
		for y in range(0,ceili(size.y),21):
			draw_line(Vector2(x-3.,y),Vector2(x+8.,y),trim,2.,true)
	panel(lx-22.,ly-10.,1360.,850.,Color("#020e0c8c"),24)
	panel(lx-21.,ly-19.,1358.,842.,Color("#142423ff"),21,LINE)
	draw_texture_rect(big_glow,Rect2(lx-19.,ly-19.,1354.,841.),false)
	hero=Rect2()
	hover_note=""

func _navigation() -> void:
	_backdrop()
	var x:=lx+10.
	var y:=ly+5.
	var scope:String=SCOPE.get(page,page)
	# Эмаль с символом магистрали и пятью крупными разделами.
	emblem(Vector2(x+26.,y+29.),23.,AMBER)
	draw_line(Vector2(x+65.,y+7.),Vector2(x+65.,y+49.),LINE)
	x+=83.
	if game.playing:
		for id in ["pack","tools","factory","map","archive"]:
			var words:String=HEADINGS[id]
			var w:=length(words,19,heavy)+72.
			var r:=Rect2(x,y,w,57.)
			var over:=clickable(r,"tab",id)
			if over and id!=scope: slab(r,Color("#70d3a633"),8)
			var col:=AMBER if scope==id else (PAPER if over else SUB)
			icon(id,Vector2(x+23.,y+28.),col)
			txt(x+48.,y+35.,words,19,col,heavy)
			if scope==id: panel(x+9.,y+63.,w-19.,4.,AMBER,2)
			x+=w+5.
		var edge:=lx+1127.
		var wallet:=S.Ledger.rub(run.d.money,false)
		var coins:=str(run.d.crystals)
		var width:=minf(length(wallet,22,heavy)+15.,188.)
		var money_rect:=Rect2(edge-width-6.,y+5.,width+15.,45.)
		if clickable(money_rect,"cashbook"):
			slab(money_rect,OVER,8)
			hint_rect=money_rect
			hover_note="Операции по счёту"
		right(edge-width,y+36.,width,wallet,22,AMBER,heavy)
		x=edge-width-21.
		draw_line(Vector2(x,y+16.),Vector2(x,y+40.),LINE)
		x-=minf(92.,length(coins,18,heavy)+22.)
		icon("crystal",Vector2(x-8.,y+28.),BRASS)
		txt(x+13.,y+35.,coins,18,BRASS,heavy,75.)
	else:
		txt(x+8.,y+35.,"ПОЛЯРНАЯ СТРЕЛА",18,PAPER,title)
	for k in range(3):
		var id:String=["help","settings","close"][k]
		var r:=Rect2(lx+1152.+k*54.,y+5.,45.,45.)
		small_icon(r,id,"tab" if k<2 else "back",id,true,OVER if scope==id else (PANEL if k==2 else Color.TRANSPARENT))
		if r.has_point(mouse):
			hover_note=["Как играть","Настройки","Назад  ·  "+prefs.label("menu")][k]
			hint_rect=r
	rule(lx+9.,ly+72.,1298.)
	var cap_y:=ly+86.
	if STRIP.has(scope):
		x=lx+14.
		for section in STRIP[scope]:
			var w:=length(section[0],19,heavy)+39.
			var r:=Rect2(x,cap_y,w,44.)
			var is_current:bool=section[1]==page
			var over:=clickable(r,"tab",section[1])
			if is_current:
				slab(r,SELECTED,8)
			elif over: slab(r,PANEL,8)
			middle(x+4.,cap_y+29.,w-8.,section[0],19,BRASS if is_current else (PAPER if over else SUB),heavy)
			x+=w+9.
		if page in ["tools","vehicles","factory"]:
			right(lx+725.,cap_y+28.,572.,"Колесо мыши   /   ←   →      Выбор",16,SUB,heavy)
	else:
		txt(lx+20.,cap_y+33.,HEADINGS[scope],27,PAPER,title)
	bx=lx+14.
	by=ly+149.

func _hover() -> void:
	if hover_note.is_empty(): return
	var w:=length(hover_note,17,heavy)+28.
	var x:=clampf(hint_rect.get_center().x-w*.5,12.,size.x-w-12.)
	var y:=hint_rect.end.y+8.
	if y+39.>size.y or hint_rect.position.y>size.y-210.: y=hint_rect.position.y-48.
	panel(x,y,w,38.,DARK,9,LINE)
	middle(x+7.,y+25.,w-14.,hover_note,17,PAPER,heavy)

func _catalog() -> Array:
	return C.TOOLS if page=="tools" else (C.VEHICLES if page=="vehicles" else C.BUILD)

func _owned(index:int) -> bool:
	return (page=="tools" and index in run.d.tools) or (page=="vehicles" and not run.vehicle(index).is_empty())

func _wish_button(x:float,y:float,w:float,h:float,scope:String,key:Variant) -> void:
	var wish:Dictionary=run.d.wish
	var pinned:bool=not wish.is_empty() and scope==wish.page and key==wish.key
	btn(x,y,w,h,"Снять цель" if pinned else "Копить","wish",[scope,key],"selected" if pinned else "",16)

func _showroom() -> void:
	selected=clampi(selected,0,_catalog().size()-1)
	var x:=lx+14.
	var y:=ly+148.
	var w:=708.
	var h:=482.
	if page=="tools" and sample_stand:
		_draw_sample(x,y,w,h)
		_show_details(x+w+37.,y)
		_products(x,y+20.+h,1288.)
		return
	_paper(x,y,w,h)
	var center_point:=Vector2(x+w*.5,y+h*.5)
	var ink:=Color("#7661453b")
	for radius in [157.,189.]:
		draw_arc(center_point,radius,.12,TAU-.35,100,ink,1.,true)
	for k in range(60):
		var a:=Vector2.RIGHT.rotated(k*TAU/60.)
		draw_line(center_point+a*189.,center_point+a*(198. if k%5==0 else 193.),ink,1.,true)
	var code:String=["ИНСТРУМЕНТ","ТРАНСПОРТ","ОБОРУДОВАНИЕ"][0 if page=="tools" else (1 if page=="vehicles" else 2)]
	txt(x+25.,y+37.,"%s   /   %02d" % [code,selected+1],15,PATINA,heavy)
	hatch(x+w-82.,y+24.,7,Color("#927747"),4.,13.)
	var box:=Rect2(x+6.,y+13.,696.,456.)
	if preview.model and preview.page==page and preview.selected==selected:
		draw_texture_rect(preview.get_texture(),Rect2(box.position+Vector2(-6.,15.),box.size),false,Color("#3e281329"))
		draw_texture_rect(preview.get_texture(),box,false)
	else:
		tile(page,selected,box.grow(-64.))
	hero=Rect2(x,y,w,h)
	icon("rotate",Vector2(x+34.,y+h-32.),PATINA)
	txt(x+56.,y+h-26.,"Повернуть мышью",16,PATINA,heavy)
	if page=="tools":btn(x+w*.5-104.,y+h-58.,208.,46.,"Пробный удар","try_tool",selected,"",18)
	if preview.manual:
		var r:=Rect2(x+w-137.,y+h-54.,117.,40.)
		var hovered:=clickable(r,"restore_view")
		middle(r.position.x,r.position.y+26.,117.,"Сбросить",16,DARK if hovered else PATINA,heavy)
	else:
		for k in range(29):
			var dx:=x+w-175.+k*5.
			draw_line(Vector2(dx,y+h-22.),Vector2(dx,y+h-22.-(14. if k%7==0 else 6.)),PATINA)
	_show_details(x+w+37.,y)
	_products(x,y+20.+h,1288.)

func _products(x:float,y:float,w:float) -> void:
	var all:=_catalog()
	small_icon(Rect2(x-8.,y+35.,40.,55.),"prev","step",-1)
	small_icon(Rect2(x+w-33.,y+35.,40.,55.),"next","step",1)
	var span:float=(w-78.)/all.size()
	for j in range(all.size()):
		var r:=Rect2(x+42.+j*span,y,span-8.,128.)
		var h:=clickable(r,"select",j)
		var focus:=selected==j
		var own:=_owned(j)
		var equipped:bool=page=="tools" and j==run.d.tool
		var bg:=PANEL
		if h: bg=OVER
		if focus: bg=SELECTED
		slab(r,bg,11,AMBER if focus else (BRASS if h else Color.TRANSPARENT),2)
		if focus: panel(r.position.x+span*.5-21.,y,34.,4.,AMBER,2)
		var tile_area:=Rect2(r.position.x+7.,y+12.,r.size.x-14.,78.)
		tile(page,j,tile_area,Color.WHITE,not h)
		var words:String=SHORTS[page][j]
		middle(r.position.x+5.,y+114.,r.size.x-10.,words,16,AMBER if focus else (PAPER if h or own else SILVER),heavy)
		if own:
			var p:=Vector2(r.end.x-17.,y+17.)
			draw_circle(p,11.,BRASS if equipped else RAIL,true,-1.,true)
			icon("ok",p,DARK if equipped else LIGHT)
		if h:
			hint_rect=r
			hover_note=all[j][0]+"   ·   "+(("В руках" if equipped else "Куплено") if own else C.money(all[j][1]))

func _show_details(x:float,y:float) -> void:
	var data:Array=_catalog()[selected]
	var price:int=data[1]
	var own:=_owned(selected)
	var equipped:bool=page=="tools" and run.d.tool==selected
	var w:=533.
	txt(x,y+39.,data[0],32,PAPER,title,w)
	if page=="tools": _tools_panel(x,y)
	elif page=="vehicles": _vehicle_panel(x,y)
	else: _construction_panel(x,y)
	rule(x,y+357.,w)
	var act:="equip" if page=="tools" else ("call" if page=="vehicles" else "place")
	var caption:="Купить и взять" if page=="tools" else ("Купить с доставкой" if page=="vehicles" else "Выбрать место")
	if own:
		if page=="tools":
			icon("ok",Vector2(x+12.,y+393.),LIGHT)
			txt(x+35.,y+399.,"Сейчас в руках" if equipped else "В вашем рюкзаке",18,LIGHT,heavy)
			btn(x,y+423.,w,56.,"Уже в руках" if equipped else "Взять в руки",act,selected,"muted" if equipped else "amber",19)
		else:
			var car:Dictionary=run.vehicle(selected)
			var near:bool=car.pos.distance_to(game.player.position)<=6.5
			var can:bool=run.d.riding==-1
			var empty:bool=S.weight(car.stock)<.001
			var info:="Вагон № %03d    ·    %d м    ·    В кузове %s" % [C.index_at(car.pos.z)+1,roundi(car.pos.distance_to(run.d.player)),C.mass(S.weight(car.stock))]
			if not can: info="Вы уже за рулём. Для смены машины выйдите из кабины."
			elif not empty: info="Для вызова разгрузите кузов   ·   "+C.mass(S.weight(car.stock))
			txt(x,y+398.,info,17,SUB,heavy,w)
			btn(x,y+423.,w*.47,56.,"Вызвать сюда",act,selected,"focus" if empty and can else "muted")
			btn(x+w*.49,y+423.,w*.51,56.,"Сесть за руль","mount",selected,"amber" if near and can else "muted")
		return
	var long_way:bool=1 not in run.d.tools and not (page=="tools" and selected==1)
	var funds:bool=run.d.money+.0001>=price
	var driving:bool=run.d.riding>=0 and page!="tools"
	var enabled:=funds and not long_way and not driving
	txt(x,y+400.,C.money(price),27,AMBER,title,w*.47)
	var note:="Хватает на покупку" if funds else "Не хватает "+C.money(ceilf(price-run.d.money))
	if long_way: note="Сначала купите скребок"
	if driving: note="Выйдите из машины"
	right(x+w*.465,y+397.,w*.535,note,18,LIGHT if enabled else SILVER,heavy)
	bar(x,y+411.,w,run.d.money/maxf(1.,price),AMBER,4.,LINE)
	_wish_button(x+w-146.,y+428.,146.,53.,page,selected)
	if enabled: btn(x,y+428.,w-158.,53.,caption,act,selected,"amber",19)
	else:
		# У недоступной покупки нет активной области и реакции на наведение.
		btn(x,y+428.,w-158.,53.,"Недоступно" if driving or long_way else "Недостаточно средств",act,selected,"muted",18)
		icon("lock",Vector2(x+26.,y+453.),DIM)

func _tools_panel(x:float,y:float) -> void:
	var data:Array=C.TOOLS[selected]
	lines(x,y+73.,FIELD_NOTES[selected],528.,18,SILVER,25.)
	var yk:=y+127.
	var cap:=badge(x,yk,prefs.label("secondary"))
	txt(x+cap+11.,yk+19.,data[6],16 if selected>=8 else 17,BRASS,heavy,319.-cap)
	var current:int=run.d.tool
	var a:Vector3=game.player.miner.head(current,ice_sample,false)
	var b:Vector3=game.player.miner.head(selected,ice_sample,false)
	var held:Array=C.TOOLS[current]
	var pace:float=run.value("tempo")
	var aa:float=60./(held[2]+pace)
	var bb:float=60./(data[2]+pace)
	var sample:=Rect2(x+336.,y+121.,197.,38.)
	var over:=clickable(sample,"sample")
	slab(sample,OVER if over else PANEL,7)
	ice_chip(sample.position+Vector2(23.,20.),Color.hex(C.TINT[ice_sample]),.68)
	txt(sample.position.x+43.,sample.position.y+25.,C.ICE[ice_sample],16,PAPER,heavy,126.)
	_path(sample.position,[[169,17],[175,22],[181,17]],SUB)
	if over: hint_rect=sample; hover_note="Сменить сорт для сравнения"
	rule(x,y+172.,533.)
	txt(x,y+200.,"В руках",16,SUB,heavy)
	tile("tools",current,Rect2(x+80.,y+177.,35.,31.),Color.WHITE,false)
	txt(x+123.,y+200.,held[0],16,PAPER,heavy,231.)
	var treatment:int=game.route.local.state.jig if game.route.local.fixed() else 0
	var desc:="Выбрано"
	if treatment>0 and (current<6 or selected<6):desc=game.route.local.JIG[treatment]+" кромка ¹"
	right(x+350.,y+200.,183.,desc,16,AMBER,heavy)
	if treatment>0 and (current<6 or selected<6):
		var spot:=Rect2(x+357.,y+175.,176.,31.)
		if spot.has_point(mouse):
			hint_rect=spot
			hover_note="¹ Правка в «Инее» действует от лопатки до отбойника."
	var tests:Array=[["Ширина",a.z*2.,b.z*2.," м"],["Глубина",a.x,b.x," м"],["Ударов в минуту",aa,bb,""],["Дальность",run.range_of(current),run.range_of(selected)," м"]]
	for k in range(tests.size()):
		var item:Array=tests[k]
		var dy:=y+234.+33.*k
		var precision:=0 if k==2 else 2
		txt(x,dy,item[0],17,SUB,body,190.)
		right(x+175.,dy,124.,decimal(item[1],precision)+item[3],18,SILVER,heavy)
		icon("arrow",Vector2(x+333.,dy-6.),DIM)
		var better:bool=item[2]>item[1]+.0001
		var worse:bool=item[2]<item[1]-.0001
		if better or worse:
			var factor:float=item[2]/item[1]
			var amount:String=("+" if better else "−")+str(abs(roundi((factor-1.)*100.)))+"%"
			if factor>2.5: amount="×"+decimal(factor,1)
			middle(x+357.,dy,81.,amount,16,LIGHT if better else WARN,heavy)
		right(x+432.,dy,100.,decimal(item[2],precision)+item[3],19,PAPER,heavy)

func _fact(x:float,y:float,label:String,value:String,tone:Color=PAPER) -> void:
	txt(x,y,label,18,SUB,body,256.)
	right(x+242.,y,291.,value,19,tone,heavy)

func _vehicle_panel(x:float,y:float) -> void:
	var spec:Array=C.VEHICLES[selected]
	lines(x,y+81.,spec[4]+".",525.,20,SILVER,29.)
	rule(x,y+139.,533.)
	_fact(x,y+176.,"Вместимость кузова",C.mass(spec[2]*run.value("cargo")),BRASS)
	_fact(x,y+218.,"Скорость без ускорения",decimal(spec[3]*run.value("speed")*3.6,1)+" км/ч")
	_fact(x,y+260.,"Бортовая плавильня",C.mass(run.value("melt")*.75)+"/с" if selected>=4 else "Нет")
	var help:String="Передайте лёд в кузов клавишей "+prefs.label("transfer")+". Пустую машину можно вызвать из любой точки."
	if selected>=3: help=prefs.label("primary")+" очищает стенку, "+prefs.label("secondary")+" снимает лёд с крыши. Без прицела стрела найдёт цель сама."
	lines(x,y+301.,help,520.,17,SUB,23.)

func _construction_panel(x:float,y:float) -> void:
	lines(x,y+78.,C.BUILD[selected][2]+".",525.,20,SILVER,29.)
	rule(x,y+139.,533.)
	var count:=0
	for s in run.d.stations:
		if s.kind==selected: count+=1
	var props:Array=[
		["Скорость",C.mass(run.value("melt"))+"/с","Ёмкость",C.mass(run.value("tank"))],
		["Ёмкость",C.mass(run.value("tank")*2.*run.amount("line_buffer")),"Вход","Рюкзак, лента, робот"],
		["Скорость",C.mass(run.value("line"))+"/с","Длина","До %d м"%run.amount("line_span")],
		["Ковш",C.mass(260.*run.value("drill")*run.amount("relay_pack")),"За рейс","До 14% вагона"],
		["Кузов",C.mass(1750.*run.value("drill")*run.amount("relay_pack")),"Доставка","На плавильню"],
		["Ковш",C.mass(870.*run.value("drill")*run.amount("relay_pack")),"За рейс","До 14% вагона"]][selected]
	_fact(x,y+176.,props[0],props[1],BRASS)
	_fact(x,y+218.,props[2],props[3])
	_fact(x,y+260.,"Установлено",str(count))
	var tip:String="Выберите место на снегу. "+prefs.label("primary")+" подтверждает строительство, "+prefs.label("secondary")+" отменяет."
	if selected==2: tip="Сначала укажите контейнер, затем плавильню или второй контейнер на той же стороне пути."
	if selected>=3: tip="После установки задайте начало и длину участка в разделе «Управление»."
	lines(x,y+301.,tip,526.,17,SUB,23.)

func _close_stand()->void:
	if sample_stand:
		sample_stand.render_target_update_mode=SubViewport.UPDATE_DISABLED
		sample_stand.queue_free()
		sample_stand=null
		sample_box=Rect2()
		buttons.clear()

func _open_stand()->void:
	if sample_stand or page!="tools":return
	preview.held=false
	sample_stand=Stand.new()
	add_child(sample_stand)
	sample_stand.prepare(game,selected,ice_sample,0)
	buttons.clear()

func _draw_sample(x:float,y:float,w:float,h:float)->void:
	var desk:=sample_stand
	sample_box=Rect2(x+2.,y+56.,w-4.,336.)
	panel(x,y,w,h,INK,16,LINE)
	ice_chip(Vector2(x+29.,y+28.),Color.hex(C.TINT[ice_sample]),.82)
	txt(x+54.,y+35.,C.ICE[ice_sample]+"   /   Пробный удар",18,BRASS,heavy,w-245.)
	btn(x+w-167.,y+9.,151.,38.,"К модели","stand_back",null,"",16)
	var loaded:bool=desk.mode not in ["idle","ray","prepare","warming"] and desk.id==selected and desk.kind==ice_sample
	if loaded:
		draw_texture_rect(desk.get_texture(),sample_box,false)
		var cen:=sample_box.get_center()
		if desk.kg<=0.:
			draw_circle(cen,5.,Color("#1a2224ce"),true,-1.,true)
			draw_circle(cen,3.,PAPER,true,-1.,true)
		else:
			var line:="Снято   "+C.mass(desk.kg)
			var card:="В пустой рюкзак войдёт "+C.mass(desk.loaded) if desk.kg>desk.loaded+.0001 else "Поместится целиком"
			var wide:=maxf(length(line,22,title),length(card,16,heavy))+38.
			panel(x+17.,y+73.,wide,72.,Color("#0a1c18ed"),11)
			txt(x+34.,y+103.,line,22,PAPER,title)
			txt(x+34.,y+129.,card,16,AMBER if desk.kg>desk.loaded+.0001 else LIGHT,heavy)
			if not desk.previous.is_empty() and (desk.previous.tool!=selected or desk.previous.alt!=desk.alt):
				var mode_text:String=prefs.label("secondary" if desk.previous.alt else "primary")
				var word:String="До этого   ·   "+SHORTS.tools[desk.previous.tool]+"   "+mode_text+"    "+C.mass(desk.previous.kg)
				panel(x+17.,y+341.,length(word,16,heavy)+33.,36.,Color("#0a1c18dd"),9)
				txt(x+33.,y+365.,word,16,PAPER,heavy)
	else:
		middle(x,y+223.,w,"Готовим образец…",19,SILVER,heavy)
	var available:bool=loaded and desk.mode in ["ready","complete"]
	var a:String=prefs.label("primary")+"   Удар"
	var b:String=prefs.label("secondary")+"   Второй режим"
	btn(x+15.,y+405.,150.,50.,a,"test_strike",0,"focus" if available else "muted",17)
	btn(x+175.,y+405.,227.,50.,b,"test_strike",1,"" if available else "muted",17)
	if selected!=run.d.tool:
		btn(x+412.,y+405.,w-427.,50.,"Сравнить   ·   "+SHORTS.tools[run.d.tool],"sample_hand",run.d.tool,"" if available else "muted",17)
	else:middle(x+408.,y+436.,w-417.,"Выберите другой инструмент",16,SILVER,heavy)
	middle(x,y+475.,w,"Бесплатная проба. Лёд в рюкзак не попадёт.",15,SUB)

