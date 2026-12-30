extends "res://train/tools/interiors.gd"
## Мобильная ремонтная бригада. У чертежа на столе осталась заготовка,
## у планшета над токарным станком показан разрез колёсной пары.
const CYANOTYPE:=0x285473
const DRAFT:=0xc8e0de
const CARBIDE:=0x52636c
const CAST:=0x2a6460
const IVORY:=0xede2bf
const ORANGE:=0xd98735

func _details(_kind:int):
	_tools()
	_blueprint(Vector3(.944,1.803,.414),on_table(1.,-.033))
	_section()
	_vice(Vector3(.856,1.798,-.62))
	_drawers()
	_shavings()
	_air()
	_spares()

func _tools():
	var b:=wall(1.)
	for i in 7:
		var p:=Vector3(1.216,2.659,-2.549+i*.348)
		var heading:String=["400","600","800","18","24","8","12"][i]
		var at:=p-Y*.484-X*.04
		box(at,Vector3(.126,.086,.222),STEEL,.008)
		plate(at-X*.064,b,.203,.071,heading,INK,CLOTH,BRONZE)
		var grip:=p-Y*.181-X*.038
		if i<3:
			cyl(grip+Y*.016,X,.009,.023,STEEL,8)
			for k in 5:
				cyl(p-Y*(.251-k*.024),Y,.045,.009,BRONZE,10)
			var head:=p+Y*.25
			for r:float in [-1,1]:
				box(head+Z*.107*r,Vector3(.119,.116,.039),SILVER,.008)
			patch(head-X*.057,b,.077,.049,GUN)
		elif i<5:
			patch(grip+Y*.117,b,.043,.384,CARBIDE)
			var z:=p+Y*.365
			cyl(z-X*.033,X,.047,.034,GUN,6)
			cyl(z-X*.051,X,.025,.014,SILVER,6)
			print_at(grip+Y*.092-X*.002,b*Basis(Z,PI/2.),heading,.023,CHROME,.102)
		else:
			for k in 3:
				cyl(p-Y*(.161-k*.043),Y,.05,.009,CERAMIC,10)
			cyl(p+Y*.009,Y,.044,.031,GUN,8)
		for s:float in [-1,1]:
			var pin:=p+Z*s*.069+Y*.128
			pipe([pin+X*.065,pin-X*.046,pin-X*.049+Y*.036],.008,BRASS,6)
	for s:float in [-1,1]:
		var edge:=Vector3(1.257,2.592,-1.455+1.252*s)
		for y:float in [-.554,.003,.554]:
			cyl(edge+Y*y,X,.017,.024,BRASS,6)
	# Маслёнка из красной жести и три съёмные головки над карточками.
	var can:=Vector3(1.054,1.797,-1.959)
	cyl(can+Y*.065,Y,.096,.128,RED,14,.077)
	cyl(can+Y*.126,Y,.083,.012,BRASS,14)
	cyl(can+Y*.152,Y,.069,.042,STEEL,12,.037)
	pipe([can+Y*.166,can+Y*.229,can+Y*.268-Z*.102,can+Y*.267-Z*.174],.008,BRONZE,8)
	cyl(can+Y*.187,Y,.021,.034,GOLD,10)
	pipe([can+Z*.062+Y*.117,can+Z*.138+Y*.126,can+Z*.143+Y*.052,can+Z*.078+Y*.045],.009,RED,6)
	for i in 4:
		var socket:=Vector3(.726,1.829,-2.196+.108*i)
		var r:=.03+i*.005
		cyl(socket,Y,r,.063,SILVER,10)
		cyl(socket+Y*.033,Y,r*.713,.004,INK,6)
		cyl(socket+Y*.016,Y,r+.001,.009,STEEL,10)
	_tray(Vector3(.947,1.812,-1.341))

func _tray(c:Vector3):
	box(c,Vector3(.427,.031,.449),GUN,.014)
	for s:float in [-1,1]:
		box(c+Z*.212*s+Y*.018,Vector3(.419,.04,.019),SILVER,.005)
		box(c+X*.205*s+Y*.018,Vector3(.023,.04,.421),SILVER,.005)
	for i in 14:
		var p:=c+Y*.03+Z*(-.157+.098*(i%4))+X*(-.144+.091*(i/4))
		if i%2==0:
			ring(p,Y,.033,.016,.025,BRONZE if i%3==0 else SILVER,6)
		else:
			var d:=Z.rotated(Y,1.62*sin(i))
			cyl(p,d,.009,.093,STEEL,8)
			cyl(p+d*.039,d,.022,.021,BRASS,6)
			for k in 4:
				cyl(p-d*(.019+k*.009),d,.011,.003,BRONZE,6)

func _blueprint(c:Vector3,b:Basis):
	box(c,Vector3(.716,.493,.007),CYANOTYPE,.003,b)
	var p:=c+Y*.004
	for s:float in [-1,1]:
		patch(p+b.x*.337*s,b,.002,.448,DRAFT)
		patch(p+b.y*.223*s,b,.676,.002,DRAFT)
		var roller:=p+b.x*.346*s+Y*.014
		cyl(roller,b.y,.018,.49,CYANOTYPE,10)
		for t:float in [-1,1]:
			cyl(roller+b.y*.245*t,b.y,.014,.003,BLUEPRINT,10)
	var plan:=p-b.x*.129+b.y*.062
	var faceplate:=plan+Y*.001
	for r:float in [.131,.119,.079,.053,.031]:
		ring(faceplate,Y,r,.002,.001,DRAFT,40)
	for i in 6:
		var spoke:=b.x.rotated(Y,TAU*i/6.)
		ring(faceplate+spoke*.098,Y,.014,.0018,.001,DRAFT,12)
		var cross:=b*Basis(Z,TAU*i/6.)
		patch(plan+spoke*.064,cross,.051,.0015,DRAFT)
	for i in 21:
		for axis in [b.x,b.y]:
			patch(plan+axis*(-.146+i*.0146),b,.009 if axis==b.x else .001,.009 if axis==b.y else .001,SKY)
	for s:float in [-1,1]:
		patch(plan+b.x*.132*s-b.y*.117,b,.001,.114,DRAFT)
		patch(plan+b.x*.081*s-b.y*.147,b,.098,.001,DRAFT)
		var arrow:=plan+b.x*.131*s-b.y*.147
		tri(arrow,arrow-b.x*s*.011+b.y*.004,arrow-b.x*s*.011-b.y*.004,Y,DRAFT)
	print_at(plan-b.y*.147,b,"260",.012,DRAFT,.059)
	var title:=p+b.x*.184-b.y*.179
	print_at(title+b.y*.022,b,"СТУПИЦА",.022,DRAFT,.219)
	print_at(title-b.y*.017,b,"СМ  •  ЧЕРТЁЖ 17",.012,DRAFT,.207)
	patch(title+b.y*.05,b,.301,.002,DRAFT)
	patch(title,b,.301,.002,DRAFT)
	patch(title-b.x*.15,b,.002,.087,DRAFT)
	# Абсолютный и скользящий нониус разведены на диаметр обода.
	var index:=p-b.y*.163-b.x*.108+Y*.011
	var t:=b*Basis(Z,.076)
	box(index,Vector3(.334,.022,.013),SILVER,.002,t)
	for i in 39:
		var at:=index+t.x*(-.152+i*.0079)+Y*.007
		patch(at,t,.001,.017 if i%5==0 else .009,INK)
	for s:float in [-1,1]:
		var at:=index+t.x*(-.043+.101*s)+t.y*.014
		box(at,Vector3(.019,.098,.017),CHROME,.002,t)
		box(at+t.y*.04-t.x*.008*s,Vector3(.036,.017,.017),SILVER,.003,t)
		if s>0.:
			box(at+Y*.009-t.y*.021,Vector3(.083,.039,.012),STEEL,.002,t)
			cyl(at+Y*.018-t.y*.021,Y,.011,.012,GOLD,10)
	var part:=p+b.x*.148+b.y*.047
	cyl(part+Y*.024,Y,.116,.047,STEEL,28)
	ring(part+Y*.042,Y,.108,.023,.024,SILVER,24)
	ring(part+Y*.061,Y,.059,.022,.069,BRONZE,20)
	cyl(part+Y*.051,Y,.033,.008,INK,16)
	for i in 6:
		var spoke:=b.x.rotated(Y,TAU*i/6.)
		cyl(part+spoke*.096+Y*.055,Y,.008,.003,GUN,10)
	nib(p-b.x*.111+b.y*.194+Y*.011,b*Basis(Z,.129),RED)

func _section():
	var b:=wall(-1.)
	var c:=Vector3(-1.313,2.679,-1.888)
	box(c,Vector3(.067,.795,1.241),CHESTNUT,.011)
	var p:=c+X*.036
	patch(p,b,1.163,.718,CYANOTYPE)
	var q:=p+X*.001
	print_at(q+Y*.273,b,"КОЛЁСНАЯ ПАРА",.048,DRAFT,.951)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			cyl(q+b.x*.564*s+Y*.341*t,X,.012,.008,BRASS,6)
		for h:float in [.196,.214]:
			patch(q+Y*h*s,b,1.089,.003,SKY)
		for t:float in [.024,.035]:
			patch(q+Y*t*s,b,1.019,.003,DRAFT)
		var hub:=q+b.x*.324*s
		for i in 3:
			patch(hub+Y*(.107+.02*i)*s,b,.118,.004,DRAFT)
			patch(hub+b.x*(-.058+.059*i),b,.005,.298,DRAFT)
		for i in 9:
			var x:=-.049+.012*i
			for t:float in [-1,1]:
				rule(hub,b,Vector2(x,.042*t),Vector2(x+.008,.107*t),.002,SKY)
		patch(q+b.x*.51*s,b,.002,.069,DRAFT)
	print_at(q-Y*.282,b,"СЕВЕРНАЯ МАГИСТРАЛЬ  •  ДЕПО",.026,DRAFT,.942)

func _vice(c:Vector3):
	cyl(c+Y*.032,Y,.146,.063,STEEL,18)
	cyl(c+Y*.067,Y,.134,.023,SILVER,18)
	box(c+Y*.124,Vector3(.421,.117,.127),CAST,.014)
	for s:float in [-1,1]:
		var jaw:=c+Y*.203+X*.092*s
		box(jaw,Vector3(.094,.164,.219),CAST,.014)
		box(jaw-X*.051*s+Y*.054,Vector3(.018,.056,.223),SILVER,.004)
		for j in 9:
			patch(jaw-X*.061*s+Y*.054+Z*(-.091+.023*j),wall(s),.005,.047,STEEL)
	var wheel:=c-X*.225+Y*.124
	cyl(wheel,X,.044,.092,GUN,14)
	cyl(wheel-X*.046,X,.048,.028,SILVER,14)
	var d:=Vector3(.0,.559,.829)
	cyl(wheel-X*.038,d,.012,.257,SILVER,10)
	for s:float in [-1,1]:
		cyl(wheel-X*.038+d*.132*s,d,.023,.035,BRONZE,10)
	box(c+Y*.254,Vector3(.073,.086,.223),WALNUT,.001)
	cyl(c+Y*.309-Z*.087,Y,.021,.032,GOLD,10)

func _drawers():
	for i in 8:
		var p:=Vector3(.505,1.524,-4.05+.67975*i)
		print_at(p,wall(1.),["РЕЗЦЫ","ШПОНКИ","ПЛАШКИ","ЗУБИЛА","ФРЕЗЫ","БОЛТЫ","ГАЙКИ","ВТУЛКИ"][i],.016,INDIGO,.146)
		for dy:float in [.09,-.31]:
			for s:float in [-1,1]:
				cyl(p+Y*dy+Z*.273*s,X,.01,.016,BRONZE,6)

func _shavings():
	var c:=Vector3(-.93,1.898,-2.856)
	var body:=c+Vector3(.363,-.596,.0)
	for i in 2:
		var d:=body+Z*(.583-i*1.168)
		box(d,Vector3(.029,.421,.908),STEEL,.006)
		patch(d+X*.017,wall(-1.),.826,.376,PINE)
		for j in 7:
			patch(d+X*.018+Y*(-.119+.039*j),wall(-1.),.632,.016,INK)
		corners(d+X*.022,wall(-1.),.782,.321,.018,BRONZE)
	var end:=c+Z*1.125
	plate(end,Basis.IDENTITY,.39,.107,"ТОКАРНЫЙ",PINE,BRASS)
	for i in 3:
		cyl(end+Y*.138+X*(.093*i-.093),Z,.023,.014,BRONZE,10)
	for j in 18:
		# Винтовая стружка лежит в лотке на уровне основания станка.
		var at:=c+Vector3(.249+.029*(j%3),-.224,-.711+.081*j)
		for i in 12:
			var a:=at+Vector3(.016*cos(i*.897),.012*sin(i*.897),i*.0026)
			var b:=at+Vector3(.016*cos((i+1)*.897),.012*sin((i+1)*.897),(i+1)*.0026)
			rod(a,b,.002,BRASS if j%3!=0 else SILVER,5)
	var pipe_mount:=c+Vector3(-.146,.23,.936)
	pipe([pipe_mount,pipe_mount+Y*.216,pipe_mount+Y*.239-Z*.526,pipe_mount+Y*.147-X*.013-Z*.636],.017,TEAL,8)
	cyl(pipe_mount+Y*.131-X*.013-Z*.636,Y,.028,.052,BRASS,8,.016)
	for i in 9:
		cyl(pipe_mount+Y*(.216+.022*i/9.)-Z*.059*i,Z,.023,.014,BRONZE,10)

func _air():
	for s:float in [-1,1]:
		for j in 2:
			var p:=Vector3(s*.94,.912,-5.928+.694*j)
			calibration(p+Vector3(-s*.087,1.653,.0),wall(s),.117,"БАР",16)
			for h:float in [.161,.983,1.282]:
				cyl(p+Y*h,Y,.291,.031,STEEL,14)
			var label:=p-X*.288*s+Y*.807
			plate(label,wall(s),.302,.115,"ВОЗДУХ",PINE if j else SEAL)
			var tag:=label-Y*.144
			patch(tag,wall(s),.136,.136,CLOTH)
			print_at(tag-X*.002*s,wall(s),"0%d"%(j+1),.072,STEEL,.117)
			for i in 3:
				patch(tag-X*.002*s+Y*(-.043-.011*i),wall(s),.111,.004,STEEL)
		var left:=Vector3(s*1.077,2.55,-5.92)
		var right:=left+Z*.694
		pipe([left-X*.143*s,left,left+Y*.223,right+Y*.223,right,right-X*.143*s],.021,BRONZE,10)
		for j in 14:
			cyl(left+Y*.224+Z*(.023+j*.049),Z,.024,.009,STEEL,10)

func _spares():
	for i in 2:
		var c:=Vector3(-.975,1.525,1.936+1.362*i)
		plate(c+X*.447-Y*.218,wall(-1.),.456,.117,"РЕССОРЫ",GUN)
		for j in 2:
			var axis:=c+Z*(-.316+.633*j)
			cyl(axis+Y*.197,Y,.046,.388,GUN,8)
			cyl(axis+Y*.424,Y,.071,.037,BRONZE,6)
			box(axis+Y*.396,Vector3(.439,.021,.052),STEEL)
			for side:float in [-1,1]:
				cyl(axis+Y*.201+X*.179*side,Y,.019,.421,BRONZE,8)
		var crate_pos:=Vector3(.932,1.885,2.081+1.259*i)
		plate(crate_pos-X*.426-Y*.27,wall(1.),.417,.109,"КОМПЛЕКТ",NAVY)
		var lid:=crate_pos+Y*.413
		if i==0:
			cyl(lid+Y*.119,Y,.071,.233,SILVER,14)
			cyl(lid+Y*.223,Y,.077,.017,RED,16)
			cyl(lid+Y*.241,Y,.023,.027,BRASS,10)
			pipe([lid+Y*.25,lid+Y*.277,lid+Y*.282-Z*.156],.008,BRONZE,6)
		else:
			_tray(lid+Y*.016)
