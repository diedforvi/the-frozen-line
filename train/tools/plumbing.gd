extends "res://train/tools/interiors.gd"
## Цистерна везёт воду и хранит зимнюю летопись проб со станции.
const RIVER:=0x289eaa
const SPRING:=0x488b75
const GLACIER:=0x72acc3
const WHEAT:=0xe6bc64
const FROST:=0xb7e6ea
const RUBY:=0xc54539
const GREEN:=0x57835c
const STRAND:=0x5f463e

func _details(_kind:int):
	_panel()
	_filter()
	_bottles()
	_microscope(Vector3(-.879,1.695,5.001))
	var form:=Vector3(-.784,1.795,5.389)
	gridded_form(form,on_table(-1.,.049),"ОТБОР ПРОБ",["РЕКА","РОДНИК","ЛЕДНИК"],true)
	var cup_pos:=Vector3(-1.16,1.695,5.46)
	cup(cup_pos,CERAMIC)
	for s:float in [-1,1]:
		var place:=Vector3(-.464,1.307,5.849+.923*s)
		for j in 3:
			cyl(place+Y*(.269-j*.269),X,.009,.009,BRASS,8)

func _panel():
	# Стрелка среднего манометра управляется питанием в отдельной сетке.
	for i in 3:
		var x:=-.256+.397*i
		var faceplate:=Vector3(x,2.58,4.291)
		if i!=1:
			calibration(faceplate,Basis.IDENTITY,.174,"БАР" if i==0 else "°С",8 if i==0 else 40)
		var tint:int=[GLACIER,WHEAT,GREEN][i]
		var plate_pos:=Vector3(x,2.173,4.364)
		box(plate_pos,Vector3(.34,.102,.017),STEEL,.007)
		plate(plate_pos+Z*.009,Basis.IDENTITY,.338,.101,["ВХОД","ФИЛЬТР","ОТБОР"][i],NAVY,CLOTH,tint)
		var center:=Vector3(x,1.939,4.377)
		cyl(center+Z*.045,Z,.029,.015,GOLD,8)
		for s:float in [-1,1]:
			cyl(center+Y*.133*s-Z*.088,Y,.066,.059,tint,16)
			for t:float in [.102,.167]:
				cyl(center+Y*t*s-Z*.088,Y,.075,.014,STEEL,16)
		for level:float in [1.046,1.526]:
			_joint(Vector3(x,level,4.289),Y,.058)
		var footing:=Vector3(x,.961,4.289)
		cyl(footing,Y,.097,.076,STEEL,12)
		cyl(footing+Y*.032,Y,.084,.013,tint,12)
		if i!=2:
			var coupler:=Vector3(x+.1985,1.327,4.289)
			cyl(coupler,X,.047,.388,BRONZE,10)
			_joint(coupler,X,.051)
	for s:float in [-1,1]:
		var top:=Vector3(.153+s*.554,2.956,4.264)
		cyl(top,Z,.014,.028,BRASS,6)
		for t:float in [-1,1]:
			var bolt:=Vector3(.165+s*.581,2.576+t*.207,4.275)
			cyl(bolt,Z,.011,.016,SILVER,6)

func _joint(p:Vector3,axis:Vector3,r:float):
	cyl(p,axis,r*1.564,.046,STEEL,14)
	cyl(p,axis,r*1.576,.011,BRONZE,14)
	for i in 6:
		var h:=p+Z.rotated(axis,TAU*i/6.)*r*1.262
		cyl(h,axis,r*.144,.06,SILVER,6)

func _filter():
	var c:=Vector3(-.918,.91,4.532)
	calibration(c+Vector3(.17,1.495,.2),Basis(Y,PI*.25),.172,"°С",40)
	# Соединения под датчиком и крышкой, рифлёная полоса для уровня воды.
	for i in 14:
		var d:=X.rotated(Y,TAU*i/14.)
		for h:float in [.978,1.631]:
			cyl(c+Y*h+d*.289,d,.013,.024,BRONZE,6)
	for h:float in [.253,1.025,1.581]:
		cyl(c+Y*h,Y,.279,.021,TEAL,14)
	_joint(c+Y*2.166,Y,.072)
	for dx:float in [-.613,.616]:
		_joint(Vector3(dx,3.22,4.532),X,.072)
	for i in 5:
		var clip:=Vector3(-.773+.371*i,3.22,4.532)
		cyl(clip,X,.077,.03,STEEL,10)
		box(clip+Y*.121,Vector3(.032,.174,.035),STEEL)
		box(clip+Y*.197,Vector3(.134,.021,.109),BRONZE,.007)
	var glass:=c+Y*1.299+X*.296
	box(glass,Vector3(.036,.533,.144),PINE,.009)
	patch(glass+X*.021,wall(-1.),.089,.487,FROST)
	patch(glass+X*.022-Y*.071,wall(-1.),.061,.345,RIVER)
	for i in 24:
		var width:=.048 if i%4==0 else .024
		patch(glass+X*.024+Z*(.036-width*.5)+Y*(.224-i*.019),wall(-1.),width,.004,INK)
	var base:=Vector3(.929,.915,4.532)
	# Компенсатор и контрольная колонка закрывают конец верхней трубы.
	cyl(base+Y*.081,Y,.193,.162,STEEL,14)
	cyl(base+Y*.319,Y,.124,.419,TEAL,16)
	cyl(base+Y*.552,Y,.145,.066,BRONZE,16,.077)
	for i in 4:
		cyl(base+Y*(.163+.086*i),Y,.141,.029,STEEL,14)
	for h:float in [.673,1.742,2.154]:
		_joint(base+Y*h,Y,.072)
	var spare:=base+Y*1.153
	for s:float in [-1,1]:
		var fitting:=spare+Y*.376*s
		cyl(fitting,Y,.089,.057,GUN,16)
		cyl(fitting+Z*.091,Z,.041,.203,BRONZE,10)
		cyl(fitting+Z*.191,Y,.059,.067,BRONZE,12)
		cyl(fitting+Z*.233,Z,.043,.049,TEAL,12)
		cyl(fitting+Z*.263,Z,.022,.017,BRASS,6)
	var chamber:=spare+Z*.194
	cyl(chamber,Y,.041,.708,FROST,14)
	cyl(chamber-Y*.103,Y,.043,.504,RIVER,14)
	for j in 3:
		cyl(chamber+Y*(.144+j*.017),Y,.044,.008,RUBY,12)
	var view:=Basis(Y,-.373)
	var measure:=chamber+view.z*.048
	for i in 33:
		var at:=measure+Y*(.304-i*.019)
		patch(at,view,.064 if i%4==0 else .032,.004,INK)
		if i%8==0:
			print_at(at+view.x*.055,view,str(8-i/4),.024,SILVER,.063)
	for s:float in [-1,1]:
		rod(chamber+X*.053*s-Y*.364,chamber+X*.053*s+Y*.364,.007,BRASS,6)
	var chart:=Vector3(1.34,2.349,4.689)
	box(chart,Vector3(.054,.739,.506),STEEL,.014)
	var board:=chart-X*.03
	patch(board,wall(1.),.459,.684,PAPER)
	print_at(board-X*.002+Y*.291,wall(1.),"УРОВЕНЬ",.039,INDIGO,.393)
	for j in 8:
		patch(board-X*.002+Y*(.218-j*.06),wall(1.),.403,.002,AZURE)
		patch(board-X*.002+Z*(.189-j*.054),wall(1.),.002,.475,AZURE)
	for i in 19:
		var a:=Vector2(-.171+.018*i,.133-.006*i-.063*sin(i*.671))
		var b:=Vector2(-.171+.018*(i+1),.133-.006*(i+1)-.063*sin((i+1)*.671))
		rule(board-X*.004,wall(1.),a,b,.007,RED)
	print_at(board-X*.002-Y*.282,wall(1.),"ПРОБА  •  07",.022,SEAL,.329)
	corners(board-X*.004,wall(1.),.427,.659,.014,BRONZE)

func _bottles():
	var base:=Vector3(-.856,1.711,6.51)
	box(base,Vector3(.543,.031,.237),PINE,.009)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			var corner:=base+X*.253*s+Z*.101*t
			cyl(corner+Y*.083,Y,.009,.196,BRASS,8)
		box(base+Y*.131+Z*.101*s,Vector3(.507,.056,.017),TEAL,.004)
		box(base+Y*.131+X*.253*s,Vector3(.019,.056,.209),TEAL,.004)
	for j in 3:
		var name:String=["РЕКА","РОДНИК","ЛЁД"][j]
		var p:=base+Y*.172+X*(.174-j*.174)
		for h:float in [-.139,.097,.162]:
			ring(p+Y*h,Y,.073,.012,.014,CERAMIC,14)
		cyl(p+Y*.232,Y,.046,.006,[RIVER,GREEN,GLACIER][j],14)
		print_at(p+Y*.236,on_table(-1.),str(j+1),.024,CERAMIC,.044)
		var label:=p+Z*.071+Y*.043
		patch(label,Basis.IDENTITY,.13,.076,VELLUM)
		print_at(label+Z*.002+Y*.011,Basis.IDENTITY,name,.017,INDIGO,.116)
		patch(label+Z*.002-Y*.018,Basis.IDENTITY,.097,.009,[RIVER,GREEN,GLACIER][j])
	var end:=base+X*.265+Y*.131
	plate(end,wall(-1.),.211,.064,"ОТБОР",TEAL,PAPER,BRONZE)
	# Пачка реактивных полосок со шкалой, на которой осталась одна жёлтая метка.
	var samples:=Vector3(-.814,1.699,6.736)
	box(samples,Vector3(.366,.013,.164),SADDLE,.006)
	var b:=on_table(-1.)
	patch(samples+Y*.008,b,.143,.342,CARD)
	for i in 7:
		var at:=samples+Y*.009+b.y*(-.131+i*.043)
		patch(at,b,.094,.026,VELLUM)
		patch(at+b.x*.038+Y*.0009,b,.024,.021,[RUBY,AMBER,WHEAT,GREEN,RIVER,TEAL,BLUEPRINT][i])

func _microscope(c:Vector3):
	# Латунный микроскоп с поворотной головкой, зеркалом и салазками.
	box(c+Y*.022,Vector3(.317,.039,.249),PINE,.018)
	box(c+Y*.043,Vector3(.271,.026,.186),INK,.012)
	var post:=c-X*.103
	cyl(post+Y*.18,Y,.043,.281,TEAL,16)
	for h:float in [.061,.146,.292]:
		cyl(post+Y*h,Y,.047,.024,BRONZE,12)
	var stage:=c+Y*.133+X*.019
	box(stage,Vector3(.229,.017,.217),GUN,.005)
	box(stage+Y*.013+X*.024,Vector3(.092,.007,.164),SKY,.001,Basis(Y,.067))
	cyl(stage+Y*.018+X*.047,Y,.016,.004,SPRING,10)
	var lamp_pos:=c+Vector3(.071,.064,0)
	cyl(lamp_pos,Y,.044,.029,BRONZE,14)
	cyl(lamp_pos+Y*.018,Y,.035,.01,LIGHT,14)
	var tube:=c+Vector3(.048,.273,.0)
	rod(post+Y*.273,tube,.036,STEEL,10)
	cyl(tube,Y,.048,.155,BRONZE,14)
	cyl(tube+Y*.067,Y,.054,.072,TEAL,14)
	cyl(tube-Y*.065,Y,.056,.027,GUN,12)
	for i in 3:
		var v:=X.rotated(Y,TAU*i/3.)
		cyl(tube-Y*.092+v*.033,Y,.016,.031,BRASS,12)
	for s:float in [-1,1]:
		var hub:=post+Y*.263+Z*.066*s
		cyl(hub,Z,.037,.083,GUN,12)
		cyl(hub+Z*s*.031,Z,.048,.026,BRASS,14)
		cyl(hub+Z*s*.049,Z,.032,.016,TEAL,14)
	var eyepiece:=tube+Vector3(.057,.161,0)
	rod(tube+Y*.088,eyepiece,.028,BRONZE,12)
	cyl(eyepiece,Vector3(.057,.073,0),.035,.037,INK,12)
