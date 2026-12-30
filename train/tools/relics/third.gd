extends "res://train/tools/relics/museum.gd"

func negative():
	pose(-11,6,-9)
	# Эмульсия на стекле. Снимок станции проявлен в обратных синих тонах.
	var tint:=0x74c9e6
	var photo:=0x173b6d
	var ice:=0xcaf6ee
	var outline:=[-1.026,-.713,-1.026,.721,.958,.721,1.027,.641,1.027,-.714,.469,-.714,
		.45,-.695,.427,-.689,.396,-.714]
	relief(O,outline,1.,STEEL2,I,.078)
	relief(Z*.041,outline,.982,tint,I,.009)
	var f:=Z*.048
	foil(f,1.944,1.313,photo)
	border(f+Z*.003,1.882,1.261,.013,ice)
	var scene:=f+Vector3(.0,.181,.009)
	lake(scene,.931,I,true)
	foil(f+Vector3(0,-.339,.034),1.826,.472,0x265680)
	# Сходящиеся рельсы, фонари и деревянная станция с табличкой «Иней».
	for s:float in [-1,1]:
		var origin:=f+Z*.048
		line2(origin,Vector2(.23*s-.181,-.543),Vector2(.036*s+.076,-.084),.024,ice)
		for j in 6:
			var u:=float(j)/6.
			var p:=origin+Vector3(-.174+.295*u,-.51+u*.44,.003)
			foil(p,.599-.534*u,.044-.039*u,tint)
	for i in 4:
		var x:=-.763+.227*i
		var h:=.579-i*.117
		var pole:=f+Vector3(x,-.314+.054*i,.053)
		foil(pole+Y*h*.5,.027-.004*i,h,ice)
		foil(pole+Y*h,.207-.024*i,.024,ice)
		drum(pole+Y*h*.764,Z,.047-.006*i,.009,0x1f4472,.004)
		var to:=Vector2(x+.227,pole.y+.054+h-.117)
		if i<3:
			line2(f+Z*.052,Vector2(x,pole.y+h),to,.008,tint)
	var station:=f+Vector3(.511,-.061,.066)
	foil(station,.741,.47,tint)
	for j in 9:
		foil(station+Vector3(0,-.209+.049*j,.002),.719,.009,0x569fbd)
	relief(station+Z*.009,[-.428,.226,.018,.432,.419,.233,.417,.17,-.417,.17],1.,ice,I,.009)
	for j in 3:
		var pane:=station+Vector3((j-1)*.233,-.082,.016)
		foil(pane,.147,.219,photo)
		border(pane+Z*.003,.174,.241,.011,ice)
		foil(pane+Z*.005,.011,.217,tint)
		foil(pane+Z*.005,.147,.011,tint)
	foil(station+Vector3(0,.121,.023),.412,.129,photo)
	stamp(station+Vector3(0,.12,.026),"ИНЕЙ",.079,ice,.351,I,true)
	for j in 6:
		star(f+Vector3(-.803+j*.269,.496+.033*sin(j*2.7),.013),.029,ice,I,4)
	stamp(f+Vector3(.543,-.479,.038),"КАДР  16",.068,tint,.568)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			var p:=Vector3(.997*s,.671*t,.076)
			tri(p-X*.199*s,p,p-Y*.172*t,Z,BRASS)
			drum(p+Vector3(-.041*s,-.043*t,.013),Z,.021,.027,PATINA,.009,10)
	for x:float in [-.874,-.797,.631]:
		var d:=.262 if x<0 else .143
		line2(f+Z*.099,Vector2(x,.648),Vector2(x+d,.648-d*2.22),.013,0x94cfde)
	var chip:=f+Z*.103
	line2(chip,Vector2(.44,-.698),Vector2(.371,-.577),.01,STEAM)
	line2(chip,Vector2(.371,-.577),Vector2(.329,-.441),.008,STEAM)
	line2(chip,Vector2(.371,-.577),Vector2(.304,-.512),.007,STEAM)

func compass():
	pose(-18,24,29)
	# Крышка с зеркалом и прорезью визира. Магнитная стрелка над лимбом.
	var c:=Vector3(-.047,-.286,.059)
	drum(c,Z,.758,.29,TARNISH,.081,56)
	for i in 52:
		var b:=Basis(Z,i*TAU/52.)
		soft(c+b.y*.748,Vector3(.037,.026,.148),PATINA,.011,b)
	drum(c+Z*.107,Z,.707,.171,GOLDEN,.054,56)
	drum(c+Z*.167,Z,.644,.079,DEEP_TEAL,.028,48)
	arc(c+Z*.205,Z,.634,.021,GOLD_LIGHT,0,TAU,48)
	var dial:=c+Z*.209
	drum(dial,Z,.495,.023,PORCELAIN,.01,48)
	radial(dial,.59,72,ALMOND,.009,.038)
	radial(dial,.601,12,GOLD_LIGHT,.024,.079)
	ring(dial+Z*.014,Z,.333,.008,.003,GOLDEN,48)
	ring(dial+Z*.014,Z,.246,.007,.003,0x728989,40)
	var letters:=["С","В","Ю","З"]
	for i in 4:
		var b:=Basis(Z,-i*PI*.5)
		stamp(dial+Z*.017+b.y*.41,letters[i],.123,CHERRY if i==0 else DEEP_TEAL,.12,I,true)
		var p:=dial+Z*.018
		tri(p+b.y*.319,p+b.x*.062,p-b.x*.062,Z,TARNISH)
		tri(p+b*Y.rotated(Z,.785)*.386,p+b.x*.042,p-b.x*.042,Z,GOLDEN)
	var arrow:=Basis(Z,-.367)
	var p:=dial+Z*.094
	for i in 2:
		var t:=p+arrow.y*.483
		tri(t,p-Z*.042+arrow.x*.096,p,arrow.x*.31+Z*.951,VERMILION if not i else SKY)
		tri(t,p-Z*.042-arrow.x*.096,p,-arrow.x*.31+Z*.951,LACQUER if not i else OCEAN)
		arrow*=Basis(Z,PI)
	drum(p,Z,.074,.102,GOLDEN)
	orb(p+Z*.048,Vector3(.046,.046,.023),GOLD_LIGHT)
	# Шарнир и откинутая крышка.
	var hinge:=c+Y*.733
	var axis:=Basis(X,-.795)
	var lid:=hinge+axis.y*.678
	drum(lid,axis.z,.715,.106,PATINA,.041,52)
	drum(lid+axis.z*.037,axis.z,.689,.081,GOLD_LIGHT,.032,52)
	drum(lid+axis.z*.063,axis.z,.625,.092,0x5ca7b9,.027,48)
	ring(lid+axis.z*.117,axis.z,.608,.027,.039,TARNISH,48)
	var f:=lid+axis.z*.116
	for j in 2:
		line2(f,Vector2(-.471+j*.078,-.19),Vector2(.051+j*.078,.492),.076-j*.022,STEAM,axis)
	foil(f+axis.z*.003,.016,1.139,DEEP_TEAL,axis)
	foil(f+axis.z*.003,.37,.017,DEEP_TEAL,axis)
	ring(f,axis.z,.117,.012,.014,DEEP_TEAL,24)
	soft(lid+axis.y*.676,Vector3(.181,.168,.113),GOLDEN,.032,axis)
	drum(hinge,X,.076,.778,TARNISH)
	for i in 3:
		drum(hinge+X*((i-1)*.227),X,.081,.171,GOLDEN)
	var strap:=c-Y*.769
	drum(strap,Y,.108,.166,PATINA)
	arc(strap-Y*.173,Z,.158,.037,GOLD_LIGHT)
	soft(c+X*.734,Vector3(.119,.173,.155),GOLDEN,.018)

func film():
	pose(-19,18,-6)
	# Алюминиевые щёки катушки, чёрная плёнка и распущенный перфорированный хвост.
	var reel:=Vector3(-.263,.113,.0)
	drum(reel,Z,.736,.392,0x231e35,.033,60)
	for i in 12:
		ring(reel+Z*.193,Z,.369+.03*i,.004,.014,0x684d50,56)
	for s:float in [-1,1]:
		var f:=reel+Z*.22*s
		ring(f,Z,.796,.118,.053,STEEL2,60)
		arc(f,Z,.788,.023,NICKEL,0,TAU,48)
		arc(f,Z,.677,.013,NICKEL,0,TAU,48)
		drum(f,Z,.321,.046,NICKEL,.019,44)
		for j in 6:
			var b:=Basis(Z,(j+.154)*TAU/6.)
			relief(f,[-.139,.239,-.107,.369,-.106,.546,-.166,.703,.166,.703,.106,.546,
				.107,.369,.139,.239],1.,STEEL2,b,.055)
			soft(f+b*Vector3(0,.492,.022*s),Vector3(.108,.267,.037),NICKEL,.017,b)
			bolt(f+b*Vector3(0,.728,.043*s),Z*s,.03,PATINA)
	var hub:=reel+Z*.246
	drum(hub,Z,.272,.058,LACQUER)
	drum(hub+Z*.043,Z,.237,.047,GOLDEN)
	drum(hub+Z*.063,Z,.216,.038,CHERRY)
	drum(hub+Z*.082,Z,.088,.033,DEEP_TEAL)
	stamp(hub+Y*.133+Z*.087,"КИНО",.057,ALMOND,.226,I,true)
	stamp(hub-Y*.136+Z*.087,"07",.066,ALMOND,.112,I,true)
	var tail:=[Vector3(.39,.474,.0),Vector3(.592,.283,.134),Vector3(.734,.154,.247),
		Vector3(.908,.039,.334),Vector3(1.055,-.112,.384),Vector3(1.138,-.239,.417),
		Vector3(1.135,-.406,.452),Vector3(1.047,-.559,.508),Vector3(.932,-.674,.553),
		Vector3(.745,-.766,.596),Vector3(.511,-.772,.576),Vector3(.282,-.734,.531),
		Vector3(.071,-.713,.476),Vector3(-.103,-.741,.457),Vector3(-.261,-.821,.421),
		Vector3(-.403,-.926,.339)]
	var previous:=Vector3.ZERO
	for i in tail.size():
		var p:Vector3=tail[i]
		var tangent:Vector3=(tail[mini(i+1,tail.size()-1)]-tail[maxi(0,i-1)]).normalized()
		var lateral:=Z.cross(tangent).normalized()
		if i<4:
			lateral=lateral.rotated(tangent,(4-i)*.32)
		if i>0:
			var prev:Vector3=tail[i-1]
			var dir:=(p-prev).normalized()
			var b:=Basis(dir,(lateral+previous).normalized(),dir.cross(lateral+previous).normalized()).orthonormalized()
			var w:=p.distance_to(prev)
			var body:=p.lerp(prev,.5)
			_paint(0x302339).quad(prev+previous*.192,p+lateral*.192,p-lateral*.192,prev-previous*.192,b.z)
			for s:float in [-1,1]:
				for j in 3:
					var f:=(j+.5)/3.
					var point:=prev.lerp(p,f)+previous.lerp(lateral,f)*(.159*s)+b.z*.021
					foil(point,w*.19,.036,PARCHMENT,b)
			if i%2==1 and i>1 and i<tail.size()-1:
				var c:=p+b.z*.018
				var span:=minf(.352,w*1.511)
				foil(c,span,.234,0x995d48,b)
				foil(c-b.y*.086+b.z*.004,span,.061,0x3c2a38,b)
				tri(c-b.y*.063-b.x*.41*span+b.z*.007,c+b.y*.083+b.z*.007,
					c-b.y*.063+b.x*.41*span+b.z*.007,b.z,0xe29d68)
				tri(c-b.y*.067+b.z*.009,c+b.y*.079+b.z*.009,
					c-b.y*.067+b.x*.387*span+b.z*.009,b.z,0x593746)
		previous=lateral

func locomotive():
	pose(-32,21,-4)
	# Оловянная игрушка. Латунные обручи на котле, инвентарные таблички, шатуны.
	var green:=0x0b7269
	var trim:=0xe73c27
	var platform:=Vector3(.0,-.268,0)
	soft(platform,Vector3(2.346,.21,.842),LACQUER,.038)
	soft(platform+Y*.068,Vector3(2.385,.066,.895),GOLDEN,.029)
	var cab:=Vector3(-.686,.257,.0)
	soft(cab,Vector3(.702,.887,.767),trim,.044)
	soft(cab-Y*.237,Vector3(.741,.369,.808),green,.032)
	soft(cab+Y*.41,Vector3(.811,.119,.906),GOLDEN,.048)
	soft(cab+Y*.475,Vector3(.869,.108,.956),DEEP_TEAL,.047)
	for side:float in [-1,1]:
		for i in 2:
			var p:=cab+Vector3((i-.5)*.291,.145,.382*side)
			soft(p,Vector3(.239,.288,.047),GOLD_LIGHT,.023)
			soft(p+Z*.022*side,Vector3(.181,.231,.031),0x163951,.013)
			foil(p+Z*.039*side,.026,.186,0x428f9e,Basis(Z,-.362))
		var signboard:=cab+Vector3(0,-.217,.414*side)
		soft(signboard,Vector3(.484,.267,.037),GOLDEN,.017)
		soft(signboard+Z*.016*side,Vector3(.426,.226,.025),WINE,.012)
		if side>0:
			stamp(signboard+Z*.03,"07",.153,PORCELAIN,.329,I,true)
		var bar:=cab+Vector3(-.319,-.094,.416*side)
		rod(bar-Y*.268,bar+Y*.327,.019,GOLD_LIGHT)
		drum(cab+Vector3(.349,.167,.174*side),X,.146,.067,GOLDEN,.016)
		drum(cab+Vector3(.39,.167,.174*side),X,.101,.029,DEEP_TEAL,.009)
	var boiler:=Vector3(.316,.079,.0)
	drum(boiler,X,.362,1.399,green,.031,46)
	for h:float in [-.532,-.112,.272,.584]:
		drum(boiler+X*h,X,.378,.062,GOLD_LIGHT,.016,42)
	drum(boiler+X*.622,X,.393,.239,DEEP_TEAL,.029,46)
	drum(boiler+X*.745,X,.357,.048,GOLDEN,.018,42)
	drum(boiler+X*.769,X,.323,.039,0x1e3442,.013,46)
	arc(boiler+X*.787,X,.272,.019,STEEL2)
	for j in 12:
		bolt(boiler+X*.802+Y.rotated(X,TAU*j/12.)*.272,X,.023,GOLDEN)
	var front:=boiler+X*.803
	drum(front,X,.137,.026,LACQUER)
	star(front+X*.019,.111,GOLD_LIGHT,Basis(Y,PI*.5),5)
	var stack:=boiler+Vector3(.415,.364,0)
	lathe(stack,Y,[-.083,.0,-.083,.181,.019,.182,.098,.127,.201,.127,.327,.198,.39,.188,.397,.0],
		DEEP_TEAL,26)
	drum(stack+Y*.344,Y,.202,.074,trim)
	drum(stack+Y*.39,Y,.204,.044,GOLDEN)
	drum(stack+Y*.406,Y,.158,.037,DARK)
	var dome:=boiler+Vector3(-.323,.38,.0)
	drum(dome,Y,.154,.19,GOLDEN)
	orb(dome+Y*.091,Vector3(.149,.091,.149),GOLD_LIGHT)
	arc(dome+Y*.064,Y,.155,.014,LACQUER)
	var lamp:=boiler+Vector3(.761,.346,.0)
	drum(lamp,X,.119,.184,trim)
	drum(lamp+X*.088,X,.118,.058,GOLDEN)
	orb(lamp+X*.119,Vector3(.039,.088,.088),GLOW_B)
	for side:float in [-1,1]:
		rod(boiler+Vector3(-.628,.134,.37*side),boiler+Vector3(.57,.134,.37*side),.019,GOLD_LIGHT)
		for i in 4:
			var pos:=Vector3(-.83+i*.514,-.449 if i<3 else -.506,.473*side)
			var r:=.254 if i<3 else .198
			drum(pos,Z,r,.131,DARK,.021,32)
			drum(pos+Z*.046*side,Z,r*.919,.078,trim,.016,32)
			arc(pos+Z*.088*side,Z,r*.831,.016,GOLD_LIGHT,0,TAU,28)
			for j in 8:
				var dir:=X.rotated(Z,j*TAU/8.)
				rod(pos+Z*.091*side,pos+Z*.091*side+dir*(r*.77),.022,GOLDEN)
			drum(pos+Z*.088*side,Z,r*.311,.061,GOLD_LIGHT,.016,16)
			if i<3:
				bolt(pos+Vector3(.031,-.108,.163*side),Z*side,.035,GOLD_LIGHT)
		soft(Vector3(-.268,-.545,.612*side),Vector3(1.191,.069,.061),NICKEL,.027)
		drum(Vector3(1.212,-.273,.322*side),X,.081,.184,IRON)
		drum(Vector3(1.31,-.273,.322*side),X,.092,.057,DARK)
	for i in 9:
		var z:=(i-4.)*.111
		beam(Vector3(1.146,-.331,z*.793),Vector3(1.426-absf(z)*.21,-.668,z),.081,.059,trim,.011)
	soft(Vector3(1.369,-.659,0),Vector3(.126,.071,1.027),GOLDEN,.022)

func postmark():
	pose(-18,26,-5)
	# Фигурная деревянная рукоять и конверт с оттиском на почтовой марке.
	var card:=Vector3(.0,-.597,.0)
	var b:=Basis(Y,-.039)*Basis(X,-PI*.5)
	soft(card,Vector3(1.973,1.377,.053),PARCHMENT,.019,b)
	var f:=card+b.z*.031
	border(f,1.927,1.318,.013,HAZEL,b)
	var q:=f+b*Vector3(.547,.124,.004)
	foil(q,.617,.841,ALMOND,b)
	border(q+b.z*.003,.561,.772,.028,LACQUER,b)
	foil(q+b.z*.004,.474,.687,LACQUER,b)
	stamp(q+b*Vector3(0,.248,.007),"ПОЧТА",.109,ALMOND,.378,b,true)
	crest(q+b*Vector3(0,.036,.012),.101,ALMOND,LACQUER,b)
	stamp(q+b*Vector3(0,-.214,.007),"07",.163,ALMOND,.249,b,true)
	var ink:=f+b*Vector3(.196,-.207,.031)
	var sign_b:=b*Basis(Z,.28)
	for r:float in [.456,.411]:
		ring(ink,b.z,r,.019,.005,0x263e5f,42)
	for side:float in [-1,1]:
		foil(ink+sign_b.y*.124*side,.821,.018,0x263e5f,sign_b)
	stamp(ink+sign_b.z*.003,"17 • 01",.148,0x263e5f,.544,sign_b,true)
	stamp(ink+sign_b*Vector3(0,.251,.005),"ИНЕЙ",.099,0x263e5f,.44,sign_b,true)
	star(ink-sign_b.y*.26,.094,0x263e5f,sign_b,5)
	for j in 3:
		foil(ink+b*Vector3(.557,-.146+.059*j,.004),.34,.017,0x263e5f,b)
	var p:=card+Vector3(-.557,.088,.013)
	drum(p,Y,.425,.103,0x1d2341)
	drum(p+Y*.093,Y,.431,.139,GOLDEN,.036)
	lathe(p,Y,[.143,0.,.143,.404,.17,.398,.221,.329,.261,.251,.297,.249,
		.336,.201,.341,.0],PATINA,40)
	arc(p+Y*.188,Y,.379,.021,GOLD_LIGHT)
	arc(p+Y*.291,Y,.251,.022,GOLD_LIGHT)
	lathe(p,Y,[.279,.0,.279,.208,.369,.223,.412,.197,.484,.154,.592,.142,.721,.168,
		.853,.262,.911,.317,1.02,.357,1.114,.356,1.174,.326,1.25,.211,1.279,.0],0x853330,36)
	arc(p+Y*.429,Y,.19,.021,GOLDEN)
	arc(p+Y*.814,Y,.236,.014,GOLDEN)
	drum(p+Y*1.257,Y,.208,.074,GOLDEN)
	drum(p+Y*1.293,Y,.179,.048,WINE)
	star(p+Y*1.322,.142,GOLD_LIGHT,Basis(X,-PI*.5))
	drum(p+Z*.405+Y*.141,Z,.108,.073,TARNISH)
	stamp(p+Z*.445+Y*.141,"07",.081,PORCELAIN,.133,I,true)

func malachite():
	pose(-31,18,4)
	# Срез природного камня. Концентрические зоны роста заканчиваются
	# на границе одного и того же среза. Наружная корка остаётся грубой.
	var rock:=PackedVector2Array([Vector2(-.896,-.601),Vector2(-.994,-.079),Vector2(-.854,.377),
		Vector2(-.357,.773),Vector2(.171,.838),Vector2(.672,.542),Vector2(.908,.183),
		Vector2(.892,-.474),Vector2(.659,-.713),Vector2(-.457,-.713)])
	var front:=Vector3(.0,.0,.211)
	var verts:=[]
	for p in rock:
		verts.append(p.x)
		verts.append(p.y)
	relief(front-Z*.024,verts,1.,0x063e3e,I,.052)
	for j in rock.size():
		var a:=front+Vector3(rock[j-1].x,rock[j-1].y,.0)
		var d:=front+Vector3(rock[j].x,rock[j].y,.0)
		var back_a:=a*1.029-Z*(.513+.136*cos(j-1.))
		var back_d:=d*1.029-Z*(.513+.136*cos(j))
		var mound:=a.lerp(d,.46)*1.149-Z*.203
		var n:=(a-d).cross(Z).normalized()
		var base:int=[0x087152,0x106854,0x0d6141,0x08846a,0x087151][j%5]
		tri(a,d,mound,(n+Z*.31).normalized(),base)
		tri(a,mound,back_a,n,0x094232)
		tri(d,mound,back_d,n,0x17533d)
		tri(back_a,back_d,mound,(n-Z*.271).normalized(),0x077451)
		rod(a,d,.009,0x1d9a74)
		for k in 6:
			var t:=float(k)/6.
			var p:=a.lerp(d,t)
			var radius:=.037+.021*sin(k*1.3+j*3.1)
			orb(p.lerp(mound,.491+.163*sin(k+1.6*j)),Vector3(radius,radius,radius*.931),
				0x228357 if (k+j)%3 else PATINA,I,7)
	var sites:=[[-.577,.34,.711,.523,-.464],[.429,.543,.611,.41,.122],[-.562,-.569,.596,.572,.339],
		[.777,-.29,.631,.61,.163],[.021,-.088,.511,.433,-.37],[-.193,-.127,.254,.266,.795],
		[.351,-.625,.307,.236,-.148],[-.947,-.063,.226,.261,.3]]
	var idx:=0
	for site in sites:
		var b:=Transform2D(float(site[4]),Vector2(site[0],site[1]))
		var colors:=[0x07382a,0x087649,0x099d63,0x60cc85,0x0a8356,0x126745,0x70d584,
			0x1b9863,0x2cab60,0x025641,0x167951,0x78cd8b,0x08895a,0x034e3e,0x168355,
			0x44b66c,0x135641,0x219e62,0x8eda8e,0x127b52,0x05503e,0x06332d]
		var depth:=.214+.007*idx
		for i in colors.size():
			var boundary:=PackedVector2Array()
			var radius:=1.-float(i)/colors.size()
			for k in 48:
				var a:=TAU*k/48.
				var r:=radius*(.966+.051*sin(3*a+idx)+.041*sin(5*a+idx*.7)+.017*sin(11*a+i*.21))
				boundary.append(b*Vector2(site[2]*r*cos(a),site[3]*r*sin(a)))
			var sections:=Geometry2D.intersect_polygons(boundary,rock)
			for poly:PackedVector2Array in sections:
				var faces:=Geometry2D.triangulate_polygon(poly)
				for k in range(0,faces.size(),3):
					var p:=poly[faces[k]]
					var d:=poly[faces[k+1]]
					var e:=poly[faces[k+2]]
					tri(Vector3(p.x,p.y,depth),Vector3(d.x,d.y,depth),Vector3(e.x,e.y,depth),Z,colors[i])
			depth+=.00026
		idx+=1
	var plinth:=Vector3(-.031,-.774,-.064)
	soft(plinth,Vector3(1.973,.21,1.041),HAZEL,.057)
	soft(plinth+Y*.091,Vector3(1.899,.087,.997),GOLDEN,.027)
	var f:=plinth+Z*.526
	soft(f,Vector3(1.26,.199,.067),GOLD_LIGHT,.031)
	stamp(f+Z*.038,"МАЛАХИТ",.103,0x253e38,.893,I,true)
	for s:float in [-1,1]:
		bolt(f+Z*.041+X*.536*s,Z,.029,PATINA)

func torch():
	pose(-42,14,24)
	# Ручной фонарик с рифлёным тубусом, ползунком и узкой кожаной петлёй.
	drum(Vector3(-.263,0,0),X,.27,1.319,DEEP_TEAL,.043)
	for i in 28:
		var b:=Basis(X,i*TAU/28.)
		var p:=b.y*.273
		rod(p-X*.781,p+X*.239,.021,TARNISH,10)
	for h:float in [-.919,-.798,.235,.312]:
		drum(X*h,X,.302,.073,GOLDEN,.017)
	arc(-X*.846,X,.296,.016,GOLD_LIGHT)
	soft(Vector3(-.211,.218,.193),Vector3(.579,.097,.171),GOLDEN,.043,Basis(X,.72))
	soft(Vector3(-.209,.251,.22),Vector3(.413,.087,.124),WINE,.031,Basis(X,.72))
	soft(Vector3(-.136,.281,.267),Vector3(.211,.067,.124),VERMILION,.024,Basis(X,.72))
	for i in 4:
		drum(Vector3(-.193+.036*i,.304,.288),Vector3(.0,-.669,.743),.011,.092,CU,.006,8)
	lathe(O,X,[.298,.0,.298,.257,.397,.291,.527,.377,.659,.471,.803,.487,.884,.442,.884,.0],
		PATINA,42)
	for i in 16:
		var b:=Basis(X,i*TAU/16.)
		rod(X*.334+b.y*.27,X*.691+b.y*.479,.017,GOLDEN)
	drum(X*.787,X,.503,.163,0x19595a,.024,48)
	drum(X*.898,X,.516,.149,GOLDEN,.035,48)
	arc(X*.976,X,.464,.033,GOLD_LIGHT,0,TAU,48)
	arc(X*.955,X,.417,.027,DEEP_TEAL,0,TAU,48)
	# Два слоя отражателя, большая скруглённая линза и маленькая лампа.
	var b:=Basis(Y,PI*.5)
	var c:=X*.979
	drum(c,X,.396,.023,NICKEL,.01,48)
	for i in 20:
		var a:=b*Basis(Z,i*TAU/20.)
		var t:=c+X*.014
		tri(t,t+a*Vector3(-.058,.379,0),t+a*Vector3(.058,.379,0),X,
			0x6da6b6 if i%2 else 0xe9f9f8)
	orb(c+X*.031,Vector3(.078,.25,.25),0xeccf8b,I,32)
	orb(c+X*.082,Vector3(.078,.174,.174),GLOW_B,I,32)
	mark(c+X*.167,"spark",.206,GLOW_I,b)
	arc(c+X*.032,X,.333,.028,STEAM,-.14,1.627,22)
	arc(-X*1.019,Z,.109,.029,GOLD_LIGHT)
	var strap:=[]
	for i in 29:
		var t:=float(i)/28.
		strap.append(Vector3(-1.093-.195*sin(TAU*t)+.257*sin(t*PI),-.053-.641*sin(t*PI),
			.061*cos(t*PI)+.061*sin(t*TAU)))
	hose(strap,.039,0x693027,12)
	drum(Vector3(-1.078,-.143,.0),Y,.082,.117,CU)

func map():
	pose(-9,6,-7)
	# Складной маршрутный лист. Рисунок переходит через все четыре сгиба.
	soft(O,Vector3(2.161,1.674,.097),0xd69e62,.029)
	var front:=Z*.052
	foil(front,2.117,1.627,PARCHMENT)
	border(front+Z*.002,2.047,1.551,.019,HAZEL)
	border(front+Z*.002,1.999,1.484,.008,PATINA)
	var pole:=front+Vector3(-.219,-.031,.006)
	drum(pole,Z,.681,.008,0x76b8b8,.003,64)
	ring(pole+Z*.009,Z,.684,.019,.005,DEEP_TEAL,64)
	for j in 4:
		ring(pole+Z*.007,Z,.143+.151*j,.007,.002,0xb6e1d3,64)
	for j in 12:
		var b:=Basis(Z,j*TAU/24.)
		foil(pole+Z*.009,1.334,.006,0xabdfd1,b)
	var islands:=[
		[-.594,.231,-.504,.409,-.353,.538,-.137,.618,.074,.623,.251,.544,.246,.418,.143,.397,
		.095,.326,-.031,.276,-.092,.339,-.146,.218,-.297,.143,-.488,.191,-.511,.079],
		[-.607,-.196,-.56,-.046,-.437,-.081,-.39,.012,-.232,.008,-.216,-.101,-.096,-.068,.011,-.21,
		-.173,-.284,-.206,-.377,-.271,-.408,-.269,-.521,-.39,-.476,-.529,-.349],
		[.324,-.516,.422,-.327,.371,-.199,.181,-.137,.159,.044,.094,.103,.188,.225,.309,.139,
		.391,.19,.483,.305,.594,.159,.557,.006,.624,-.119,.576,-.242,.532,-.361,.479,-.421]]
	for coords:Array in islands:
		relief(pole+Z*.016,coords,1.,0xf5dfaa,I,.009)
		for j in range(0,coords.size(),2):
			line2(pole+Z*.021,Vector2(coords[j-2],coords[j-1]),Vector2(coords[j],coords[j+1]),.007,DEEP_TEAL)
	for j in 7:
		var p:=pole+Vector3(-.416+j*.081,.338+sin(j*3.4)*.03+.035*j,.023)
		tri(p-X*.062,p+Y*.099,p+X*.062,Z,0x739788)
		tri(p+Y*.099,p+X*.048,p-Y*.002,Z,DEEP_TEAL)
		tri(p+Y*.099,p+Vector3(-.02,.067,.002),p+Vector3(.02,.067,.002),Z,PORCELAIN)
	var path:=[Vector2(-.419,-.249),Vector2(-.247,-.177),Vector2(-.156,.014),Vector2(.031,.066),
		Vector2(.19,-.046),Vector2(.332,-.044),Vector2(.445,.075)]
	for i in range(1,path.size()):
		var p:Vector2=path[i-1]
		var q:Vector2=path[i]
		for k in 3:
			line2(pole+Z*.031,p.lerp(q,k/3.),p.lerp(q,(k+.667)/3.),.023,LACQUER)
	for i in [0,6]:
		var p:=pole+Vector3(path[i].x,path[i].y,.036)
		drum(p,Z,.062,.007,LACQUER,.003,18)
		drum(p+Z*.006,Z,.031,.008,PORCELAIN,.003,16)
	foil(pole+Vector3(-.322,-.375,.032),.349,.109,PARCHMENT)
	foil(pole+Vector3(.442,.227,.034),.461,.103,PARCHMENT)
	stamp(pole+Vector3(-.322,-.375,.038),"ИНЕЙ",.081,DEEP_TEAL,.321,I,true)
	stamp(pole+Vector3(.443,.23,.041),"ЗАРЕЧЬЕ",.076,DEEP_TEAL,.429,I,true)
	var rose:=front+Vector3(.718,.447,.016)
	ring(rose,Z,.168,.011,.005,HAZEL,28)
	for i in 8:
		var b:=Basis(Z,i*TAU/8.)
		var r:=.209 if i%2==0 else .109
		tri(rose,rose+b.x*.037,rose+b.y*r,Z,LACQUER)
		tri(rose,rose-b.x*.037,rose+b.y*r,Z,DEEP_TEAL)
	var info:=front+Vector3(.705,-.112,.017)
	foil(info,.511,.538,0xecc994)
	border(info+Z*.002,.522,.551,.012,HAZEL)
	stamp(info+Vector3(.0,.158,.004),"ПОЛЯРНАЯ",.062,HAZEL,.433,I,true)
	stamp(info+Vector3(.0,.047,.004),"КАРТА",.092,DEEP_TEAL,.411,I,true)
	crest(info+Vector3(.0,-.136,.007),.091,LACQUER,PARCHMENT)
	for j in 5:
		foil(info+Vector3(-.211+j*.104,-.372,.015),.103,.039,DEEP_TEAL if j%2==0 else PORCELAIN)
	paper_notes(info+Vector3(.0,-.501,.018),.471,2,.07,HAZEL)
	for j in 3:
		var x:=-.472+j*.447
		var point:=Vector3(x,.0,.082)
		for k in 2:
			foil(point+X*.006*k,.004,1.619,0xc29661 if k==0 else 0xffe6ac)
