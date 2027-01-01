extends "res://ui/line_audio.gd"
## Просветный стол и проектор. Шкала годов читает тот же список первых
## ответов, что и рубильники в мире. При повторе не добавляется ни одного.
func paint(ui,host,x:float,y:float)->void:
	u=ui
	q=host
	anchor=Vector2(x,y)
	b=q.model
	a=q.state()
	k=q.kind()
	t=q.timer if u.prefs.opts.motion else 2.8
	xf()
	match k:
		"meet":ticket()
		"clock","picture":negatives()
		"tracing","courtyard":street()
		"bridge","lights":bridge()
		"telegraph","unplug":morse()
		"chalk":coupling()
		"manifest":manifest()
		"feed":feed()
		"receipt","control":_receipt()
		"fax":fax()
		"beam","reverse":scan()
		"knock","echo":journal()
		"exit":exits()
		"lift","desk","jack","join","boots":telephone()
		"horn","kettle":wire()
		"commission","flip","kitchen":commission()
		"second","east","tape","phone","heart","bench":kitchen()
		"bus","glass":_shore()
		"bolts":_align()
		"years":_years()
		"edge","shovel":_shed()
		"folder":_folder()
		"window":_window()
		"sign","motion","rewind","thanks":_projector()
	u.draw_set_transform(Vector2.ZERO)

func _film()->void:
	rect(0,0,796,526,Color("#100f0e"),7)
	for i in 28:
		for py in [10.,499.]:rect(12.+i*28.,py,17.,15.,Color("#a3987d"),2)
	rect(16,35,764.,448.,Color("#394943"))

func _finish()->void:
	noise(16.,35.,764.,448.)
	seg(217.+sin(t*1.6),35.,215.,482.,Color(SHEET,.12),1.2)
	for j in 35:
		var px:float=23.+fmod(j*517.+sin(t+j)*8.,735.)
		var py:float=37.+fmod(63.*j+t*(29.+(j%3)*16.),434.)
		dot(px,py,1.+(j%2)*.34,Color(WHITE,.51))

func _sign(x:float,y:float,covered:=false)->void:
	rect(x-113.,y+6.,11.,117.,INK)
	rect(x+102.,y+6.,11.,117.,INK)
	rect(x-179.,y-43.,358.,91.,COAL,7,PAPER)
	rect(x-172.,y-36.,344.,77.,Color("#30554e"),3,PALE)
	mid(x-113.,y+17.,226.,"ИНЕЙ",44,PAPER,u.title)
	for dx in [-145.,145.]:screw(x+dx,y,8.)
	if covered:
		shape([Vector2(x-172.,y-40.),Vector2(x+156.,y-32.),Vector2(x+66.,y+12.),Vector2(x-122.,y+22.)],PALE)
	seg(x-159.,y+23.,x-73.,y+6.,Color(SHEET,.6),1.)

func _align()->void:
	_film()
	tree_line(33.,335.,702.,82.,COAL)
	rect(16.,335.,763.,147.,DIM)
	var x:float=395.+b.x*24.
	var y:float=231.+b.y*24.
	_sign(x,y)
	for dx in [-145.,145.]:
		ring(395.+dx,231.,17.,GLOW,2.)
		for ang in 4:
			var dir:=Vector2.UP.rotated(ang*PI*.5)
			u.draw_line(Vector2(395.+dx,231.)+dir*11.,Vector2(395.+dx,231.)+dir*25.,GLOW,1.2,true)
	write(43.,80.,"КОНТРОЛЬНАЯ ПРОБА   /   383",17,SHEET)
	_finish()
	mid(38.,447.,715.,"Рамка закреплена. За неё можно перетащить плёнку.",17,WHITE)

func _shore()->void:
	_film()
	rect(16.,188.,764.,295.,Color("#9ba99b"))
	tree_line(21.,179.,741.,53.,INK)
	var phase:float=clampf(t/4.,0.,1.)
	for j in 10:
		var x:=64.+j*52.
		var y:=378.-j*16.
		seg(x,y,x-5.,y-50.,INK,4.)
		seg(x-4.,y-32.,x-5.,y-41.,SEAL,4.)
		if j%2==1:
			man(x+46.,y-36.,86.-j*5.,COAL,.7)
			dot(x+66.,y-74.+3.*j,4.,GLOW)
			dot(x+66.,y-74.+3.*j,12.,Color(GLOW,.35))
	var xx:=340.-phase*256.
	rect(xx,247.,207.,113.,SEAL,9)
	rect(xx,239.,207.,77.,PAPER,8)
	for i in 5:rect(xx+5.+40.*i,249.,36.,43.,INK,4)
	for off in [36.,174.]:
		dot(xx+off,353.,23.,COAL)
		dot(xx+off,353.,12.,DIM)
	rect(xx+13.,266.,88.,29.,PAPER)
	write(xx+26.,288.,"ДЕТИ",17)
	rect(574.,39.,201.,411.,INK)
	rect(592.,65.,155.,347.,COAL)
	rect(605.,83.,127.,317.,GLOW)
	man(648.,402.,216.,INK,0.,false)
	dot(646.,214.,18.,INK)
	seg(676.,273.,700.,211.,INK,14.)
	dot(700.,210.,9.,INK)
	for dx in [-6.,7.]:seg(701.,207.,701.+dx,189.,INK,5.)
	var f:=Color(PAPER,.35)
	poly([Vector2(26.,319.),Vector2(211.,270.),Vector2(224.,276.),Vector2(449.,199.),Vector2(656.,139.)],f,1.2)
	if k=="glass":
		man(334.,394.,278.,Color(INK,.64))
		seg(276.,249.,293.,288.,SEAL,4.)
		dot(286.,270.,10.,Color(INK,.68))
	_finish()

func _years()->void:
	_film()
	var j:int=clampi(b.x,0,26)
	var m:int=a.posts.find(235)
	var right:bool=a.first==1
	write(49.,83.,"%d"%[2015+j],31,SHEET,-1.,u.title)
	write(219.,81.,"14 ФЕВРАЛЯ   /   19:10",17,PAPER)
	tree_line(38.,194.,706.,76.,Color("#293430"))
	rect(17.,259.,762.,223.,Color("#a6aa98"))
	rect(17.,173.,762.,111.,INK)
	for i in 27:
		var x:=30.+i*27.5
		rect(x,209.,23.,41.,COAL,2)
		if i<=j:
			rect(x+2.,211.,18.,36.,GLOW,2)
			seg(x+1.,221.,x+20.,221.,INK)
			shape([Vector2(x,259.),Vector2(x+22.,259.),Vector2(x+17.,316.),Vector2(x-8.,316.)],Color(GLOW,.22)) 
	if m>=0 and m==j:
		if right:
			var xx:=654.-fmod(39.*t,292.)
			dot(xx,266.,76.,Color(INK,.85))
			ring(xx,266.,65.,DIM,2.)
			for i in 8:
				var p:=Vector2.RIGHT.rotated(t+i*TAU/8.)*65.
				seg(xx,266.,xx+p.x,266.+p.y,DIM,3.)
		else:
			rect(337.,139.,190.,152.,COAL)
			rect(350.,153.,165.,125.,GLOW)
			man(435.,275.,113.,PAPER)
			for i in 3:dot(364.+i*41.,266.,19.,DIM)
		rect(69.,347.,650.,86.,PAPER,3)
		u.lines(95.,383.,T.slip(a.first),607.,18,INK,26.,u.heavy)
	elif j<a.posts.size():
		var id:int=a.posts[j]
		mid(40.,395.,706.,"№ %03d   ·   Первый ответ поста"%(id+1),19,INK)
	_finish()
	for i in 27:
		if hit(30.+27.2*i,436.,27.,46.,i) or i==j:rect(33.+27.2*i,448.,19.,21.,SEAL,3)
		else:rect(33.+27.2*i,456.,19.,8.,COAL,2)

func _shed()->void:
	_film()
	var full:bool=k=="shovel"
	var shift:float=4. if full else b.x
	var light:bool=full and (t>.58 and t<.69 or t>1.36) or not u.prefs.opts.motion
	rect(17.,129.,761.,319.,INK)
	var fill:Color=SHEET if light else GLOW
	for i in 3:
		var x:=48.+i*232.
		rect(x,165.,210.,208.,COAL,9)
		rect(x+6.,172.,198.,194.,fill,7)
		seg(x+4,209,x+203,209,INK,5.)
		if i==1:
			man(x+94.,381.,136.,COAL)
			var tip:=Vector2(x+156.,207.+sin(PI*t*2.35)*11.)
			seg(x+116.,301.,tip.x,tip.y,INK,13.)
			seg(tip.x-5.,tip.y+23.,tip.x-18.,tip.y-27.,COAL,6.)
		if i==2:
			rect(x+75,268,114,86,INK)
			rect(x+44,213,94,58,DIM)
			seg(x+141.,253.,x+114.,346.,Color("#ed652b"),9.)
			rect(x+124.,233.,48.,29.,Color("#ff7127"),6)
			man(x+51.,383.,156.,COAL)
			dot(x+51.,246.,11.,COPPER)
			dot(x+54.,244.,2.,INK)
			seg(x+21.,260.,x+81.,260.,SEAL,6.)
		rect(x,363.,220.,43.,INK)
	if shift<4.:rect(504.+shift*68.,42.,275.-68.*shift,440.,Color("#151715"))
	write(55.,86.,"2015   /   ПЕРВЫЙ СВЕТ",19,SHEET)
	_finish()

func _folder()->void:
	stock()
	write(43.,61.,"КОПИЯ ЗАКЛЮЧЕНИЯ",25,INK,-1.,u.title)
	write(630.,65.,"2015 г.",24,DIM)
	ruled(110.,223.,35.)
	write(46.,174.,"Установить источник света",23)
	write(46.,209.,"не представилось возможным.",23)
	write(47.,310.,"Следователь                      И. Серов",19)
	seal(Vector2(508.,208.),"АРХИВ")
	write(48.,449.,"Свободное место под подписью",18,DIM)

func _window()->void:
	stock(false)
	rect(22.,20.,752.,485.,DIM,8)
	for i in 3:
		rect(35.+i*248.,33.,231.,291.,Color("#adb7aa"))
		tree_line(39.+i*248.,242.,220.,82.,INK)
		rect(35.+i*248.,242.,231.,80.,SHEET)
	seg(28.,328.,768.,328.,INK,16.)
	man(566.,424.,351.,INK,.0,false)
	dot(559.,123.,39.,INK)
	seg(507.,238.,485.,163.,INK,24.)
	dot(484.,158.,12.,INK)
	for dx in [-8.,10.]:seg(484.,157.,484.+dx,127.,INK,6.)
	xf(Vector2(71.,128.),-.034)
	rect(0,0,362.,272.,SHEET)
	write(20.,61.,"Источник установлен.",23,SEAL)
	write(20.,129.,"17 февраля 2041 года.",21,SEAL)
	write(20.,196.,"И. Серов.",20,SEAL)
	xf()
	noise(23.,23.,746.,476.,.51)

func _projector()->void:
	_film()
	if q.projector.active():
		q.projector.display(u,Rect2(16.,35.,764.,448.))
		_finish()
		return
	var f:float=0. if k=="sign" else minf(8.,t*1.63) if k=="motion" else b.x if k=="rewind" else 3.
	rect(16,244,764,238,PALE)
	tree_line(32.,245.,723.,114.,INK)
	for j in 2:
		seg(294.+j*42.,248.,39.+j*617.,480.,DIM,4.)
		seg(294.+j*42.,245.,39.+j*617.,478.,PAPER,1.)
	if f>=4.:
		rect(16.,169.,764.,124.,INK)
		for j in 24:
			var x:=32.+j*31.
			if j<f*4.-15:rect(x,187.,22.,42.,GLOW,4)
	_sign(566.,162.,f<1.6)
	var pos:float=167.+f*61. if f<2. else 289.+(f-2.)*5. if f<5. else 300.-(f-5.)*139.
	if f>=.5 and pos>62.:
		man(pos,402.,226.,COAL,.0 if f>=2. and f<=5. else .95)
		seg(pos-21.,212.,pos+29.,218.,SEAL,11.)
		dot(pos,202.,15.,COPPER)
		seg(pos-17.,193.,pos+18.,193.,INK,8.)
		if f>=2. and f<5.:
			seg(pos+33.,253.,pos+50.,188.,INK,19.)
			dot(pos+50.,182.,10.,INK)
	_finish()
