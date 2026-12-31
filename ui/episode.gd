extends "res://ui/orders.gd"
## Журнал хранит только доступные Илье факты. Второй просмотр не даёт
## предметов, не переключает питание и не переносит положение игрока.
const Ch=preload("res://core/chapter.gd")
const Cuts=preload("res://story/sequence.gd")
const CINEMA_MATTE=Color("#090d10")
const LABEL=Color("#14191beb")
const LETTER=Color("#f8f2e7")
const Airlog=preload("res://story/channel.gd")
var case_index:=0
var call_page:=-1
var caption_area:=Rect2()
var focus_area:=Rect2()

func _formatted(t:float)->String:
	var n:=floori(t)
	return "%02d:%02d"%[n/60,n%60]

func _break_at(words:String,limit:float,sz:int)->Array:
	if length(words,sz,heavy)<=limit:return [words]
	var ideal:=INF
	var first:=""
	var second:=""
	for j in range(1,words.length()-1):
		if words[j]!=" ":continue
		var part:=words.left(j)
		var a:=length(part,sz,heavy)
		var b:=length(words.substr(j+1),sz,heavy)
		if a>limit or b>limit:continue
		var score:=absf(a-b)+(.0 if part[-1] in ["?",".",",","!","…"] else 95.)
		if score<ideal:
			first=part
			second=words.substr(j+1)
			ideal=score
	return [first,second] if not first.is_empty() else [words]

func _words(row:Array,mid:float,bottom:float,wide:float,voiceover:=false)->void:
	caption_area=Rect2()
	if row.is_empty():return
	var sz:=18 if voiceover else 24
	var label:String=row[2].to_upper()
	var phrases:=_break_at(row[3],wide-52.,sz)
	var ht:=25. if voiceover else 32.
	var w:=maxf(191.,length(label,15,heavy)+66.)
	for phrase in phrases:w=maxf(w,length(phrase,sz,heavy)+50.)
	w=minf(w,wide)
	var h:=12.+ht*phrases.size()+32.
	var x:=mid-w*.5
	var y:=bottom-h
	caption_area=Rect2(x,y,w,h)
	panel(x,y,w,h,LABEL,10)
	var tone:=Road.AMBER if voiceover else (AMBER if label.begins_with("ИЛЬЯ") else BRASS)
	var stripe:=x+21.
	if voiceover:
		for j in 5:
			var half:=2.+fposmod(5.*sin(clock*6.+1.72*j),4.)
			draw_line(Vector2(stripe+j*4.,y+20.-half),Vector2(stripe+j*4.,y+20.+half),tone,2.)
		stripe+=28.
	txt(stripe,y+25.,label,15,tone,heavy,w-40.)
	for j in phrases.size():
		txt(x+21.,y+24.+(j+1)*ht,phrases[j],sz,LETTER,heavy,w-40.)

func _time_card(director)->void:
	var name_tag:String=director.shot
	if not Cuts.SUPERS.has(name_tag):return
	var words:Array=Cuts.SUPERS[name_tag]
	var moment:float=director.now
	if name_tag=="forest":
		var alpha:=smoothstep(.85,2.1,moment)*(1.-smoothstep(5.41,6.42,moment))
		var tx:=size.x*.078
		var ty:=size.y*.325
		var rect:=Rect2(0.,0.,size.x*.583,size.y)
		draw_texture_rect(curtain,rect,false,Color(1.,1.,1.,.63*alpha))
		txt(tx+4.,ty,words[0],21,Color(AMBER,alpha),heavy)
		txt(tx,ty+76.,words[1],54,Color(LETTER,alpha),title)
		return
	if moment>4.18:return
	var weight:=smoothstep(.03,.54,moment)*(1.-smoothstep(3.43,4.18,moment))
	var y:=size.y*.106
	var x:=size.x*.052
	var w:=maxf(length(words[0],24,title),length(words[1],18,heavy))+49.
	var h:=86. if not words[1].is_empty() else 55.
	panel(x,y,w,h,Color(LABEL,weight*.84),8)
	panel(x,y+12.,4.,h-24.,Color(AMBER,weight),2)
	txt(x+22.,y+36.,words[0],24,Color(LETTER,weight),title)
	txt(x+23.,y+66.,words[1],18,Color(SILVER,weight),heavy)

func _take_pause(m)->void:
	panel(.0,.0,size.x,size.y,Color("#060f10b5"),0)
	var x:=center.x-249.
	var y:=center.y-244.
	panel(x,y,498.,488.,DARK,18,LINE)
	hatch(x+30.,y+27.,7,AMBER,4.,12.)
	txt(x+95.,y+39.,"ВОЗВРАТ К СЦЕНЕ" if m.loaded else "ПАУЗА    /    ПРОВОЖАЮЩИЕ",15,SILVER,heavy)
	txt(x+30.,y+93.,Ch.COURSE[Ch.CLIPS.find(m.f.id)],25,PAPER,title,443.)
	bar(x+30.,y+118.,315.,(m.elapsed+m.now)/m.duration,AMBER,4.)
	right(x+324.,y+125.,142.,_formatted(m.elapsed+m.now)+"   /   "+_formatted(m.duration),16,SUB,heavy)
	btn(x+29.,y+153.,440.,50.,"Продолжить","resume",null,"amber")
	btn(x+29.,y+213.,440.,48.,"Смотреть с начала","again")
	var word:="Вернуться в дело" if m.f.replay else ("К рубильнику" if m.f.id=="switch" and (m.f.shot==0 or m.lever()) else "Пропустить сцену")
	if m.f.fast and m.lever():word="Потяните рубильник после паузы"
	btn(x+29.,y+271.,440.,48.,word,"skip",null,"muted" if m.f.fast and m.lever() else "")
	btn(x+29.,y+329.,440.,48.,"Сохранить","save")
	btn(x+29.,y+387.,440.,48.,"Сохранить и выйти в меню","home")
	middle(x+29.,y+465.,440.,"Дело можно перечитать в журнале",16,SUB,heavy)

func _movie()->void:
	var m=game.chapter
	panel(.0,.0,size.x,size.y,CINEMA_MATTE,0)
	if not m.screen:return
	var h:=size.y
	var w:float=h*m.screen.size.x/m.screen.size.y
	focus_area=Rect2(center.x-w*.5,.0,w,h)
	draw_texture_rect(m.screen.get_texture(),focus_area,false)
	var stripe:=size.y*.061
	panel(0.,0.,size.x,stripe,CINEMA_MATTE,0)
	panel(0.,size.y-stripe,size.x,stripe,CINEMA_MATTE,0)
	if m.fade>.0:panel(0.,0.,size.x,size.y,Color(CINEMA_MATTE,m.fade),0)
	if not m.paused:
		_time_card(m)
		_words(m.caption,center.x,size.y-stripe-14.,minf(914.,size.x*.72))
		if m.frozen or m.lever():
			var dial:bool=m.frozen
			var action:="Позвонить в Иней" if dial else "Тянуть рубильник   ·   Держать"
			var act:="dial" if dial else "pull"
			var y:=size.y-stripe-95.
			btn(center.x-197.,y,394.,57.,prefs.label("interact")+"     "+action,act,null,"amber",20)
			if not dial:bar(center.x-191.,y+67.,382.,clampf((m.now-Cuts.SEIZED_AT)/(Cuts.CLOSED_AT-Cuts.SEIZED_AT),.0,1.),BRASS,6.)
		var cy:float=size.y-stripe*.5
		var hint:String=prefs.label("menu")+"   Пауза"
		var area:=Rect2(23.,cy-21.,length(hint,16,heavy)+36.,42.)
		var over:=clickable(area,"pause")
		middle(area.position.x,cy+6.,area.size.x,hint,16,SHINE if over else SUB,heavy)
		if not m.f.fast:
			hint=prefs.label("jump")+("   Держать для выхода" if m.f.replay else "   Держать для пропуска")
			var bw:=length(hint,16,heavy)+46.
			area=Rect2(size.x-25.-bw,cy-21.,bw,42.)
			over=clickable(area,"skip")
			middle(area.position.x,cy+6.,bw,hint,16,SHINE if over else SUB,heavy)
			if m.skip_age>0.:bar(area.position.x+20.,cy+13.,bw-40.,m.skip_age/.52,BRASS,3.)
		if m.f.replay:middle(.0,cy+6.,size.x,"Повтор   ·   "+_formatted(m.elapsed+m.now),16,BRASS,heavy)
	else:_take_pause(m)
	if m.saved!=.0:
		middle(.0,stripe*.5+6.,size.x,"Сцена сохранена" if m.saved>0. else "Не удалось сохранить",16,LIGHT if m.saved>0. else WARN,heavy)

func _art_stamp(p:Vector2,kind:int)->void:
	var wash:=Color(PATINA,.57)
	draw_circle(p,51.,wash,false,2.,true)
	draw_circle(p,46.,wash,false,1.,true)
	if kind==0:
		for q in 7:
			var a:=TAU*q/7.
			draw_circle(p+Vector2.from_angle(a)*26.,8.,wash,false,3.,true)
		draw_circle(p,6.,wash,false,3.,true)
	elif kind==1:
		for k in range(-1,2):
			draw_rect(Rect2(p.x-9.+k*24.,p.y-16.,18.,30.),wash,true)
			draw_rect(Rect2(p.x-7.+k*24.,p.y-14.,14.,8.),Color("#d6c9ad"))
		draw_line(p+Vector2(-30,20),p+Vector2(30,20),wash,2.)
	else:
		draw_arc(p+Vector2(0.,2.),27.,PI+.34,TAU-.34,36,wash,8.,true)
		for s in [-1,1]:
			draw_circle(p+Vector2(s*26,-7),9.,PATINA)
		draw_circle(p+Vector2(0,13),15.,wash,false,6.,true)
	for k in 4:
		draw_line(p+Vector2(28.,8.*k-9.),p+Vector2(79.,8.*k-9.),wash,1.4)

func _case_pages()->Array:
	var v:Dictionary=run.d.chapter
	var rows:=[
		["Звонок из квартиры","17 ФЕВРАЛЯ 2041    /    ТАЛЬВИНСК",
		"Борис нашёл Павла Корнеева на кухне. Они собирались ехать на переезд. А я всё откладывал встречу.",
		"Павел носил мне плёнки с 2015 года. Из двадцати семи посмотрел четыре. На каждой коробке одно число, 14 февраля.",
		"Последний звонок длился сорок шесть минут. Вера соединила его по дальнему проводу. В пустой квартире я услышал, как в трубке звякнула ложка."]]
	if v.ribbon:
		rows.append(["Тонкий край","ИНЕЙ    /    ПОЧТОВЫЙ    /    № 001",
		"Лёд сняли до моего прихода. Вера сберегла мокрую ленту из двери. Чернила расплылись, бумага слиплась." if v.helped else "У ручки дрогнул бумажный хвостик. Вера поймала ленту. Хорошо, что Тимур нашёл в ящике эту детскую лопатку.",
		"Плафон загорелся со второго удара. А счётчик за спиной щёлкнул в обратную сторону. Было 27, стало 26." if v.panel else "Чтобы разобрать запись, нужен свет. Проверю аварийный рубильник изнутри. Он рядом с дверью, даже если бригада уже подала обычное питание.",
		"Две лисы смотрят в разные стороны. Дважды один номер, 032. Выйдя к трём окнам, я заказал оцифровку пятой плёнки." if v.panel else "Вход можно освободить отдельно. Тимур отметит вагон готовым, когда сойдёт весь лёд, включая крышу и колёса."])
	elif v.visited:
		rows[0][4]+=" В ресторане оба аппарата молчат."
	if v.panel:
		rows.append(["Дальний провод","ПОЛЯРНАЯ СТРЕЛА    /    РЕСТОРАН    /    № 032",
		"Два аппарата. Ближний для местных вызовов. За столиками ещё один, с медным звонком." if v.visited else "Обе печати ведут в вагон-ресторан. Вера будет вызывать его с поста в Инее. Договорились встретиться на линии.",
		"Женщина ответила сразу. Я слышал её так же отчётливо, как Веру по рации. Но Вера продолжала звать ресторан." if v.answer else "Можно открыть только вход. Если технику уже отправили вперёд, приёмник останется на месте.",
		"В наушниках у Веры была тишина. Я спросил, кто у телефона. Она попросила только об одном." if v.answer else "Подниму трубку сам. По рации до Веры достанет и отсюда."])
	return rows

func _open_case(focus:int)->void:
	call_page=-1
	var count:=_case_pages().size()
	case_index=clampi(focus,0,count-1) if focus>=0 else count-1

func _casebook()->void:
	var rows:=_case_pages()
	var v:Dictionary=run.d.chapter
	var idx:=clampi(case_index,0,rows.size()-1)
	var chosen:Array=rows[idx]
	var clip:String=Ch.CLIPS[idx]
	var played:=Ch.watched(v,clip)
	var x:=bx
	var y:=by+3.
	var target:=Ch.target(run.d)
	var can_go:bool=game.can_travel(target) and run.d.riding<0
	var old:bool=game.can_travel(v.return_to) and run.d.riding<0 and C.index_at(game.player.position.z)!=v.return_to
	panel(x,y,423.,624.,PANEL,13)
	txt(x+24.,y+40.,"ПРОВОЖАЮЩИЕ   /   ГЛАВА 1",15,AMBER,heavy)
	txt(x+23.,y+84.,Cuts.CHAPTER,28,PAPER,title)
	for k in 3:
		var at:=Vector2(x+16.,y+111.+k*83.)
		var area:=Rect2(at,Vector2(391.,74.))
		var known:=k<rows.size()
		var over:=clickable(area,"case_pick",k) if known else false
		slab(area,SELECTED if idx==k else (OVER if over else DARK),9,BRASS if idx==k else LINE)
		if known:
			var watched:=Ch.watched(v,Ch.CLIPS[k])
			icon("ok" if watched else "pin",at+Vector2(29,37),BRASS if watched else AMBER)
			txt(at.x+57.,at.y+30.,rows[k][0],18,PAPER,heavy,316.)
			var info:="В работе" if not watched else ("Сцену можно посмотреть" if Ch.CLIPS[k] in v.skipped else "Запись в деле")
			txt(at.x+57.,at.y+55.,info,15,SUB,heavy)
		else:
			icon("lock",at+Vector2(29,37),DIM)
			txt(at.x+57.,at.y+43.,"Лист %02d    ·    Нет записи"%(k+1),17,DIM,heavy)
	rule(x+21.,y+379.,382.)
	txt(x+25.,y+412.,"НА ЛИНИИ" if v.answer else "ТЕКУЩЕЕ ДЕЛО",15,AMBER,heavy)
	txt(x+25.,y+449.,Ch.objective(run.d),19,PAPER,heavy,373.)
	if target>=0:
		var label:="Перейти к № %03d"%(target+1) if can_go else "Отметить на карте"
		btn(x+20.,y+472.,214.,48.,label,"case_travel",null,"amber",16)
		btn(x+244.,y+472.,160.,48.,"Скрыть цель" if v.pinned and run.d.assignment<0 else "Следить","case_pin",null,"",16)
		if not old:
			var lead:="Синяя отметка спасателей означает, что вагон проверили. На колёсах ещё может лежать лёд."
			if run.d.riding>=0 and (v.crew_hold or run.d.cleared==C.COUNT):
				lead="Выйдите из машины. Снова откройте дело и перейдите к вагону. Здесь же можно будет вернуться к машине."
			elif run.d.assignment>=0:
				lead="Сейчас отмечен наряд. Выберите «Следить», чтобы увидеть цель дела. К прежнему наряду можно будет вернуться."
			elif v.panel and not run.can_relocate():
				lead=prefs.label("tech")+"   К пустому кузову можно отнести лёд. Вызовите сани возле нужного вагона."
				if run.d.vehicles.is_empty():lead=prefs.label("tech")+"   Пустые сани приедут к вагону. В кузов помещается %d кг льда. Цена %s."%[C.VEHICLES[0][2],C.money(C.VEHICLES[0][1])]
			elif v.panel:lead="Пустую плавильню можно подтянуть к месту работ. Сначала заберите деньги за воду."
			lines(x+24.,y+550.,lead,377.,16,SUB,22.)
	elif not old:
		lines(x+25.,y+496.,"Бригада сняла ограждение у локомотива. Можно продолжить расчистку и подготовить весь состав к отправлению.",371.,17,SUB,26.)
	if old:btn(x+20.,y+544.,383.,49.,"Назад к вагону № %03d"%(v.return_to+1),"case_return",null,"",17)
	x+=445.
	_paper(x,y,843.,624.,false)
	hatch(x+41.,y+35.,7,PATINA,5.,15.)
	if not v.echoes.is_empty():
		btn(x+432.,y+23.,186.,46.,"Журнал связи   %d"%v.echoes.size() if call_page<0 else "К делу Ильи","case_air",v.echoes.size()-1 if call_page<0 else -1,"",16)
		if call_page>=0:
			_transcript(x,y,v.echoes)
			return
	txt(x+130.,y+50.,"И. СЕРОВ      /      ПОЛЕВЫЕ ЗАПИСИ",15,PATINA,heavy)
	_art_stamp(Vector2(x+721.,y+96.),idx)
	txt(x+40.,y+113.,chosen[0],32,INK,title,597.)
	txt(x+41.,y+156.,chosen[1],16,PATINA,heavy)
	rule(x+42.,y+182.,759.,Color(PATINA,.4))
	var at:=y+227.
	for j in range(2,5):
		at=lines(x+43.,at,chosen[j],741.,21,INK,30.,body)+18.
	rule(x+42.,y+517.,759.,Color(PATINA,.45))
	if played:
		btn(x+41.,y+541.,350.,55.,"Смотреть сцену" if clip in v.skipped else "Пересмотреть сцену","watch",clip,"",19)
		txt(x+414.,y+575.,_formatted(Cuts.length_of(clip)),18,PATINA,heavy)
		txt(x+503.,y+575.,"Без перемещения",17,PATINA,heavy)
	else:
		txt(x+42.,y+572.,"Запись появится после встречи на линии.",18,PATINA,heavy)
	right(x+662.,y+575.,127.,"Лист %02d"%(idx+1),15,PATINA,heavy)

func _transcript(x:float,y:float,archive:Array)->void:
	var k:=clampi(call_page,0,archive.size()-1)
	var tag:String=archive[k]
	var text:Array=Airlog.LINES[tag]
	var playing:bool=game.chapter.readback==tag
	var duration:float=text[-1][1]
	var voiced:=text.any(func(a):return a.size()>=5)
	txt(x+130.,y+50.,"РАЦИЯ    /    УЧАСТОК «ИНЕЙ»",15,PATINA,heavy)
	txt(x+40.,y+114.,Airlog.TITLE[tag],31,INK,title,636.)
	right(x+628.,y+107.,167.,"%02d   /   %02d"%[k+1,archive.size()],17,PATINA,heavy)
	rule(x+42.,y+139.,759.,Color(PATINA,.4))
	var at:=y+180.
	for row in text:
		var phase:bool=playing and game.chapter.listen_at>=row[0] and game.chapter.listen_at<=row[1]
		if phase:draw_rect(Rect2(x+29.,at-13.,4.,49.),PATINA)
		txt(x+44.,at,str(row[2]).to_upper(),15,PATINA,heavy)
		at=lines(x+44.,at+28.,row[3],730.,20,INK,26.,heavy if phase else body)+34.
	rule(x+42.,y+518.,759.,Color(PATINA,.39))
	if voiced:
		btn(x+41.,y+541.,242.,55.,"Остановить" if playing else "Прослушать","case_listen",tag,"",18)
		txt(x+302.,y+576.,_formatted(game.chapter.listen_at if playing else duration),18,PATINA,heavy)
		if playing:draw_rect(Rect2(x+42.,y+516.,759.*clampf(game.chapter.listen_at/duration,.0,1.),3.),PATINA)
	else:txt(x+41.,y+575.,"Текстовая запись",17,PATINA,heavy)
	if archive.size()>1:
		btn(x+404.,y+541.,205.,55.,"Предыдущая","case_air",posmod(k-1,archive.size()),"",16)
		btn(x+619.,y+541.,182.,55.,"Следующая","case_air",posmod(k+1,archive.size()),"",16)

func _on_line()->void:
	if not game.playing or not game.player:return
	var v:Dictionary=run.d.chapter
	var i:=C.index_at(game.player.position.z)
	var above:float=size.y-(135. if run.d.riding>=0 else 96.)
	var center_x:=center.x
	if run.d.riding>=3:center_x+=78.
	if not game.chapter.channel.caption.is_empty():
		_words(game.chapter.channel.caption,center_x,above,minf(761.,size.x*.52),true)
	else:caption_area=Rect2()
	if game.placement>=0 or v.answer or not run.d.objective or not prefs.opts.hints:return
	if game.player.position.x>10.9 and absf(game.player.position.z)<46.:return
	if not v.pinned or run.d.assignment>=0:return
	var active:bool=game._in_saloon(i)
	var tag:=Ch.objective(run.d)
	var hint:String=prefs.label("worklog")+"   Дело Ильи"
	var dest:=Ch.target(run.d)
	var deflect:bool=i!=dest
	if deflect:
		var dist:=absi(roundi(game.player.position.z+20.*dest-5.8))
		var short:="№ 032  ·  Ресторан" if dest==31 else "№ 001  ·  Почта"
		var initial:="→" if game.player.camera.global_basis.z.z*(game.player.position.z+20.*dest)<.0 else "↑"
		var side:Vector3=game.player.camera.to_local(Vector3(1.7,1.98,-20.*dest+5.8))
		if absf(side.x)>absf(side.z)*.55:initial="←" if side.x<0. else "→"
		elif side.z>0.:initial="↓"
		tag="%s     %s    ·    %d м"%[initial,short,dist]
	if i==Ch.ENGINE and v.crew_hold:
		if run.d.riding>=3:return # Назначение уже видно на приборе комбайна.
		tag="Ограждение   ·   "+Ch.objective(run.d)
	var p:Vector3=game.player.position
	var tutorial:=not S.Power.intro(run,i,game.route.ramp_blocked(i)).is_empty()
	if i==0 and not v.panel:
		if tutorial:return
		if not active:
			tag="Войти в почтовый" if v.ribbon else "Сколите лёд у ручки"
		elif game.route.cars.has(0):
			tag="Щиток у двери"
			_marker(game.route.cars[0].breaker_pos(),"Аварийный свет",Road.AMBER)
	if i==31 and v.panel:
		if not active:tag="Войдите в вагон-ресторан"
		elif game.route.services.has(31) and v.near:
			var service=game.route.services[31]
			if service.get("clue") and service.clue.has_method("far_point"):
				_marker(service.clue.far_point(),"Дальний аппарат",Road.AMBER)
	if i==0 and tutorial and v.panel:return
	if i in S.Rarities.LOTS and active and not run.d.discoveries.has(i):return
	var words:=tag+"     /     "+hint
	var w:=minf(468.,length(words,16,heavy)+46.)
	var x:=size.x-28.-w
	panel(x,goal_y,w,36.,Color("#15161af0"),9)
	draw_circle(Vector2(x+17.,goal_y+18.),4.,Road.AMBER)
	txt(x+31.,goal_y+24.,words,16,Road.BRASS,heavy,w-42.)
