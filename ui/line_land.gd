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

func ticket()->void:
	stock(false)
	xf(Vector2(84.,36.),.024)
	rect(0.,0.,609.,401.,PAPER)
	rect(0.,0.,609.,57.,PATROL)
	write(23.,38.,"ОЛЬХОВАЯ",24,SHEET,-1.,u.title)
	write(331.,36.,"АРХИВ   /   КАССА № 2",17,SHEET)
	for i in 7:seg(24.,101.+41*i,583.,101.+41*i,Color(INK,.27))
	write(23.,94.,"Отпечаток перрона   ·   14 февраля 2014",19)
	write(23.,135.,"Число копий",17,DIM)
	write(282.,135.,"1",20)
	write(23.,176.,"Выдано",17,DIM)
	write(282.,176.,"17 февраля 2041 г.",20)
	write(23.,217.,"Получил",17,DIM)
	write(282.,217.,"П. Корнеев",23,INK,-1.,u.title)
	write(23.,301.,"Дежурная",17,DIM)
	write(282.,301.,"С. Б. Веденина",20)
	write(21.,373.,"КВИТАНЦИЯ     04832",15,SEAL)
	xf()
	tape(315.,24.,159.)
	seal(Vector2(170.,314.),"ВЫДАНО",153.,-.28)
	noise(85.,46.,582.,368.,.45)
	caption("Ольховая     •     На связи Софья Борисовна Веденина")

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
