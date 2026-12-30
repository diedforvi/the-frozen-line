extends "res://train/tools/service.gd"

## Неподвижная часть и привод собираются раздельно. При работе вращаются только
## вершины привода, поэтому число узлов не зависит от числа лопастей и спиц.
func build(kind:int,rotor:bool)->ArrayMesh:
	indoor=true
	match kind:
		L.PASSENGER: _ceiling(rotor)
		L.FREIGHT: _hoist(rotor)
		L.LUGGAGE: _scales(rotor)
		L.DINER: _grinder(rotor)
		L.TANK: _manometer(rotor)
		L.WORKSHOP: _lathe(rotor)
		L.ENGINE: _cooling(rotor)
	return mesh()

func _bolts(p:Vector3,r:float,count:int,size:float,metal:=BRASS):
	for i in count:
		var dir:=X.rotated(Z,i*TAU/count)
		cyl(p+dir*r,Z,size,size*.71,metal,6)

func _dial_marks(p:Vector3,r:float,labels:Array):
	for i in 25:
		var dir:=Y.rotated(Z,1.825-i*.1521)
		var long:=i%6==0
		var tint:=RED if i>=21 else INK
		var tip:=p+dir*r
		rod(tip,tip-dir*r*(.155 if long else .079),r*(.022 if long else .012),tint,5)
		if long:
			letters(p+dir*r*.688,labels[i/6],r*.153,tint,0.,r*.275)
	# Рабочая зелёная зона.
	for i in 9:
		var a:=p+Y.rotated(Z,-.06-i*.118)*r*1.065
		var b:=p+Y.rotated(Z,-.06-(i+1)*.118)*r*1.065
		rod(a,b,r*.021,MINT,5)

func _needle(p:Vector3,r:float):
	var dir:=Y.rotated(Z,1.825)
	cyl(p,Z,.019,.018,BRONZE,16)
	cyl(p+Z*.013,Z,.012,.011,INK,9)
	beam(p-dir*r*.281,p+dir*r*.984,.008,.009,RED,.001)
	cyl(p-dir*r*.249,Z,.013,.008,RED,12)

func _ceiling(rotor:bool):
	if rotor:
		cyl(O,Z,.107,.079,BRONZE,24)
		for j in 4:
			var b:=Basis(Z,j*TAU/4.)
			var blade:=b*Basis(Y,-.186)*Basis(Z,.092)
			box(b*Vector3(.0,.282,0.),Vector3(.139,.36,.025),CHESTNUT,.011,blade)
			for s:float in [-1,1]:
				box(b*Vector3(-.011,.425,0.)+blade.z*.013*s,Vector3(.131,.019,.002),GOLD,0.,blade)
			box(b*Vector3(.011,.133,.017),Vector3(.067,.10,.018),BRONZE,.006,b)
			for dx:float in [-.015,.015]:
				cyl(b*Vector3(dx,.156,.031),Z,.006,.009,CHROME,6)
		return
	# Потолочная розетка, защитное кольцо и плафон под осью.
	cyl(-Z*.258,Z,.182,.049,WALNUT,28)
	cyl(-Z*.221,Z,.134,.042,BRASS,24,.096)
	cyl(-Z*.143,Z,.041,.165,BRONZE,16)
	cyl(-Z*.108,Z,.096,.074,TEAL,20,.112)
	ring(-Z*.118,Z,.101,.008,.017,GOLD,24)
	for i in 4:
		var d:=Y.rotated(Z,(.5+i)*TAU/4.)
		rod(d*.103-Z*.119,d*.51-Z*.089,.009,BRONZE)
		rod(d*.51-Z*.089,d*.51+Z*.082,.011,BRONZE)
		cyl(d*.51+Z*.085,Z,.016,.018,GOLD,6)
	for s:float in [-1,1]:
		ring(Z*.084*s,Z,.52,.014,.021,PINE,48)
		ring(Z*.097*s,Z,.519,.01,.006,GOLD,48)
	cyl(Z*.054,Z,.057,.044,STEEL,16)
	cyl(Z*.093,Z,.101,.047,MINT,24,.089)
	cyl(Z*.116,Z,.096,.018,BRASS,24)
	cyl(Z*.145,Z,.082,.046,LIGHT,24,.051)
	cyl(Z*.171,Z,.043,.018,BRONZE,16,.028)

func _hoist(rotor:bool):
	var shaft:=Z*.189
	if rotor:
		ring(shaft,Z,.213,.045,.089,STEEL,32)
		ring(shaft+Z*.044,Z,.203,.021,.011,YELLOW,32)
		for i in 6:
			var b:=Basis(Z,i*PI/3.)
			box(shaft+b.y*.107,Vector3(.052,.15,.051),OXIDE,.009,b)
			box(shaft+b.y*.202,Vector3(.062,.037,.091),INK,.004,b)
		cyl(shaft,Z,.078,.115,GUN,16)
		cyl(shaft+Z*.061,Z,.043,.038,CHROME,6)
		_bolts(shaft+Z*.059,.063,5,.0085)
		return
	box(Y*.372,Vector3(.397,.114,.196),YELLOW,.023)
	for s:float in [-1,1]:
		var bracket:=X*.119*s
		cyl(bracket+Y*.462,Z,.066,.247,GUN,16)
		for t:float in [-1,1]:
			box(bracket+Vector3(0,.438,.133*t),Vector3(.161,.255,.029),STEEL,.013)
			cyl(bracket+Vector3(0,.492,.151*t),Z,.024,.021,BRASS,6)
	rod(Y*.343,Y*.215,.047,BRONZE,10)
	box(-Z*.072,Vector3(.631,.451,.329),0xc86b25,.048)
	box(-Z*.093,Vector3(.677,.202,.187),GUN,.024)
	cyl(Z*.076,Z,.242,.112,INK,24)
	cyl(Z*.121,Z,.214,.042,BRONZE,24)
	for s:float in [-1,1]:
		var p:=X*.268*s
		for i in 5:
			box(p+Y*(.037*i-.071)+Z*.09,Vector3(.063,.013,.016),INK)
		cyl(p+Y*.154+Z*.094,Z,.024,.018,BRASS,6)
		cyl(p-Y*.154+Z*.094,Z,.024,.018,LIGHT if s<0. else BLACK,8)
		for j in 7:
			var link:=Vector3(.139*s,-.197-.051*j,.02)
			ring(link,X if j%2 else Z,.037,.011,.014,STEEL,10)
	box(Vector3(0,-.572,.019),Vector3(.331,.139,.108),YELLOW,.017)
	for i in 5:
		box(Vector3(-.116+i*.059,-.57,.076),Vector3(.027,.109,.008),GUN,0.,Basis(Z,-.361))
	cyl(Vector3(0,-.68,.019),Y,.037,.112,STEEL,12)
	var hook:=[Vector3(0,-.708,.019),Vector3(.084,-.761,.019),Vector3(.078,-.85,.019),
		Vector3(.011,-.887,.019),Vector3(-.063,-.864,.019),Vector3(-.085,-.812,.019),
		Vector3(-.082,-.778,.019)]
	pipe(hook,.028,0xdf5429,10)
	rod(hook[0],hook[-1],.008,SILVER,6)
	box(Vector3(0,.281,.093),Vector3(.324,.087,.089),PINE,.009)
	letters(Vector3(0,.281,.142),"500 КГ",.047,PAPER,0.,.262)

func _scales(rotor:bool):
	var faceplate:=Z*.091
	if rotor:
		_needle(faceplate+Z*.012,.181)
		return
	# Низ весов опирается на дубовую полку стеллажа.
	var foot:=Vector3(0,-.967,-.138)
	box(foot,Vector3(.573,.044,.498),PINE,.016)
	box(foot+Y*.032,Vector3(.54,.034,.467),BRASS,.009)
	for s:float in [-1,1]:
		var edge:=X*.232*s
		cyl(foot+edge+Y*.422,Y,.022,.785,BRONZE,12)
		cyl(foot+edge+Y*.815,Y,.035,.044,STEEL,10)
		rod(foot+edge+Y*.821,-Z*.145,.026,MINT)
	box(Vector3(.0,.0,-.101),Vector3(.307,.268,.209),MINT,.027)
	cyl(O,Z,.244,.124,TEAL,32)
	cyl(Z*.056,Z,.233,.038,BRONZE,32)
	cyl(Z*.077,Z,.217,.024,PAPER,32)
	ring(Z*.091,Z,.216,.009,.014,GOLD,36)
	_dial_marks(faceplate,.181,["0","10","20","30","40"])
	letters(faceplate-Y*.086,"КГ",.021,WALNUT,0.,.07)
	letters(faceplate-Y*.138,"БАГАЖ",.034,MINT,0.,.183)
	_bolts(Z*.078,.226,8,.0075)
	var hook:=Vector3(.0,-.292,-.12)
	cyl(hook,Y,.023,.163,CHROME,12)
	ring(hook-Y*.084,Z,.056,.018,.033,BRONZE,14)
	var bag:=Vector3(0,-.664,-.113)
	box(bag,Vector3(.477,.333,.301),HIDE,.043)
	box(bag+Y*.052,Vector3(.476,.14,.319),CHESTNUT,.023)
	for s:float in [-1,1]:
		var x:=s*.129
		box(bag+X*x,Vector3(.034,.338,.331),WALNUT,.011)
		box(bag+Vector3(x,.027,.175),Vector3(.055,.058,.021),BRONZE,.004)
		rod(bag+Vector3(x,.161,.0),hook-Y*.122,.009,LINEN,6)
		var q:=bag+Vector3(x,-.072,.166)
		rod(q-.022*X,q+.022*X,.004,GOLD,5)
	box(bag+Vector3(0.,-.021,.171),Vector3(.136,.072,.016),PAPER,.006)
	letters(bag+Vector3(0.,-.021,.181),"18 / А",.029,INK,0.,.114)

func _grinder(rotor:bool):
	if rotor:
		ring(O,Z,.165,.027,.037,BERRY,32)
		ring(Z*.019,Z,.162,.006,.006,GOLD,32)
		cyl(O,Z,.047,.072,BRONZE,16)
		cyl(Z*.042,Z,.028,.017,CHROME,8)
		for i in 5:
			var b:=Basis(Z,i*TAU/5.)
			box(b.y*.086,Vector3(.034,.122,.027),RED,.006,b*Basis(Z,.235))
			cyl(b.y*.146+Z*.021,Z,.009,.013,BRASS,8)
		box(X*.081+Z*.036,Vector3(.153,.026,.023),BRASS,.004)
		cyl(X*.143+Z*.068,Z,.015,.069,WALNUT,10,.021)
		return
	var back:=-Z*.155
	box(back-Y*.277,Vector3(.422,.049,.394),WALNUT,.017)
	box(back-Y*.224,Vector3(.337,.086,.328),0x982e27,.014)
	box(Vector3(0,-.23,.019),Vector3(.263,.074,.042),BRONZE,.009)
	cyl(Vector3(0,-.23,.048),Z,.023,.037,MAHOGANY,12,.018)
	box(back-Y*.088,Vector3(.216,.227,.221),MINT,.037)
	cyl(back,Z,.137,.188,PINE,24)
	cyl(-Z*.062,Z,.124,.038,BRASS,24)
	cyl(-Z*.043,Z,.086,.029,GUN,20)
	cyl(back+Y*.143,Y,.069,.094,BRONZE,16)
	cyl(back+Y*.238,Y,.074,.136,0xe4b575,20,.164)
	cyl(back+Y*.313,Y,.167,.022,BRONZE,24)
	cyl(back+Y*.343,Y,.163,.041,MINT,24,.074)
	cyl(back+Y*.385,Y,.029,.043,BRONZE,16)
	for i in 7:
		var d:=Z.rotated(Y,(i-3)*.361)
		rod(back+d*.076+Y*.174,back+d*.158+Y*.304,.007,BRASS,6)
	pipe([Vector3(-.131,-.217,-.188),Vector3(-.186,-.289,-.291),Vector3(-.207,-.272,-.471),Vector3(-.236,-.058,-.538)],.009,RUBBER)
	box(Vector3(-.234,-.057,-.559),Vector3(.101,.104,.048),CERAMIC,.011)
	cyl(Vector3(-.234,-.057,-.531),Z,.031,.024,INK,14)
	# Электрическая спираль вокруг нижнего конуса самовара.
	var stove:=Vector3(-.63,-.161,-.196)
	ring(stove,Z.cross(X),.146,.017,.026,BRONZE,24)
	for i in 8:
		var d:=Z.rotated(Y,i*PI/4.)
		box(stove+d*.146,Vector3(.073,.021,.015),HOT,.005,Basis(Y,i*PI/4.))

func _manometer(rotor:bool):
	if rotor:
		_needle(Z*.081,.127)
		return
	cyl(O,Z,.188,.072,INK,24)
	cyl(Z*.038,Z,.173,.039,BRONZE,24)
	cyl(Z*.057,Z,.154,.019,PAPER,24)
	ring(Z*.071,Z,.157,.008,.021,GOLD,32)
	_dial_marks(Z*.069,.127,["0","3","6","9","12"])
	letters(Vector3(0,-.054,.069),"БАР",.022,PINE,0.,.067)
	box(Vector3(0,-.097,.071),Vector3(.088,.031,.009),PINE,.003)
	cyl(Vector3(0,-.097,.079),Z,.01,.008,LIGHT,10)
	_bolts(Z*.058,.163,6,.007)
	for i in 8:
		var q:=Vector3(-.501+i*.147,-.292,.056)
		box(q,Vector3(.136,.046,.054),STEEL,.004)
		box(q+Z*.028,Vector3(.121,.024,.009),HOT if i>5 else LIGHT,.003)

func _lathe(rotor:bool):
	if rotor:
		cyl(O,Z,.075,1.238,BRASS,24)
		for s:float in [-1,1]:
			var end:=Z*.546*s
			cyl(end,Z,.152,.145,STEEL,24)
			cyl(end-Z*.073*s,Z,.137,.018,CHROME,24)
			cyl(end-Z*.086*s,Z,.106,.019,GUN,16)
			for i in 3:
				var b:=Basis(Z,i*TAU/3.)
				box(end-Z*.088*s+b.y*.101,Vector3(.068,.086,.092),STEEL,.008,b)
				box(end-Z*.122*s+b.y*.087,Vector3(.055,.019,.034),SILVER,.003,b)
				cyl(end-Z*.136*s+b.y*.113,Z,.013,.011,BLACK,6)
			for j in 4:
				cyl(Z*s*(.277+j*.028),Z,.082,.009,BRONZE,20)
			for j in 8:
				var b:=Basis(Z,PI*j/4.)
				box(Z*s*.207+b.y*.079,Vector3(.019,.012,.101),GOLD,.002,b)
		cyl(O,Z,.087,.19,BRONZE,8)
		cyl(O,Z,.091,.099,BRASS,8)
		return
	var panel:=Vector3(.302,.034,-.548)
	box(panel-Y*.147,Vector3(.081,.113,.191),STEEL,.013)
	box(panel,Vector3(.093,.291,.31),INK,.014)
	box(panel+X*.052,Vector3(.035,.262,.275),0x366866,.01)
	for i in 3:
		var p:=panel+Vector3(.076,.056,-.083+i*.084)
		cyl(p,X,.032,.024,BRONZE,12)
		cyl(p+X*.018,X,.023,.014,LIGHT if i==0 else RED if i==1 else BLACK,12)
	for i in 5:
		var p:=panel+Vector3(.073,-.029,-.076+i*.038)
		box(p,Vector3(.019,.062,.015),PAPER)
		box(p+X*.009,Vector3(.008,.042,.016),GUN)
	for s:float in [-1,1]:
		var tail:=Vector3(0,0,.931*s)
		for i in 4:
			cyl(tail+Vector3(0,.211,-.119+i*.08),Y,.013,.042,BRASS,6)
		for i in 6:
			var p:=Vector3(.411,-.24,s*(.184+.172*i))
			box(p,Vector3(.014,.081,.099),INK)
			box(p+X*.009,Vector3(.009,.051,.041),YELLOW,.0,Basis(X,.566))
	# Продольная подача и пара блестящих направляющих.
	for x:float in [-.173,.163]:
		cyl(Vector3(x,-.151,0),Z,.027,1.556,SILVER,12)
	cyl(Vector3(.251,-.158,0),Z,.019,1.488,BRONZE,10)
	for j in 19:
		cyl(Vector3(.251,-.158,-.678+j*.075),Z,.025,.023,GOLD,8)

func _cooling(rotor:bool):
	for s:float in [-1,1]:
		for j in 3:
			var z:=-2.289+2.212*j
			if not rotor:
				for k in 5:
					var lamp:=Vector3(.531*s,2.224,z-.716+k*.088)
					box(lamp,Vector3(.021,.071,.066),INK,.004)
					box(lamp-X*.014*s,Vector3(.009,.053,.041),HOT if k==4 else LIGHT)
				box(Vector3(s*.535,2.226,z+.515),Vector3(.021,.108,.504),PINE)
				letters(Vector3(s*.518,2.225,z+.515),"МТ  0%d"%(j+1),.064,PAPER,-s*PI/2.,.402)
				continue
			for b:float in [-1,1]:
				var c:=Vector3(.521*s,1.676,z+.458*b)
				var first:=opaque.verts.size()
				for i in 6:
					var basis:=Basis(X,TAU*i/6.)
					var blade:=basis*Basis(X,.154)*Basis(Y,.192*s)
					box(c+basis.y*.204,Vector3(.019,.241,.124),0x527581,.006,blade)
					box(c+basis.y*.308-X*.013*s,Vector3(.019,.026,.111),GOLD,.002,blade)
				cyl(c-X*.011*s,X,.096,.049,SILVER,16)
				cyl(c-X*.036*s,X,.066,.009,BRONZE,8)
				opaque.axle(first,c.z)
