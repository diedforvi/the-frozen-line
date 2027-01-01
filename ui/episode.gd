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
var radio_side:=0
var link_panel:=preload("res://ui/dispatcher.gd").new()
var film_table:=preload("res://ui/line_table.gd").new()
var film_no:=-1
var film_time:=.0
var film_running:=false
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
	if first!="":return [first,second]
	# Крупная надпись у рации иногда требует третьей строки.
	var parts:=[]
	var phrase:=""
	for word in words.split(" "):
		if phrase!="" and length(phrase+" "+word,sz,heavy)>limit:
			parts.append(phrase)
			phrase=""
		phrase+=(" " if phrase!="" else "")+word
	parts.append(phrase)
	return parts

func _words(row:Array,mid:float,bottom:float,wide:float,voiceover:=false,ambient:=false)->void:
	caption_area=Rect2()
	if row.is_empty():return
	if voiceover and (radio_side!=0 or ramp_screen.y>=bottom-235.):
		wide=minf(wide,center.x-120.)
	var zoom:float=prefs.opts.caption_scale
	var sz:=roundi((19. if ambient else (21. if voiceover else 25.))*zoom)
	var tag_size:=roundi(16.*zoom)
	var label:String=row[2].to_upper()
	var phrases:=_break_at(row[3],wide-52.,sz)
	var ht:=ceilf(sz*1.29)
	var inset:=28. if voiceover else 0.
	var w:=maxf(191.,length(label,tag_size,heavy)+inset+47.)
	for phrase in phrases:w=maxf(w,length(phrase,sz,heavy)+50.)
	w=minf(w,wide)
	var h:=28.+ht*phrases.size()+tag_size
	var x:=mid-w*.5
	var y:=bottom-h
	if voiceover:
		# Сдвигаем строку к краю, когда под ней оказался маркер льда.
		# Пока игрок ведёт прицел, удерживаем сторону до конца реплики.
		x=_radio_x(x,y,w,bottom)
	caption_area=Rect2(x,y,w,h)
	panel(x,y,w,h,LABEL,10)
	var tone:=Road.AMBER if voiceover else (AMBER if label.begins_with("ИЛЬЯ") else BRASS)
	var baseline:=y+10.+tag_size
	if voiceover:hatch(x+20.,baseline-13.,3,tone,4.,12.)
	txt(x+21.+inset,baseline,label,tag_size,tone,heavy,w-40.-inset)
	for j in phrases.size():
		txt(x+21.,baseline+ht*(j+1),phrases[j],sz,LETTER,heavy,w-40.)

func _radio_x(x:float,y:float,w:float,bottom:float)->float:
	var left:=28.
	var right_side:=size.x-w-28.
	if ramp_screen.y>=y-22. and ramp_screen.y<=bottom+22.:
		if radio_side==0 and ramp_screen.x>=x-70. and ramp_screen.x<=x+w+70.:
			radio_side=-1 if ramp_screen.x>=center.x else 1
		elif radio_side<0 and ramp_screen.x<=left+w+70.:radio_side=1
		elif radio_side>0 and ramp_screen.x>=right_side-70.:radio_side=-1
	return left if radio_side<0 else (right_side if radio_side>0 else x)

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
	var y:=center.y-244.-(77. if not m.caption.is_empty() else .0)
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
	# Холст растянется до тех же физических границ, что и текстура сцены.
	focus_area=Rect2(Vector2.ZERO,size)
	draw_texture_rect(m.screen.get_texture(),focus_area,false)
	var stripe:=size.y*.061
	panel(0.,0.,size.x,stripe,CINEMA_MATTE,0)
	panel(0.,size.y-stripe,size.x,stripe,CINEMA_MATTE,0)
	if m.fade>.0:panel(0.,0.,size.x,size.y,Color(CINEMA_MATTE,m.fade),0)
	if not m.paused:
		_time_card(m)
		_words(m.caption,center.x,size.y-stripe-14.,minf(914.,size.x*.72))
		if m.can_read() or m.studying():
			var verb:="Развернуть записку" if m.now<1.46 else "Рассмотреть записку"
			if m.studying():verb="Убрать в дело"
			var ht:=minf(43.,stripe-5.)
			btn(center.x-150.,size.y-(stripe+ht)*.5,300.,ht,prefs.label("interact")+"     "+verb,"paper",null,"",17)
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
		if m.f.replay and m.shot!="boxes":middle(.0,cy+6.,size.x,"Повтор   ·   "+_formatted(m.elapsed+m.now),16,BRASS,heavy)
	else:
		_take_pause(m)
		_words(m.caption,center.x,size.y-25.,minf(982.,size.x*.75))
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
	elif kind==3:
		for side in [-1.,1.]:
			var hub:=p+Vector2(side*19.,-6.)
			draw_circle(hub,16.,wash,false,3.,true)
			for k in 3:
				var ray:=Vector2.from_angle(k*TAU/3.+side*.55)
				draw_line(hub+ray*4.,hub+ray*12.,wash,4.,true)
			draw_line(hub+Vector2(side*14.,6.),p+Vector2(side*13.,22.),wash,2.,true)
		draw_line(p+Vector2(-13.,22.),p+Vector2(13.,22.),PATINA,4.,true)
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
		"Борис нашёл Павла Корнеева мёртвым на кухне. Они собирались съездить на переезд. А я всё откладывал встречу.",
		"С «Полярной стрелой» пропала его дочь. Каждый год 14 февраля Павел снимал переезд. Из двадцати семи плёнок я посмотрел четыре. Последняя запись в книжке — «Я нашёл её».",
		"Последний звонок длился сорок шесть минут. Вера соединила его по дальнему проводу. В пустой квартире я услышал, как в трубке звякнула ложка."]]
	if v.ribbon:
		rows.append(["Тонкий край","ИНЕЙ    /    ПОЧТОВЫЙ    /    № 001",
		"Лёд сняли до моего прихода. Вера сберегла мокрую ленту из двери. Чернила расплылись, бумага слиплась." if v.helped else "У ручки дрогнул бумажный хвостик. Вера поймала ленту. Хорошо, что Тимур нашёл в ящике эту детскую лопатку.",
		"Плафон загорелся со второго удара. А счётчик за спиной щёлкнул в обратную сторону. Было 27, стало 26." if v.panel else "Чтобы разобрать запись, нужен свет. Проверю аварийный рубильник изнутри. Он рядом с дверью, даже если бригада уже подала обычное питание.",
		"Две лисы смотрят в разные стороны. Дважды один номер, 032. Выйдя к трём окнам, я заказал оцифровку пятой плёнки." if v.panel else "Вход можно освободить отдельно. Тимур отметит вагон готовым, когда сойдёт весь лёд, включая крышу и колёса."])
	elif v.visited:
		rows[0][4]+=" В ресторане оба аппарата молчат."
	if v.panel:
		var first:="Провод идёт к ресторану. Между седьмым и двадцать первым замёрзли два контакта. Тимур пометил их на борту."
		var piece:="Лёд можно снять точно над контактом или доверить вагон технике. Оттиски с раскрытых крышек бригада передаст по рации."
		var last:="Обе линии выходят в один зал. На аппаратах висят бирки. Как понять, на какой из них звонит Вера?"
		if v.trace.has(6):first="Под стеклом у седьмого письмо Вере. Сортировщица опять получила два конверта на один вагон."
		if v.trace.has(20):
			piece="Красная жила от № 021 идёт в ресторан. В «Уликах» есть слепок печати с жилы и копия письма." if v.trace.has(6) else "Красная жила от № 021 идёт в ресторан. Слепок её печати у меня."
		if not Ch.Wire.whole(v):last="Нужен ток на обоих концах провода. Сначала вскрою лёд у № %03d."%(Ch.Wire.before(v)+1)
		elif v.near:last="Местный гудок. Вера не слышит. Номер один и тот же, а печати разные. Что там сортировщица разглядела на просвет?"
		if v.answer:
			first="Женщина ответила сразу. Я слышал её так же отчётливо, как Веру по рации. Но Вера продолжала звать ресторан."
			piece="В наушниках у Веры была тишина. Я спросил, кто у телефона. Она успела сказать только одно. «Только не кладите трубку!»"
			last="Вера оставила свою трубку на столе. Пойду вдоль провода. Хочу услышать, с чего начался этот разговор."
		rows.append(["Дальний провод","ПОЛЯРНАЯ СТРЕЛА    /    РЕСТОРАН    /    № 032",first,piece,last])
	if v.answer:
		var why:="На узловой почте пишут все звонки. Вера осталась на линии. Если уцелела хоть одна катушка…"
		var branch:="По схеме у оранжереи № 053 есть тепловое реле. Когда оно оттает, у двери сотого вагона будет легче колоть лёд."
		var what:="Можно пойти иначе. У сосен, на № 066, есть обходной провод. Рядом рычаг. Если перевести его к почте, смогу сдавать лёд прямо там."
		if Ch.Wire.branch(v):
			branch="Ток дошёл до узловой. Коммутатор над почтовой щелью. Чтобы услышать начало, нужно найти метку на ленте и подключить линию."
			what="У «Инея» два гнезда. Помню, какая печать стояла на моём аппарате в ресторане."
			if Ch.Wire.heat(v) and not v.trace.has(65):why="Обогрев от оранжереи работает. У № 100 можно снять лёд глубже. Если нужен рукав для груза, зайду ещё к № 066."
			elif v.trace.has(65) and not Ch.Wire.heat(v):why="У № 066 есть рычаг перевода рукава к сотому. Если понадобится ещё и обогрев входа, вскрою реле у оранжереи № 053."
			if v.console:
				why="Я успел только спросить, кто у телефона. Теперь мне нужны первые слова. На бирке уцелевшей записи дата — 15 февраля."
				branch="В центре каждой катушки кнопка для поиска метки. Под гнёздами те же лисы, что на телефонах в ресторане."
				what="Памятку с таблички над катушками я переписал в «Улики». Там же есть оттиск с красной жилы."
			if v.misses>0:what="Гудок вместо голоса. Лента дошла до отбоя или штекер соединил меня с местной линией? Сверю с «Уликами»."
		if v.exchange:
			why="На катушке уцелело самое начало разговора. На бирке 15 февраля. Это за день до последнего звонка Павла."
			branch="«Леночка? Я тебя, Лен, двадцать семь лет ищу»."
			what="«Пап, ты чего? Ты же сам меня вчера на вокзал отвёз». Сколько раз я слышал его голос на старых плёнках. Прослушаю ещё раз."
		rows.append(["Узловая почта","СЛУЖБА СВЯЗИ    /    № 100",why,branch,what])
	return rows

func _open_case(focus:int)->void:
	call_page=-1
	var count:=_case_pages().size()
	case_index=clampi(focus,0,count-1) if focus>=0 else count-1

func _film_select(j:int)->void:
	if page!="casebook" or not run.d.chapter.panel or j<0 or j>=run.d.chapter.line.posts.size():return
	game.chapter.stop_readback()
	call_page=-3
	film_no=j
	film_running=prefs.opts.motion
	film_time=.0 if film_running else 8.
	buttons.clear()

func _film_toggle()->void:
	if page!="casebook" or call_page!=-3:return
	if film_time>=8.:film_time=.0
	film_running=not film_running

func _film_desk(x:float,y:float,a:Dictionary)->void:
	film_table.contact_strip(self,a,film_no,film_time,Vector2(x+23.,y+11.))
	var status:="Повторить" if film_time>=8. else ("Пауза" if film_running else "Продолжить")
	btn(x+24.,y+552.,182.,50.,"←   Предыдущая","case_film",film_no-1,"" if film_no>0 else "muted",16)
	btn(x+214.,y+552.,188.,50.,status,"case_toggle",null,"focus",17)
	btn(x+410.,y+552.,177.,50.,"Следующая   →","case_film",film_no+1,"" if film_no+1<a.posts.size() else "muted",16)
	btn(x+615.,y+552.,204.,50.,"К записям","case_air",-1,"",16)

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
	var can_go:bool=game.can_travel(target)
	var parked:int=game.parked_for_case()
	var old:bool=game.can_travel(v.return_to) and run.d.riding<0 and (parked>=0 or C.index_at(game.player.position.z)!=v.return_to)
	panel(x,y,423.,624.,PANEL,13)
	txt(x+24.,y+40.,"ПРОВОЖАЮЩИЕ   /   ГЛАВА 1",15,AMBER,heavy)
	txt(x+23.,y+84.,Cuts.CHAPTER,28,PAPER,title)
	for k in 4:
		var at:=Vector2(x+16.,y+102.+k*68.)
		var area:=Rect2(at,Vector2(391.,61.))
		var known:=k<rows.size()
		var over:=clickable(area,"case_pick",k) if known else false
		slab(area,SELECTED if idx==k else (OVER if over else DARK),9,BRASS if idx==k else LINE)
		if known:
			var watched:=Ch.watched(v,Ch.CLIPS[k])
			icon("ok" if watched else "pin",at+Vector2(29,30),BRASS if watched else AMBER)
			txt(at.x+57.,at.y+25.,rows[k][0],18,PAPER,heavy,316.)
			var info:="В работе" if not watched else ("Сцену можно посмотреть" if Ch.CLIPS[k] in v.skipped else "Запись в деле")
			txt(at.x+57.,at.y+48.,info,15,SUB,heavy)
		else:
			icon("lock",at+Vector2(29,30),DIM)
			txt(at.x+57.,at.y+37.,"Лист %02d    ·    Нет записи"%(k+1),17,DIM,heavy)
	rule(x+21.,y+379.,382.)
	txt(x+25.,y+412.,"НА ЛИНИИ" if v.exchange else "ТЕКУЩЕЕ ДЕЛО",15,AMBER,heavy)
	txt(x+25.,y+449.,Ch.objective(run.d),19,PAPER,heavy,373.)
	if target>=0:
		var label:="Перейти к № %03d"%(target+1) if can_go else "Отметить на карте"
		if can_go and run.d.riding>=0:label="Выйти у № %03d"%(target+1)
		btn(x+20.,y+472.,214.,48.,label,"case_travel",null,"amber",16)
		btn(x+244.,y+472.,160.,48.,"Скрыть цель" if v.pinned and run.d.assignment<0 else "Следить","case_pin",null,"",16)
		if not old:
			var lead:="Синяя отметка спасателей означает, что вагон проверили. На колёсах ещё может лежать лёд."
			if run.d.riding>=0 and can_go:
				lead="Машина остановится у № %03d. После осмотра сможете вернуться в кабину через дело. Груз останется в кузове."%(C.index_at(game.player.position.z)+1)
			elif run.d.assignment>=0:
				lead="Сейчас отмечен наряд. Выберите «Следить», чтобы увидеть цель дела. К прежнему наряду можно будет вернуться."
			elif v.panel and not v.answer and not Ch.Wire.whole(v):
				lead="Крышки на борту № 007 и № 021. Можно начать с любой. Письмо и слепок печати останутся в разделе «Улики»."
			elif target in [52,65]:
				btn(x+20.,y+544.,383.,47.,"Выбрать "+("лесной обход № 066" if target==52 else "оранжерею № 053"),"case_branch",65 if target==52 else 52,"",16)
				lead=""
			elif v.panel and not run.can_relocate():
				lead=prefs.label("tech")+"   К пустому кузову можно отнести лёд. Вызовите сани возле нужного вагона."
				if run.d.vehicles.is_empty():lead=prefs.label("tech")+"   Пустые сани приедут к вагону. В кузов помещается %d кг льда. Цена %s."%[C.VEHICLES[0][2],C.money(C.VEHICLES[0][1])]
			elif v.panel:lead="Пустую плавильню можно подтянуть к месту работ. Сначала заберите деньги за воду."
			lines(x+24.,y+550.,lead,377.,16,SUB,22.)
	elif v.exchange:
		btn(x+20.,y+472.,383.,48.,prefs.label("dispatch")+"    Путевая связь","connect",null,"focus",17)
		if not old:lines(x+25.,y+551.,"На планшете бригады — новые материалы и записи с линии. Связь есть в любой кабине.",371.,16,SUB,23.)
	if old:
		var back:="Назад к вагону № %03d"%(v.return_to+1)
		if parked>=0:back=("В кабину" if parked>0 else "К саням")+"   ·   № %03d"%(v.return_to+1)
		btn(x+20.,y+544.,383.,49.,back,"case_return",null,"",17)
	x+=445.
	_paper(x,y,843.,624.,false)
	var count:int=v.line.posts.size() if v.panel else 0
	if call_page==-3 and film_no>=0 and film_no<count:
		_film_desk(x,y,v.line)
		return
	hatch(x+41.,y+35.,7,PATINA,5.,15.)
	if not v.trace.is_empty() or v.panel:
		btn(x+632.,y+23.,172.,46.,"Улики" if call_page!=-2 else "К делу Ильи","case_air",-2 if call_page!=-2 else -1,"",16)
	if not v.echoes.is_empty():
		btn(x+432.,y+23.,186.,46.,"Журнал связи   %d"%v.echoes.size() if call_page<0 else "К делу Ильи","case_air",v.echoes.size()-1 if call_page<0 else -1,"",16)
		if call_page>=0:
			_transcript(x,y,v.echoes)
			return
	if call_page==-2:
		_evidence_sheet(x,y)
		return
	if count>0:btn(x+125.,y+23.,292.,46.,"Плёнки    ·    оцифровано %d из 27"%count,"case_film",count-1,"",16)
	else:txt(x+130.,y+50.,"И. СЕРОВ      /      ПОЛЕВЫЕ ЗАПИСИ",15,PATINA,heavy)
	_art_stamp(Vector2(x+695.,y+125.),idx)
	txt(x+40.,y+113.,chosen[0],32,INK,title,597.)
	txt(x+41.,y+156.,chosen[1],16,PATINA,heavy)
	rule(x+42.,y+182.,759.,Color(PATINA,.4))
	var at:=y+221.
	for j in range(2,5):
		at=lines(x+43.,at,chosen[j],742.,20,INK,28.,body)+15.
	rule(x+42.,y+517.,759.,Color(PATINA,.45))
	if played and idx==0 and count>=5:
		btn(x+41.,y+541.,232.,55.,"Смотреть сцену" if clip in v.skipped else "Пересмотреть сцену","watch",clip,"",17)
		btn(x+284.,y+541.,281.,55.,"Записка с пятой коробки","case_note",null,"",17)
		btn(x+576.,y+541.,223.,55.,"Последние 8 секунд","case_film",4,"",17)
	elif played:
		btn(x+41.,y+541.,350.,55.,"Смотреть сцену" if clip in v.skipped else "Пересмотреть сцену","watch",clip,"",19)
		txt(x+414.,y+575.,_formatted(Cuts.length_of(clip)),18,PATINA,heavy)
		if idx==0:btn(x+495.,y+541.,290.,55.,"Записка с пятой коробки","case_note",null,"",17)
		else:txt(x+503.,y+575.,"Без перемещения",17,PATINA,heavy)
	else:
		if idx==3 and target in [52,65] and (old or run.d.riding>=0):
			btn(x+41.,y+541.,397.,54.,"Выбрать "+("лесной обход № 066" if target==52 else "оранжерею № 053"),"case_branch",65 if target==52 else 52,"",17)
		elif _can_request(idx,v):
			_help_strip(x,y,idx,v)
			return
		else:txt(x+42.,y+572.,"Запись появится после встречи на линии.",18,PATINA,heavy)
	if idx!=0 or not played:right(x+662.,y+575.,127.,"Лист %02d"%(idx+1),15,PATINA,heavy)

func _can_request(idx:int,v:Dictionary)->bool:
	if idx==2:return Ch.Wire.connected(v) and not v.answer
	return idx==3 and v.answer and Ch.Wire.branch(v) and not v.exchange

func _request_help(action:String,idx:int)->void:
	var v:Dictionary=run.d.chapter
	if page!="casebook" or idx!=case_index or call_page!=-1 or not _can_request(idx,v):return
	var device:="phone" if idx==2 else "contact"
	var level:=device+"_hint"
	var reveal:=device+"_help"
	match action:
		"case_help":
			if v[level]!=0:return
			v[level]=1
		"case_answer":
			if v[level]<1:return
			v[level]=2
			v[reveal]=true
		"case_hide":v[reveal]=false
	# Оставляем лист открытым. Настройки HUD, закреплённый наряд
	# и выбор игрока показывать ли цель при этом не меняются.
	buttons.clear()

func _answer_visible(idx:int,v:Dictionary)->bool:
	if not _can_request(idx,v):return false
	if idx==2:return v.phone_hint==2 and v.phone_help
	return v.contact_hint==2 and v.contact_help

func _guidance_on(v:Dictionary)->bool:
	return v.pinned and run.d.assignment<0 and run.d.objective and prefs.opts.hints

func _help_strip(x:float,y:float,idx:int,v:Dictionary)->void:
	var level:int=v.phone_hint if idx==2 else v.contact_hint
	if level==0:
		btn(x+41.,y+542.,247.,53.,"Получить подсказку","case_help",idx,"",17)
		txt(x+313.,y+575.,"Сначала вопрос. Ответ останется скрыт.",17,PATINA,heavy,465.)
		return
	# Вторая кнопка смещена к другому краю страницы. Двойной щелчок
	# по запросу вопроса не открывает ответ.
	var direct:=_answer_visible(idx,v)
	var heading:="ПОДСКАЗКА"
	var question:="Куда загнут хвост у лисы на красной жиле? Сравните с бирками у звонков."
	var label:="Показать ответ"
	if idx==3:
		question="С чего начинается звонок? Найдите его метку в памятке, а печать с телефона — под гнездом."
		if not v.console:question="Зачем Илья ищет запись? Осмотрите табличку над катушками. Какие печати стояли на телефонах?"
	if direct:
		heading="ОТВЕТ     /     "+("МЕТКА В ВАГОНЕ" if _guidance_on(v) else "ТОЛЬКО В ДЕЛЕ")
		question="За столиками снимите трубку «Ресторан II». На бирке у звонка хвост лисы загнут вправо."
		if idx==3:question="Нажмите кнопку с двумя чертами в центре левой катушки. Вставьте штекер в правое гнездо."
		label="Скрыть ответ"
	var left:=x+(283. if direct else 42.)
	txt(left,y+542.,heading,14,PATINA,heavy)
	lines(left,y+568.,question,518.,17,INK,23.,heavy)
	btn(x+(41. if direct else 580.),y+542.,222.,53.,label,"case_hide" if direct else "case_answer",idx,"",17)

# Весь разговор помещается над ползунком времени. Сначала убираем
# пустое место между блоками, лишь затем уменьшаем шрифт при необходимости.
func _transcript_layout(text:Array)->Dictionary:
	var zoom:float=prefs.opts.caption_scale
	var sz:=roundi(20.*zoom)
	var tag:=roundi(15.*zoom)
	while true:
		var step:=ceilf(sz*1.22)
		var total:=0
		for row in text:total+=paragraph(row[3],730.,sz).size()
		var height:float=(total-text.size())*step+text.size()*(sz+5.)+sz*.34
		var gap:=minf(43.,(332.-height)/maxi(1,text.size()-1))
		if gap>=tag+10. or sz<=20:
			return {"font":sz,"tag":tag,"step":step,"gap":gap,"last":height+gap*(text.size()-1)}
		sz-=1
	return {}

func _transcript(x:float,y:float,archive:Array)->void:
	var k:=clampi(call_page,0,archive.size()-1)
	var tag:String=archive[k]
	var text:Array=Airlog.LINES[tag]
	var playing:bool=game.chapter.readback==tag
	var duration:float=text[-1][1]
	var layout:=_transcript_layout(text)
	txt(x+130.,y+50.,"РАЦИЯ    /    УЧАСТОК «ИНЕЙ»",15,PATINA,heavy)
	txt(x+40.,y+114.,Airlog.TITLE[tag],31,INK,title,636.)
	right(x+628.,y+107.,167.,"%02d   /   %02d"%[k+1,archive.size()],17,PATINA,heavy)
	rule(x+42.,y+139.,759.,Color(PATINA,.4))
	var at:=y+174.
	for row in text:
		var phase:bool=playing and game.chapter.listen_at>=row[0] and game.chapter.listen_at<=row[1]
		var top:float=at-layout.tag
		txt(x+44.,at,str(row[2]).to_upper(),layout.tag,PATINA,heavy)
		at=lines(x+44.,at+layout.font+5.,row[3],730.,layout.font,INK,layout.step,body)-layout.step
		if phase:draw_rect(Rect2(x+29.,top,4.,at+8.-top),PATINA)
		at+=layout.gap
	rule(x+42.,y+518.,759.,Color(PATINA,.39))
	btn(x+41.,y+541.,242.,55.,"Остановить" if playing else "По репликам","case_listen",tag,"",18)
	txt(x+302.,y+576.,_formatted(game.chapter.listen_at if playing else duration),18,PATINA,heavy)
	if playing:draw_rect(Rect2(x+42.,y+516.,759.*clampf(game.chapter.listen_at/duration,.0,1.),3.),PATINA)
	if archive.size()>1:
		btn(x+404.,y+541.,205.,55.,"Предыдущая","case_air",posmod(k-1,archive.size()),"",16)
		btn(x+619.,y+541.,182.,55.,"Следующая","case_air",posmod(k+1,archive.size()),"",16)

func _line_focus(i:int,v:Dictionary)->int:
	# Номер физической цели появляется только при открытом ответе.
	# Промахи и прослушанные реплики сами по себе не ставят метку.
	if not _guidance_on(v):return -1
	if i==31 and _answer_visible(2,v):return 1
	if i==99 and _answer_visible(3,v):
		return 1 if v.tape_mark==Ch.Wire.CALL_MARK else 2
	return -1

func _on_line()->void:
	if not game.playing or not game.player:return
	var v:Dictionary=run.d.chapter
	var i:=C.index_at(game.player.position.z)
	var above:float=size.y-(150. if run.d.riding>=0 else (132. if length(hud_action,18,heavy)>595. else 96.))
	if prompt_area.has_area():above=minf(above,prompt_area.position.y-12.)
	var center_x:=center.x
	if run.d.riding>=3:center_x+=78.
	if not game.chapter.channel.caption.is_empty():
		_words(game.chapter.channel.caption,center_x,above,minf(761.,size.x*.52),true)
	else:
		caption_area=Rect2()
		radio_side=0
	var stop=game.route.land.halt
	if run.d.riding<0 and stop and stop.here(game.player.position):
		var line:Array=stop.conversation.current()
		if not line.is_empty() and caption_area==Rect2() and not Stops.quiet(run.d):
			_words([0.,0.,Staff.STAFF[line[0]][0],line[1]],center.x,minf(above,size.y-132.),minf(815.,size.x*.6),false,true)
		return
	if link_panel.hud(self,game.dispatch):return
	if game.placement>=0 or v.exchange or not run.d.objective or not prefs.opts.hints or v.reaction>0.:return
	if game.player.position.x>10.9 and absf(game.player.position.z)<46.:return
	if not v.pinned or run.d.assignment>=0:return
	var active:bool=game._in_saloon(i)
	var tag:=Ch.objective(run.d)
	var hint:String=prefs.label("worklog")+"   Дело Ильи"
	var dest:=Ch.target(run.d)
	var deflect:bool=i!=dest
	var p:Vector3=game.player.position
	var tutorial:=not S.Power.intro(run,i,game.route.ramp_blocked(i)).is_empty()
	if i==0 and tutorial and game.chapter.channel.current!="load":
		if active and not v.panel and game.route.cars.has(0):_wire_aim(game.route.cars[0].breaker_pos(),"Щиток у выхода",.0)
		return
	if deflect:
		var aim:=Vector3(1.7,1.98,-20.*dest+5.8)
		if dest in Ch.Wire.POINTS:aim=Ch.Wire.center(dest)
		var dist:=roundi(aim.distance_to(p))
		var short:="№ %03d  ·  %s"%[dest+1,Ch.Wire.LABELS.get(dest,"Почта")]
		var initial:="↑"
		var side:Vector3=game.player.camera.to_local(aim)
		if absf(side.x)>absf(side.z)*.55:initial="←" if side.x<0. else "→"
		elif side.z>0.:initial="↓"
		tag="%s     %s    ·    %d м"%[initial,short,dist]
		if dest in [52,65]:tag=initial+"  %d м   ·   "%dist+("№ 053   Обогрев" if dest==52 else "№ 066   Рукав")
		if i==Ch.ENGINE and v.crew_hold:
			if run.d.riding>=3:return
			tag="Ограждение   ·   "+Ch.objective(run.d)
		if v.panel and not v.answer and i==31 and not Ch.Wire.whole(v):
			tag="Обрыв   ·   "+Ch.objective(run.d)
		if v.panel and not v.answer and i==31 and active:hint=prefs.label("worklog")+"   К обрыву"
	if i==0 and not v.panel:
		if not active:tag="Войти в почтовый" if v.ribbon else "Сколите лёд у ручки"
		elif game.route.cars.has(0):
			tag="Щиток у двери"
			_wire_aim(game.route.cars[0].breaker_pos(),"Щиток у выхода",.0)
	if active and i==31 and Ch.Wire.connected(v) and not v.answer:
		tag="Сравните письмо и бирки" if v.near else "Осмотрите бирки у звонков"
		if _line_focus(i,v)>=0:
			tag="«Ресторан II» за столиками"
			if game.route.services.has(31):_wire_aim(game.route.services[31].clue.far_point(),"Ресторан II")
	elif not active and i==31 and dest==31:tag="Войдите в вагон-ресторан"
	if i==99 and dest==99:
		tag="Обогрев   ·   У двери глубже скол" if Ch.Wire.heat(v) and not run.d.cars.get(99,{}).get("open",false) else "Войти в узловую почту"
		if active:
			tag="Метка на катушке" if not v.tape_mark else "Сверьте печати"
			if v.receiver==0:tag="Отбой   ·   Две улики"
			var device:=_line_focus(i,v)
			if device>=0:
				tag="Правое гнездо" if device==1 else "Две черты на левой катушке"
				if game.route.services.has(99):_wire_aim(game.route.services[99].clue.jack_point(device),tag)
	if i in S.Rarities.LOTS and active and not run.d.discoveries.has(i) and i!=99:return
	if not active and i in Ch.Wire.BAYS and game.route.services.has(i) and run.d.riding<0:
		var bay=game.route.services[i].clue.bay
		var point:=Ch.Wire.center(i)
		var near:bool=absf(p.z-point.z)<5.2 and p.x>1.5
		var vital:bool=i==dest or i in [6,20] and not v.answer or i in [52,65] and v.answer
		var forward:bool=i==31 and v.fork or i==99 and v.bypass
		if not v.trace.has(i) and (i in Ch.Wire.POINTS and vital or forward):
			if near:
				tag=("Вскрыть рукав" if forward else "Сколите лёд") + "   ·   № %03d"%(i+1)
				_wire_aim(bay.mark(game.route.fields[i]),"Рукав" if forward else Ch.Wire.LABELS[i])
			else:_marker(point,"Приём льда" if forward else Ch.Wire.LABELS[i],Road.AMBER)
		elif near and v.trace.has(i):
			if i in [20,65] and Ch.Wire.assigned(v,i):
				tag="Рычаг   ·   Рукав к № %03d"%(Ch.Wire.other(i)+1)
				_wire_aim(point,"Рычаг")
			elif i==6 and v.trace.has(6) and not v.answer:tag="Письмо   ·   Под стеклом № 007"
			elif forward and Ch.Wire.assigned(v,i):tag=prefs.label("transfer")+"   Приём у окна № %03d"%(i+1)
			elif i==20 and v.fork:tag="У № 032 вскройте рукав у двери"
			elif i==65 and v.bypass:tag="У № 100 вскройте рукав у двери"
	if game.chapter.channel.current=="load":tag=prefs.label("tech")+"   Сани к вагону   ·   %s"%C.money(C.VEHICLES[0][1])
	elif game.chapter.channel.current=="complete" and v.cursor<11.7:return
	elif i==0 and not game.chapter.channel.caption.is_empty():return
	if run.d.riding>=0 and deflect and game.can_travel(dest):
		hint=prefs.label("worklog")+"   Туда и обратно"
	if prefs.opts.large_hud:
		_large_goal(tag,hint)
		return
	var words:=tag+"     /     "+hint
	var w:=minf(468.,length(words,16,heavy)+46.)
	var x:=size.x-28.-w
	panel(x,goal_y,w,36.,Color("#15161af0"),9)
	draw_circle(Vector2(x+17.,goal_y+18.),4.,Road.AMBER)
	txt(x+31.,goal_y+24.,words,16,Road.BRASS,heavy,w-42.)

var art_seals:={}
func _impression(p:Vector2,size_px:float,right_tail:bool,tilt:=.0)->void:
	if not art_seals.has(right_tail):
		var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="384" height="384" viewBox="-192 -192 384 384">'+preload("res://story/switchboard/dispatch.gd")._stamp(right_tail).replace("black","#853824").replace("white","#f0e2c5")+'</svg>'
		var sheet:=Image.new()
		if sheet.load_svg_from_string(svg)!=OK:return
		sheet.generate_mipmaps()
		art_seals[right_tail]=ImageTexture.create_from_image(sheet)
	draw_set_transform(p,tilt)
	draw_texture_rect(art_seals[right_tail],Rect2(-Vector2.ONE*size_px*.5,Vector2.ONE*size_px),false,Color(1.,1.,1.,.86))
	draw_set_transform(Vector2.ZERO)

func _read_letter()->void:
	panel(.0,.0,size.x,size.y,Color("#081614b6"),0)
	var x:=center.x-350.
	var y:=center.y-217.
	_paper(x,y,700.,430.,false)
	txt(x+48.,y+65.,"Вере лично",34,INK,title)
	txt(x+48.,y+106.,"ИЗ-ПОД СТЕКЛА   /   № 007",16,PATINA,heavy)
	rule(x+48.,y+129.,605.,Color(PATINA,.42))
	lines(x+48.,y+181.,Ch.Wire.LETTER_TEXT,602.,24,INK,34.,body)
	_impression(Vector2(x+116.,y+344.),134.,false,-.16)
	_impression(Vector2(x+218.,y+348.),134.,true,.17)
	txt(x+333.,y+330.,"Копия сохранена в деле",17,PATINA,heavy)
	btn(x+332.,y+348.,321.,53.,"Вернуться к вагону","back",null,"",18)

func _evidence_sheet(x:float,y:float)->void:
	var v:Dictionary=run.d.chapter
	txt(x+130.,y+50.,"ОТТИСКИ   /   ОСМОТР",15,PATINA,heavy)
	txt(x+39.,y+115.,"Вдоль провода",31,INK,title)
	if v.console:txt(x+381.,y+109.,"№ 100   ·   "+Ch.Wire.TAPE_NOTE,17,INK,heavy,419.)
	var route:=[0,6,20,31,52,65,99]
	var marks:=[v.panel,v.trace.has(6),v.trace.has(20),v.answer,v.trace.has(52),v.trace.has(65),v.exchange]
	var pts:=[Vector2(75,183),Vector2(198,183),Vector2(319,183),Vector2(443,183),Vector2(593,148),Vector2(593,225),Vector2(747,183)]
	var origin:=Vector2(x,y)
	var idle:=Color(PATINA,.27)
	for pair in [[0,1],[1,2],[2,3],[3,4],[3,5],[4,6],[5,6]]:
		var a:int=pair[0]
		var b:int=pair[1]
		var color:=PATINA if marks[a] and marks[b] else idle
		var m:Vector2=pts[a].lerp(pts[b],.5)
		var dy:float=pts[b].y-pts[a].y
		var path:=PackedVector2Array([origin+pts[a],origin+m-Vector2(23.,dy*.5),origin+m+Vector2(23.,dy*.5),origin+pts[b]])
		draw_polyline(path,color,4.,true)
	for k in route.size():
		var p:Vector2=origin+pts[k]
		var known:bool=k<4 or v.answer or marks[k]
		var ink:=PATINA if marks[k] else (Color("#a1472a") if Ch.target(run.d)==route[k] else Color("#817964"))
		draw_circle(p,16.,FOG)
		draw_circle(p,13.,ink,false,3.,true)
		if marks[k]:draw_circle(p,7.,ink)
		middle(p.x-49.,p.y+39.,98.,"%03d"%(route[k]+1) if known else "···",17,ink,heavy)
	rule(x+39.,y+286.,768.,Color(PATINA,.45))
	var text:="Осмотрите правый борт у седьмого вагона. Из-под стекла торчит конверт."
	if v.trace.has(6):
		text=Ch.Wire.LETTER_TEXT
		_impression(Vector2(x+656.,y+369.),112.,false,-.22)
		_impression(Vector2(x+743.,y+371.),112.,true,.115)
	txt(x+41.,y+325.,"№ 007   /   "+("ПИСЬМО ВЕРЕ" if v.trace.has(6) else "ПОДО ЛЬДОМ"),16,PATINA,heavy)
	lines(x+42.,y+357.,text,558.,19,INK,25.,body)
	rule(x+39.,y+449.,768.,Color(PATINA,.45))
	txt(x+41.,y+486.,"№ 021   /   "+("КРАСНАЯ ЖИЛА" if v.trace.has(20) else "ОПЛЁТКА ПОДО ЛЬДОМ"),16,PATINA,heavy)
	if v.trace.has(20):
		_impression(Vector2(x+717.,y+530.),146.,true,-.09)
		var detail:="Красный провод идёт в ресторан. На второй печати лиса повёрнута в другую сторону."
		if v.answer:detail="Точно такая же печать была на бирке у телефона, в котором я услышал голос."
		lines(x+42.,y+522.,Ch.Wire.STAMP+" "+detail,551.,19,INK,25.,body)
	else:lines(x+42.,y+520.,"Под красным колпаком у двери зажало контакт. На крышке обычно остаётся заводское клеймо.",706.,20,INK,27.,body)

func _wire_aim(at:Vector3,label:String,cutoff:=2.6)->void:
	var cam:Camera3D=game.player.camera
	if not cam.is_position_in_frustum(at):
		_marker(at,label,Road.AMBER,cutoff)
		return
	var pt:=cam.unproject_position(at)
	if pt.y<138. or pt.y>size.y-164.:return
	if pt.distance_squared_to(center)<196.:return
	for col in [Color("#161718"),Road.AMBER]:
		draw_arc(pt,12.,.0,TAU,32,col,4.6 if col!=Road.AMBER else 2.1,true)
