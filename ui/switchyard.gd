extends "res://ui/talk.gd"
## Цех. Привязка всех команд по id сохраняется при удалении соседнего узла.
func _cargo_control(s:Dictionary,x:float,y:float) -> void:
	var net=game.logistics.net
	var routing:bool=s.kind in [2,4] and run.enabled("dispatch")
	var selected_mask:int=net.accepts(s)
	panel(x,y,324.,328.,PANEL,12)
	txt(x+20.,y+37.,"Принимать" if routing else "Запас по сортам",19,PAPER,title,282.)
	if routing:
		btn(x+169.,y+10.,66.,36.,"Все","sort",[s.id,-1],"selected" if selected_mask==63 else "",15)
		btn(x+241.,y+10.,65.,36.,"Сброс","sort",[s.id,-2],"",14)
	var total:=S.weight(s.stock)
	for k in range(6):
		var yy:=y+54.+k*44.
		var on:bool=selected_mask&(1<<k)!=0
		var text_color:=PAPER if not routing or on else DIM
		if routing:
			var r:=Rect2(x+12.,yy,300.,39.)
			var hover:=clickable(r,"sort",[s.id,k])
			slab(r,OVER if hover else (SELECTED if on else INK),7,BRASS if hover else (EDGE if on else LINE),1)
		else:bar(x+21.,yy+35.,282.,s.stock[k]/maxf(total,.001),Color.hex(C.TINT[k]).lerp(BRASS,.45),3.)
		var p:=Vector2(x+31.,yy+19.)
		if routing:
			draw_circle(p,9.,BRASS if on else DIM,on,-1. if on else 1.5,true)
			if on:
				draw_polyline(PackedVector2Array([p+Vector2(-4.,0.),p+Vector2(-1.,3.),p+Vector2(4.,-3.)]),INK,2.,true)
		else:
			draw_circle(p,5.,Color.hex(C.TINT[k]),true,-1.,true)
		txt(x+51.,yy+25.,C.ICE[k],16,text_color,heavy,136.)
		right(x+180.,yy+25.,119.,C.mass(s.stock[k]),16,BRASS if s.stock[k]>.001 else DIM,heavy)

func _route_card(s:Dictionary,x:float,y:float) -> void:
	var net=game.logistics.net
	var owned:bool=run.enabled("dispatch")
	var kg:=S.weight(s.stock)
	var reversing:bool=s.get("reversing",false)
	txt(x+25.,y+146.,"№ %02d    →    № %02d    ·    %.1f м" % [s.from,s.to,s.length],20,PAPER,heavy)
	right(x+327.,y+146.,224.,"%s м/с"%decimal(net.line_speed(),1),17,BRASS,heavy)
	txt(x+25.,y+191.,"На ленте   "+C.mass(kg),17,SUB)
	right(x+263.,y+191.,287.,"Доставлено   "+C.mass(s.get("delivered",0.)),16,SUB)
	bar(x+25.,y+207.,525.,s.travel if kg>.000001 else .0,WARN if reversing else BRASS)
	txt(x+25.,y+252.,"Привод   "+C.mass(run.value("line"))+"/с",17,BRASS,heavy)
	var n:int=s.get("reroutes",0)
	if n>0:right(x+281.,y+252.,269.,"Возвратов   %d"%n,16,SILVER,heavy)
	if owned:
		if run.enabled("line_hub"):
			var standby:bool=net.standby(s)
			btn(x+24.,y+276.,257.,44.,"Обычная лента","standby",[s.id,false],"selected" if not standby else "",16)
			btn(x+290.,y+276.,260.,44.,"Запасной путь","standby",[s.id,true],"selected" if standby else "",16)
			var hint:="Резерв забирает подходящий сорт, если основные выходы заполнены или выключены." if standby else "Ленты делят груз по сортам. При отказе приёмника партия вернётся к стрелке."
			if net.branches.get(s.from,[]).size()<2:hint="Для обхода проложите из того же контейнера вторую ленту. Выберите для неё запасной путь."
			lines(x+25.,y+349.,hint,520.,16,SUB,22.)
		else:
			btn(x+24.,y+276.,526.,44.,"Развилки   ·   К грузовой стрелке","tech_jump","line_hub","",16)
			lines(x+25.,y+351.,"Слева выберите нужные сорта. Изменения действуют со следующей загрузки ленты.",510.,16,SUB,22.)
		btn(x+24.,y+399.,526.,44.,"Вернуть груз на склад и остановить","reclaim",s.id,"" if kg>.000001 else "muted",16)
	else:
		lines(x+25.,y+306.,"«Север» открывает выбор сортов для курьеров и лент, а также возврат груза с остановленной линии.",499.,17,SUB,25.)
		btn(x+24.,y+382.,526.,49.,"Открыть чертёж «Севера»","tech_jump","dispatch","",16)

func _store_card(s:Dictionary,x:float,y:float) -> void:
	var count:int=game.logistics.net.branches.get(s.id,[]).size()
	txt(x+24.,y+208.,"Выходы    %d / %d"%( [count,int(run.amount("line_hub"))] ),17,BRASS,heavy)
	right(x+218.,y+208.,331.,"Максимум   %d м"%run.amount("line_span"),17,SUB,heavy)
	if count>0:
		for j in count:
			var line=game.logistics.net.branches[s.id][j]
			var label:String="К № %02d    ·    %s"%( [line.to,game.logistics.net.status(line)] )
			if game.logistics.net.standby(line):label="Резерв    "+label
			btn(x+24.,y+220.+36.*j,526.,33.,label,"open_station",line.id,"",15)
	else:
		lines(x+24.,y+248.,"В строительстве выберите конвейер. Укажите сначала этот склад, затем плавильню или второй склад.",505.,17,SUB,25.)

