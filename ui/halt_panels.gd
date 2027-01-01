extends RefCounted
## Местные документы и приборы занимают свободную половину карточки.
## Все величины читаются из состояния той же задачи, что и кнопки справа.
const PAPER:=Color("#ede3cc")
const MILK:=Color("#fff6e2")
const INK:=Color("#243733")
const MOSS:=Color("#305e51")
const CARMINE:=Color("#9a3727")
const GRAPHITE:=Color("#0e1c1c")
const BRASS:=Color("#d1a26d")
const ASH:=Color("#afa998")
const CHROME:=Color("#d4d7c6")
const WHITE:=Color("#fffef2")
const DROP:=Color("#0b110f66")
const NUMBERS:=["I","II","III"]
const NAMES:=["Гараж","Вокзал","Канатка","Завод"]
const STOPS:=[[0,2,1,3],[0,1,2,3],[0,2,1,2,3]]
const LEGS:=[[0,1,3],[0,2,4],[1,2,4],[1,3,4],[2,3,5]]
const PLACES:=[Vector2(97,251),Vector2(332,159),Vector2(332,345),Vector2(567,251)]

static func draw(u,edge:float,key:String,s:Dictionary)->void:
	var top:=Vector2(roundf(edge*.5)-332.,roundf(u.size.y*.5)-280.)
	u.sheet_pose(top)
	match key:
		"timetable":_timetable(u)
		"map":_map(u,-1)
		"bus":_map(u,s.route)
		"feed":_feed(u,s.lights)
		"tins":_tins(u,s.heft,s.lunch)
		"vents":_vents(u,s.air)
	u.draw_set_transform(Vector2.ZERO)

static func _line(u,a:Vector2,b:Vector2,ink:Color,width:=1.5)->void:
	u.draw_line(a,b,ink,width,true)

static func _disc(u,center:Vector2,radius:float,ink:Color)->void:
	u.draw_circle(center,radius,ink,true,-1.,true)

static func _oval(u,center:Vector2,radius:Vector2,ink:Color)->void:
	var points:=PackedVector2Array()
	for i in 28:points.append(center+Vector2.from_angle(i*TAU/28.)*radius)
	u.draw_colored_polygon(points,ink)

static func _bolt(u,p:Vector2)->void:
	_disc(u,p+Vector2.DOWN*2.,7.,GRAPHITE)
	_disc(u,p,6.,BRASS)
	_disc(u,p+Vector2.DOWN,5.,Color("#89755b"))
	var dir:=Vector2.from_angle(p.x*.62+p.y*.89)*4.7
	_line(u,p-dir,p+dir,GRAPHITE,1.8)

# У кассы висит лист с отметками пассажиров. Шапка повторяет рисунок
# на старых талонах. Номера на бланке не служат кодом для ответа.
static func _timetable(u)->void:
	u.panel(31,13,606,554,DROP,11)
	u.panel(24,5,614,551,Color("#53382c"),13,BRASS)
	u.panel(29,10,604,540,Color("#794b37"),9,Color("#402a1e"))
	u.panel(44,23,574,517,DROP,3)
	u.panel(44,19,574,517,PAPER,2)
	u.panel(54,29,554,497,Color.TRANSPARENT,2,Color("#b7ad95"))
	_skyline(u)
	u.txt(74,114,"Ольховая",31,INK,u.title)
	u.txt(76,144,"ПОСЛЕДНИЙ АВТОБУС",17,CARMINE,u.heavy)
	u.panel(231,13,206,27,DROP,6)
	u.panel(229,9,206,28,ASH,5,INK)
	u.panel(235,12,194,5,CHROME,2)
	for x in [246,418]:_bolt(u,Vector2(x,23))
	var titles:=["Гараж","Вокзал","Нижняя площадка","Завод"]
	var notes:=["Выезд","У касс собираются пассажиры","Приходит кабина канатки","Закрываются ворота"]
	for j in 4:
		var y:=213.+62.*j
		u.rule(73,y-10.,516,Color(INK,.32))
		u.txt(80,y+30.,["18:06","18:08","18:12","18:19"][j],24,INK,u.title)
		u.txt(224,y+15.,titles[j],19,MOSS,u.heavy)
		u.txt(224,y+39.,notes[j],17,INK,u.body)
	u.rule(73,451,516,Color(INK,.32))
	_line(u,Vector2(199,203),Vector2(199,451),Color(INK,.28),1.)
	u.txt(78,479,"Заехать на завод можно до 18:19 включительно.",18,CARMINE,u.heavy)
	u.txt(78,507,"Посадка уже учтена во времени пути.",17,INK,u.body)

static func _skyline(u)->void:
	# Фабричная труба, рельс подвесной дороги и городской автобус.
	var hills:=PackedVector2Array([Vector2(252,180)])
	for j in 41:
		hills.append(Vector2(252+j*8.5,124.+28.*cos(.081*j)+12.*sin(.34*j)))
	hills.append(Vector2(592,180))
	u.draw_colored_polygon(hills,Color("#b8c5ae"))
	for i in 23:
		var p:=Vector2(275.+i*14.,180.)
		var h:=21.+18.*absf(sin(i*7.7))
		u.draw_colored_polygon(PackedVector2Array([p,p+Vector2(9,-h),p+Vector2(18,0)]),MOSS)
	for j in 3:
		u.panel(538+17*j,113,16,67,MOSS,0)
		u.panel(538+17*j,127,16,6,MILK,0)
		u.panel(538+17*j,103,16,10,CARMINE,0)
	_line(u,Vector2(338,91),Vector2(589,53),INK,2.)
	for j in 2:
		var x:=391.+98.*j
		var y:=83.-15.*j
		_line(u,Vector2(x,y),Vector2(x,y+18.),INK,3.)
		u.panel(x-17.,y+14.,34,24,CARMINE,7,INK)
		for window in 3:u.panel(x-12.+9.*window,y+17.,7,10,MILK,1)
	u.panel(72,178,518,4,INK,0)
	u.panel(310,131,153,43,PAPER,8,INK)
	u.panel(310,153,153,17,CARMINE,3)
	u.panel(311,169,152,5,INK,3)
	for j in 6:u.panel(316+20*j,136,18,14,MOSS,2)
	u.panel(437,136,21,14,MOSS,2)
	u.panel(406,135,18,35,INK,1)
	for x in [408,416]:u.panel(x,138,6,24,MILK,1)
	for x in [333.,438.]:
		_disc(u,Vector2(x,173),10.,INK)
		_disc(u,Vector2(x,173),4.,ASH)

# Для обратного проезда между площадкой и кассами берём тот же перегон.
# Вся цепочка минут на путёвке строится по расстояниям с того же листа.
static func arrivals(route:int)->Array:
	var ids:Array=STOPS[route]
	var times:=[6]
	for j in range(1,ids.size()):
		var low:int=mini(ids[j-1],ids[j])
		var high:int=maxi(ids[j-1],ids[j])
		for leg in LEGS:
			if low==leg[0] and high==leg[1]:
				times.append(times[-1]+leg[2])
				break
	return times

static func _map(u,route:int)->void:
	u.panel(9,12,654,549,DROP,6)
	u.panel(5,6,654,549,PAPER,5)
	u.panel(15,16,634,529,Color.TRANSPARENT,4,Color("#ac9c80"))
	for i in 24:_line(u,Vector2(34+26*i,83),Vector2(34+26*i,433),Color(INK,.07),1.)
	for j in 14:u.rule(27,89+j*26,610,Color(INK,.07))
	# Сгиб карты, кварталы и подъездной путь.
	for x in [221.,443.]:
		u.panel(x,7,3,546,Color(INK,.045),0)
		u.panel(x+3.,7,2,546,Color(WHITE,.33),0)
	for i in 13:
		var x:=44.+posmod(i*43,129)
		var y:=111.+(i%4)*19.
		u.panel(x,y,28,11,Color(MOSS,.14),0)
		u.panel(625.-x,479.-y,28,11,Color(MOSS,.14),0)
	for x in [32.,520.]:
		for j in 16:
			var p:=Vector2(x+j*7.,409.-absf(24.*sin(j*.32)) if x<50. else 139.-absf(21.*cos(j*.34)))
			u.draw_colored_polygon(PackedVector2Array([p,p+Vector2(8,-18.-fposmod(j*6.,13.)),p+Vector2(16,0)]),Color(MOSS,.35))
	for y in [91,97]:u.rule(195,y,273,Color(INK,.6))
	for i in 25:_line(u,Vector2(200+11*i,87),Vector2(200+11*i,101),Color(INK,.6),2.)
	u.txt(36,59,"Ольховая",25,INK,u.title)
	u.right(264,56,361,"ПЛАН ПЛОЩАДИ" if route<0 else "ПУТЕВОЙ ЛИСТ    /    %02d"%(route+1),17,MOSS,u.heavy)
	u.rule(28,78,608,MOSS)
	var ids:Array=[] if route<0 else STOPS[route]
	for leg in LEGS:
		var p:Vector2=PLACES[leg[0]]
		var q:Vector2=PLACES[leg[1]]
		_line(u,p,q,Color("#8d907e"),16.)
		_line(u,p,q,MILK,12.)
	# Направления встречных рейсов рисуем по разным краям дороги.
	for i in range(1,ids.size()):
		var a:Vector2=PLACES[ids[i-1]]
		var b:Vector2=PLACES[ids[i]]
		var offset:=Vector2.ZERO
		if route==2 and i in [2,3]:offset=(b-a).normalized().orthogonal()*6.
		_line(u,a+offset,b+offset,CARMINE,5.)
		var d:=(b-a).normalized()
		var p:=a.lerp(b,.69)+offset
		u.draw_colored_polygon(PackedVector2Array([p+d*9.,p-d*7.+d.orthogonal()*7.,p-d*7.-d.orthogonal()*7.]),CARMINE)
	for leg in LEGS:
		var p:Vector2=(PLACES[leg[0]]+PLACES[leg[1]])*.5
		u.panel(p.x-32.,p.y-16.,64,32,MILK,6,Color("#88836f"))
		u.middle(p.x-29.,p.y+6.,58,"%d мин"%leg[2],16,INK,u.heavy)
	for i in 4:
		var p:Vector2=PLACES[i]
		var y:float=p.y+([57.,-27.,44.,57.][i])
		_disc(u,p,14.,INK)
		_disc(u,p,10.,MILK)
		_disc(u,p,6.,MOSS if route<0 else CARMINE)
		u.panel(p.x-64.,y-23.,128,34,MOSS,4)
		u.middle(p.x-61.,y,122,NAMES[i],18,MILK,u.heavy)
	u.rule(29,432,606,MOSS)
	if route<0:
		u.txt(43,471,"Время в пути указано с посадкой пассажиров.",19,INK,u.heavy)
		u.txt(43,507,"Между вокзалом и канаткой можно ехать в обе стороны.",17,INK)
	else:
		var times:=arrivals(route)
		var w:=600./ids.size()
		for j in ids.size():
			var x:=32.+w*j
			if j:_line(u,Vector2(x,447),Vector2(x,528),Color(MOSS,.4))
			u.middle(x,471,w,NAMES[ids[j]],17,MOSS,u.heavy)
			u.middle(x,509,w,"18:%02d"%times[j],21,INK,u.title)

static func _metal(u,topic:String,serial:String)->void:
	u.panel(8,15,650,550,DROP,24)
	u.panel(5,5,654,550,GRAPHITE,24,ASH)
	u.panel(7,7,650,542,Color("#5c776a"),22)
	u.panel(10,11,644,534,Color("#314c47"),19)
	u.panel(18,19,628,518,Color("#243e3a"),15,GRAPHITE)
	u.panel(41,40,582,45,Color("#152b29"),6,Color("#587469"))
	u.txt(58,70,topic,20,MILK,u.title,372)
	u.right(437,68,168,serial,15,BRASS,u.heavy)
	for x in [30.,634.]:
		for y in [31.,525.]:_bolt(u,Vector2(x,y))

# Привод у каждого тумблера двухпозиционный. Цепь однозначно задаёт
# положения всех трёх ручек, поэтому вторую копию состояния не храним.
static func levers(mask:int)->Array:
	return preload("res://core/halts.gd").levers(mask)

static func _wire(u,path:Array,col:Color)->void:
	for stroke in [[GRAPHITE,10.],[col.darkened(.4),7.],[col,4.]]:
		u.draw_polyline(PackedVector2Array(path),stroke[0],stroke[1],true)
	for p in [path[0],path[-1]]:
		_disc(u,p,7.,GRAPHITE)
		_disc(u,p,4.,col)

static func _feed(u,lights:int)->void:
	_metal(u,"Свет во дворе","ЗАРЕЧЬЕ    /    03")
	var x:=[132.,332.,532.]
	var positions:=levers(lights)
	var colors:=[Color("#ef957b"),Color("#96d9c6"),Color("#f6cb79")]
	for i in 3:
		u.panel(x[i]-84.,105,168,35,PAPER,5,GRAPHITE)
		u.middle(x[i]-82.,129,164,["Клеть","Умывальня","Шашки"][i],17,INK,u.heavy)
		_lamp(u,Vector2(x[i],197),bool(lights&(1<<i)))
	# Третья цепь обходит две соседние по внешней кромке.
	_wire(u,[Vector2(103,237),Vector2(56,269),Vector2(56,446),Vector2(68,458),Vector2(532,458),Vector2(532,439)],colors[2])
	for j in 2:
		var left:float=x[j]+(13. if j==1 else 0.)
		var right:float=x[j+1]-(13. if j==0 else 0.)
		_wire(u,[Vector2(x[j]-13.,336),Vector2(left,247)],colors[j])
		_wire(u,[Vector2(x[j]+13.,336),Vector2(x[j]+13.,307),Vector2(right,273),Vector2(right,247)],colors[j])
	for i in 3:
		var p:=Vector2(x[i],388)
		var dir:=-1. if positions[i] else 1.
		_disc(u,p+Vector2.DOWN*3.,46.,GRAPHITE)
		_disc(u,p,43.,Color("#78867b"))
		_disc(u,p,40.,Color("#34423c"))
		u.panel(p.x-14.,p.y-36.,28.,72.,GRAPHITE,14)
		u.panel(p.x-9.,p.y-33.,18.,66.,Color("#605e51"),9)
		for side in [-1,1]:
			_bolt(u,p+Vector2(side*27.,0))
		var to:=p+Vector2(0,dir*22.)
		_line(u,p,to,GRAPHITE,20.)
		_line(u,p,to,CHROME,14.)
		_line(u,p+Vector2.LEFT*4.,to+Vector2.LEFT*4.,WHITE,3.)
		_disc(u,to+Vector2.DOWN*3.,16.,GRAPHITE)
		_disc(u,to,15.,colors[i].darkened(.38))
		_disc(u,to-Vector2(1,2),13.,colors[i])
		_disc(u,to-Vector2(4,6),4.,Color(WHITE,.52))
		u.middle(x[i]-65.,497,130,NUMBERS[i],22,MILK,u.title)
		u.rule(x[i]-30.,509,60.,colors[i])

static func _lamp(u,p:Vector2,on:bool)->void:
	_disc(u,p+Vector2.DOWN*3.,45,GRAPHITE)
	_disc(u,p,43,ASH)
	_disc(u,p,40,Color("#545c4e"))
	_disc(u,p,36,GRAPHITE)
	_disc(u,p,32,Color("#535950"))
	_disc(u,p,30,Color("#343933"))
	if on:
		for i in 9:_disc(u,p,58.-3.*i,Color("#ffbc5430"))
		_disc(u,p,33.,Color("#ef9132"))
		_disc(u,p,30.,Color("#ffc649"))
		_disc(u,p,24.,Color("#ffe381"))
		_disc(u,p,18.,Color("#fff6c6"))
		for i in 8:
			var dir:=Vector2.from_angle((i+.5)*TAU/8.)
			_line(u,p+dir*45.,p+dir*51.,MILK,2.4)
	else:
		for x in [-11,11]:_line(u,p+Vector2(1.3*x,22),p+Vector2(x,-5),ASH,1.8)
		u.draw_polyline(PackedVector2Array([p+Vector2(-11,-5),p+Vector2(-6,2),p+Vector2(0,-5),p+Vector2(6,2),p+Vector2(11,-5)]),ASH,1.5,true)
	u.draw_arc(p,25.,3.48,4.54,16,Color(WHITE,.5),4.,true)

static func _gauge(u,p:Vector2,value:int,tag:String)->void:
	_disc(u,p+Vector2.DOWN*4.,95,GRAPHITE)
	_disc(u,p,93,BRASS)
	_disc(u,p,90,Color("#827256"))
	_disc(u,p,86,GRAPHITE)
	_disc(u,p,81,PAPER)
	_disc(u,p,76,MILK)
	for j in 21:
		var r:=Vector2.UP.rotated((j-10)*.128)
		var mark:=j%5==0
		_line(u,p+r*72.,p+r*(59. if mark else 65.),INK,2.7 if mark else 1.3)
		if mark:
			u.middle(p.x+r.x*46.-14.,p.y+r.y*46.+6.,28.,str(int(j/5)),18,INK,u.heavy)
	# Остриё подходит к подписанному делению, цифра остаётся открытой.
	var pointer:=Vector2.UP.rotated((value-2)*.64)
	var red:=Color("#b4442b")
	u.draw_colored_polygon(PackedVector2Array([p+pointer*33.,p-pointer*14.+pointer.orthogonal()*4.,p-pointer*14.-pointer.orthogonal()*4.]),red)
	_line(u,p+pointer*58.,p+pointer*69.,red,3.)
	_disc(u,p,8.,INK)
	_disc(u,p,4.,BRASS)
	u.middle(p.x-60.,p.y+35.,120.,tag,16,MOSS,u.heavy)
	u.middle(p.x-40.,p.y+60.,80.,str(value),20,INK,u.title)
	u.draw_arc(p,77.,3.73,5.27,26,WHITE,4.,true)

static func _pipe(u,a:Vector2,b:Vector2,level:int,phase:float)->void:
	var v:=(b-a).normalized()
	var ortho:=v.orthogonal()
	_line(u,a,b,GRAPHITE,24.)
	_line(u,a,b,Color("#82775b"),20.)
	_line(u,a,b,Color("#cfaf7b"),16.)
	_line(u,a+ortho*5.,b+ortho*5.,PAPER,2.)
	_line(u,a,b,Color("#334943") if level>0 else GRAPHITE,11.)
	if level<=0:return
	var gap:=a.distance_to(b)
	var step:=gap/floorf(gap/22.)
	for j in int(floorf(gap/22.)):
		var p:=a+v*(6.+j*step+fposmod(phase*level,1.)*(step-6.))
		u.draw_polyline(PackedVector2Array([p-v*4.-ortho*3.,p,p-v*4.+ortho*3.]),Color("#abffda"),2.,true)

static func _vents(u,air:Array)->void:
	_metal(u,"Сушильная камера","ГОРНАЯ    /    07")
	var phase:float=u.clock*1.25 if u.prefs.opts.motion else 0.
	for i in 2:
		var p:=Vector2(202.+260.*i,207.)
		for j in 2:
			var a:=Vector2(132.+(i+j)*200.,395.)
			var b:=p+Vector2((j*2-1)*32.,69.)
			if i==0:_pipe(u,a,b,air[i+j],phase)
			else:_pipe(u,b,a,air[i+j],phase)
		_gauge(u,p,air[i]+air[i+1],"ПОДАЧА" if i==0 else "ОТТОК")
	for i in 3:
		var p:=Vector2(132.+i*200.,391.)
		_disc(u,p+Vector2.DOWN*3.,56.,GRAPHITE)
		_disc(u,p,54.,Color("#647b70"))
		_disc(u,p,49.,Color("#1b2c29"))
		for j in 3:
			var v:=Vector2.UP.rotated((j-1)*1.07)
			_line(u,p+v*48.,p+v*56.,PAPER,3.)
			u.middle(p.x+v.x*67.-11.,p.y+v.y*67.+5.,22.,str(j),15,WHITE if air[i]==j else CHROME,u.heavy)
		var wheel:=Color("#ce573c")
		var needle:=Vector2.UP.rotated((air[i]-1)*1.07)
		for j in 4:
			var dir:=needle.rotated(PI*.5*j)
			_line(u,p,p+dir*35.,wheel,10.)
		u.draw_arc(p,36.,0.,TAU,45,Color("#6b2b1f"),14.,true)
		u.draw_arc(p,35.,0.,TAU,45,wheel,11.,true)
		u.draw_arc(p,38.,3.41,5.75,23,Color("#f8a56a"),2.7,true)
		_disc(u,p,13.,wheel)
		_disc(u,p,8.,BRASS)
		_line(u,p+needle*14.,p+needle*44.,MILK,5.)
		u.middle(p.x-75.,478,150.,NUMBERS[i],20,MILK,u.title)
		u.middle(p.x-80.,508,160.,["Закрыта","Наполовину","Открыта"][air[i]],17,CHROME,u.heavy)

static func _tins(u,heft:int,lunch:bool)->void:
	# Фанерная крышка верстака, жестяная бирка и следы горячих кружек.
	u.panel(7,14,655,548,DROP,11)
	u.panel(6,7,652,545,Color("#4c352a"),11,ASH)
	for j in 9:
		var y:=12.+59.*j
		u.panel(11,y,642,58,Color("#76503a").lightened(.025*(j%3)),4,Color("#583c2e"))
		for k in 6:
			var start:=Vector2(12.+fposmod(97.*j+145.*k,495.),y+6.+8.*k)
			_line(u,start,start+Vector2(85.+54.*sin(j+k),2.*sin(j+4.*k)),Color(MILK,.09),1.)
	for p in [Vector2(124,130),Vector2(528,423)]:
		for i in 3:u.draw_arc(p,46.+i*2.,i*2.7,i*2.7+4.4,40,Color(GRAPHITE,.17),3.,true)
	# Вилка и сложенная клетчатая салфетка за судками.
	u.panel(227.,123.,188.,194.,DROP,4)
	u.panel(228.,119.,184.,192.,PAPER,4)
	for j in 9:
		u.rule(230.,126.+j*21.,181.,Color(CARMINE,.36))
		u.panel(230.,130.+j*21.,181.,5.,Color(CARMINE,.25),0)
		u.panel(234.+j*21.,121.,5.,185.,Color(CARMINE,.25),0)
		u.panel(242.+j*21.,121.,1.,185.,Color(CARMINE,.36),0)
	for i in 4:
		_line(u,Vector2(150.,137.+i*6.),Vector2(194.,142.+i*6.),CHROME,3.)
	u.draw_colored_polygon(PackedVector2Array([Vector2(187,140),Vector2(210,144),Vector2(225,154),Vector2(225,160),Vector2(207,163),Vector2(187,160)]),CHROME)
	_line(u,Vector2(221.,156.),Vector2(385.,175.),CHROME,9.)
	_line(u,Vector2(234.,154.),Vector2(380.,171.),WHITE,1.)
	_line(u,Vector2(317.,167.),Vector2(385.,175.),CHROME,16.)
	_line(u,Vector2(320.,164.),Vector2(382.,171.),ASH,2.)
	u.panel(27,30,610,56,INK,4,BRASS)
	u.middle(54,66,556,"ЗАРЕЧЬЕ    /    СЛЕСАРНАЯ",19,MILK,u.title)
	for x in [46.,618.]:_bolt(u,Vector2(x,58))
	for i in 2:
		var x:=178.+308.*i
		_tin(u,x,i==0,lunch and i==1)
		var known:=heft&(1<<i)
		u.panel(x-109.,454.,218.,69.,DROP,4)
		u.panel(x-109.,448.,218.,69.,PAPER,4)
		u.panel(x-104.,453.,208.,59.,Color.TRANSPARENT,2,Color("#b09d7a"))
		u.middle(x-100.,476.,200.,["Левый судок","Правый судок"][i],17,INK,u.heavy)
		u.middle(x-100.,502.,200.,["210 г","640 г"][i] if known else "—",22,CARMINE,u.title)

static func _tin(u,x:float,old:bool,opened:bool)->void:
	var steel:=Color("#9a9987") if old else Color("#bdbfac")
	var rim:=Color("#e5e5d6")
	_oval(u,Vector2(x+8.,375.),Vector2(135,45),DROP)
	for side in [-1,1]:
		u.panel(x+121*side-15,240,30,84,GRAPHITE,12)
		u.panel(x+121*side-13,242,26,80,ASH,10)
		u.panel(x+121*side-8,250,16,64,Color("#654431"),6)
	u.panel(x-118.,211.,236.,184.,Color("#403f37"),49,INK)
	u.panel(x-116.,211.,232.,181.,steel.darkened(.29),47)
	for i in [3,11,20,48,61,72,151,179]:
		u.panel(x-108.+i,307.,5.,81.,Color(MILK,.13),2)
	u.panel(x-115.,211.,230.,168.,Color("#6b6d62"),41)
	u.panel(x-116.,203.,232.,161.,rim,40,INK)
	if opened:
		_lid(u,Vector2(x,150.),steel,false,true)
		u.panel(x-109.,209.,218.,147.,Color("#504a3b"),35)
		u.panel(x-104.,216.,208.,134.,Color("#a56338"),30)
		# Укроп, ломтики моркови и картофель.
		for i in 22:
			var p:=Vector2(x+73.*sin(i*4.4+.9),277.+43.*cos(6.7*i))
			if i%2==0:
				_oval(u,p,Vector2(15.,10.),Color("#b74b21"))
				_oval(u,p+Vector2.UP,Vector2(14.,9.),Color("#f18e38"))
				_oval(u,p+Vector2.UP,Vector2(7.,4.),Color("#f7b347"))
			else:
				u.draw_colored_polygon(PackedVector2Array([p+Vector2(-13,-7),p+Vector2(8,-13),p+Vector2(17,4),p+Vector2(3,14),p+Vector2(-14,6)]),Color("#c59256"))
				u.draw_colored_polygon(PackedVector2Array([p+Vector2(-13,-7),p+Vector2(8,-13),p+Vector2(17,4),p+Vector2(2,7),p+Vector2(-14,3)]),Color("#f5d992"))
		for i in 47:
			var p:=Vector2(x+82.*sin(4.44*i),279.+47.*cos(2.03*i))
			_line(u,p,p+Vector2.from_angle(2.4*i)*8.,Color("#516336"),2.8)
			if i%2==1:_disc(u,p+Vector2(-5.,3.),2.,Color("#ffe3a3"))
	else:_lid(u,Vector2(x,274.),steel,old,false)
	# Защёлка на передней кромке.
	u.panel(x-23.,346.,46.,41.,Color("#56584e"),6,GRAPHITE)
	u.panel(x-18.,347.,36.,33.,steel,5,GRAPHITE)
	u.panel(x-20.,349.,40.,7.,rim,3)
	for side in [-1.,1.]:_disc(u,Vector2(x+side*11.,368.),3.8,INK)

static func _lid(u,p:Vector2,steel:Color,old:bool,raised:bool)->void:
	var h:=86. if raised else 158.
	var top:=p.y-h*.5
	u.panel(p.x-120.,top+12.,240.,h,Color("#4a4b41"),41)
	u.panel(p.x-120.,top+5.,240.,h,Color("#e6e8d8"),41,GRAPHITE)
	u.panel(p.x-116.,top+7.,232.,h-8.,steel,38)
	u.panel(p.x-105.,top+14.,210.,h-23.,Color("#858878"),29)
	u.panel(p.x-102.,top+17.,204.,h-23.,Color("#f4f3dd"),29)
	u.panel(p.x-99.,top+17.,198.,h-27.,steel,28)
	for i in 17:
		var y:=top+23.+(h-39.)*i/18.
		_line(u,Vector2(p.x-76,y),Vector2(p.x+76,y),Color(WHITE,.095),1.2)
	if old:
		for i in 42:
			var v:=Vector2.from_angle(i*.437+sin(2.64*i))
			var mark:=p+v*Vector2(106.+7.*cos(i),72.+6.*sin(i*.79))
			_disc(u,mark,1.+fposmod(1.37*i,3.1),Color("#76513c"))
			if i%3==0:_line(u,mark,mark+Vector2(6.*sin(.81*i),-7.),Color(WHITE,.3),1.3)
	# На обеих крышках одна и та же асимметричная вмятина.
	var h0:=19. if raised else 26.
	_oval(u,p+Vector2(1,3),Vector2(33,h0+3.),Color(WHITE,.55))
	_oval(u,p,Vector2(33,h0+4.),steel.darkened(.3))
	_oval(u,p+Vector2(3,5),Vector2(29,h0-2.),steel.darkened(.09))
	_oval(u,p+Vector2(7,9),Vector2(18,h0*.43),Color(WHITE,.26))
