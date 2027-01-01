extends RefCounted
## Рабочий лист с незавершёнными секциями. Индекс создаётся в момент
## обращения, а не для каждого такта игры. Не показывает будущие улики.
const C=preload("res://core/catalog.gd")
const Twin=preload("res://core/twin_head.gd")
const Rails=preload("res://core/rail_frame.gd")
const Comb=preload("res://core/comb.gd")
const H=preload("res://core/steam_hood.gd")
const R=preload("res://core/route_line.gd")

static func rig(i:int,d:Dictionary={})->String:
	if Twin.zone(i,d)>=0:return "Скоба с оптикой" if Twin.lit(i) else "Парная скоба"
	if H.zone(i,d)>=0:return "Паровой кожух"
	if Comb.zone(i)>=0:return "Гребёнка"
	if Rails.owner(i)>=0:return "Рама № %03d"%(Rails.owner(i)+1)
	return "Свободный путь"

static func draw(u,q,x:float,y:float)->void:
	var d:Dictionary=q.data()
	var path:Array=q.path
	u._paper(x,y,823.,681.,false)
	u.txt(x+38.,y+65.,"Лёд за спиной",29,u.INK,u.title)
	u.right(x+410.,y+61.,377.,"ДО № %03d   ·   ПРОПУЩЕНО %d"%[mini(d.best+1,R.limit(d)),path.size()],16,u.PATINA,u.heavy)
	u.rule(x+37.,y+87.,747.,Color(u.PATINA,.4))
	var labels:=["Вагон","Остаток льда","Участок","Оснащение"]
	for j in 4:u.txt(x+[50.,175.,380.,566.][j],y+132.,labels[j],16,u.PATINA,u.heavy)
	for j in 6:
		var step:int=q.sheet*6+j
		if step>=path.size():break
		var i:int=path[step]
		var at:=y+149.+j*72.
		var hover:bool=u.clickable(Rect2(x+29.,at,766.,64.),"line_select",i)
		var sel:bool=q.chosen==i
		u.panel(x+29.,at,766.,64.,u.SELECTED if sel else (u.SILVER if hover else Color("#f0e9d8")),7,u.PATINA if hover else Color.TRANSPARENT)
		var ink:Color=u.PAPER if sel else u.INK
		var amount:float=1.-d.progress.get(i,.0)
		u.txt(x+50.,at+40.,"№ %03d"%(i+1),19,ink,u.heavy)
		u.txt(x+175.,at+31.,("%.1f %%"%(amount*100.)).replace(".",","),18,ink,u.heavy)
		u.bar(x+175.,at+43.,156.,amount,u.AMBER if sel else u.PATINA,5.,Color(ink,.3))
		u.txt(x+378.,at+39.,C.NAMES[C.zone(i)],17,ink,u.heavy,180.)
		u.txt(x+566.,at+39.,rig(i,d),17,ink,u.heavy,213.)
	if path.is_empty():
		u.emblem(Vector2(x+415.,y+286.),47.,u.PATINA)
		u.middle(x+61.,y+397.,705.,"Все проверенные секции свободны",23,u.INK,u.heavy)
		u.middle(x+61.,y+436.,705.,"На следующей вылазке здесь будут видны пропуски.",17,u.PATINA)
	var count:=maxi(1,ceili(path.size()/6.))
	u.btn(x+30.,y+599.,191.,51.,"Предыдущие","line_group",-1,"" if q.sheet>0 else "muted",17)
	u.middle(x+246.,y+633.,325.,"Лист   %d  /  %d"%[q.sheet+1,count],18,u.PATINA,u.heavy)
	u.btn(x+604.,y+599.,191.,51.,"Следующие","line_group",1,"" if q.sheet+1<count else "muted",17)
	x+=845.
	u.panel(x,y,475.,681.,u.PANEL,13)
	u.txt(x+26.,y+52.,"ПУТЕВЫЕ СНИМКИ",15,u.BRASS,u.heavy)
	var choice:int=q.chosen
	var site:="Расчищено"
	var msg:="Если проехать с захватом, на крыше и в углах останется лёд. На лист попадут все пропуски, в том числе в старых районах."
	if choice>=0:
		site="№ %03d   /   %s"%[choice+1,rig(choice,d)]
		if Twin.zone(choice,d)>=0:
			var keys:String=u.prefs.label("primary")+" и "+u.prefs.label("secondary")
			if Twin.lit(choice):
				msg="На «Борее» или «Вихре» жмите %s вместе, едва точки войдут в полосу. Оптика даёт %d м форы. Задержались — сбросьте ход. На каждой паре нужен новый пуск."%[keys,Twin.LEAD]
			else:
				msg="Подведите «Борей» или «Вихрь» к стыку. Когда точки встретятся на приборе, нажмите одновременно "+keys+". Скоба пустит струи вдоль обоих вагонов."
		elif H.zone(choice,d)>=0:
			msg="На «Борее» или «Вихре» смотрите вдоль пути и держите %s и %s. У двух огней зажмите %s для глубокого реза. У одного отпустите, чтобы разогнаться."%[u.prefs.label("jump"),u.prefs.label("secondary"),u.prefs.label("sprint")]
		elif Twin.lit(choice):
			msg="Для парной расчистки здесь нужна оптика маяка. Загляните на Зеркальную у № 500. Без оптики лёд можно снять обычным способом."
		elif H._zone(choice,H.WITH_MOUNTAIN)>=H.HALLS.size():
			msg="На Горной у № 353 можно пустить пар к озеру. С ним здесь получится снимать лёд на ходу. Обычная расчистка доступна уже сейчас."
		elif Comb.zone(choice)>=0:msg="Косу ведите по колее. Можно зайти с обоих концов. Если пропустили зуб, сдайте назад тем же рычагом."
		elif Rails.owner(choice)>=0:msg="Оставьте машину у рамы. Проверьте радиус головки на пульте. С «Эхом» есть дальняя линия."
		else:msg="Можно вернуться с техникой или расчистить вручную. Совсем маленький остаток проще увидеть с земли."
		if R.warm(d,choice):msg+=" Здесь есть подогрев."
	u.txt(x+25.,y+104.,site,24,u.PAPER,u.title,423.)
	u.lines(x+26.,y+164.,msg,412.,19,u.SUB,29.)
	if choice>=0:
		u.btn(x+22.,y+332.,431.,55.,"Отметить на пути","line_mark",null,"focus")
		if d.riding>=0 and q.game.run.enabled("pilot"):
			u.btn(x+22.,y+399.,431.,55.,"Подвести машину","line_pilot")
			var can:bool=d.riding>=3 and q.game.run.enabled("pilot_blade")
			var room:bool=q.game.run.intake_space(q.game.run.vehicle(d.riding))>.001
			var label:="Вести и расчищать" if can and room else ("Кузов полон" if not room else "Нужны захват и тяжёлая машина")
			u.btn(x+22.,y+466.,431.,55.,label,"line_finish",null,"" if can and room else "muted")
		else:u.lines(x+26.,y+427.,"С «Проводником» можно отправиться прямо из кабины.",410.,17,u.SUB,25.)
	u.btn(x+22.,y+600.,431.,51.,"К сводке","line_call",null,"")
