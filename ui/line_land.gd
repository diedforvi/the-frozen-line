extends "res://ui/line_art.gd"
## Две оптические копии, прозрачный план и печатная лента.

func _neg(x:float,y:float,east:bool,minute:int,blind:=false)->void:
	xf(Vector2(x,y))
	var city:=Color("#75857a")
	rect(0,0,350,291,Color("#a3ae9d"))
	for j in 17:
		seg(1.,9.+9.*j,349.,9.+9.*j,Color(SHEET,.021*j),9.)
	dot(102.,48.,24.,Color(WHITE,.28))
	tree_line(6.,157.,330.,38.,Color("#88958a"))
	if east:
		for j in 5:
			var h:=59.+sin(2.12*j)*21.
			var xx:=j*52.+4.
			rect(xx,166.-h,46.,h,city)
			shape([Vector2(xx-4.,167.-h),Vector2(xx+21.,147.-h),Vector2(xx+50.,167.-h)],INK)
			for row in int(h/23.):
				for col in 3:rect(xx+5.+col*13.,178.-h+row*18.,7.,11.,PAPER)
		tower(139.,164.,122.,Color("#495f57"))
	else:
		rect(0,158.,240.,31.,Color("#97afa6"))
		for j in 23:
			var xx:=11.+fmod(117.*j,182.)
			seg(xx,162+sin(j)*8.,xx+22.,162.+sin(j)*8.,Color(PAPER,.5),1.)
	rect(0.,177.,350.,114.,Color("#d4d1bd"))
	# Одинаковая перспектива платформы даёт неподвижный ориентир.
	for j in 5:seg(0.,195.+j*23.,322.,167.+j*13.,Color(INK,.3),1.2)
	for j in [17.,31.]:
		seg(3.,186.+j,250.,164.+j,INK,2.)
	seg(40.,194.,40.,55.,INK,5.)
	seg(34.,56.,115.,55.,INK,4.)
	seg(40.,84.,73.,55.,INK,2.)
	clock(101.,94.,37.,minute)
	shape([Vector2(234.,55.),Vector2(350.,33.),Vector2(350.,271.),Vector2(234.,216.)],INK)
	shape([Vector2(228.,58.),Vector2(232.,47.),Vector2(348.,24.),Vector2(350.,39.)],COAL)
	rect(252.,83.,83.,89.,Color("#c6baa0"),4,COAL)
	if blind:
		rect(252.,83.,83.,84.,Color("#baa685"),2,INK)
		for j in 9:seg(254.,89.+j*8.,333.,89.+j*8.,Color("#8d826b"),1.7)
		seg(252.,154.,336.,154.,COAL,4.)
		seg(320.,141.,320.,171.,PAPER,1.8)
		dot(320.,171.,3.,PAPER)
	else:man(294.,186.,86.,Color("#494942"),.0,false)
	rect(237.,159.,113.,47.,PATROL)
	seg(236.,167.,347.,187.,PAPER,2.)
	seg(243.,206.,344.,242.,COPPER,3.)
	dot(279.,244.,19.,COAL)
	dot(279.,244.,9.,DIM)
	if east:
		var px:float=165.+(minute-9)*24.
		man(px,262.,123.,COAL,.72)
		seg(px-5.,161.,px+23.,186.,Color("#ed5830"),4.)
		seg(px+23.,186.,px+9.,197.,Color("#ed5830"),3.2)
		rect(px+14.,178.,28.,21.,INK,3)
		dot(px+40.,187.,7.,COAL)
		dot(px+24.,188.,5.,PALE)
	noise(0.,0.,350.,291.)
	xf()

func negatives()->void:
	stock()
	var m:int=9 if k=="picture" else int(W.TIMES[b.x].right(2))
	for side in 2:
		var x:=25.+378.*side
		rect(x-7,25.,364.,356.,Color(COAL,.23),2)
		rect(x-8,20.,364.,357.,SHEET)
		_neg(x,27.,side==1,9 if side==0 else m,side==1 and k=="clock" and W.SHADE[b.x])
		write(x+11.,356.,"АРХИВ   /   КОПИЯ" if side==0 else "№ 110    /    НЕГАТИВ",15,DIM)
		write(x+270.,357.,"19:%02d"%(9 if side==0 else m),19,INK)
	if k=="picture":caption("У одной платформы два разных берега.")
	else:
		rect(18.,397.,759.,110.,COAL,6)
		for j in 31:
			for yy in [404.,492.]:rect(29.+j*24.,yy,13.,8.,PAPER,1)
		for j in 4:tag(36.+j*184.,423.,170.,56.,"Кадр %02d"%(12+j),j,b.x==j,18)

const AT_WINDOW=preload("res://story/reels/ticket.res")
const ON_AIR=preload("res://story/reels/interview.res")

func ticket()->void:
	stock(false)
	rect(26.,21.,744.,195.,PAPER,3)
	rect(26.,21.,744.,38.,PATROL)
	write(48.,48.,"ОЛЬХОВАЯ",20,SHEET,-1.,u.title)
	write(235.,47.,"АРХИВ   /   КАССА № 2",16,SHEET)
	write(546.,47.,"КВИТАНЦИЯ    04832",16,SHEET)
	for j in 3:seg(47.,98.+35.*j,748.,98.+35.*j,Color(INK,.24))
	write(48.,88.,"Отпечаток перрона   ·   14 февраля 2014 г.",18)
	write(496.,88.,"1 экз.",17)
	write(48.,124.,"Выдано",16,DIM)
	write(215.,124.,"17 февраля 2041 г.",19)
	write(48.,159.,"Получил",16,DIM)
	write(215.,159.,"П. Корнеев",20,INK,-1.,u.title)
	write(48.,194.,"Дежурная",16,DIM)
	write(215.,194.,"С. Б. Веденина",18)
	seal(Vector2(568.,129.),"ВЫДАНО",140.,-.22)
	noise(27.,22.,741.,191.,.47)
	for i in 2:
		var x:=26.+380.*i
		rect(x,233.,364.,258.,COAL,5,DIM)
		u.draw_texture_rect(AT_WINDOW if i==0 else ON_AIR,Rect2(x+9.,242.,346.,192.),false)
		noise(x+9.,242.,346.,192.,.32 if i==0 else .7)
		for j in 2:rect(x+26.+8.*j,453.,4.,17.,GLOW)
		write(x+59.,468.,"Касса   /   сегодня" if i==0 else "Новости   /   2014 год",18,SHEET)
	xf()

func _school(col:Color,fill:bool)->void:
	var line:=[Vector2(111.,141.),Vector2(251.,141.),Vector2(251.,173.),Vector2(153.,173.),Vector2(153.,228.),Vector2(111.,228.),Vector2(111.,141.)]
	if fill:shape(line,col)
	else:poly(line,col,3.)
	line=[Vector2(375.,345.),Vector2(465.,345.),Vector2(465.,383.),Vector2(375.,383.),Vector2(375.,345.)]
	if fill:shape(line,col)
	else:poly(line,col,3.)

func _block(dx:int,dy:int,angle:float)->void:
	xf(Vector2(dx,dy),angle)
	rect(.0,.0,135.,32.,Color("#9a957f"))
	seg(4.,4.,132.,4.,PAPER)
	for j in 4:rect(6.+j*32.,28.,17.,7.,Color("#9a957f"))
	xf()

func street()->void:
	stock(true,true)
	var solved:bool=k=="courtyard"
	write(29.,41.,"ТАЛЬВИНСК     /     ЛИСТ 12",17,DIM)
	write(627.,41.,"М   1 : 2 000",15,DIM)
	var water:=[Vector2(373,64),Vector2(531,104),Vector2(536,152),Vector2(461,230),Vector2(577,308),Vector2(536,403),Vector2(388,467),Vector2(778,469),Vector2(778,65)]
	if not solved:shape(water,WATER)
	for j in 6:
		var road:=[Vector2(42,86+j*62),Vector2(300,86+j*62),Vector2(316,108+j*62),Vector2(433,108+j*62)]
		poly(road,Color(DIM,.42),10.)
		poly(road,SHEET,8.)
	seg(304.,63.,304.,426.,Color(DIM,.56),14.)
	seg(304.,63.,304.,426.,SHEET,11.)
	for j in 3:
		for i in 2:
			rect(71.+i*97.,290.+j*58.,81.,28.,Color(DIM,.32))
	seg(31.,100.,31.,395.,INK,2.)
	for i in 18:seg(25.,103.+16.*i,38.,103.+16.*i,INK,1.)
	_school(PATROL,true)
	write(166.,204.,"Школа",17)
	write(347.,416.,"Булочная",17)
	if solved:
		_block(582,109,.26)
		_block(558,262,-.23)
		rect(596,198,26,27,DIM)
		write(526,310,"Водокачка",20,INK)
		write(533,330,"двор 3",15,DIM)
	else:
		write(589.,352.,"О З Е Р О",22,Color("#396963"))
		write(578.,379.,"Зеркало",19,Color("#396963"))
	var delta:=Vector2.ZERO if solved else Vector2(b.x,b.y)*24.
	xf(delta)
	_school(SEAL,false)
	var col:=Color(SEAL,.86)
	poly([Vector2(255,176),Vector2(282,199),Vector2(282,323),Vector2(375,323),Vector2(496,323),Vector2(510,272),Vector2(559,219),Vector2(598,209)],col,2.)
	for p in [Vector2(282,199),Vector2(375,323),Vector2(559,219)]:dot(p.x,p.y,5.,col)
	for pts in [[Vector2(577,108),Vector2(712,143),Vector2(706,177),Vector2(575,143),Vector2(577,108)],[Vector2(561,260),Vector2(684,231),Vector2(693,265),Vector2(571,295),Vector2(561,260)]]:poly(pts,col,2.1)
	circle(608.,208.,23.,SEAL)
	xf()
	if not solved:
		rect(24.,453.,747.,53.,COAL,6)
		write(45.,487.,"КАЛЬКА    /    СОНЯ",16,GLOW)
		write(266.,487.,"План под листом. Совместите контуры зданий.",17,SHEET)
	else:
		seal(Vector2(476.,427.),"ЛИСТ 12 Б",144.)
		write(46,484,"Второй лист из атласа города",18,DIM)

func bridge()->void:
	stock(false)
	rect(19.,23.,758.,402.,Color("#738780"))
	for i in 16:seg(19.,32.+13.*i,777.,32.+13.*i,Color(PAPER,.026*i),13.)
	tree_line(24.,225.,745.,79.,Color("#4a6762"))
	rect(19.,221.,758.,205.,Color("#bdc6b7"))
	var end:=Vector2(387.,182.)
	shape([end+Vector2(-19.,0.),end+Vector2(19.,0.),Vector2(678.,426.),Vector2(129.,426.)],Color("#4b4c42"))
	for j in 14:
		var f:=pow(j/14.,2.)
		seg(367.-237.*f,183.+242.*f,410.+268.*f,183.+242.*f,DIM,1.+f*12.)
	for side in [-1.,1.]:
		seg(end.x+side*8.,184.,end.x+side*132.,424.,PAPER,4.)
		for j in 7:
			var f:float=(float(j)/7.)**2.
			var px:float=388.+side*(24.+337.*f)
			var py:float=182.+f*256.
			seg(px,py,px,py-(17.+94.*f),COAL,4.+f*13.)
		seg(388.+side*23.,166.,388.+side*375.,324.,COAL,3.)
	var tail:bool=k=="lights"
	if tail:
		rect(343.,125.,91.,92.,COAL,11)
		rect(354.,139.,68.,37.,INK,4)
		for px in [356.,419.]:
			for size in [9.,18.,30.]:dot(px,191.,size,Color("#fb462b24"))
			dot(px,191.,6.,Color("#fb4f33"))
			dot(px,191.,2.,WHITE)
	else:
		for size in [31.,58.,92.]:dot(388.,158.,size,Color("#fff6bd37"))
		dot(388.,158.,14.,WHITE)
		man(628.,371.,151.,INK)
		rect(604.,324.,42.,16.,COPPER)
	noise(19,24,758,400)
	caption("Ближний ключ отсоединён. На второй ленте остался ответ." if tail else "Высокий мост   /   Пост обходчика")

func _taps(x:float,y:float,s:String,ink:Color)->void:
	for i in W.SIGNAL.length():
		var at:=x+i*95.
		seg(at-30.,y+18.,at+35.,y+18.,Color(ink,.35))
		if i>=s.length():continue
		if s[i]=="0":dot(at,y,7.,ink)
		else:rect(at-26.,y-6.,52.,12.,ink,3)

func punch(x:float,y:float,w:float)->void:
	rect(x,y,w,97.,PAPER,1)
	seg(x,y+20.,x+w,y+20.,Color(COPPER,.62))
	for i in int((w-8.)/16.):
		for dy in [9.,87.]:dot(x+12.+16.*i,y+dy,3.8,INK)
	for j in 2:seg(x+112.+j*7.,y,x+121.+j*7.,y+97.,Color(PATROL,.47),3.)
	noise(x,y,w,97.,.56)

func morse()->void:
	stock(false)
	write(62.,52.,"МЕХАНИК    /    НАЧАЛО У СКЛЕЙКИ",16,KEY)
	punch(42,71,709.)
	_taps(242.,126.,W.SIGNAL,INK)
	var knock:bool=k=="unplug"
	write(62.,222.,"ПРИЁМ    /    БЛИЖНИЙ И ДАЛЬНИЙ" if knock else "ПЕРЕДАЧА    /    МОЙ КЛЮЧ",16,GLOW)
	punch(42.,242.,709.)
	_taps(242.,296.,W.SIGNAL if knock else b.tap,SEAL)
	if knock:
		punch(42.,364.,709.)
		_taps(274.,418.,W.SIGNAL,INK)
		seg(242.,346.,274.,360.,KEY)
		write(557.,492.,"+ 0,3 с",19,KEY)
	else:
		rect(154.,446.,486.,37.,COPPER,7)
		rect(162.,451.,467.,26.,INK,4)
		for i in [207.,337.,552.]:
			rect(i-13.,407.,26.,43.,DIM,6)
			ring(i,409.,9.,COPPER,4.)
		seg(189.,420.,537.,391.,PAPER,13.)
		dot(536.,383.,26.,INK)
		ring(536.,383.,22.,PALE)
		dot(337.,408.,12.,COPPER)
		screw(337.,408.)
		screw(181.,463.)
		screw(602.,463.)

# Момент открытия вспоминается одинаково при любом порядке дальнейших работ.
# Уменьшенное движение сразу показывает последнюю позу, включая предмет в руках.
func gate_reunion(ui,origin:Vector2,memory:String,seconds:float)->void:
	u=ui
	anchor=origin
	xf()
	var settled:=smoothstep(.15,2.7,seconds) if u.prefs.opts.motion else 1.
	var sky:=Color("#748d90")
	var snow:=Color("#cdd0bc")
	rect(15.,0.,766.,500.,PAPER,4)
	rect(26.,10.,744.,467.,sky)
	shape([Vector2(26.,158.),Vector2(190.,112.),Vector2(260.,121.),Vector2(493.,72.),
		Vector2(639.,108.),Vector2(770.,88.),Vector2(770.,278.),Vector2(26.,304.)],Color("#91a09a"))
	shape([Vector2(26.,225.),Vector2(225.,201.),Vector2(439.,212.),Vector2(652.,179.),
		Vector2(770.,174.),Vector2(770.,299.),Vector2(26.,308.)],Color("#aeb6a8"))
	_gate_opening(settled)
	shape([Vector2(26.,292.),Vector2(280.,270.),Vector2(564.,260.),Vector2(770.,239.),
		Vector2(770.,477.),Vector2(26.,477.)],snow)
	_gate_rail(memory=="late")
	# Поза девочки не уходит из кадра при переходе в другую версию сцены.
	# Следы опорных стоп оставляем под фигурами.
	shape([Vector2(337.,418.),Vector2(413.,407.),Vector2(464.,413.),Vector2(380.,423.)],Color(DIM,.18))
	if memory!="early":
		shape([Vector2(126.,434.),Vector2(180.,420.),Vector2(280.,408.),
			Vector2(334.,417.),Vector2(264.,440.),Vector2(163.,439.)],Color(DIM,.16))
	_gate_child(memory=="early")
	if memory=="early":
		_gate_blanket(settled)
	else:
		_gate_boot_box(memory=="late",settled)
	noise(26.,10.,744.,467.,.63)
	xf()
	u.draw_set_transform(Vector2.ZERO)

func _gate_opening(settled:float)->void:
	# За створкой пока видны лишь окна двух домов и красный огонь на башне.
	shape([Vector2(94.,105.),Vector2(152.,72.),Vector2(211.,104.),Vector2(211.,226.),Vector2(94.,228.)],INK)
	rect(217.,82.,114.,137.,DIM)
	seg(217.,81.,331.,81.,PAPER,4.)
	seg(152.,72.,209.,104.,PAPER,4.)
	for i in 6:
		rect(110.+float(i%3)*36.,119.+float(i/3)*36.,15.,23.,GLOW)
		rect(233.+float(i%3)*33.,103.+float(i/3)*31.,18.,18.,PAPER if i>2 else GLOW)
	tower(429.,212.,151.,DIM)
	dot(429.,61.,4.,SEAL)
	# Слева ладонь и клетчатая тетрадь на фоне освещённого проёма.
	var edge:=120.-settled*23.
	rect(26.,10.,edge-26.,305.,COAL)
	rect(edge-8.,10.,8.,305.,COPPER)
	for j in 6:seg(27.,35.+j*48.,edge-9.,35.+j*48.,DIM,2.)
	var hand_offset:float=settled*17.
	xf(Vector2(hand_offset,0.))
	shape([Vector2(26.-hand_offset,218.),Vector2(26.-hand_offset,183.),Vector2(120.,196.),Vector2(115.,218.)],Color("#977a5c"))
	seg(111.,206.,158.,200.,Color("#d4ae85"),13.)
	shape([Vector2(143.,195.),Vector2(211.,171.),Vector2(247.,190.),Vector2(177.,218.)],Color("#495b53"))
	shape([Vector2(146.,192.),Vector2(211.,168.),Vector2(247.,186.),Vector2(179.,212.)],SHEET)
	seg(178.,183.,210.,200.,PALE,2.)
	for i in 3:seg(187.+i*8.,183.-i*3.,203.+i*8.,192.-i*3.,DIM,1.)
	seg(148.,199.,166.,195.,Color("#d4ae85"),7.)
	xf()

func _gate_rail(asked_to_wait:bool)->void:
	# Незамкнутый проход, двое ожидают за дальним ограждением.
	for item in [[594.,241.,126.],[686.,226.,112.]]:
		man(item[0],item[1],item[2],INK)
		var top:float=item[1]-item[2]
		seg(item[0]-12.,top+10.,item[0]+12.,top+9.,Color("#6b7b76"),4.)
		seg(item[0]-10.,top+36.,item[0]+6.,top+36.,Color("#95a296"),2.)
	if asked_to_wait:
		man(535.,255.,130.,Color("#716b58"),.06,false)
		seg(523.,137.,544.,132.,Color("#a39476"),5.)
		seg(547.,158.,563.,168.,Color("#716b58"),8.)
		seg(563.,168.,578.,152.,Color("#716b58"),7.)
		dot(579.,149.,4.,Color("#cba682"))
	for i in 4:
		var x:=515.+79.*i
		seg(x,190.-7.*i,x,285.-7.*i,DIM,6.)
	seg(510.,210.,765.,187.,INK,5.)
	seg(510.,227.,765.,204.,DIM,3.)
	for i in 7:
		var x:=534.+32.*i
		seg(x,311.-i*5.,x+16.,313.-i*5.,Color(DIM,.26),4.)

func _gate_child(blanket:bool)->void:
	# Вязаная шапочка и слишком длинные носки видны на снегу.
	var coat:=Color("#a87859")
	seg(369.,347.,365.,413.,Color("#807966"),17.)
	seg(398.,348.,403.,412.,Color("#8d826c"),18.)
	for i in 3:
		seg(355.,386.+i*7.,374.,387.+i*7.,PALE,3.)
		seg(394.,388.+i*7.,412.,387.+i*7.,PAPER,3.)
	seg(364.,414.,343.,417.,Color("#807966"),10.)
	seg(404.,414.,420.,415.,Color("#8d826c"),11.)
	shape([Vector2(364.,246.),Vector2(392.,240.),Vector2(410.,255.),Vector2(419.,350.),
		Vector2(398.,359.),Vector2(345.,351.),Vector2(355.,277.)],coat)
	seg(388.,260.,395.,347.,Color("#795944"),2.)
	for y in [277.,298.,318.]:dot(389.+(y-277.)*.1,y,2.5,DIM)
	dot(379.,221.,27.,Color("#cea887"))
	shape([Vector2(348.,224.),Vector2(352.,204.),Vector2(364.,192.),Vector2(386.,189.),
		Vector2(402.,203.),Vector2(405.,215.),Vector2(381.,214.),Vector2(365.,230.)],Color("#6b5551"))
	seg(352.,220.,400.,208.,Color("#bb9b83"),6.)
	dot(373.,187.,8.,Color("#b79c84"))
	dot(361.,223.,1.8,INK)
	seg(366.,246.,393.,239.,Color("#707e77"),9.)
	if not blanket:
		seg(398.,287.,374.,312.,Color("#a87859"),14.)
		dot(373.,313.,6.,Color("#dfbd97"))

func _gate_blanket(settled:float)->void:
	var wool:=Color("#54716e")
	man(470.,437.,263.,Color("#374e4b"),-.08,false)
	dot(466.,207.,18.,Color("#c5a285"))
	seg(453.,193.,478.,188.,INK,13.)
	shape([Vector2(475.,195.),Vector2(486.,193.),Vector2(485.,237.),Vector2(472.,228.)],INK)
	dot(455.,206.,1.8,DIM)
	seg(458.,232.,478.,226.,Color("#778d84"),8.)
	# Складка пледа опускается на плечи; лицо и ноги остаются видны.
	var shoulder:=249.+settled*6.
	shape([Vector2(347.,shoulder),Vector2(374.,shoulder+6.),Vector2(405.,242.),
		Vector2(431.,274.),Vector2(416.,372.),Vector2(397.,382.),Vector2(342.,369.),
		Vector2(333.,353.)],wool)
	seg(347.,shoulder+2.,403.,286.,Color("#a3aea0"),8.)
	seg(405.,246.,360.,325.,Color("#879b8c"),6.)
	for j in 7:
		var x:=346.+j*9.
		seg(x,367.+j*1.6,x-3.,376.+j*1.6,Color("#b7c1af"),2.)
	seg(446.,254.,413.,shoulder+5.,Color("#465d57"),24.)
	dot(408.,shoulder+4.,8.,Color("#d1ac89"))
	seg(482.,267.,427.,305.,Color("#3a5451"),18.)
	dot(422.,308.,8.,Color("#c29f80"))

func _gate_boot_box(fastening:bool,settled:float)->void:
	var jacket:=Color("#52625a")
	# Голень одной ноги лежит на снегу, другая поддерживает наклон корпуса.
	seg(224.,372.,204.,420.,INK,29.)
	seg(204.,420.,139.,429.,INK,24.)
	seg(144.,427.,128.,411.,COAL,16.)
	seg(236.,367.,279.,351.,DIM,26.)
	seg(278.,351.,289.,413.,DIM,23.)
	seg(287.,412.,314.,412.,COAL,15.)
	shape([Vector2(210.,276.),Vector2(247.,262.),Vector2(281.,282.),Vector2(265.,310.),
		Vector2(247.,370.),Vector2(202.,381.),Vector2(186.,370.)],jacket)
	dot(253.,243.,27.,Color("#bb9b7c"))
	seg(230.,226.,272.,234.,COAL,21.)
	seg(230.,234.,283.,242.,INK,7.)
	shape([Vector2(274.,244.),Vector2(274.,250.),Vector2(280.,254.),Vector2(272.,255.)],Color("#bb9b7c"))
	dot(269.,246.,1.9,INK)
	seg(265.,262.,273.,261.,DIM,2.)
	seg(254.,283.,222.,366.,Color("#68766a"),2.)
	seg(242.,272.,258.,276.,Color("#ad8057"),10.)
	var hand_y:=392.-settled*8. if fastening else 373.-settled*19.
	var hand_x:=355. if fastening else 309.
	var far_x:=hand_x+12.
	var far_y:=hand_y-8.
	seg(260.,288.,289.,325.,Color("#44584f"),17.)
	seg(289.,325.,far_x,far_y,Color("#44584f"),13.)
	dot(far_x+2.,far_y+1.,6.,Color("#b39979"))
	seg(251.,287.,274.,339.,jacket,25.)
	seg(272.,337.,hand_x-8.,hand_y,jacket,18.)
	dot(hand_x-5.,hand_y,7.,Color("#cead88"))
	# Коробка раскрыта на снегу, свободные клапаны лежат в разные стороны.
	shape([Vector2(241.,409.),Vector2(291.,395.),Vector2(333.,410.),Vector2(284.,427.)],INK)
	shape([Vector2(241.,409.),Vector2(284.,427.),Vector2(284.,454.),Vector2(241.,435.)],COPPER)
	shape([Vector2(284.,427.),Vector2(333.,410.),Vector2(331.,440.),Vector2(284.,454.)],Color("#906f51"))
	shape([Vector2(244.,410.),Vector2(273.,420.),Vector2(263.,430.),Vector2(226.,418.)],Color("#ceb78e"))
	shape([Vector2(290.,395.),Vector2(334.,410.),Vector2(346.,403.),Vector2(303.,389.)],Color("#c5ad86"))
	if fastening:
		_gate_boot(363.,415.,1.)
		_gate_boot(403.,415.,-.98)
	else:
		_gate_boot(hand_x+1.,hand_y+35.,1.)
		_gate_boot(303.,410.,.72)

func _gate_boot(px:float,py:float,side:float)->void:
	xf(Vector2(px,py))
	shape([Vector2(-11.*side,-44.),Vector2(12.*side,-44.),Vector2(12.*side,-19.),
		Vector2(14.*side,-7.),Vector2(13.*side,2.),Vector2(-23.*side,2.),
		Vector2(-23.*side,-4.),Vector2(-19.*side,-9.),Vector2(-9.*side,-15.)],Color("#503e32"))
	seg(-10.*side,-41.,11.*side,-41.,COPPER,5.)
	seg(-7.*side,-29.,8.*side,-31.,Color("#c5ad7f"),3.)
	seg(-18.*side,1.,12.*side,1.,COAL,4.)
	xf()
