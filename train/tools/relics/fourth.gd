extends "res://train/tools/relics/museum.gd"

func pennant():
	pose(-17,9,-7)
	# Полотнище с бахромой. Золотое шитьё и фон изгибаются вместе.
	var vertices:=[]
	for i in 35:
		var x:=-.676+i*.03977
		var point:=Vector3(x,-.918+.624*absf(x),0)
		var up:=Vector3(x,.653,0)
		var t:=float(i)/34.
		vertices.append([up,point])
		if i>0:
			var a:Array=vertices[i-1]
			var color:=0xc62839
			if i in [1,34,32,3]:
				color=GOLD_LIGHT
			if i in [2,33]:
				color=WINE
			_paint(color).quad(a[0],a[1],point,up,Z)
		var p:=point+Vector3(.007*sin(t*16.),-.104-.014*sin(3.12*i),.0)
		rod(point,p,.017,GOLDEN if i%2==0 else GOLD_LIGHT)
		orb(p,Vector3(.019,.023,.019),GOLDEN,I,9)
	for s:float in [-1,1]:
		_silk(Vector2(.0,-.904),Vector2(.669*s,-.477),.054,GOLDEN)
		_silk(Vector2(.0,-.84),Vector2(.622*s,-.447),.033,GOLD_LIGHT)
		_silk(Vector2(.0,-.771),Vector2(.581*s,-.404),.015,GOLD_LIGHT)
	_silk(Vector2(-.671,.554),Vector2(.671,.554),.027,GOLD_LIGHT)
	_silk(Vector2(-.611,.481),Vector2(.611,.481),.013,GOLDEN)
	stamp(Vector3(0,.329,.017),"ПОЛЯРНАЯ",.137,PARCHMENT,1.08,I,true)
	stamp(Vector3(0,.149,.017),"СТРЕЛА",.118,GOLD_LIGHT,.911,I,true)
	var badge:=Vector3(0,-.124,.037)
	drum(badge,Z,.221,.044,GOLD_LIGHT)
	drum(badge+Z*.022,Z,.198,.035,DEEP_TEAL)
	star(badge+Z*.041,.169,GOLD_LIGHT)
	for s:float in [-1,1]:
		for i in 3:
			var y:=-.045-.082*i
			_silk(Vector2(.189*s,y),Vector2((.552-i*.065)*s,y),.043,GOLD_LIGHT)
	stamp(Vector3(0,-.491,.019),"07",.202,PARCHMENT,.337,I,true)
	for s:float in [-1,1]:
		star(Vector3(s*.296,-.443,.019),.057,GOLD_LIGHT,I,4)
	for i in opaque.verts.size():
		var p:=opaque.verts[i]
		var y:=clampf(1.-(p.y+.87)*.619,0.,1.)
		var theta:=p.x*6.411+p.y*.671
		var z:=sin(theta)*.104*y
		var pitch:=cos(theta)*.667*y
		p.z+=z
		p.x+=.103*y
		opaque.verts[i]=p
		opaque.normal[i]=(Basis(Y,-atan(pitch))*opaque.normal[i]).normalized()
	var p:=Vector3(.0,.681,0)
	drum(p,X,.043,1.607,PATINA)
	var cord:=[Vector3(-.727,.691,0),Vector3(-.343,.892,.0),Vector3(.0,1.123,.0),
		Vector3(.318,.907,.0),Vector3(.721,.687,.0)]
	hose(cord,.021,GOLD_LIGHT)
	arc(Vector3(.0,1.154,.0),Z,.079,.023,GOLDEN)
	for s:float in [-1,1]:
		orb(p+X*.818*s,Vector3(.079,.067,.067),GOLD_LIGHT)
		drum(p+X*.741*s,X,.046,.057,GOLDEN)
		var tail:=p+X*.735*s
		hose([tail,tail+Vector3(.092*s,-.176,.021),tail+Vector3(.081*s,-.389,.031)],.022,GOLD_LIGHT)
		var tassel:=tail+Vector3(.079*s,-.441,.022)
		orb(tassel,Vector3(.071,.083,.061),GOLDEN)
		for j in 9:
			var dir:=X.rotated(Y,j*TAU/9.)
			rod(tassel+dir*.035,tassel+dir*.078-Y*.237,.023,GOLD_LIGHT,7)

func _silk(a:Vector2,d:Vector2,width:float,col:int):
	for i in 21:
		var v:=a.lerp(d,i/21.)
		var w:=a.lerp(d,(i+1.)/21.)
		line2(Z*.023,v,w,width,col)
	
func diary():
	pose(-23,12,9)
	# Потрёпанный кожаный дневник с карманом для карандаша.
	soft(-Z*.128,Vector3(1.411,1.898,.083),WINE,.055)
	soft(X*.034,Vector3(1.328,1.796,.251),PARCHMENT,.036)
	for i in 9:
		soft(X*.042+Z*(-.115+i*.029),Vector3(1.324,1.799,.013),0xd6ac71,.008)
	for x:float in [-.421,-.214]:
		soft(Vector3(x,.061,.0),Vector3(.14,1.978,.068),0xc43e2d if x<-.31 else 0xdbc16d,.019)
	var face:=Vector3(.0,0,.178)
	soft(face,Vector3(1.412,1.886,.127),0xac3826,.046)
	soft(face-X*.611,Vector3(.251,1.92,.427),HAZEL,.102)
	for h:float in [-.784,-.652,.652,.784]:
		soft(face+Vector3(-.61,h,.0),Vector3(.269,.069,.439),GOLDEN,.033)
	var f:=Vector3(.087,0,.244)
	border(f,1.061,1.696,.021,GOLDEN)
	for j in 25:
		foil(f+Vector3(-.481,-.746+j*.062,.003),.011,.033,ALMOND)
	for s:float in [-1,1]:
		var p:=face+Vector3(.703,.936*s,.071)
		tri(p,p-X*.207,p-Y*.223*s,Z,GOLD_LIGHT)
		bolt(p+Vector3(-.059,-.059*s,.004),Z,.027,PATINA)
	stamp(f+Vector3(.0,.652,.009),"ДНЕВНИК",.122,PARCHMENT,.899,I,true)
	stamp(f+Vector3(.0,.517,.009),"ЛАВИНЩИКА",.077,GOLD_LIGHT,.839,I,true)
	var sign_p:=f+Vector3(.0,.073,.017)
	relief(sign_p,[-.459,-.29,.0,.391,.459,-.29],1.,GOLD_LIGHT,I,.026)
	relief(sign_p+Z*.01,[-.459,-.29,.0,.391,.459,-.29],.894,DEEP_TEAL,I,.027)
	var snow:=sign_p+Z*.031
	relief(snow,[-.301,-.161,-.01,.229,.091,.047,.155,.083,.314,-.166],1.,0x8dd3f2)
	relief(snow+Z*.006,[-.169,.018,-.01,.233,.091,.047,.04,.063,-.008,.021,-.078,.047],1.,PORCELAIN)
	relief(snow+Z*.007,[-.119,-.161,-.057,.011,.036,-.039,.091,.047,.161,.083,.309,-.167],1.,0x2d7197)
	var clasp:=Vector3(.0,-.439,.274)
	soft(clasp,Vector3(1.484,.236,.127),0x642e25,.039)
	for s:float in [-1,1]:
		for i in 24:
			foil(clasp+Vector3(-.678+.059*i,.081*s,.065),.035,.011,0xc5774b)
	var buckle:=clasp+Vector3(.122,0,.056)
	soft(buckle,Vector3(.352,.327,.137),GOLDEN,.046)
	soft(buckle+Z*.038,Vector3(.263,.227,.098),PATINA,.029)
	drum(buckle+Z*.107,Z,.083,.063,GOLD_LIGHT)
	star(buckle+Z*.139,.058,HAZEL)
	for j in 3:
		bolt(clasp+Vector3(-.419+.119*j,0,.067),Z,.024,GOLD_LIGHT)
	var pencil:=X*.802
	cyl(pencil,Y,.079,1.501,0xf5a523,6)
	drum(pencil+Y*.758,Y,.084,.144,NICKEL,.01)
	drum(pencil+Y*.867,Y,.075,.119,CHERRY)
	cyl(pencil-Y*.823,-Y,.079,.148,PARCHMENT,6,.026)
	cyl(pencil-Y*.923,-Y,.026,.057,DARK,6,.002)
	for y in [-.367,.393]:
		soft(pencil+Vector3(-.024,y,0),Vector3(.259,.212,.251),RED_OAK,.051)
		bolt(pencil+Vector3(.0,y,.131),Z,.032,GOLDEN)

func token():
	pose(-17,11,14)
	# Рабочая бирка проходчика. Штампованные инструменты и номер бригады.
	var base:=Vector3(.0,-.183,.0)
	var octagon:=[-.483,-.913,-.77,-.594,-.77,.483,-.413,.836,.413,.836,.77,.483,.77,-.594,.483,-.913]
	relief(base,octagon,1.,PATINA,I,.13)
	relief(base+Z*.064,octagon,.978,CU,I,.057)
	relief(base+Z*.093,octagon,.916,0x296365,I,.026)
	relief(base+Z*.104,octagon,.856,GOLDEN,I,.027)
	var f:=base+Z*.121
	var crown:=f+Y*.64
	drum(crown,Z,.13,.033,PATINA)
	drum(crown+Z*.019,Z,.101,.021,DEEP_TEAL)
	for s:float in [-1,1]:
		star(crown+X*.241*s,.059,0x814530,I,6)
		for j in 3:
			foil(f+Vector3(.577*s,.099-j*.081,.0),.081,.039,PATINA)
	# Петля меняет направление в месте крепления, цепочка свернута на столе.
	arc(crown+Vector3(.0,.163,-.071),X,.203,.047,STEEL2)
	var path:=[]
	for i in 16:
		var t:=float(i)/15.
		path.append(Vector3(.041+1.062*t,.817+.229*sin(t*PI)-.224*t,.009))
	for i in 11:
		var t:=(i+1.)/11.
		path.append(Vector3(1.103+.132*sin(t*PI),.593-.776*t,.009))
	link_chain(path,.056,TARNISH)
	var emblem:=f+Y*.047
	drum(emblem,Z,.465,.037,TARNISH,.014,38)
	arc(emblem+Z*.024,Z,.412,.018,GOLD_LIGHT,0,TAU,36)
	var b:=Basis(Z,.734)
	var pick:=emblem+Z*.064
	soft(pick,Vector3(.052,.723,.049),GOLD_LIGHT,.019,b)
	relief(pick+b.y*.226,[-.266,-.073,-.16,.031,-.04,.061,.084,.057,.206,.038,.257,.01,.256,-.039,.111,-.024,
		-.084,-.023,-.163,-.037],1.,GOLDEN,b,.057)
	var spade:=emblem+Z*.116
	b=Basis(Z,-.729)
	soft(spade,Vector3(.049,.672,.041),GOLD_LIGHT,.01,b)
	relief(spade+b.y*.223,[-.102,-.079,-.112,.053,-.08,.111,.0,.144,.082,.111,.112,.053,.101,-.079],1.,GOLD_LIGHT,b,.051)
	rod(spade+b.y*.133+b.z*.031,spade+b.y*.292+b.z*.031,.013,PATINA)
	arc(spade-b.y*.303,Z,.064,.021,GOLD_LIGHT,0,TAU,18)
	var tag:=f-Y*.541
	soft(tag,Vector3(1.046,.224,.036),PATINA,.011)
	stamp(tag+Z*.022,"№ 026",.176,PARCHMENT,.866,I,true)
	stamp(tag-Y*.153,"ПРОХОДЧИК",.057,HAZEL,.614,I,true)
	for j in 11:
		var s:=1. if j%2 else -1.
		var p:=f+Vector3(.583*s,.527-j*.085,.011)
		line2(p,Vector2(-.02,-.023),Vector2(.033,.016),.006,0xc08642)

func key():
	pose(-19,19,-28)
	# Ключ с ажурным ушком и эмалированным номерком от купе.
	var head:=Vector3(-.69,.351,0)
	arc(head,Z,.341,.074,GOLDEN,0,TAU,52)
	arc(head+Z*.046,Z,.335,.021,GOLD_LIGHT,0,TAU,52)
	for j in 3:
		var b:=Basis(Z,j*TAU/3.)
		var p:=head-b.x*.167
		arc(p,Z,.117,.037,GOLDEN,0,TAU,24)
		orb(head+b.x*.342,Vector3(.091,.091,.092),GOLD_LIGHT,b,14)
	drum(head,Z,.091,.206,PATINA)
	orb(head+Z*.113,Vector3(.074,.074,.061),0x1b908d,I,18)
	var bar:=head+X*.351
	lathe(bar,X,[-.02,.0,-.02,.119,.101,.118,.181,.074,.246,.063,1.103,.086,1.199,.081,
		1.441,.072,1.503,.059,1.51,.0],GOLDEN,30)
	for h:float in [.083,.146,.299,.994,1.041,1.406]:
		drum(bar+X*h,X,.121 if h<.2 else .104,.046,GOLD_LIGHT,.013)
	var bit:=bar+X*1.234
	relief(bit,[-.148,.019,-.148,-.313,-.064,-.313,-.064,-.201,.012,-.201,.012,-.369,
		.113,-.369,.113,-.248,.193,-.248,.193,-.064,.141,-.064,.141,.029],1.,GOLDEN,I,.124)
	foil(bit+Vector3(.004,-.122,.064),.211,.018,PATINA)
	arc(head+Vector3(-.101,-.376,.0),X,.151,.029,PATINA,0,TAU,24)
	var b:=Basis(Z,.66)
	var cord:=head+Vector3(-.117,-.456,.0)
	# Маленький кусочек ленты и бирка. Номер повторяется на макете поезда.
	var tag:=cord-b.y*.531
	arc(cord-b.y*.103,Z,.119,.031,GOLD_LIGHT)
	soft(tag,Vector3(.864,.481,.083),GOLDEN,.041,b)
	soft(tag+b.z*.036,Vector3(.81,.429,.073),DEEP_TEAL,.032,b)
	border(tag+b.z*.076,.758,.377,.013,GOLD_LIGHT,b)
	drum(tag+b.y*.22,Z,.061,.079,GOLDEN)
	drum(tag+b.y*.22+Z*.048,Z,.027,.039,PATINA)
	stamp(tag+b.z*.081,"07",.247,PARCHMENT,.493,b,true)
	for s:float in [-1,1]:
		star(tag+b*Vector3(.312*s,0,.082),.042,GOLD_LIGHT,b)
	var knot:=cord+Vector3(-.059,-.049,.101)
	orb(knot,Vector3(.111,.081,.079),LACQUER,b)
	relief(knot-Z*.033,[-.052,.008,-.266,.106,-.208,-.051,-.336,-.139,-.161,-.121,.017,-.051],1.,CHERRY,b,.037)
	relief(knot-Z*.037,[.021,.034,.219,.156,.186,.043,.263,-.019,.091,-.071,.0,-.037],1.,LACQUER,b,.033)

func blueprint():
	pose(-12,10,7)
	# Белые линии на синьке. Продольный вид паровоза, разметка и масштаб.
	var blue:=0x174a8b
	var pen:=0xcaf2ff
	soft(O,Vector3(2.288,1.492,.071),blue,.018)
	var f:=Vector3(.059,.0,.039)
	for j in 17:
		foil(f+Vector3(-.916+.113*j,.0,0),.005,1.308,0x2965a2)
	for j in 12:
		foil(f+Vector3(.0,-.621+.113*j,0),1.966,.005,0x2965a2)
	f.z+=.006
	border(f,2.025,1.348,.016,pen)
	border(f,1.958,1.307,.006,pen)
	stamp(f+Vector3(-.388,.554,.003),"ПАРОВОЗ  07",.083,pen,.847,I,true)
	foil(f+Vector3(-.4,.471,.003),.947,.009,pen)
	var p:=f+Vector3(-.039,.021,.006)
	border(p+Vector3(-.556,.174,.0),.451,.429,.027,pen)
	border(p+Vector3(.234,.119,.0),1.111,.29,.027,pen)
	border(p+Vector3(.767,.118,.0),.061,.321,.017,pen)
	foil(p+Vector3(-.556,.392,0),.546,.035,pen)
	for j in 2:
		border(p+Vector3(-.658+.192*j,.241,.0),.119,.174,.017,pen)
	border(p+Vector3(.0,-.049,0),1.731,.077,.022,pen)
	for x:float in [-.159,.076,.409,.591]:
		foil(p+Vector3(x,.119,.0),.017,.279,pen)
	border(p+Vector3(.009,.314,.0),.155,.111,.017,pen)
	ring(p+Vector3(.0,.379,.0),Z,.061,.014,.006,pen,18)
	border(p+Vector3(.501,.351,.0),.119,.174,.021,pen)
	for s:float in [-1,1]:
		line2(p,Vector2(.501+.062*s,.437),Vector2(.501+.114*s,.518),.021,pen)
	foil(p+Vector3(.501,.521,.0),.244,.018,pen)
	foil(p+Vector3(.301,.121,.0),1.006,.007,pen)
	for i in 5:
		var wheel:=p+Vector3(-.644+.318*i,-.202,0)
		var r:=.147 if i<4 else .099
		ring(wheel,Z,r,.022,.005,pen,24)
		ring(wheel,Z,.051,.011,.005,pen,14)
		for j in 5:
			foil(wheel,r*1.781,.011,pen,Basis(Z,j*TAU/10.))
	foil(p+Vector3(-.181,-.262,.0),1.057,.029,pen)
	for i in 5:
		var x:=.702+i*.049
		line2(p,Vector2(x-.099,-.101),Vector2(x,-.279),.014,pen)
	for x:float in [-.812,.831]:
		foil(p+Vector3(x,-.314,0),.009,.423,pen)
		foil(p+Vector3(x,-.431,0),.093,.014,pen,Basis(Z,.784))
	foil(p-Y*.431,1.721,.012,pen)
	stamp(p+Vector3(-.469,-.528,.002),"М  1 : 50",.063,pen,.432)
	border(p+Vector3(.524,-.559,.002),.811,.171,.011,pen)
	stamp(p+Vector3(.534,-.559,.003),"ЛИСТ  03",.067,pen,.55,I,true)
	# Свёрнутый край листа, видимый картонный тубус и латунный зажим.
	var rolled:=Vector3(-1.039,.0,.132)
	drum(rolled,Y,.131,1.511,0x225d9e,.012,32)
	drum(rolled+Y*.754,Y,.119,.017,0x7dbbd5,.007,26)
	drum(rolled+Y*.759,Y,.077,.019,0x172b52,.006,26)
	for y in [-.535,.534]:
		drum(rolled+Y*y,Y,.143,.117,GOLDEN,.019)
		drum(rolled+Y*y,Y,.149,.061,WINE,.009)

func atlas():
	pose(15,9,-7)
	var blue:=0x122764
	var light:=0x587abc
	var stars:=0xffddb4
	# Раскрытая книга на тёмно-синей ткани. Горизонтальные страницы наклонены к корешку.
	for half:float in [-1,1]:
		var b:=Basis(Y,-.182*half)
		var p:=b.x*.587*half
		soft(p,Vector3(1.217,1.597,.154),WINE,.042,b)
		soft(p+b.z*.093,Vector3(1.173,1.532,.142),GOLDEN,.036,b)
		soft(p+b.z*.142,Vector3(1.141,1.504,.133),PARCHMENT,.031,b)
		soft(p+b.z*.206,Vector3(1.114,1.476,.046),blue,.017,b)
		var f:=p+b.z*.232
		border(f,1.046,1.397,.017,GOLDEN,b)
		border(f,1.002,1.349,.006,0xd78f43,b)
		for s:float in [-1,1]:
			for t:float in [-1,1]:
				star(f+b*Vector3(.434*s,.609*t,.003),.047,GOLD_LIGHT,b,4)
		var c:=f+b*Vector3(.0,-.082,.006)
		for j in 4:
			ring(c,b.z,.119+j*.111,.007,.004,light,44)
		for j in 8:
			foil(c,.924,.005,light,b*Basis(Z,j*TAU/16.))
		var index:=0 if half<0 else 1
		var title:=[ "ЗВЁЗДНЫЙ", "АТЛАС" ]
		stamp(f+b*Vector3(.0,.534,.003),title[index],.116,stars,.838,b,true)
		foil(f+b*Vector3(.0,.406,.003),.677,.009,GOLDEN,b)
		for i in 66:
			var a:=i*2.489+half
			var r:=.449*sqrt((i+.5)/66.)
			var loc:=c+b*Vector3(cos(a)*r,sin(a)*r,.007)
			drum(loc,b.z,.015 if i%7==0 else .008,.003,0xa0e6f4,.001,8)
		var groups:=[[-.366,.197,-.212,.16,-.098,.089,.0,-.036,.123,-.217,.306,-.152,.221,.022,.0,-.036],
			[-.331,-.169,-.227,.116,-.064,-.048,.106,.183,.326,-.122]]
		var points:Array=groups[index]
		for j in range(0,points.size(),2):
			var q:=Vector2(points[j],points[j+1])
			if j:
				line2(c+b.z*.013,Vector2(points[j-2],points[j-1]),q,.015,0x98def4,b)
			var pos:=c+b*Vector3(q.x,q.y,.017)
			star(pos,.046 if j%4 else .064,GLOW_B,b)
			drum(pos+b.z*.003,b.z,.016,.006,GLOW_I,.002,10)
		stamp(f+b*Vector3(.0,-.61,.017),str(12+index),.06,stars,.134,b,true)
	# Бордовая лента-закладка.
	soft(Vector3(.0,.0,.219),Vector3(.059,1.521,.072),WINE,.011)
	relief(Vector3(.021,-.731,.226),[-.071,.411,.013,.411,.101,-.201,.024,-.15,-.021,-.219],1.,LACQUER,I,.024)

func brooch():
	pose(-16,18,-16)
	# Сапфир овальной огранки в золотой оправе с жемчужным кантом.
	var sapphire:=[0x072479,0x3569ff,0x184adf,0x35ccff,0x5266ff,0x073c97,0x0951b3,0x92e4ff]
	var silver:=[0x84b0cf,0xfaeeff,0xcbf9ff,0x84cef2,0xecfff8,0xb6bfe4]
	var oval:=Basis.from_scale(Vector3(.874,1.173,1))
	drum(O,Z,.628,.217,GOLDEN,.062,48)
	drum(Z*.091,Z,.569,.176,DEEP_TEAL,.059,48)
	var bezel:=[]
	for i in 53:
		var b:=Basis(Z,i*TAU/52.)
		bezel.append(oval*b.y*.597+Z*.156)
	hose(bezel,.067,GOLD_LIGHT,14)
	gemstone(Z*.181,.586,.371,sapphire,oval,14)
	# Через площадку видны отражения тёмных граней павильона.
	var table:=Z*.554
	for j in 14:
		var u:=oval*Y.rotated(Z,TAU*j/14.)*.226
		var v:=oval*Y.rotated(Z,TAU*(j+1)/14.)*.226
		var tint:int=[0x2347ca,0x2353d3,0x2257d1,0x2165f1,0x2342c2,0x1d3cb1,0x1d32b5,
			0x142ba1,0x1b46c8,0x1833ad,0x1848c6,0x1b46cb,0x1644bf,0x1446c9][j]
		tri(table+Vector3(.034,-.077,.002),table+u,table+v,Z,tint)
	for i in 32:
		var b:=Basis(Z,i*TAU/32.)
		var p:=oval*b.y*.701+Z*.144
		orb(p,Vector3(.09,.084,.063),NICKEL,b,14)
		if i%2==0:
			gemstone(p+b.z*.049,.072,.077,silver,b,8)
		else:
			orb(p+b.z*.059,Vector3.ONE*.065,PORCELAIN,b,16)
	for i in 6:
		var a:=i*TAU/6.+PI/6.
		var b:=Basis(Z,a)
		var pin:=oval*b.y*.548+Z*.248
		orb(pin,Vector3(.045,.094,.041),GOLD_LIGHT,b,14)
	# Филигранные серебряные листья с прожилками.
	for s:float in [-1,1]:
		var start:=Vector3(.563*s,-.338,.013)
		var path:=[start,Vector3(.787*s,-.197,.038),Vector3(.878*s,.059,.044),Vector3(.841*s,.274,.06),
			Vector3(.712*s,.417,.05)]
		hose(path,.036,GOLDEN)
		for j in 4:
			var b:=Basis(Z,(-1.658+.51*j)*s)
			var p:=Vector3((.677+.173*sin(j*1.161))*s,-.306+.189*j,.092)
			leaf(p+b.y*.077,.403,.142,GOLD_LIGHT,b)
			leaf(p+b.y*.079+Z*.016,.33,.109,0x67d9e3,b)
			rod(p-b.y*.061+Z*.021,p+b.y*.203+Z*.021,.009,GOLD_LIGHT)
		arc(Vector3(.664*s,.496,.04),Z,.119,.024,GOLD_LIGHT,0,TAU,22)
		orb(Vector3(.664*s,.496,.094),Vector3.ONE*.079,PORCELAIN)
	# Подвеска и отблески.
	arc(Y*-.867,Z,.083,.026,GOLDEN)
	orb(Y*-.989,Vector3(.104,.146,.094),GOLD_LIGHT)
	gemstone(Y*-.998+Z*.063,.096,.083,sapphire,oval,10)
	mark(Vector3(-.171,.177,.57),"spark",.131,GLOW_I)
	mark(Vector3(-.297,.312,.411),"spark",.057,GLOW_I)
	mark(Vector3(.706,.532,.179),"spark",.058,GLOW_I)

func ledger():
	pose(-17,11,-7)
	# Книга дежурного с линовкой записей, нумерацией смен и медной скобой.
	soft(O,Vector3(1.639,2.073,.241),0x255455,.073)
	soft(X*.046+Z*.121,Vector3(1.459,1.921,.171),PARCHMENT,.042)
	for i in 5:
		var h:=.145+i*.017
		soft(Vector3(.067,.0,h),Vector3(1.453,1.933,.012),0xd0a76a if i%2 else 0xffe6bd,.004)
	var f:=Vector3(.061,.0,.221)
	foil(f,1.428,1.901,0xffeeca)
	border(f+Z*.002,1.321,1.794,.012,0x977559)
	var spine:=Vector3(-.718,.0,.126)
	soft(spine,Vector3(.237,2.064,.441),0x154d47,.091)
	for i in 5:
		var p:=spine+Y*(.807-.403*i)
		soft(p,Vector3(.249,.149,.458),GOLDEN,.049)
		soft(p,Vector3(.253,.087,.467),TARNISH,.036)
		bolt(p+Z*.239,Z,.037,GOLD_LIGHT)
	var top:=f+Vector3(.0,.681,.009)
	foil(top,1.22,.309,DEEP_TEAL)
	stamp(top+Y*.036+Z*.009,"КНИГА СМЕН",.123,ALMOND,1.122,I,true)
	stamp(top-Y*.089+Z*.009,"СТАНЦИЯ  ИНЕЙ",.057,GOLD_LIGHT,.917)
	var table:=f+Vector3(.0,-.116,.007)
	border(table,1.216,1.142,.014,0x6a6d61)
	for j in 8:
		foil(table+Vector3(.0,.437-j*.126,0),1.211,.008,0x90725e)
	for x:float in [-.342,.021,.401]:
		foil(table+X*x,.009,1.129,LACQUER)
	stamp(table+Vector3(-.479,.498,.004),"ДЕНЬ",.041,HAZEL,.18,I,true)
	stamp(table+Vector3(-.161,.498,.004),"ВРЕМЯ",.041,HAZEL,.24,I,true)
	stamp(table+Vector3(.213,.498,.004),"ЗАПИСЬ",.041,HAZEL,.27,I,true)
	stamp(table+Vector3(.51,.498,.004),"№",.044,HAZEL,.126,I,true)
	for j in 7:
		var y:=.369-j*.126
		var pen:=BLUE_VELVET if j!=4 else LACQUER
		stamp(table+Vector3(-.479,y,.007),str(7+(j>>1)).pad_zeros(2),.069,pen,.146)
		stamp(table+Vector3(-.161,y,.007),"08:00" if j%2==0 else "20:00",.058,pen,.247)
		paper_notes(table+Vector3(.21,y,.009),.311,1,.081,pen,Basis(Z,-.064+j*.022))
		stamp(table+Vector3(.517,y,.007),str(21+j),.067,pen,.119)
	var seal:=f+Vector3(.343,-.649,.038)
	ring(seal,Z,.206,.014,.007,LACQUER,26)
	ring(seal,Z,.178,.007,.004,LACQUER,26)
	var b:=Basis(Z,-.289)
	stamp(seal+b.y*.066,"ИНЕЙ",.066,LACQUER,.231,b,true)
	star(seal-b.y*.063,.079,LACQUER,b)
	foil(f+Vector3(-.226,-.801,.009),.617,.007,BLUE_VELVET)
	paper_notes(f+Vector3(-.226,-.773,.017),.386,1,.209,BLUE_VELVET,Basis(Z,.109))
	# Загнутый угол и закладка.
	var tab:=f+Vector3(.705,-.933,.017)
	tri(tab,tab-X*.216,tab+Y*.193,Z,0xdeac67)
	tri(tab-X*.216,tab+Y*.193,tab+Vector3(-.194,.153,.049),Z,PORCELAIN)
	relief(Vector3(-.411,-.944,.112),[-.088,.141,.09,.141,.096,-.321,.0,-.251,-.087,-.337],1.,LACQUER,I,.051)
	for i in 3:
		soft(Vector3(.804,.596-.229*i,.119),Vector3(.229,.167,.043),[LACQUER,GOLDEN,JADE2][i],.019)
		drum(Vector3(.851,.596-.229*i,.141),Z,.039,.037,GOLD_LIGHT)
