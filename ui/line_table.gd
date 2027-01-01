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
		"notebook":_notebook()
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
		_scratch(true)
	_finish()

# Места окон на плёнке постоянны. Год относится к порядку, в котором
# пришли ответы. Для ещё закрытой коробки видна одна только этикетка.
static func windows(posts:Array,j:int)->int:
	if j<0 or j>=posts.size():return 0
	var mask:=0
	for idx in j+1:
		var slot:=R.POSTS.find(posts[idx])
		if slot>=0:mask|=1<<slot
	return mask

func _years()->void:
	_film()
	var j:int=clampi(b.x,0,26)
	if j>=a.posts.size():
		rect(18.,36.,760.,444.,Color("#2b3430"))
		for radius in [187.,162.,154.,143.,115.,104.]:
			ring(396.,227.,radius,Color(PAPER,.15),3.)
		xf(Vector2(394.,224.),-.055)
		rect(-231.,-94.,462.,188.,PAPER,4)
		mid(-218.,-44.,436.,"14  ФЕВРАЛЯ    /    %d"%(2015+j),27,INK,u.title)
		seg(-181.,-19.,181.,-19.,SEAL,2.)
		mid(-214.,26.,428.,"Плёнка в лаборатории",23,INK)
		mid(-216.,63.,432.,"Пост пока не ответил",17,SEAL)
		xf()
	else:_exposed_frame(j)
	_finish()
	for i in R.POSTS.size():
		var x:=33.+27.2*i
		if hit(x-3.,436.,27.,46.,i) or i==j:
			rect(x-2.,445.,23.,26.,SHEET,3)
			rect(x+1.,448.,17.,20.,SEAL,2)
		elif i<a.posts.size():rect(x,454.,19.,11.,COAL,2,SHEET)
		else:rect(x+3.,456.,13.,8.,Color("#454f48"),2,PALE)

func contact_strip(ui,data:Dictionary,j:int,seconds:float,pos:Vector2)->void:
	# В журнале только отпечаток, без заключения и пометок позднего осмотра.
	if j<0 or j>=data.posts.size():return
	u=ui
	a=data
	t=seconds
	anchor=pos
	xf()
	_film()
	_exposed_frame(j,true)
	_finish()
	_splices(j)
	u.draw_set_transform(Vector2.ZERO)

func _splices(j:int)->void:
	# Номера на перфорации оставляют на виду хронологию даже при паузе.
	rect(9.,3.,778.,30.,Color("#100f0e"))
	for i in R.POSTS.size():
		var px:=20.+28.*i
		var ready:bool=i<a.posts.size()
		var over:bool=ready and u.clickable(Rect2(anchor+Vector2(px-2.,1.),Vector2(28.,33.)),"case_splice",i)
		if not ready:
			rect(px+4.,11.,16.,14.,DIM,2)
			continue
		rect(px,6.,24.,24.,KEY if over else (GLOW if j==i else PALE),3)
		mid(px,23.5,24.,str(i+1),14,COAL)
	var rail:=Rect2(anchor+Vector2(44.,448.),Vector2(701.,27.))
	if u.clickable(rail,"case_seek",rail):
		var x:float=u.mouse.x-anchor.x
		dot(x,461.,6.,SHEET)
	dot(44.+701.*t/8.,461.,4.,KEY)

func _exposed_frame(j:int,early:=false)->void:
	var m:int=a.posts.find(235)
	var right:bool=a.first==1
	var lit:=windows(a.posts,j)
	var current:=R.POSTS.find(a.posts[j])
	write(49.,83.,"%d"%[2015+j],31,SHEET,-1.,u.title)
	write(219.,81.,"14 ФЕВРАЛЯ   /   19:10",17,PAPER)
	if early:
		mid(524.,81.,231.,"ПЛЁНКА   %02d   /   27"%(j+1),17,GLOW)
		# Восемь секунд первого ответа. Остальные подключения, даже
		# случившиеся позже в этой партии, в этот кадр не попадают.
		if t<1.88 or (t>2.31 and t<2.77):lit=windows(a.posts,j-1)
	else:mid(524.,81.,231.,"ПОСТ   № %03d"%(a.posts[j]+1),17,GLOW)
	var far:=Color("#526358")
	shape([Vector2(16.,160.),Vector2(132.,98.),Vector2(222.,143.),Vector2(353.,119.),
		Vector2(506.,157.),Vector2(637.,99.),Vector2(780.,160.),Vector2(780.,242.),Vector2(16.,242.)],far)
	tree_line(35.,205.,717.,67.,Color("#293430"))
	rect(17.,259.,762.,223.,Color("#b7bbaa"))
	# Наклон крыш и трубы остаются на своих местах при прокрутке.
	for block in 9:
		var left:=24.+82.5*block
		var top:=177.-float((block*17)%12)
		var tone:=INK.lightened(.032*(block%3))
		rect(left,top,82.,279.-top,tone)
		rect(left+11.+(block%3)*15.,top-23.,7.,26.,COAL)
		if block%2:
			shape([Vector2(left-2.,top),Vector2(left+22.,top-16.),Vector2(left+85.,top-3.),Vector2(left+85.,top+3.),Vector2(left-2.,top+3.)],COAL)
			poly([Vector2(left-2.,top),Vector2(left+22.,top-16.),Vector2(left+84.,top-3.)],PALE,2.4)
		else:
			rect(left-1.,top-4.,84.,9.,COAL)
			seg(left-1.,top-4.,left+83.,top-4.,PALE,2.5)
	for direction in [-1,1]:
		var pole:=93. if direction<0 else 642.
		rect(pole,116.,4.,167.,COAL)
		rect(pole-9.,124.,22.,3.,COAL)
		poly([Vector2(pole,123.),Vector2(pole+29.*direction,132.),Vector2(pole+75.*direction,136.)],COAL,1.3)
	poly([Vector2(95.,123.),Vector2(232.,143.),Vector2(373.,149.),Vector2(502.,141.),Vector2(644.,123.)],COAL,1.3)
	rect(24.,261.,742.,9.,COAL)
	rect(17.,272.,762.,10.,Color("#87978e"))
	for i in R.POSTS.size():
		var x:=30.+i*27.5
		rect(x,209.,23.,41.,COAL,2)
		if lit&(1<<i):
			rect(x+2.,211.,18.,36.,GLOW,2)
			seg(x+1.,221.,x+20.,221.,INK)
			shape([Vector2(x,271.),Vector2(x+22.,271.),Vector2(x+17.,318.),Vector2(x-8.,318.)],Color(GLOW,.34))
		if current==i and not early:
			shape([Vector2(x+4.,189.),Vector2(x+18.,189.),Vector2(x+11.,200.)],SHEET)
	for rail in [318.,331.]:
		seg(17.,rail,779.,rail-9.,Color(INK,.48),1.6)
		seg(17.,rail+2.,779.,rail-7.,Color(PAPER,.68),1.2)
	if early:
		_glass_insert(j)
	elif m>=0 and m==j:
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
	else:
		var id:int=a.posts[j]
		mid(40.,395.,706.,"№ %03d   ·   Первый ответ поста"%(id+1),19,INK)

func _scratch(reverse:bool)->void:
	# Один скол на стекле, вид с двух сторон.
	var x:=707. if reverse else 89.
	var dx:=-1. if reverse else 1.
	var trace:=[Vector2(x-33.*dx,405.),Vector2(x-11.*dx,375.),Vector2(x,320.),Vector2(x+28.*dx,304.),Vector2(x+40.*dx,272.)]
	for color in [Color(COAL,.38),Color(SHEET,.74)]:
		poly(trace,color,1.8)
		seg(trace[2].x,320.,trace[2].x-15.*dx,291.,color,1.4)
		for i in trace.size():trace[i].x+=1.55

func _switch_shadow()->void:
	# В отражении только рукав, перчатка и рукоять. Второй контакт
	# держит свет до конца записи. Часть фигуры остаётся за кромкой.
	var reach:=smoothstep(.38,1.68,t)*(1.-smoothstep(3.47,5.24,t))
	var turn:=smoothstep(1.70,1.91,t)-smoothstep(2.16,2.38,t)+smoothstep(2.52,2.79,t)
	var hub:=Vector2(264.,322.)
	var handle:=Vector2(-19.,-41.).rotated(.98*turn)
	rect(236.,300.,56.,49.,Color(DIM,.29),7)
	dot(hub.x,hub.y,16.,Color(COAL,.49))
	seg(hub.x,hub.y,hub.x+handle.x,hub.y+handle.y,Color(COAL,.69),7.)
	var p:=hub+handle
	dot(p.x,p.y,11.,Color(SEAL,.79))
	if reach<.01:return
	var grip:=p+Vector2(-11.,8.)+Vector2(-66.,94.)*(1.-reach)
	var wrist:=grip+Vector2(-26.,32.)
	var elbow:=Vector2(114.,423.)
	var cloth:=Color(COAL,.55*reach)
	var skin:=Color(INK,.82*reach)
	var dir:=wrist.direction_to(elbow)
	var seam:=dir.orthogonal()
	shape([wrist+seam*22.,elbow+seam*37.,elbow-seam*37.,wrist-seam*22.],cloth)
	for d in [1.,7.]:
		var at:Vector2=wrist+dir*d
		seg(at.x+seam.x*22.,at.y+seam.y*22.,at.x-seam.x*22.,at.y-seam.y*22.,Color(PAPER,.48*reach),2.8)
	seg(wrist.x,wrist.y,grip.x,grip.y,skin,33.)
	dot(grip.x,grip.y,21.,skin)
	for finger in 4:
		var at:=grip+Vector2(1.-finger*3.,-17.+finger*8.).rotated(.4*turn)
		var end:=at+Vector2(20.-finger,3.).rotated(.4*turn)
		seg(at.x,at.y,end.x,end.y,skin,7.5)
		dot(end.x,end.y,3.8,skin)
	seg(grip.x-16.,grip.y+9.,grip.x+2.,grip.y-12.,Color(DIM,.82*reach),9.)
	dot(grip.x+2.,grip.y-12.,4.5,Color(DIM,.82*reach))

func _glass_insert(j:int)->void:
	_scratch(false)
	for z in 44:
		var px:=fposmod(567.*z+t*(4.+z%5),729.)+33.
		var py:=fposmod(z*241.+t*(16.+z%6),287.)+109.
		dot(px,py,.55+(z%3)*.51,Color(SHEET,.76))
	rect(575.,343.,115.,6.,Color(INK,.31))
	rect(614.,268.,10.,103.,DIM)
	rect(544.,282.,150.,51.,INK,4)
	rect(548.,286.,142.,43.,DIM,2)
	for at in [558.,680.]:
		dot(at,307.,5.,COAL)
		seg(at-2.,305.,at+1.,306.,PALE,2.)
	if j==0:_switch_shadow()
	rect(19.,410.,757.,70.,COAL)
	write(46.,446.,"ПОСЛЕДНИЕ 8 СЕКУНД",16,PAPER)
	mid(608.,447.,140.,"%02d с   /   08 с"%floori(t),17,SHEET)
	rect(44.,459.,701.,4.,DIM)
	rect(44.,459.,701.*clampf(t/8.,.0,1.),4.,KEY)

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

func _notebook()->void:
	stock(false)
	# Крупный план на коленях. Последняя черта кончается в сгибе бумаги.
	rect(18.,17.,760.,488.,Color("#697a75"),5)
	for pane in 3:
		var left:=34.+pane*253.
		rect(left,27.,218.,106.,Color("#b8c5b7"),4)
		tree_line(left+3.,117.,200.,39.,Color("#899b90"))
	rect(20.,134.,756.,25.,Color("#43564f"))
	shape([Vector2(18,360),Vector2(242,189),Vector2(475,209),Vector2(698,356),Vector2(777,503),Vector2(18,503)],COAL)
	xf(Vector2(82.,159.),-.055)
	rect(.0,7.,544.,319.,PATROL,8)
	rect(9.,.0,528.,317.,SHEET,4)
	rect(267.,.0,9.,317.,Color("#d1c9b3"))
	for i in 9:
		var row:=49.+i*28.
		seg(18.,row,261.,row,Color(WATER,.6),1.25)
		seg(282.,row,527.,row,Color(WATER,.6),1.25)
	for x in [46.,304.]:seg(x,13.,x,306.,Color(SEAL,.38),1.5)
	write(61.,47.,"Перекличка",18,INK)
	for row in W.LEFT.size():
		var base:=104.+row*38.
		write(59.,base,W.LEFT[row][0],19,INK)
		if row<2:seg(56.,base-5.,190.-row*7.,base-10.,DIM,2.1)
	var progress:=smoothstep(.24,1.3,t)
	var tip:=Vector2(lerpf(62.,177.,progress),175.-progress*4.)
	seg(58.,176.,tip.x,tip.y,COAL,2.7)
	var pulled:=smoothstep(1.36,1.66,t)
	if pulled>.02:
		var corner:=Vector2(177.+14.*pulled,171.-26.*pulled)
		shape([Vector2(173.,173.),Vector2(182.,173.),corner],Color("#817b70"))
		shape([Vector2(182.,173.),Vector2(191.,170.),corner],WHITE)
		tip=corner+Vector2(1.,.0)
	# Грифель и дерево имеют общий кончик. После разрыва рука замирает.
	var axis:=Vector2(.84,-.54)
	var edge:=Vector2(-axis.y,axis.x)
	var end:=tip+axis*180.
	shape([tip,tip+20.*axis-4.*edge,tip+20.*axis+4.*edge],COPPER)
	shape([tip,tip+6.*axis-1.6*edge,tip+6.*axis+1.6*edge],COAL)
	poly([tip+20.*axis,end],Color("#bf7952"),8.)
	poly([tip+20.*axis-edge*2.,end-edge*2.],Color("#e4a178"),2.)
	var hand:=tip+axis*41.
	shape([hand+Vector2(10,17),hand+Vector2(30,-29),hand+Vector2(67,-38),hand+Vector2(120,-5),hand+Vector2(90,57),hand+Vector2(40,39)],Color("#aa866c"))
	for finger in 3:
		var shift:=Vector2(finger*8.,finger*8.)
		poly([hand+Vector2(65,-3)+shift,hand+Vector2(26,-15)+shift,hand+Vector2(4,4)+shift],Color("#cba58a"),9.)
	poly([hand+Vector2(60,26),hand+Vector2(27,29),hand+Vector2(8,12)],Color("#deb99a"),14.)
	var cuff_top:=Vector2(82.,159.)+(hand+Vector2(86,-23)).rotated(-.055)
	var cuff_bottom:=Vector2(82.,159.)+(hand+Vector2(71,49)).rotated(-.055)
	xf()
	shape([cuff_top,cuff_top+Vector2(49,6),Vector2(776,379),Vector2(776,502),Vector2(618,502),cuff_bottom+Vector2(54,29),cuff_bottom],Color("#687f82"))
	shape([cuff_bottom,cuff_bottom+Vector2(41,10),Vector2(748,502),Vector2(618,502),cuff_bottom+Vector2(54,29)],Color("#53686b"))
	seg(cuff_top.x+11.,cuff_top.y+2.,cuff_bottom.x+10.,cuff_bottom.y+3.,Color("#96a19c"),2.8)
	noise(20.,18.,754.,484.,.38)

func _window()->void:
	stock(false)
	rect(22.,20.,752.,485.,DIM,8)
	for i in 3:
		rect(35.+i*248.,33.,231.,291.,Color("#adb7aa"))
		tree_line(39.+i*248.,242.,220.,82.,INK)
		rect(35.+i*248.,242.,231.,80.,SHEET)
	seg(28.,328.,768.,328.,INK,16.)
	# Обе фигуры сидят на широком подоконнике. Бумага остаётся на коленях.
	var coat:=Color("#566664")
	dot(450.,163.,30.,INK)
	shape([Vector2(410,195),Vector2(454,183),Vector2(482,204),Vector2(497,302),Vector2(467,326),Vector2(396,318)],INK)
	poly([Vector2(456,307),Vector2(483,328),Vector2(456,423)],INK,29.)
	poly([Vector2(431,308),Vector2(451,333),Vector2(426,413)],COAL,28.)
	dot(617.,147.,31.,INK)
	dot(641.,160.,18.,INK)
	shape([Vector2(588,180),Vector2(615,167),Vector2(646,182),Vector2(665,292),Vector2(642,319),Vector2(568,313)],coat)
	poly([Vector2(606,302),Vector2(565,325),Vector2(578,415)],INK,26.)
	poly([Vector2(636,301),Vector2(599,333),Vector2(612,429)],COAL,24.)
	shape([Vector2(545,278),Vector2(638,279),Vector2(620,300),Vector2(526,298)],PAPER)
	poly([Vector2(551,289),Vector2(576,289),Vector2(581,285),Vector2(586,287)],DIM,2.)
	poly([Vector2(640,203),Vector2(656,253),Vector2(602,281)],coat,18.)
	dot(600.,281.,8.,COPPER)
	poly([Vector2(591,198),Vector2(566,226),Vector2(552,175)],coat,19.)
	dot(550.,170.,10.,COPPER)
	seg(547.,168.,538.,146.,COPPER,5.)
	seg(551.,168.,551.,142.,COPPER,5.)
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
