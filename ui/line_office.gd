extends "res://ui/line_land.gd"
## Сцепка, два ввода и работа со списками.

func _coach(x:float,y:float,number:String,is_loco:=false)->void:
	var wall:=Color("#35594d")
	rect(x,y,296.,161.,wall,9)
	rect(x,y,296.,27.,DIM,8)
	rect(x+1.,y+1.,294.,16.,PAPER,8)
	for r in 3:seg(x+1.,y+109.+r*13.,x+295.,y+109.+r*13.,Color(COAL,.51),2.)
	for j in 5:
		var px:=x+15.+j*56.
		rect(px,y+37.,41.,47.,COAL,5)
		rect(px+4.,y+41.,33.,36.,GLOW if not is_loco or j==0 else INK,3)
		seg(px+4.,y+54.,px+37.,y+54.,INK,2.)
	rect(x,y+94.,296.,8.,SEAL)
	rect(x+19.,y+160.,259.,23.,COAL,4)
	for j in [33.,94.,206.,261.]:
		dot(x+j,y+187.,20.,COAL)
		ring(x+j,y+187.,14.,DIM,3.)
		dot(x+j,y+187.,6.,INK)
	rect(x+85.,y+108.,130.,42.,INK,4)
	mid(x+90.,y+138.,118.,number,23,PAPER,u.title)
	if is_loco:
		for j in 6:rect(x+226.+j*10.,y+109.,4.,33.,DIM)
		dot(x+290.,y+82.,10.,GLOW)
		dot(x+290.,y+82.,5.,SHEET)
		dot(x+290.,y+82.,23.,Color(GLOW,.23))
		var points:=[Vector2(x+201.,y+1.),Vector2(x+235.,y-38.),Vector2(x+143.,y-78.),Vector2(x+229.,y-78.)]
		poly(points,SEAL,5.)

func coupling()->void:
	stock()
	write(36.,57.,"СЦЕПКА     /     ЗАРЕЧЬЕ",19,DIM)
	seg(46.,104.,743.,104.,COAL,1.8)
	for j in [70.,414.]:
		seg(j,148.,j+201.,148.,SEAL,3.8)
		shape([Vector2(j+185.,136.),Vector2(j+208.,148.),Vector2(j+185.,160.)],SEAL)
	seg(23.,396.,770.,396.,DIM,7.)
	_coach(63.,189.,"250",true)
	_coach(429.,189.,"1",false)
	seg(355.,346.,441.,346.,INK,11.)
	seg(355.,348.,441.,348.,COPPER,3.)
	write(514.,322.,"25",27,Color(PAPER,.49))
	for j in 11:seg(509.,312.+j,560.,293.+j,Color(PAPER,.32))
	noise(28.,69.,738.,349.,.4)
	caption("Две стрелки. Обе в сторону озера.")

func manifest()->void:
	stock(false)
	for j in 2:
		var x:=10.+390.*j
		rect(x,18.,383.,492.,SHEET,4)
		seg(x+22,85.,x+362,85.,INK,2.)
		write(x+18.,58.,"ПУТЕВОЙ ЛИСТ    %s"%["А" if not j else "Б"],18,INK,-1.,u.title)
		seg(x+280.,52.,x+358.,52.,SEAL,2.)
		shape([Vector2(x+344.,42.),Vector2(x+363.,52.),Vector2(x+344.,62.)],SEAL)
		write(x+18.,118.,"«Стрела»   ·   250 вагонов",18,DIM)
		for p in [[24.,"Ребёнок"],[186.,"Лет"],[236.,"Кто встретит"]]:
			write(x+p[0],176.,p[1],15,DIM)
		for i in 4:
			var y:=191.+67.*i
			var row:Array=W.LEFT[i] if j==0 else W.RIGHT[i]
			var sel:bool=(b.a if j==0 else b.b)==i
			var hover:=hit(x+13.,y,356.,58.,i+4*j)
			rect(x+12.,y,357.,58.,PATROL if sel else Color("#ccd9c5") if hover else PAPER,4,INK if sel else PALE)
			var col:=WHITE if sel else INK
			write(x+23.,y+36.,row[0],18,col,153.)
			mid(x+179.,y+36.,44.,row[1],18,col)
			mid(x+240.,y+36.,118.,row[2],18,col)
			for offset in [175.,231.]:seg(x+offset,y+9.,x+offset,y+49.,Color(col,.35))
		write(x+24.,488.,"От руки    /    стр. %d"%[13+j],15,DIM)
		if (b.a if j==0 else b.b)>=0:write(x+261.,488.,"Отмечено",15,PATROL)

func _light_switch(px:float,on:bool)->void:
	rect(px-54.,225.,108.,177.,COAL,8,DIM)
	rect(px-33.,248.,66.,132.,NIGHT,5)
	for yy in [241.,389.]:
		for dx in [-41.,41.]:screw(px+dx,yy)
	var handle:=259. if on else 365.
	for dir in [-1.,1.]:
		seg(px+dir*15.,311.,px+dir*17.,handle,COPPER,10.)
		screw(px+dir*15.,311.,8.)
	rect(px-44.,handle-10.,88.,25.,Color("#99513d"),9)
	seg(px-35.,handle-5.,px+33.,handle-5.,Color(WHITE,.52),2.5)
	dot(px,196.,16.,INK)
	dot(px,196.,10.,GLOW if on else SEAL)
	if on:dot(px,196.,22.,Color(GLOW,.22))

func feed()->void:
	stock(false,true)
	write(32.,50.,"РАСПРЕДЕЛИТЕЛЬ   /   ЗАРЕЧЬЕ",17,KEY)
	for i in 2:
		var x:=212.+376.*i
		var sel:bool=b.a==i or i==0 and b.a==2
		var hover:bool=(not q.replaying or a.first<0) and hit(x-161.,79.,322.,369.,i)
		var glow:Color=KEY if sel or hover else DIM
		rect(x-161.,79.,322.,369.,Color(INK,.52),9,glow)
		mid(x-139.,128.,278.,"ПОЧТА" if i==0 else "ПОВОРОТ",20,GLOW if sel else PAPER,u.title)
		mid(x-142.,157.,284.,"Тележка Веры" if i==0 else "Катушка Тимура",16,u.SUB)
		_light_switch(x,sel)
		seg(x,402.,x,478.,glow,4.)
		seg(x,478.,400.,478.,glow,4.)
	dot(400.,478.,11.,PAPER)
	dot(400.,478.,6.,COPPER)

func _receipt()->void:
	stock(false)
	var year:int=2015+a.posts.find(235)
	var right:bool=a.first==1
	rect(17.,20.,762.,195.,Color("#394943"),6)
	tree_line(23.,145.,748.,76.,Color("#1a302b"))
	rect(18.,142.,760.,71.,PALE,2)
	if right:
		var cx:=608.-minf(367.,t*47.)
		for j in [0.,123.]:
			dot(cx+j,130.,61.,INK)
			ring(cx+j,130.,53.,COPPER,2.)
			for spoke in 7:
				var p:=Vector2.RIGHT.rotated(t+spoke*TAU/7)*50.
				seg(cx+j,130.,cx+j+p.x,130.+p.y,DIM,1.5)
		man(cx-76.,182.,111.,COAL,.7)
	else:
		rect(178.,29.,383.,137.,COAL)
		rect(198.,45.,340.,101.,GLOW)
		man(321.,145.,94.,PAPER)
		for i in 4:seg(240.+i*82.,43.,240.+i*82.,146.,INK,6.)
		rect(363.,130.,196.,23.,DIM)
		for j in 3:
			dot(389.+j*61.,113.,28.,COPPER)
			dot(383.+j*61.,113.,24.,PALE)
		for ix in [418.,520.]:dot(ix,166.,19.,COAL)
	noise(18.,20.,761.,192.)
	for j in (2 if k=="control" else 1):
		var x:=50.+j*355.
		rect(x,239.,328.,249.,PAPER)
		for i in 21:
			dot(x+12.+i*15.,251.,3.7,NIGHT)
			dot(x+12.+i*15.,476.,3.7,NIGHT)
		mid(x+13.,317.,302.,"ПРИНЯТО" if not j else "ПРОВЕРКА",23,SEAL if not j else PATROL,u.title)
		seg(x+28.,335.,x+300.,335.,DIM)
		mid(x+12.,383.,304.,"14.02.%04d"%year if not j else "17.02.2041",25,INK)
		mid(x+12.,430.,304.,"19:10   /   «Иней»" if not j else "Дата исправна",18,DIM)
	if k=="receipt":
		dot(573,359,73.,DIM)
		dot(573,359,65.,NIGHT)
		dot(573,359,58.,SEAL)
		mid(513.,365.,120.,"ПРОВЕРКА",14,SHEET)

func fax()->void:
	stock()
	rect(51.,29.,684.,387.,SHEET)
	rect(62.,40.,662.,329.,PALE)
	tree_line(68.,263.,645.,113.,DIM)
	rect(62.,251.,662.,118.,Color("#e0dbc9"))
	for j in [78.,485.]:
		rect(j,140,186.,156.,DIM)
		shape([Vector2(j-9.,140.),Vector2(j+92.,96.),Vector2(j+196.,140.)],INK)
		for row in 4:
			for col in 5:rect(j+15.+col*34.,153.+row*34.,23.,25.,SHEET)
	tower(371.,336.,272.,INK)
	seg(335.,271.,450.,271.,INK,7.)
	dot(421.,262.,7.,COAL)
	dot(428.,264.,4.,COAL)
	noise(62.,40.,662.,329.)
	circle(425.,259.,30.,SEAL)
	write(92.,400.,"ОЛЬХОВАЯ   /   ИСХОДЯЩИЙ   034",16,DIM)
	caption("Снимок со двора. На козырьке тёмное пятно.")

func scan()->void:
	stock(false,true)
	var rev:bool=k=="reverse"
	var faint:=Color("#8b9b8e")
	var value:int=10-b.x if rev else b.x
	punch(36.,32.,724.)
	write(54.,88.,"М",17,INK)
	for i in 11:
		var px:=176.+51.*i
		seg(px,77.,px,88.,INK,1.)
		mid(px-16.,108.,32.,str(i),15,INK)
		if i in [6,8]:rect(px-3.,58.,5.,14. if i==6 else 28.,SEAL,2)
	mid(24.,174.,746.,"Короткая отметка   /   У склона" if not rev else "Длинная отметка   /   Встречная шкала",18,PAPER)
	var profile:=[Vector2(65.,364.),Vector2(149.,271.),Vector2(215.,248.),Vector2(296.,281.),Vector2(346.,313.),Vector2(420.,265.),Vector2(531.,211.),Vector2(656.,277.),Vector2(740.,351.)]
	shape(profile,Color("#34524b"))
	poly(profile,KEY,2.4)
	var px:float=89.+62.*b.x
	if rev:
		rect(449.,304.,43.,44.,PALE,3)
		shape([Vector2(436.,309.),Vector2(474.,278.),Vector2(500.,309.)],PAPER)
		for i in 5:
			var xx:=99.+37.*i
			var yy:=315.+12.*sin(i*1.7)
			rect(xx,yy,27.,31.,GLOW if value==8 else DIM)
			shape([Vector2(xx-4.,yy),Vector2(xx+14.,yy-13.),Vector2(xx+31.,yy)],PAPER)
	seg(px,201.,px,374.,KEY,2.5)
	if value==(8 if rev else 6):
		for h in [312.,323.,335.]:u.draw_arc(Vector2(px,h),22.,3.7,5.75,19,GLOW,2.,true)
	for i in 11:
		var x:=89.+62.*i
		seg(x,424.,x,444.,PALE)
		mid(x-26.,410.,52.,str(i),17,faint if rev else PAPER)
		mid(x-26.,477.,52.,str(10-i),17,PAPER if rev else faint)
		if hit(x-28.,379.,56.,118.,i) or b.x==i:
			rect(x-25.,379.,50.,115.,Color(KEY,.09),5,KEY)
			dot(x,433.,7.,GLOW)
	write(32.,411.,"А",17,faint if rev else KEY)
	write(32.,477.,"Б",17,KEY if rev else faint)
	seg(89.,432.,709.,432.,PALE)

func journal()->void:
	stock()
	write(51.,65.,"БУДКА СВЯЗИ   /   СМЕННЫЙ ЖУРНАЛ",19,INK)
	write(579.,65.,"10.1974",23,SEAL,-1.,u.title)
	ruled(110.,216.,36.)
	write(56.,137.,"Встречная бригада начинает бурить до конца пересменки.",20)
	write(56.,173.,"Прошу разобраться.                 Н. Ильин, бригадир",19)
	xf(Vector2(62.,239.),-.046)
	write(0.,0.,"Коля, какая встречная? Мы с той стороны ещё дорогу не провели.",20,PATROL,682.)
	xf()
	write(57.,317.,"Постучишь три раза, оттуда два. Сам пробовал.",21,DIM)
	rect(49.,396.,695.,48.,DIM,12)
	seg(62.,405.,737.,405.,PALE,4.)
	for px in [77.,695.]:
		rect(px-12.,380.,28.,79.,INK,5)
		screw(px,393.)
		screw(px,447.)
	if k=="knock":
		for j in 3:dot(354.+49*j,420.,12.,GLOW if b.tap.length()>j else COAL)
	else:
		for j in 5:dot(231.+55.*j+(69. if j>1 else .0),420.,11.,GLOW if t>=[.18,.55,1.56,1.88,2.2][j] or not u.prefs.opts.motion else COAL)
		mid(55.,491.,673.,"Два удара. Пауза. Ещё три.",18)

func exits()->void:
	stock(true,true)
	var fork:=Vector2(382.,278.)
	for v in [[Vector2(336,91),Vector2(229,115),Vector2(118,106),Vector2(113,225),Vector2(142,358),Vector2(271,423),Vector2(389,382)],[Vector2(446.,77.),Vector2(559.,94.),Vector2(678.,63.),Vector2(734.,163.),Vector2(681.,298.),Vector2(487.,409.)]]:shape(v,WATER)
	write(46.,53.,"ЭВАКУАЦИЯ    /    14 ФЕВРАЛЯ",19)
	for j in 8:spike(483.+31.*j,387.-j*14.,43.+(j%3)*15.,PATROL)
	poly([Vector2(74,462),Vector2(319,414),fork,Vector2(459,171),Vector2(555,132),Vector2(666,95)],SEAL,6.)
	poly([Vector2(64,455),Vector2(311,407),fork,Vector2(291,212),Vector2(199,180),Vector2(105,135)],INK,5.)
	dot(fork.x,fork.y,13.,SHEET)
	ring(fork.x,fork.y,13.,PATROL,3.)
	seg(67.,121.,139.,150.,COAL,14.)
	write(58.,98.,"Ворота",20)
	write(556.,74.,"Автобусы",20)
	write(367.,477.,"Два пути из одной точки",20,DIM)
