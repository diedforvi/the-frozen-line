extends "res://ui/line_office.gd"

func telephone()->void:
	stock(false)
	if k in ["lift","desk"]:
		xf(Vector2(78.,56.),-.037)
		rect(0,0,622,425,PAPER,4)
		# Уголок листа, оторванного от детской тетради.
		for i in 17:dot(9.,10.+24.*i,5.,NIGHT)
		for j in 17:seg(27.,22.+22.*j,607.,22.+22.*j,Color(PATROL,.19))
		seg(524.,7.,524.,417.,Color(SEAL,.57))
		write(58.,88.,"В четвёртую комнату",27,INK,-1.,u.title)
		write(58.,155.,"Нужны сухие носки. Детские.",23)
		write(58.,221.,"Положите карандаш, пожалуйста.",22)
		write(58.,265.,"Ручки у нас не пишут.",22)
		if k=="desk":write(58.,374.,"Е. П. Корнеева   /   перекличка",18)
		noise(0.,0.,622.,425.,.41)
		xf(Vector2(475.,441.),-1.08)
		rect(0.,0.,323.,21.,SEAL,3)
		rect(0.,4.,321.,5.,COPPER)
		shape([Vector2(322.,0.),Vector2(365.,11.),Vector2(322.,21.)],PAPER)
		shape([Vector2(355.,8.),Vector2(368.,11.),Vector2(355.,14.)],INK)
		xf()
	elif k in ["jack","join"]:
		var numbers:bool=k=="jack"
		write(52.,68.,"СЛУЖЕБНАЯ СВЯЗЬ    /    ЧЕТВЁРТАЯ КОМНАТА",17,KEY)
		if numbers:
			rect(46.,105.,699.,151.,PAPER,1)
			write(70.,142.,"Из списка детей   /   Кто встретит",19,DIM)
			seg(70.,164.,719.,164.,DIM)
			write(70.,217.,"Веденина Софья    ·    6 лет",23,INK)
			write(594.,215.,W.LEFT[1][2],22,INK)
			for i in 3:tag(44.+239.*i,335.,224.,90.,W.EXTENSIONS[i],i,b.a==i,27)
		else:
			if b.a>=0 and b.b>=0:
				var p1:=Vector2(159.+239.*b.a,267.)
				var p2:=Vector2(159.+239.*b.b,267.)
				var line:=[]
				for i in 41:
					var f:=i/40.
					line.append(p1.lerp(p2,f)+Vector2(.0,145.*pow(sin(f*PI),.611)))
				poly(line,COPPER,10.)
			for i in 3:
				var x:=159.+239.*i
				var on:bool=i in [b.a,b.b]
				mid(x-113.,138.,226.,["Убежище","Пост Ильи","Веденин"][i],21,SHEET)
				mid(x-107.,169.,214.,["Комната 4","Прослушивание","Линия 31-47"][i],16,PALE)
				var over:=hit(x-97.,176.,194.,167.,i)
				dot(x,267.,71.,PATROL if on else INK)
				ring(x,267.,65.,KEY if on or over else PALE,4.)
				dot(x,267.,44.,COPPER)
				dot(x,267.,37.,COAL)
				dot(x,267.,25.,NIGHT)
				if on:
					dot(x,267.,26.,SEAL)
					dot(x,267.,18.,GLOW)
			mid(40.,481.,713.,"Коммутационный шнур   •   2 штекера",17,PALE)
	else:
		var words:=["ПАПА","КОМНАТА 4"]
		for row in 2:
			var yy:=82.+row*187.
			write(55.,yy,words[row],16,KEY if row==1 else GLOW)
			for i in 170:
				var gain:float=sin(t*3.-.017*i+.91*row)
				var freq:float=pow(absf(sin(.43*i+row)*sin(.131*i)),1.12)
				var h:float=4.+(12.+34.*maxf(.0,gain))*freq
				seg(58.+4.*i,yy+71.-h,58.+4.*i,yy+71.+h,KEY if row else GLOW,2.)
		caption("Четвёртая комната   /   Вызов принят")

func _wave(x:float,y:float,length:float,marks:Array,col:Color,row:int,silent:=false)->void:
	var pitch:=4.
	var count:=int(length/pitch)
	for i in count:
		var px:float=i*pitch
		var amp:float=4.+absf(12.*sin(i*1.713)*sin(i*.247)+6.*cos(i*3.1+row*.88))
		if silent and px>333. and px<577.:amp=1.6
		for point in marks:
			if px>=point[0] and px<point[0]+point[1]:
				amp=46.+sin(i*2.)*4.-3.*cos(i*4.97)
		seg(x+px,y-amp,x+px,y+amp,col,2.4)
	seg(x,y,x+length,y,Color(col,.73))

func wire()->void:
	stock(false,true)
	var horn:bool=k=="horn"
	for j in 2:
		var py:=130.+j*219.
		var col:=KEY if j==0 else GLOW
		var dx:float=0 if j==0 else b.x*28.
		write(42.,py-70.,(["КОМИССИЯ","ВАГОННЫЙ САМОПИСЕЦ"] if horn else ["ТЕЛЕФОН СОНИ","ПРИЁМНИК НА КУХНЕ"])[j],17,col)
		var pulses:=[[196.+dx,124.]] if horn else [[196.+dx,24.],[288.+dx,90.],[450.+dx,14.],[498.+dx,11.],[530.+dx,8.],[550.+dx,5.]]
		var ending:float=preload("res://story/line_foley.gd").MESSAGE_END
		var limit:=ending if not horn and j==0 else 710.
		_wave(42.,py,limit,pulses,col,j,horn and j==0)
		if not horn and j==0:
			seg(42.+ending,py-22.,42.+ending,py+22.,SHEET,2.)
			mid(44.+ending,py+5.,132.,"Конец",16,PALE)
		if j==0:
			for m in pulses:
				seg(42.+m[0],py-51.,42.+m[0],py+270.,Color(SHEET,.48),1.)
		for tick in 26:
			var y:=py+58.
			seg(42.+28.*tick,y,42.+28.*tick,y+(11. if tick%5==0 else 6.),Color(col,.6),1.)
	if q.seeking>=0.:
		var pos:=42.+minf(709.,(q.timer-q.seeking)*200.)
		seg(pos,65.,pos,415.,WHITE,2.)
		shape([Vector2(pos-7.,66.),Vector2(pos+7.,66.),Vector2(pos,77.)],WHITE)
	mid(53.,482.,684.,"Протяжный гудок в обеих записях" if horn else "Чайник   /   Короткий свист, пробел, длинный свист",17,PAPER)

func commission()->void:
	if k=="flip" or k=="kitchen":
		stock(false)
		for i in 7:
			xf(Vector2(66.+i*5.,40.+i*2.),-.018+.007*i)
			rect(0.,0.,602.,428.,PAPER.lerp(SHEET,i*.1),3,DIM)
		if k=="flip":
			write(30.,65.,"ЗАЯВКА   /   01",22,INK,-1.,u.title)
			write(32.,147.,"Прошу вернуть реле у переезда в строй.",20)
			write(30.,260.,"Отказать.                 Б. Веденин",24,SEAL)
			shape([Vector2(509.,428.),Vector2(602.,428.),Vector2(602.,338.)],NIGHT)
			shape([Vector2(509.,428.),Vector2(522.,340.),Vector2(602.,338.)],PALE)
			xf()
			seal(Vector2(484.,98.),"ОТКАЗ",133.)
		else:
			for x in [57.,346.]:
				var w:=159.
				poly([Vector2(x,278.),Vector2(x,113.),Vector2(x+w,113.),Vector2(x+w,278.),Vector2(x,278.)],PATROL,3.)
				poly([Vector2(x-6.,116.),Vector2(x+64.,65.),Vector2(x+w+8.,111.)],SEAL,3.)
				for j in 4:
					for h in 4:circle(x+19.+j*40.,137.+h*38.,11.,DIM)
			circle(285.,303.,42.,SEAL)
			xf()
			caption("Рисунок на обороте первой заявки")
	else:
		stock()
		write(50.,71.,"14 ФЕВРАЛЯ 2014   /   ВАГОННАЯ ЗАПИСЬ",18,DIM)
		ruled(110.,260.,36.)
		write(51.,138.,"19:09      По зимней дороге к автобусам.",20)
		write(51.,210.,"19:10      Телефон. Вызов из убежища.",20,SEAL)
		write(51.,246.,"               Над путями трещит карниз.",20,SEAL)
		write(51.,320.,"19:11      Б. Веденин снял питание. Связь оборвалась.",20)
		write(51.,391.,"Через трое суток по координатам Веденина",18,INK)
		write(51.,419.,"пробурили сорок метров сплошного камня.",18,INK)
		seal(Vector2(551.,384.),"КОПИЯ")
		write(51.,469.,"В деле комиссии середина вырезана",19,INK)

func kitchen()->void:
	stock(false)
	if k=="heart":
		rect(164.,43.,462.,429.,INK,32,DIM)
		dot(201.,91.,16.,COPPER)
		write(237.,98.,"Папа",21,WHITE)
		write(367.,101.,"16 февраля    ·    вчера",16,PALE)
		rect(198.,148.,396.,185.,PATROL,20)
		_wave(220.,214.,329.,[[62.,24.],[102.,47.]],KEY,1)
		write(224.,297.,"Дядя Паша устал. Давай завтра.",17,SHEET)
		dot(248.,342.,24.,INK)
		for dx in [-6.,6.]:dot(248.+dx,337.,8.,Color("#f26259"))
		shape([Vector2(234.,337.),Vector2(262.,337.),Vector2(248.,357.)],Color("#f26259"))
		write(207.,437.,"Переслано Илье    /    Оригинал",16,u.BRASS)
	elif k=="bench":
		rect(60.,328.,662.,72.,DIM)
		for j in 6:seg(61.,331.+12.*j,718.,331.+12.*j,INK,2.)
		for i in 2:
			var x:=121.+287.*i
			var h:=144.+i*19.
			shape([Vector2(x,328.),Vector2(x,328.-h),Vector2(x+80,328.-h),Vector2(x+93,273.),Vector2(x+181,296.),Vector2(x+191,328.)],Color("#915d41"))
			rect(x-2.,322.,201.,11.,INK,4)
			rect(x-6.,316.-h,91.,29.,PAPER,6)
			for j in 3:seg(x+39.,228.+18.*j,x+90.,226.+18.*j,COPPER,6.)
			rect(x-43.,354.,265.,65.,PAPER,4)
			rect(x-59.,346.,292.,16.,PALE,4)
			mid(x-43.,398.,265.,"ЗИМНИЕ     /     %d"%(28+i*2),17,DIM)
		noise(45.,134.,695.,292.)
		caption("Скамья у ворот. Про размер он забыл спросить.")
	else:
		# Настольный приёмник и вращающиеся бобины.
		rect(65.,35.,665.,428.,COPPER,23)
		rect(77.,43.,641.,407.,INK,19,PALE)
		for x in [239.,560.]:
			dot(x,209.,131.,COAL)
			dot(x,209.,124.,DIM)
			dot(x,209.,113.,PALE)
			for i in 6:
				var v:=Vector2.RIGHT.rotated(t*.74+i*TAU/6.)*73.
				dot(x+v.x,209.+v.y,25.,INK)
			dot(x,209.,23.,COAL)
			dot(x,209.,7.,SHEET)
		poly([Vector2(130.,262.),Vector2(224.,368.),Vector2(565.,368.),Vector2(667.,270.)],NIGHT,5.)
		for x in [227.,567.]:screw(x,355.,15.)
		rect(274.,350.,237.,48.,COAL,6)
		mid(281.,382.,222.,"15.02.2041" if k=="second" else "16.02.2041",22,GLOW)
		for j in 16:seg(149.+32.*j,411.,149.+32.*j,433.,COAL,13.)
		for n in [2,3,4,8,11,13]:seg(149.+32.*n,411.,149.+32.*n,433.,DIM,11.)
		if k=="phone":dot(565.,62.,7.,Color("#ed7756"))
		mid(54.,496.,689.,"Передатчик остался включён",17,PALE)
