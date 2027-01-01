extends "res://ui/line_art.gd"
## Сменные вкладыши на рабочем столе. Плёнка, бумага и приборное
## стекло пользуются одним зерном. Вращается только вторая экспозиция.
const CASE:=Color("#273631")
const BRONZE:=Color("#b39968")
const PLATE:=Color("#c6d6c6")
const MILK:=Color("#ede9d5")
const BLOOM:=Color("#ffd591")
const VARNISH:=Color("#37433b")
const HULL:=Color("#cf4721")
const BASE:=Color("#354a4e")
const LIGHT_INK:=Color("#f8e6ab")
const TAR:=Color("#452c22")
const CREST:=[Vector2(96,236),Vector2(123,218),Vector2(143,219),Vector2(176,178),Vector2(188,185),
	Vector2(209,161),Vector2(219,167),Vector2(235,143),Vector2(261,170),Vector2(277,174),
	Vector2(301,203),Vector2(312,194),Vector2(330,206),Vector2(368,164),Vector2(387,176),
	Vector2(398,153),Vector2(411,148),Vector2(430,128),Vector2(463,164),Vector2(477,173),
	Vector2(495,203),Vector2(509,197),Vector2(543,227),Vector2(569,223)]
const DECK:=[Vector2(149,382),Vector2(192,314),Vector2(427,307),Vector2(510,382)]
const GAP:=Vector2(27.,13.)
const MARKS=preload("res://core/halts.gd").MARKS
const PIVOT:=Vector2(332,248)
const SLANT:=-.07
const PRINT_SCALE:=.635
const LOUPE:=Vector2(521,86)
const ZOOM:=3.9
const BOAT_WIDTH:=339.
const STACK_X:=332.+.027*BOAT_WIDTH
const SAMPLE:=Vector2(STACK_X,165.)
var handover:=false

var print_layout_scale:=1.

func _plate_pose(place:=Vector2.ZERO,r:=0.,scale:=1.)->void:
	var pos:=anchor+place*print_layout_scale
	u.draw_set_transform_matrix(u.sheet_view*Transform2D(r,Vector2.ONE*(scale*print_layout_scale),0.,pos))

func xf(place:=Vector2.ZERO,r:=0.,scale:=1.)->void:
	if handover:_plate_pose(place.rotated(SLANT)*PRINT_SCALE,r+SLANT,scale*PRINT_SCALE)
	else:_plate_pose(place,r,scale)

func show(ui,center:Vector2,key:String,s:Dictionary)->void:
	u=ui
	anchor=center-Vector2(332,280)
	handover=key=="photo" and s.get("framed",false) and "game" in ui and ui.game and ui.game.route.local.actor=="arkady"
	print_layout_scale=1.
	if handover:
		if ui.sheet_view==Transform2D.IDENTITY:
			anchor=Vector2(maxf(42.,ui.size.x*.323-490.),ui.size.y-351.)
		else:
			# Стекло и отпечаток целиком помещаются по ширине крупного вида.
			print_layout_scale=.91
			anchor=center-Vector2(350.,132.)*print_layout_scale
	xf()
	match key:
		"winch":_winch(int(s.get("level",2)))
		"cradle":_view(int(s.get("level",2)),int(s.get("focus",0)),false)
		"photo":_view(0,1,true)
		"photos":_compare(int(s.get("turn",0)),int(s.get("slide",0)))
		"panorama":_panorama()
		"lens":_alignment(s.get("beams",[0,0,0]))
		"buoys":_scheme()
	u.draw_set_transform(Vector2.ZERO)
	u=null

func _wash(x:float,y:float,w:float,h:float,top:Color,base:Color)->void:
	for i in 32:
		rect(x,y+h*i/32.,w,h/32.+.25,top.lerp(base,i/31.))

func _sides(name_text:String,code:String)->void:
	rect(1,13,664,558,Color(NIGHT,.56),25)
	rect(0,0,664,560,NIGHT,22)
	rect(2,2,660,551,VARNISH,21,BRONZE)
	rect(8,9,648,538,CASE,17,Color(PALE,.43))
	rect(16,54,632,388,NIGHT,9,Color(BRONZE,.52))
	rect(19,57,626,382,Color("#4f6455"),7)
	rect(21,59,622,378,NIGHT,6)
	for i in [24.,640.]:
		for j in [25.,529.]:screw(i,j,5.)
	for i in 5:seg(42+6*i,23.,42+6*i,39.,BRONZE,2.)
	write(84.,37.,name_text,17,MILK,345.,u.title)
	u.right(433.,37.,184.,code,16,BRONZE,u.heavy)

func _glass()->void:
	noise(26.,64.,612.,368.,.45)
	for j in 8:
		rect(26+j,64+j,612-2*j,368-2*j,Color.TRANSPARENT,0,Color(NIGHT,.21-j*.023))
	for side in [-1,1]:
		var px:float=332.+side*277.
		for vertical in [-1,1]:
			var py:float=248.+vertical*157.
			var line:=[Vector2(px-side*28.,py),Vector2(px,py),Vector2(px,py-vertical*23.)]
			poly(line,Color(NIGHT,.58),3.7)
			poly(line,Color(WHITE,.93),1.6)

func _paper()->void:
	rect(3,14,664,552,Color(NIGHT,.58),5)
	rect(0,0,664,554,PALE,4)
	rect(0,0,664,550,PAPER,4,MILK)
	rect(8,8,648,534,Color.TRANSPARENT,2,Color(COPPER,.41))
	rect(23,61,618,374,INK,2)
	tape(270.,-8.,123.,29.)

func _finish_paper()->void:
	u.draw_texture_rect(grain,Rect2(0,0,664,550),false)
	noise(26,64,612,368,.79)
	for i in 21:
		var x:=33.+fmod(113.89*i,575.)
		var y:=79.+fmod(48.9*i,312.)
		seg(x,y,x+.38,y+7.+fmod(29.76*i,30.),Color(WHITE,.16),.84)

func _rim(x:float,y:float,r:float)->void:
	dot(x,y+3.,r+2.,NIGHT)
	dot(x,y,r,BRONZE)
	dot(x,y+1.,r-2.,DIM)
	for i in 32:
		var v:=Vector2.UP.rotated(TAU*i/32.)
		u.draw_line(Vector2(x,y)+v*(r-5.),Vector2(x,y)+v*(r-.5),Color(NIGHT,.8),2.,true)
	dot(x,y,r-6.,NIGHT)
	ring(x,y,r-8.,BRONZE,1.)

func _meter(x:float,title:String,value:String,angle:float)->void:
	_rim(x,493.,34.)
	var to:=Vector2(x,493.)+Vector2.UP.rotated(angle)*21.
	seg(x,493.,to.x,to.y,GLOW,4.)
	dot(x,493.,5.,BRONZE)
	screw(x,493.,3.5)
	write(x+54.,484.,title,15,PLATE)
	write(x+54.,514.,value,20,MILK,187.,u.title)

# Барабан, отводной ролик и подвес. Здесь виден ход троса.
# Само изображение с объектива доступно у соседнего прибора.
func _winch(level:int)->void:
	_sides("ПРИВОД ЛЮЛЬКИ","МОСТ    /    № 194")
	_wash(26,64,612,368,Color("#263b38"),Color("#132424"))
	for i in 18:seg(42.+i*34.,72.,42.+i*34.,424.,Color(PLATE,.09),1.)
	for i in 11:seg(35.,80.+i*34.,627.,80.+i*34.,Color(PLATE,.09),1.)
	var cy:=348.-level*79.
	for j in 3:
		var y:=348.-j*79.
		var c:=GLOW if j==level else BRONZE
		rect(499.,y-20.,74.,40.,NIGHT,5,c)
		write(527.-j*3.,y+7.,["I","II","III"][j],20,c,52.,u.title)
		seg(445.,y,498.,y,c,2.)
		if j>0:
			for k in range(1,5):seg(479.,y+k*15.8,490.,y+k*15.8,BRONZE,1.)
	for i in [338.,434.]:
		seg(i,136.,i,397.,Color(PLATE,.48),4.)
		seg(i+5.,136.,i+5.,397.,Color(PLATE,.24),2.)
	for x in [142.,362.]:
		_rim(x,122.,36.)
		screw(x,122.,6.)
	seg(142.,93.,362.,93.,PLATE,3.)
	u.draw_arc(Vector2(142.,122.),29.,PI,PI*1.5,18,PLATE,3.,true)
	u.draw_arc(Vector2(362.,122.),29.,-PI*.5,.0,18,PLATE,3.,true)
	seg(391.,122.,391.,cy-27.,PLATE,3.)
	_rim(177.,233.,89.)
	for i in 7:
		ring(177.,233.,51.+i*4.,BRONZE if i<2+level*2 else BASE,2.)
	seg(113.,122.,122.-level*8.,233.,PLATE,3.)
	for j in 3:
		var toward:=Vector2.UP.rotated(j*TAU/3.+level*.82)
		seg(177.,233.,177.+toward.x*49.,233.+toward.y*49.,BRONZE,13.)
		if j==0:
			dot(177.+toward.x*42.,233.+toward.y*42.,12.,NIGHT)
			dot(177.+toward.x*42.,233.+toward.y*42.,8.,GLOW)
	_rim(177.,233.,23.)
	screw(177.,233.,7.)
	rect(329.,cy-28.,119.,58.,NIGHT,4,BRONZE)
	rect(334.,cy-23.,109.,47.,VARNISH,3)
	seg(340.,cy+16.,438.,cy+16.,BRONZE,3.)
	rect(371.,cy-12.,40.,27.,CASE,4,PLATE)
	rect(379.,cy-17.,16.,6.,PLATE,1)
	dot(392.,cy+1.,11.,PLATE)
	dot(392.,cy+1.,8.,NIGHT)
	dot(389.,cy-2.,3.,MILK)
	shape([Vector2(449.,cy-8.),Vector2(466.,cy),Vector2(449.,cy+8.)],GLOW)
	write(105.,365.,"БАРАБАН",17,PLATE,185.,u.title)
	noise(26.,64.,612.,368.,.33)
	_meter(79.,"ВЫСОТА",["I","II","III"][level],(level-1)*1.13)
	write(326.,485.,"УПРАВЛЕНИЕ",15,PLATE)
	write(326.,514.,"Подъём и спуск",19,MILK,266.,u.title)

# Дальние ели и кромка воды в видоискателе. При переводе резкости
# на другой план различаются только крупные массы дальнего берега.
func _shore(y:float,sharp:bool)->void:
	_wash(26,64,612,y-64.,Color("#658a91"),Color("#ffe6bb"))
	dot(519.,y-76.,32.,Color(MILK,.23))
	dot(519.,y-76.,21.,Color(MILK,.88))
	var peaks:=[Vector2(26.,y-54.),Vector2(103.,y-66.),Vector2(143.,y-59.),Vector2(224.,y-87.),
		Vector2(378.,y-51.),Vector2(507.,y-48.),Vector2(638.,y-88.),Vector2(638.,y),Vector2(26.,y)]
	shape(peaks,Color("#829693"))
	rect(26.,y,612.,432.-y,Color("#d5ddd1"))
	for j in 27:
		var xx:=38.+fmod(379.*j,514.)
		var yy:=y+4.+fmod(71.*j,427.-y)
		seg(xx,yy,xx+53.+33.*sin(j),yy-1.,Color(BASE,.15),3.)
	if sharp:
		for i in 66:
			var x:=33.+9.18*i
			var h:=34.+18.*cos(i*8.6)+7.*sin(i*.33)
			shape([Vector2(x-7.,y),Vector2(x,y-h),Vector2(x+7.,y)],INK)
		for j in 4:
			var x:=401.+j*36.
			rect(x,y-20.,34.,20.,CASE)
			shape([Vector2(x-3.,y-19.),Vector2(x+17.,y-34.),Vector2(x+36.,y-19.)],MILK)
			for k0 in 3:rect(x+5.+9.*k0,y-16.,5.,7.,GLOW)
		seg(26.,y-1.,638.,y-1.,NIGHT,3.)
	else:
		for i in 43:
			var x:=40.+13.9*i
			seg(x,y-8.,x,y-27.-11.*cos(i*8.6),Color(INK,.45),22.)
		rect(26.,y-16.,612.,16.,Color(INK,.61))
		for j in 6:
			dot(408.+21.*j,y-13.,6.,Color(GLOW,.35))
			dot(408.+21.*j,y-13.,3.,Color(GLOW,.68))

# Координаты рисунка совпадают с росписью на стальной опоре.
# На дальнем и ближнем фокусе краска сливается, на балке видна кисть.
func _stack(x:float,y:float,w:float,cut:=INF)->void:
	var top:=y-.31*w
	rect(x-.0415*w,top,.083*w,minf(.162*w,cut-top),HULL)
	rect(x-.0425*w,y-.286*w,.085*w,.025*w,LIGHT_INK)
	rect(x-.0545*w,y-.325*w,.109*w,.021*w,TAR)

func _boat(c:Vector2,sharp:bool)->void:
	var width:=BOAT_WIDTH
	xf(c,0.,width)
	var keel:=[Vector2(-.48,0.),Vector2(-.41,.115),Vector2(.319,.128),Vector2(.49,-.039)]
	var outline:=keel.duplicate()
	outline.append(keel[0])
	if sharp:
		rect(-.334,-.146,.622,.14,LIGHT_INK)
		rect(-.364,-.157,.682,.021,TAR)
		for j in 6:rect(-.3+.101*j,-.111,.052,.058,TAR)
		for j in 2:_stack(-.17+.197*j,0.,1.)
		seg(.241,-.14,.241,-.286,TAR,.011)
		shape([Vector2(.241,-.286),Vector2(.241,-.218),Vector2(.122,-.243)],HULL)
		shape(keel,HULL)
		poly(outline,TAR,.012)
		for j in 12:
			var x:=-.48+.08*j
			var yy:=.02*(j%2)
			seg(x,.175-yy,x+.08,.155+yy,LIGHT_INK,.013)
	else:
		for i in range(-3,4):
			var alpha:=.115 if absi(i)>1 else .27
			var shift:=.01*i
			xf(c+Vector2(shift*width,sin(1.33*i)*7.),0.,width)
			rect(-.334,-.146,.622,.14,Color(LIGHT_INK,alpha))
			for j in 2:rect(-.212+.197*j,-.31,.083,.162,Color(HULL,alpha))
			shape(keel,Color(HULL,alpha))
			poly(outline,Color(TAR,alpha*.5),.017)
			for j in 6:rect(-.3+.101*j,-.111,.052,.058,Color(TAR,alpha*.41))
	xf()

func _steel(mid_y:float,sharp:bool,paint:bool)->void:
	var hue:=BASE if sharp else Color("#4b6262")
	var top:=mid_y-132.
	var base:=mid_y+132.
	rect(26.,top,612.,264.,hue)
	if paint:
		var patch:=[Vector2(158.,mid_y-22.),Vector2(188.,mid_y-40.),Vector2(197.,mid_y-50.),
			Vector2(243.,mid_y-53.),Vector2(252.,mid_y-95.),Vector2(297.,mid_y-95.),
			Vector2(307.,mid_y-83.),Vector2(314.,mid_y-94.),Vector2(360.,mid_y-96.),
			Vector2(370.,mid_y-47.),Vector2(397.,mid_y-91.),Vector2(425.,mid_y-90.),
			Vector2(438.,mid_y-21.),Vector2(506.,mid_y-8.),Vector2(509.,mid_y+44.),
			Vector2(458.,mid_y+95.),Vector2(184.,mid_y+98.),Vector2(152.,mid_y+75.)]
		shape(patch,Color("#638783"))
		patch.append(patch[0])
		if sharp:
			for i in 5:
				var dab:=PackedVector2Array(patch)
				for k0 in dab.size():dab[k0]+=Vector2(sin(k0*4.)*2.,cos(4.*k0)*2.)*(i-2.)
				u.draw_polyline(dab,Color("#93b0a250"),1.8,true)
		_boat(Vector2(332.,mid_y+25.5),sharp)
	for y in [top+9.,base-9.]:
		seg(26.,y,638.,y,Color("#b84d2e") if sharp else Color("#945642"),17.)
		if sharp:seg(26.,y-9.,638.,y-9.,MILK,1.8)
	for i in 14:
		var x:=53.+43.*i
		for h in [-104.,104.]:
			var y:float=mid_y+h
			if sharp:
				dot(x+1.5,y+2.,5.,NIGHT)
				dot(x,y,4.6,Color("#647574"))
				seg(x-2.,y-2.,x+1.,y-3.,Color(PAPER,.74),1.5)
			else:dot(x,y,6.,Color(NIGHT,.29))

func _rail(sharp:bool)->void:
	for side in [0,1]:
		var x:float=89.+side*493.
		if sharp:
			seg(x,64.,x-24.,432.,NIGHT,28.)
			seg(x-11.,64.,x-35.,432.,BRONZE,5.)
			seg(x+1.,64.,x-23.,432.,Color("#573928"),21.)
			for j in 6:seg(x-16.-4.*j,119.+60.*j,x+5.-4.*j,125.+60.*j,COPPER,4.)
		else:
			for j in 7:seg(x,64.,x-24.,432.,Color(NIGHT,.17),53.-6.*j)
			seg(x,64.,x-24.,432.,Color(COPPER,.42),20.)
	if sharp:
		seg(26.,402.,638.,398.,NIGHT,34.)
		seg(26.,400.,638.,396.,COPPER,26.)
		seg(26.,391.,638.,387.,GLOW,3.)
	else:
		for j in 9:seg(26.,402.,638.,398.,Color(NIGHT,.19),50.-4.*j)
		seg(26.,402.,638.,398.,Color(COPPER,.4),24.)

# Волоски одной кисти расходятся к концу мазка и обрываются вразнобой.
func _bristles(start:Vector2,bend:Vector2,end:Vector2,width:float,tone:Color)->void:
	var direction:=(end-start).normalized()
	var across:=direction.orthogonal()
	for j in 14:
		var phase:=float(j)*2.17+start.x
		var shift:=across*(j/13.-.5)*width
		var first:=start+shift*.78+direction*sin(phase*3.)*.92
		var last:=end+shift*(1.+cos(phase)*.19)+direction*(sin(phase)*1.9+cos(phase*4.))
		var guide:=bend+shift*(1.15+.18*sin(phase))
		var stroke:=PackedVector2Array()
		for i in 6:
			var f:=i*.2
			stroke.append(first.lerp(guide,f).lerp(guide.lerp(last,f),f))
		var dye:=tone.lerp(WHITE if j%3==0 else NIGHT,.04+.22*absf(sin(phase*2.)))
		u.draw_polyline(stroke,dye,(.13+.04*cos(phase))*width,true)

# Координаты в пикселях исходного отпечатка. В стекле только верх
# второй трубы, островок старой краски и ближайшая заклёпка.
func _enlargement()->void:
	_plate_pose(LOUPE-SAMPLE.rotated(SLANT)*ZOOM,SLANT,ZOOM)
	dot(SAMPLE.x,SAMPLE.y,38.,BASE)
	var patch:=[Vector2(307.,156.),Vector2(314.,145.),Vector2(360.,143.),Vector2(370.,192.)]
	for i in 32:patch.append(SAMPLE+Vector2.RIGHT.rotated(.76+i*.088)*38.)
	shape(patch,Color("#638783"))
	var green:=Color("#48716b")
	_bristles(Vector2(306.,157.),Vector2(310.,150.),Vector2(315.,144.),5.,BASE)
	_bristles(Vector2(316.,146.),Vector2(339.,147.),Vector2(361.,143.),7.,green)
	_bristles(Vector2(313.,144.),Vector2(342.,141.),Vector2(351.,143.),3.8,BASE)
	_bristles(Vector2(359.,143.),Vector2(367.,157.),Vector2(368.,187.),6.,BASE)
	_bristles(Vector2(359.,147.),Vector2(363.,163.),Vector2(363.,177.),3.1,green)
	_bristles(Vector2(319.,156.),Vector2(319.,150.),Vector2(339.,150.),3.6,green)
	_bristles(Vector2(320.,153.),Vector2(316.,166.),Vector2(321.,186.),5.4,green)
	_bristles(Vector2(324.,167.),Vector2(322.,179.),Vector2(325.,194.),2.3,green)
	dot(355.5,137.,5.,NIGHT)
	dot(354.,135.,4.6,Color("#647574"))
	seg(352.,133.,355.,132.,Color(PAPER,.74),1.5)
	_stack(STACK_X,264.5,BOAT_WIDTH,202.)
	_bristles(Vector2(327.,163.),Vector2(329.,186.),Vector2(327.,196.),2.6,HULL)
	_bristles(Vector2(354.,197.),Vector2(355.,179.),Vector2(354.,163.),3.1,HULL)
	_bristles(Vector2(327.,167.),Vector2(338.,168.),Vector2(355.,167.),2.2,LIGHT_INK)
	_bristles(Vector2(355.,175.),Vector2(338.,176.),Vector2(326.,175.),2.5,LIGHT_INK)
	_bristles(Vector2(322.,156.),Vector2(344.,153.),Vector2(359.,155.),3.5,TAR)
	_bristles(Vector2(359.,159.),Vector2(356.,160.),Vector2(337.,161.),2.6,TAR)
	for i in 5:
		var x:=333.+5.*i
		seg(x,182.+cos(i)*5.,x+.3,191.+sin(i)*8.,Color(LIGHT_INK,.12),.61)
	for i in 98:
		var p:=SAMPLE+Vector2.RIGHT.rotated(i*2.4)*sqrt(i*13.4)
		seg(p.x,p.y,p.x+.27,p.y+.7+sin(i)*.45,Color(WHITE if i%2 else NIGHT,.19),.29)

func _loupe()->void:
	_plate_pose()
	# Тонкая выноска указывает на тот же участок, что виден в оправе.
	var p:=SAMPLE.rotated(SLANT)*PRINT_SCALE
	var r:=142.*PRINT_SCALE/ZOOM
	for shade in [NIGHT,MILK]:
		var w:=3.6 if shade==NIGHT else 1.65
		ring(p.x,p.y,r,shade,w)
		poly([p+Vector2(.6,-.8)*r,p+Vector2(56.,-73.),LOUPE+Vector2(-111.,-73.)],shade,w)
	_plate_pose(LOUPE,.85)
	seg(150.,6.,281.,6.,Color(NIGHT,.58),50.)
	rect(145.,-12.,56.,24.,BRONZE,4,NIGHT)
	rect(180.,-21.,117.,42.,Color("#492c21"),15,NIGHT)
	rect(189.,-18.,101.,29.,Color("#874831"),12)
	seg(206.,-13.,281.,-13.,Color(COPPER,.83),4.)
	for i in [164.,188.,195.,281.]:
		rect(i,-22.,7.,44.,BRONZE,3,NIGHT)
		seg(i+2.,-15.,i+2.,-7.,MILK,1.8)
	_plate_pose(LOUPE)
	dot(2.,6.,163.,Color(NIGHT,.58))
	_enlargement()
	_plate_pose(LOUPE)
	ring(0.,0.,151.,NIGHT,22.)
	ring(0.,0.,151.,BRONZE,15.)
	ring(0.,0.,153.,Color("#775035"),7.)
	for i in 92:
		var v:=Vector2.UP.rotated(TAU*i/92.)
		u.draw_line(v*151.,v*157.,BRONZE,2.4,true)
	u.draw_arc(Vector2.ZERO,158.,3.55,5.1,48,MILK,2.1,true)
	u.draw_arc(Vector2.ZERO,145.,.12,1.68,48,LIGHT_INK,2.5,true)
	ring(0.,0.,138.,Color(NIGHT,.28),8.)
	u.draw_arc(Vector2.ZERO,126.,3.64,4.27,34,Color(WHITE,.33),7.,true)
	u.draw_arc(Vector2.ZERO,116.,3.85,4.37,26,Color(WHITE,.39),2.,true)
	u.draw_arc(Vector2.ZERO,130.,.62,1.22,29,Color(WHITE,.18),3.,true)

func _view(level:int,focus:int,photo:bool)->void:
	if handover:
		rect(3.,46.,664.,458.,Color(NIGHT,.55),4)
		rect(0.,39.,664.,458.,PAPER,4,MILK)
		rect(23.,61.,618.,374.,INK,2)
	elif photo:
		_paper()
		write(30.,43.,"ВЫСОКИЙ МОСТ",17,INK,377.,u.title)
		u.right(429.,43.,199.,"ОПОРА    /    № 194",15,DIM,u.heavy)
	else:_sides("ВИДОИСКАТЕЛЬ","ЛЮЛЬКА    /    № 194")
	_shore(244.+33.*level,focus==2)
	if level==0:_steel(239.,focus==1,true)
	else:
		# Два соседних пролёта. В средней позиции в поле попадает
		# верхняя полка нижней балки, на верхней видны лес и пролёт.
		var y:=363. if level==1 else 260.
		var tint:=BASE if focus==1 else Color("#526161")
		for side in [-1.,1.]:
			var xx:float=332.+side*259.
			seg(xx,64.,xx,432.,tint,59.)
			seg(xx,82.,332.-side*99.,y+24.,tint,37.)
			seg(xx,83.,332.-side*99.,y+24.,Color(NIGHT,.37),5.)
			for j in 7:
				dot(xx+side*16.,105.+j*47.,5.,Color(PLATE,.52 if focus==1 else .17))
		rect(26,y,612.,432.-y,tint)
		seg(26.,y+4.,638.,y+4.,Color("#b84d2e"),8.)
		if focus==1:
			seg(26.,y,638.,y,MILK,2.4)
			for j in 17:
				dot(45.+36.*j,y+21.,5.,NIGHT)
				dot(44.+36.*j,y+19.,4.,DIM)
	_rail(focus==0)
	if handover:
		write(30.,475.,"Две трубы",30,INK,355.,u.title)
		u.right(384.,475.,246.,"ОПОРА    /    № 194",23,DIM,u.heavy)
		u.draw_texture_rect(grain,Rect2(0,39,664,458),false)
		noise(26.,64.,612.,368.,.79)
		_loupe()
		return
	if photo:
		write(31.,484.,"Две трубы",26,INK,330.,u.title)
		write(32.,518.,"Смотровая люлька    /    отпечаток",17,DIM)
		seal(Vector2(434.,480.),"СНЯТО",167.,-.12)
		_finish_paper()
		return
	_glass()
	for i in 19:seg(188.+16.*i,413.,188.+16.*i,413.-(13. if i%3==0 else 6.),MILK,1.5)
	for signum in [-1.,1.]:
		seg(332.+signum*15.,248.,332.+signum*27.,248.,Color(MILK,.87),2.)
		seg(332.,248.+signum*15.,332.,248.+signum*27.,Color(MILK,.87),2.)
	_meter(79.,"ВЫСОТА",["I","II","III"][level],(level-1)*1.13)
	_meter(379.,"ФОКУС",["Поручень","Балка","Дальний берег"][focus],(focus-1)*1.13)

func _snowscape()->void:
	_wash(26,64,612,218,Color("#6f9e99"),Color("#e4d7b6"))
	dot(540.,142.,42.,Color(SHEET,.21))
	dot(540.,142.,28.,Color(SHEET,.9))
	for i in 12:
		var x:=46.+fmod(159.*i,423.)
		var h:=86.+fmod(i*13.4,68.)
		seg(x,h,x+82.+30.*sin(i),h,Color(SHEET,.3),1.8)
	var ridge:=CREST.duplicate()
	ridge.push_front(Vector2(26.,204.))
	ridge.append_array([Vector2(638.,171.),Vector2(638.,290.),Vector2(26.,290.)])
	shape(ridge,Color("#527774"))
	for k0 in [3,5,7,13,17,21]:
		var apex:Vector2=CREST[k0]
		var slope:Vector2=CREST[k0+1]
		shape([apex,slope,apex+Vector2(17.,62.),apex+Vector2(3.,48.),apex+Vector2(-16.,74.)],Color("#30595b"))
		var m:=apex.lerp(slope,.84)
		var prev:=apex.lerp(CREST[k0-1],.82)
		shape([prev,apex,m,m+Vector2(8.,19.),apex+Vector2(5.,16.),
			apex+Vector2(1.,27.),apex+Vector2(-5.,13.),prev+Vector2(-4.,11.)],MILK)
	for j in 35:
		var x:=56.+14.8*j
		var y:=244.+10.*cos(j*3.47)
		seg(x,y,x-13.,y+17.+j%3,Color(SHEET,.24),1.8)
	shape([Vector2(26.,228.),Vector2(133.,232.),Vector2(223.,260.),Vector2(426.,244.),
		Vector2(543.,270.),Vector2(638.,217.),Vector2(638.,432.),Vector2(26.,432.)],Color("#bbcdc0"))
	shape([Vector2(26.,305.),Vector2(138.,286.),Vector2(274.,278.),Vector2(411.,263.),
		Vector2(638.,267.),Vector2(638.,432.),Vector2(26.,432.)],MILK)
	for i in 76:
		var x:=33.+i*8.
		var y:=282.+15.*sin(x*.012)+5.*sin(x*.042)
		var h:=11.+9.*cos(i*8.6)+7.*sin(i*.33)
		shape([Vector2(x-7.,y),Vector2(x,y-h),Vector2(x+5.,y)],Color("#456360"))
	for i in 31:
		var x:=35.+fmod(i*127.3,508.)
		var y:=314.+fmod(i*47.7,107.)
		seg(x,y,x+34.+34.*cos(i*4.7),y-6.,Color(BASE,.15),3.)
	for p in [Vector2(59,375),Vector2(515,326),Vector2(578,364),Vector2(104,334)]:
		spike(p.x,p.y,82.+38.*sin(p.x*.91),INK)

func _rails(col:Color)->void:
	for x in [153.,272.,389.,493.]:
		var y:float=331.-x*.025
		seg(x,y,x,y-42.,col,5.)
		seg(x-4.,y-43.,x+4.,y-43.,col,3.)
	for j in [17.,39.]:seg(153.,326.-j,493.,318.-j,col,3.)

func _pair(x:float,y:float,index:int,gap:bool)->Vector2:
	# Фотокамера смотрит вдоль досок. Под правой ножкой один торец
	# ушёл вниз, плоскость горизонта не поворачивается вместе с ним.
	var off:=GAP if gap and index>=6 else Vector2.ZERO
	return Vector2(x,y)+off

func _planks(ink:Color,gap:bool,registered:bool=false)->void:
	for i in 8:
		var near:=_pair(149.+i*51.5,382.,i,gap)
		var far:=_pair(192.+i*33.6,314.-i,i,gap)
		u.draw_line(near,far,ink,1.9,true)
		if i<7:
			var joint:=near.lerp(far,.15)+Vector2(9.,0.)
			dot(joint.x,joint.y,2.,ink)
			var next_near:=near+Vector2(51.5,0.)
			var next_far:=far+Vector2(33.6,-1.)
			poly([near,next_near],ink,2.)
			poly([far,next_far],ink,2.)
	if gap and registered:
		# В совмещённых отпечатках просвет между досками даёт тёмный клин.
		var a0:=Vector2(393.6,308.)
		var a1:=Vector2(458.,382.)
		shape([a0,a0+GAP,a1+GAP,a1],Color(NIGHT,.93))
		shape([a0+GAP,a0+GAP+Vector2(33.6,-1.),a1+GAP+Vector2(51.5,0.),a1+GAP],Color(BRONZE,.49))
		seg(a0.x+3.,a0.y+1.,a1.x,a1.y-2.,Color(COPPER,.86),2.)
		for i in [3,5,6]:
			var p:=a0.lerp(a1,i*.1)
			u.draw_line(p,p+Vector2(10.,6.),Color(BRONZE,.9),1.8,true)

func _compare(turn:int,slide:int)->void:
	_sides("СЕВЕРНАЯ","СЪЁМКА    /    № 281")
	_snowscape()
	var blue:=Color("#164755")
	var red:=Color("#bd3e1f")
	poly(CREST,blue,4.)
	_rails(blue)
	shape(DECK,Color("#d3c7a6"))
	_planks(blue,false)
	# Контактная копия целиком сдвигается на 18 логических точек за шаг.
	# Угол берём относительно центра кадра, а не его левого верхнего угла.
	var angle:=deg_to_rad(4.+turn*2.)
	var shift:=Vector2(18.*(slide-1),0.)
	xf(PIVOT+shift-PIVOT.rotated(angle),angle)
	poly(CREST,Color(MILK,.43),5.)
	poly(CREST,red,2.4)
	_rails(Color(red,.68))
	_planks(Color(red,.9),true,is_zero_approx(angle) and shift.is_zero_approx())
	xf()
	_glass()
	rect(81.,84.,240.,32.,Color(NIGHT,.89),6)
	for i in 2:
		var x:=96.+i*106.
		rect(x,94.,21.,12.,[Color("#70cbd3"),Color("#f18765")][i])
		write(x+28.,106.,["Вчера","Сегодня"][i],15,MILK)
	_meter(79.,"ПОВОРОТ","%+d°"%(turn*2) if turn else "0°",turn*.54)
	_meter(379.,"СДВИГ","%+d дел."%slide if slide else "0 дел.",slide*.73)

func _portal()->void:
	# В кадре видны сразу оба борта и сопла ближайшего парового кожуха.
	shape([Vector2(251.,279.),Vector2(271.,198.),Vector2(404.,198.),Vector2(425.,270.)],DIM)
	rect(280.,189.,114.,82.,Color("#626e61"))
	seg(269.,196.,406.,196.,INK,12.)
	seg(266.,188.,405.,188.,WHITE,6.)
	dot(337.,240.,32.,COAL)
	rect(305.,237.,64.,37.,COAL)
	u.draw_arc(Vector2(337.,240.),35.,PI,TAU,33,PAPER,4.,true)
	for side in [-1,1]:
		seg(337.+35.*side,239.,337.+35.*side,271.,PAPER,4.)
		for j in 3:dot(337.+side*(24.-j*4.),234.+j*5.,3.1-j*.5,GLOW)
	rect(309.,171.,56.,21.,INK,2)
	mid(309.,187.,56.,"№ 7",15,MILK)
	shape([Vector2(318.,262.),Vector2(355.,262.),Vector2(539.,432.),Vector2(136.,432.)],Color("#6e7c72"))
	for i in 21:
		var frac:=pow(i/20.,2.)
		var y:=262.+168.*frac
		var w:=15.+139.*frac
		seg(337.-w,y,337.+w,y,INK,2.+frac*4.)
	for side in [-1.,1.]:
		seg(337.+8.*side,261.,337.+110.*side,432.,SHEET,4.)
	for j in range(5,-1,-1):
		var frac:=1./(1.+j*1.35)
		var y:=272.+153.*frac
		var width:=26.+198.*frac
		var h:=28.+112.*frac
		seg(337.-width,y-h,337.+width,y-h,INK,1.+5.*frac)
		seg(337.-width,y-h-3.,337.+width,y-h-3.,SHEET,1.+frac)
		for s0 in [-1.,1.]:
			var x:float=337.+s0*width
			seg(x,y-h,x,y,INK,2.+frac*6.)
			seg(x+1.5*frac,y-h,x+1.5*frac,y,Color(PLATE,.52),frac*2.)
			seg(x,y-h*.78,x-s0*h*.25,y-h,INK,2.+frac*2.)
			rect(x-6.*frac,y-h*.52,12.*frac,.35*h,Color("#19615f"))
			for k0 in 3:seg(x-5.*frac,y-h*(.2+.07*k0),x+5.*frac,y-h*(.2+.07*k0),GLOW,2.+frac)
			seg(x,y,x-17.*frac,y+2.*frac,Color(BASE,.39),frac*9.)
			var tube_x:float=337.+s0*width*.46
			seg(337.+s0*20.,246.,tube_x,y-h+5.,Color("#845d3c"),2.+4.*frac)
			seg(tube_x,y-h+4.,tube_x-s0*3.*frac,y-h+12.*frac,INK,3.+5.*frac)
			seg(tube_x-6.*frac,y-h+12.*frac,tube_x+6.*frac,y-h+12.*frac,GLOW,2.+2.*frac)
		if j==0:
			rect(130.,304.,117.,59.,INK,4)
			mid(136.,327.,104.,"КОЖУХ",16,KEY)
			mid(136.,350.,104.,"307 – 318",16,SHEET)

func _panorama()->void:
	_paper()
	write(30.,43.,"СЕВЕРНАЯ",18,INK,301.,u.title)
	u.right(287.,43.,338.,"ПАНОРАМА    /    К ТОННЕЛЮ № 7",15,DIM,u.heavy)
	_snowscape()
	_portal()
	# На полях хозяйка снимка дорисовала выход из тоннеля.
	xf(Vector2(447.,119.),-.069)
	rect(3.,6.,178.,183.,Color(NIGHT,.36),2)
	rect(0.,0.,178.,184.,SHEET,2)
	for i in 7:seg(8.,27.+22.*i,170.,27.+22.*i,Color(PALE,.44),1.)
	mid(3.,33.,172.,"Горная",18,INK,u.title)
	for i in 10:seg(33.,55.+i*12.,69.,55.+i*12.,DIM,2.)
	for j in [39.,63.]:seg(j,46.,j,172.,INK,2.4)
	for j in 3:
		rect(44.,51.+40.*j,14.,34.,Color(BASE,.79),2)
	seg(82.,45.,82.,89.,DIM,3.)
	seg(82.,126.,82.,171.,DIM,3.)
	for j in [89.,126.]:seg(82.,j,159.,j,DIM,3.)
	write(90.,73.,"№ 353",16,SEAL)
	poly([Vector2(57.,106.),Vector2(115.,104.),Vector2(142.,108.)],SEAL,3.8)
	poly([Vector2(129.,98.),Vector2(142.,108.),Vector2(126.,115.)],SEAL,3.8)
	write(90.,154.,"вход",16,SEAL)
	xf()
	tape(492.,98.,78.,24.)
	write(30.,482.,"На подступах к Горной",24,INK,607.,u.title)
	write(30.,521.,"На янтарных делениях прибавьте напор. На тонком льду дайте ход.",17,DIM,607.)
	_finish_paper()

func _emblem(p:Vector2,index:int,radius:float,col:Color,width:float=2.)->void:
	if index==0:
		ring(p.x,p.y,radius,col,width)
		return
	var corners:=[p+Vector2(-radius,radius),p+Vector2(radius,radius)]
	if index==1:corners.append(p+Vector2(0.,-radius))
	else:corners.append_array([p+Vector2(radius,-radius),p-Vector2(radius,radius)])
	corners.append(corners[0])
	poly(corners,col,width)

func _twilight()->void:
	_wash(26,64,612,146,Color("#112929"),Color("#e79a76"))
	for j in 29:
		var x:=33.+fmod(absf(sin(j*.12))*1849.,588.)
		var y:=74.+fmod(absf(cos(j*2.85))*817.,52.)
		if Vector2(x,y).distance_to(Vector2(416.,118.))>=28.:dot(x,y,.8+fmod(j*3.1,.8),Color(SHEET,.72))
	var crescent:=[]
	for j in 25:
		var t0:float=j/24.*PI
		crescent.append(Vector2(416.,118.)+Vector2(21.*cos(t0),21.*sin(t0)).rotated(-.58))
	for j in range(23,0,-1):
		var t0:float=j/24.*PI
		crescent.append(Vector2(416.,118.)+Vector2(21.*cos(t0),13.*sin(t0)).rotated(-.58))
	shape(crescent,Color(LIGHT_INK,.9))
	shape([Vector2(26.,146.),Vector2(99.,127.),Vector2(140.,156.),Vector2(237.,136.),
		Vector2(334.,168.),Vector2(391.,155.),Vector2(433.,164.),Vector2(529.,139.),
		Vector2(638.,151.),Vector2(638.,211.),Vector2(26.,211.)],Color("#44504e"))
	_wash(26,210,612,222,Color("#546e6a"),Color("#183536"))
	for j in 52:
		var x:=33.+j*11.7
		var y:=166.+17.*sin(j*.45)+11.*cos(j*3.21)
		shape([Vector2(x-7.,201.),Vector2(x,y),Vector2(x+7.,201.)],INK)
	rect(26,197,612,14,INK)
	for j in 85:
		var x:=33.+fmod(258.7*j,532.)
		var y:=215.+fmod(j*61.51,211.)
		seg(x,y,x+33.+31.*cos(j*4.),y-j%3,Color(PLATE,.21),1.+.5*(j%3))

func _alignment(beams:Array)->void:
	_sides("ЗЕРКАЛЬНАЯ","СТВОРЫ    /    № 500")
	_twilight()
	for i in 3:
		var x:=140.+192.*i
		var goal:float=x+34.*(MARKS[i]-2)
		var aim:float=x+34.*(beams[i]-2)
		var on:bool=MARKS[i]==beams[i]
		var col:=MILK if on else BLOOM
		seg(goal,166.,goal,212.,NIGHT,5.)
		seg(goal-9.,212.,goal+9.,212.,PALE,5.)
		dot(goal,161.,21.,NIGHT)
		ring(goal,161.,20.,PLATE,1.8)
		_emblem(Vector2(goal,161.),i,10.,MILK,2.4)
		# Веер ограничен тросом. Середина луча точно попадает на риску,
		# совпадение видно по замкнутому кольцу, даже без цвета.
		seg(x-78.,210.,x+78.,210.,Color(MILK,.77),1.)
		for j in 4:
			var r:=12.+j*4.
			shape([Vector2(x-7.,385.),Vector2(aim-r,206.),Vector2(aim+r,206.),Vector2(x+7.,385.)],Color(col,.061))
		seg(x,383.,aim,208.,Color(col,.73),1.45)
		for j in range(5,0,-1):dot(aim,210.,5.*j,Color(col,.1))
		dot(aim,210.,5.,MILK)
		if on:
			dot(goal,132.,7.,BLOOM)
			dot(goal,132.,15.,Color(BLOOM,.29))
			ring(goal,161.,25.,MILK,2.7)
		for j in 5:
			var px:=x+34.*(j-2)
			var lit:bool=beams[i]==j
			seg(px,192.,px,212.,Color(MILK,.88),1.5)
			seg(px,205.,px,196.,Color(MILK,.64),4.)
			rect(px-12.,218.,24.,25.,col if lit else Color(NIGHT,.91),4)
			mid(px-12.,237.,24.,str(j),16,NIGHT if lit else MILK)
		var angle:=atan2(aim-x,175.)
		xf(Vector2(x,382.),angle)
		rect(-18.,-6.,36.,49.,NIGHT,6)
		for j in 7:seg(-19.,6.+6.*j,19.,6.+6.*j,BRONZE,2.)
		rect(-24.,-13.,48.,19.,INK,4,BRONZE)
		rect(-19.,-16.,38.,8.,MILK,3)
		xf()
		_rim(x,493.,36.)
		_emblem(Vector2(x,493.),i,13.,MILK,2.8)
		for j in 5:
			var v:=Vector2.UP.rotated((j-2)*.49)
			var p:=Vector2(x,493.)+43.*v
			dot(p.x,p.y,3.8 if j==beams[i] else 2.,GLOW if j==beams[i] else PLATE)
		mid(x+44.,502.,38.,str(beams[i]),22,MILK,u.title)
	_glass()

func _pulley(x:float,y:float,index:int,active:bool)->void:
	dot(x+2.,y+4.,37.,Color(COAL,.23))
	dot(x,y,36.,PAPER)
	ring(x,y,36.,INK,2.)
	ring(x,y,32.,PATROL,1.5)
	for j in 10:
		var r:=Vector2.UP.rotated(TAU*j/10.)
		var p:=Vector2(x,y)+r*27.
		dot(p.x,p.y,2.4,INK)
	dot(x,y,21.,SEAL if active else PATROL)
	_emblem(Vector2(x,y),index,11.,MILK,2.5)

func _scheme()->void:
	_paper()
	rect(13.,52.,638.,401.,PAPER)
	write(30.,43.,"ЗЕРКАЛЬНАЯ",18,INK,301.,u.title)
	u.right(287.,43.,338.,"ПРИСТАНЬ    /    ПРИВОД ОГНЕЙ",15,DIM,u.heavy)
	for i in 29:seg(24.+22.*i,61.,24.+22.*i,454.,Color(PATROL,.11),1.)
	for i in 19:seg(24.,61.+22.*i,640.,61.+22.*i,Color(PATROL,.11),1.)
	mid(35.,90.,187.,"МАХОВИК",16,SEAL)
	mid(304.,90.,298.,"НА ОДНОМ ТРОСЕ",16,PATROL)
	for i in 3:
		var y:=162.+i*111.
		seg(39.,y+53.,625.,y+53.,Color(DIM,.5))
		_pulley(127.,y,i,true)
		u.draw_arc(Vector2(127.,y),44.,-.95*PI,-.17*PI,31,SEAL,2.4,true)
		poly([Vector2(153.,y-27.),Vector2(165.,y-22.),Vector2(164.,y-35.)],SEAL,2.6)
		seg(201.,y,271.,y,INK,2.6)
		poly([Vector2(259.,y-7.),Vector2(271.,y),Vector2(259.,y+7.)],INK,2.6)
		for j in [-1,1]:
			var h:float=y+j*38.
			seg(354.,h,552.,h,INK,3.)
			for k0 in 18:seg(354.+k0*11.,h-2.,358.+k0*11.,h+2.,COPPER,1.4)
		u.draw_arc(Vector2(354.,y),38.,PI*.5,PI*1.5,33,INK,3.,true)
		u.draw_arc(Vector2(552.,y),38.,-PI*.5,PI*.5,33,INK,3.,true)
		_pulley(354.,y,i,false)
		_pulley(552.,y,(i+1)%3,false)
		mid(414.,y+8.,78.,"+1",22,INK,u.title)
	write(31.,487.,"Один щелчок — один шаг обоих огней.",20,INK,597.)
	write(31.,520.,"После деления 4 луч возвращается на 0.",18,DIM,597.)
	u.draw_texture_rect(grain,Rect2(0,0,664,550),false)
