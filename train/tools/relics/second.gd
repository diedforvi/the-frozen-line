extends "res://train/tools/relics/museum.gd"

func sonde():
	pose(-18,10,-10)
	# Секции оболочки сшиты из оранжевой и белой ткани. Радиоблок с датчиками.
	var center:=Vector3(0,.558,0)
	var profile:=[-.844,.083,-.759,.167,-.621,.312,-.476,.473,-.306,.589,
		-.137,.669,.0,.691,.154,.682,.295,.642,.431,.564,.557,.439,.636,.307,.694,.131,.708,0.]
	for j in 12:
		var col:=0xff7626 if j%2==0 else PORCELAIN
		for k in 4:
			var a:=(j+k*.25)*TAU/12
			var p:=Z.rotated(Y,a)
			var q:=Z.rotated(Y,a+TAU/48)
			for i in range(0,profile.size()-2,2):
				var r:float=profile[i+1]
				var s:float=profile[i+3]
				var top:=center+Y*float(profile[i+2])
				var bot:=center+Y*float(profile[i])
				var lo:=maxi(0,i-2)
				var hi:=mini(profile.size()-2,i+4)
				var u:float=profile[i+2]-profile[lo]
				var v:float=profile[hi]-profile[i]
				var dn:=Y*(float(profile[lo+1])-s)
				var up:=Y*(r-float(profile[hi+1]))
				_patch(bot+p*r,top+p*s,top+q*s,bot+q*r,
					(p*u+dn).normalized(),(p*v+up).normalized(),(q*v+up).normalized(),(q*u+dn).normalized(),col)
		var seam:=[]
		for i in range(0,profile.size(),2):
			seam.append(center+Y*float(profile[i])+Z.rotated(Y,j*TAU/12.)*float(profile[i+1]))
		hose(seam,.008,0xe6a45e,6)
	drum(center+Y*.666,Y,.155,.066,VERMILION)
	lathe(center,Y,[-.162,.674,-.057,.702,.042,.702,.083,.695],VERMILION,44)
	arc(center+Y*.038,Y,.702,.011,PARCHMENT,0,TAU,42)
	var brand:=center+Vector3(.069,-.066,.694)
	drum(brand,Z,.174,.046,PORCELAIN)
	drum(brand+Z*.022,Z,.137,.029,DEEP_TEAL)
	stamp(brand+Z*.038,"07",.102,PORCELAIN,.201,I,true)
	drum(center-Y*.831,Y,.132,.093,DEEP_TEAL)
	var base:=Vector3(.0,-.979,.0)
	for a:float in [-1,1]:
		for s:float in [-1,1]:
			rod(Vector3(.088*a,-.303,.066*s),base+Vector3(.247*a,.236,.163*s),.012,PATINA)
			rod(base+Vector3(.343*a,.088,.101*s),base+Vector3(.451*a,.392,.201*s),.01,STEEL2)
			orb(base+Vector3(.451*a,.392,.201*s),Vector3.ONE*.031,GOLDEN)
	soft(base,Vector3(.608,.511,.413),0x22638b,.045)
	soft(base+Y*.212,Vector3(.654,.127,.459),PARCHMENT,.03)
	soft(base-Y*.233,Vector3(.634,.096,.436),GOLDEN,.019)
	var fac:=base+Z*.211
	soft(fac-X*.075,Vector3(.353,.224,.046),DEEP_TEAL,.019)
	for i in 4:
		soft(fac+Vector3(-.075,.069-i*.046,.026),Vector3(.304,.022,.028),STEEL2,.006)
	drum(fac+X*.192,Z,.068,.071,GOLDEN)
	orb(fac+X*.192+Z*.043,Vector3(.044,.044,.022),GLOW_A)
	for s:float in [-1,1]:
		drum(base+X*.316*s,X,.104,.082,IRON)
		var fin:=base+X*.462*s
		var b:=Basis(Z,-s*.105)*Basis(X,-.524)
		box(fin,Vector3(.283,.273,.066),GOLDEN,.009,b)
		for j in 3:
			foil(fin+b*Vector3(.081*(j-1),0,.034),.072,.243,BLUE_VELVET,b)
			for k in 4:
				foil(fin+b*Vector3(.081*(j-1),-.073+k*.047,.035),.069,.008,LENS,b)
	rod(base-Y*.249,base-Y*.373,.018,NICKEL)
	orb(base-Y*.386,Vector3(.061,.053,.058),GOLD_LIGHT)

func herbarium():
	pose(-13,-4,6)
	var green:=0x265642
	var binding:=0x225d54
	for s:float in [-1,1]:
		var c:=Vector3(.578*s,0,.0)
		soft(c,Vector3(1.184,1.563,.208),binding,.043)
		soft(c+Z*.105,Vector3(1.103,1.486,.144),PARCHMENT,.039)
		for i in 4:
			soft(c+Z*(.173+i*.021)+X*(i*.008*s),Vector3(1.088,1.45,.026),0xd6ac74 if i%2==0 else 0xffe6b2,.009)
		var page:=c+Z*.253
		border(page,1.029,1.385,.01,0xad8752)
		for j in 7:
			foil(page+Vector3(.449*s,-.569+.196*j,.002),.037,.013,0xb28956)
		for j in 2:
			var f:float=1.-2*j
			var v:=c+Vector3(.527*s,.709*f,.194)
			tri(v+X*.02*s,v-X*.124*s,v-Y*.119*f,Z,GOLDEN)
	for j in 6:
		drum(Vector3(.0,-.507+j*.189,.218),X,.017,.155,HAZEL,.004,12)
	var a:=Vector3(-.572,0,.254)
	stamp(a+Y*.531,"ГЕРБАРИЙ",.098,green,.862,I,true)
	stamp(a+Y*.401,"ЗАПОЛЯРЬЕ",.063,HAZEL,.72)
	foil(a+Y*.321,.758,.009,HAZEL)
	stamp(a-Y*.598,"ЛИСТ 09",.061,HAZEL,.676)
	# Сухие веточки и ягоды на первой странице.
	var twig:=a+Vector3(-.02,-.113,.016)
	for s:float in [-1,1]:
		var branch:=Basis(Z,.43*s)
		var c:=twig+X*.147*s
		rod(twig-Y*.389,c+Y*.144,.014,0x80642f)
		for i in 3:
			var node:=twig.lerp(c,.47+i*.261)+Y*(-.152+i*.079)
			var b:=Basis(Z,-s*(.92+i*.26))
			leaf(node+b.y*.121,.289,.118,green if i==0 else 0x759337,b)
			rod(node,node+b.y*.241,.006,0xd3c571)
		for i in 7:
			var u:=X.rotated(Z,i*TAU/7)*.069
			var fruit:=c+u+Y*.149+Z*.021
			orb(fruit,Vector3(.059,.071,.036),0xff912e if i%2 else 0xcc432b,branch,12)
			orb(fruit+Vector3(-.013,.019,.032),Vector3(.013,.013,.008),0xffcb71,I,10)
		orb(c+Y*.15+Z*.055,Vector3(.07,.07,.027),0xe7651a)
	for i in 5:
		var b:=Basis(Z,-1.23+i*.62)
		leaf(twig+Y*.123+b.y*.131,.321,.117,green,b)
	foil(twig-Y*.285+Z*.035,.258,.047,PAPER,Basis(Z,-.182))
	# Несколько прессованных цветов под тонкими полосками бумаги.
	var q:=Vector3(.568,.014,.254)
	for i in 3:
		var start:=q+Vector3(.037,-.469,.021)
		var flower:=q+Vector3(-.251+.249*i,.183+sin(i*2.8+.022)*.084+.139*(i%2),.058+.016*i)
		rod(start,flower,.012,0x407039)
		for s:float in [-1,1]:
			var b:=Basis(Z,s*(.727+.101*i))
			var root:=start.lerp(flower,.256+i*.104)
			leaf(root+b.y*.134,.308,.112,0x4e8848 if s>0 else green,b)
			rod(root,root+b.y*.245,.004,0xb9c66d)
		for j in 5:
			var b:=Basis(Z,j*TAU/5.+i)
			orb(flower+b.y*.102,Vector3(.062,.093,.017),0x935ace if (j+i)%2 else 0x6a489d,b,14)
			leaf(flower+b.y*.087+Z*.019,.117,.048,0xe5aded,b)
		orb(flower+Z*.017,Vector3(.049,.049,.025),SUN)
		for j in 5:
			orb(flower+Z*.047+Y.rotated(Z,j*TAU/5.)*.037,Vector3.ONE*.013,ALMOND,I,8)
	foil(q+Vector3(0,-.324,.062),.361,.051,PAPER,Basis(Z,.091))
	foil(q-Y*.517,.754,.01,0xad8752)
	paper_notes(q-Y*.608,.715,1,.121,HAZEL)

func pen():
	pose(-18,21,-4)
	# Чернильница из синего стекла, перьевая ручка и отрезок бумажной ленты.
	var stand:=Vector3(-.202,-.532,.0)
	soft(stand,Vector3(1.489,.174,.917),HAZEL,.066)
	soft(stand+Y*.059,Vector3(1.449,.102,.893),GOLDEN,.035)
	soft(stand+Y*.119,Vector3(1.349,.109,.791),RED_OAK,.028)
	var well:=stand+Vector3(-.303,.396,.0)
	soft(well,Vector3(.654,.468,.595),0x163f6b,.127)
	soft(well+Y*.153,Vector3(.529,.251,.506),0x115e87,.098)
	drum(well+Y*.278,Y,.234,.141,GOLDEN)
	ring(well+Y*.361,Y,.244,.056,.091,GOLD_LIGHT,32)
	drum(well+Y*.341,Y,.201,.031,DARK)
	var cartouche:=well+Z*.299
	soft(cartouche,Vector3(.39,.221,.044),PARCHMENT,.021)
	border(cartouche+Z*.024,.359,.193,.011,PATINA)
	stamp(cartouche+Z*.026,"ТЕЛЕГРАФ",.058,BLUE_VELVET,.328,I,true)
	foil(cartouche+Y*.056+Z*.024,.259,.009,BLUE_VELVET)
	foil(cartouche-Y*.056+Z*.024,.259,.009,BLUE_VELVET)
	var seal:=well+Vector3(.744,-.085,.106)
	drum(seal,Y,.181,.113,GOLDEN)
	for j in 21:
		drum(seal+X.rotated(Y,j*TAU/21.)*.18,Y,.015,.077,PATINA,.004,8)
	drum(seal+Y*.058,Y,.153,.029,DEEP_TEAL)
	star(seal+Y*.077,.128,GOLD_LIGHT,Basis(X,-PI*.5))
	var b:=Basis(Z,-.686)*Basis(X,-.064)
	var nib:=Vector3(.066,.043,.144)
	lathe(nib,b.y,[.052,0.,.052,.131,.141,.129,.222,.102,.366,.112,.51,.111,1.264,.111,
		1.318,.11,1.371,.077,1.389,.001],0x104e56,28)
	for h:float in [.065,.312,.384,1.203,1.263]:
		drum(nib+b.y*h,b.y,.143,.044,GOLD_LIGHT,.008,28)
	drum(nib+b.y*.765,b.y,.141,.769,0x6a2a27,.026,30)
	for j in 8:
		var radial:=b*X.rotated(Y,j*TAU/8.)
		rod(nib+radial*.141+b.y*.456,nib+radial*.141+b.y*1.117,.005,0xb86639)
	var clip:=nib+b*Vector3(.066,.99,.147)
	soft(clip,Vector3(.064,.491,.044),GOLDEN,.021,b)
	orb(clip-b.y*.223,Vector3(.048,.051,.041),GOLD_LIGHT,b,12)
	relief(nib,[-.109,.083,-.098,-.047,-.14,-.138,-.091,-.231,0,-.389,.091,-.231,.14,-.138,.098,-.047,.109,.083],1.,GOLD_LIGHT,b,.065)
	drum(nib-b.y*.126+b.z*.034,b.z,.034,.014,WINE,.004,18)
	foil(nib-b.y*.255+b.z*.034,.012,.207,WINE,b)
	for s:float in [-1,1]:
		leaf(nib+b*Vector3(.067*s,-.133,.042),.148,.033,PATINA,b*Basis(Z,-s*.125))
	var paper:=stand+Vector3(.063,.023,.47)
	soft(paper,Vector3(1.244,.189,.031),PARCHMENT,.009)
	var notes:=[1,1,3,1,3,3,1,1,3,1,1,3,3]
	var x:=-.552
	for code:float in notes:
		foil(paper+Vector3(x+code*.014,.0,.017),code*.028,.037,DEEP_TEAL)
		x+=.037+code*.028

func snowflake():
	pose(17,21,9)
	# Зубцы состоят из двойных клиньев. Светлые и тёмные грани преломляют
	# свет по-разному, как у гранёного стекла.
	var palette:=[0x239de5,0x97eaff,0x5ec6f9,0xc0fbff,0x86a8fc,0x41bfe3]
	for j in 6:
		var b:=Basis(Z,j*TAU/6.)
		_blade(O,b,.121,1.087,palette[j])
		for side:float in [-1,1]:
			var arm:=b*Basis(Z,side*.73)
			_blade(b.y*.487,arm,.088,.431,palette[(j+3)%6])
			_blade(b.y*.724,arm,.046,.244,palette[(j+2)%6])
			_blade(b.y*.269,b*Basis(Z,side*1.09),.058,.294,palette[(j+4)%6])
		var cap:=b.y*.949+Z*.061
		cyl(cap,Z,.076,.064,0x92e4ff,6,.037)
		foil(cap+Z*.034,.033,.035,GLOW_I,b*Basis(Z,.76))
	gemstone(O+Z*.027,.316,.231,[0x195dcd,0x88fcff,0x55c6ff,0xc0ffff,0x668fee,0x3e9ee9],I,12)
	star(Z*.265,.114,GLOW_I,I,6)
	for i in [0,2,4]:
		var b:=Basis(Z,i*TAU/6.)
		mark(b*Vector3(.041,.734,.124),"spark",.088,GLOW_I)

func _blade(c:Vector3,b:Basis,r:float,h:float,col:int):
	var start:=c
	var p:=start+b.y*h*.237+b.z*r*.963
	var q:=start+b.y*h*.829+b.z*r*.689
	var tip:=start+b.y*h
	for s:float in [-1,1]:
		var a:=start+b.y*h*.124+b.x*r*s
		var d:=start+b.y*h*.825+b.x*r*s*.671
		var normal:=(b.x*s*.699+b.z*.779).normalized()
		tri(start,p,a,normal,col)
		_paint(col if s>0 else 0x9fe5ff).quad(a,p,q,d,normal)
		tri(q,d,tip,(normal+b.y*.451).normalized(),GLOW_D if s>0 else 0x5a92df)
		_paint(0x256abc).quad(a,d,d-b.z*r*.402,a-b.z*r*.464,b.x*s)
		tri(d,d-b.z*r*.402,tip,b.x*s,0x367cca)
	rod(p,q,.005,GLOW_I,6)

func thermometer():
	pose(-16,7,19)
	# Белая эмалевая шкала в латунном корпусе. Видна отметка низкой температуры.
	var outline:=[-.431,-.912,-.431,.947,-.318,1.069,-.186,1.069,-.101,1.125,
		.0,1.14,.101,1.125,.186,1.069,.318,1.069,.431,.947,.431,-.912,.31,-1.043,
		.191,-1.043,.114,-1.121,.0,-1.149,-.114,-1.121,-.191,-1.043,-.31,-1.043]
	relief(O,outline,1.,PATINA,I,.21)
	relief(Z*.098,outline,.964,GOLD_LIGHT,I,.077)
	relief(Z*.139,outline,.887,DEEP_TEAL,I,.041)
	soft(Z*.176,Vector3(.611,1.784,.041),PORCELAIN,.014)
	var f:=Z*.199
	stamp(f+Y*.758,"°С",.148,DEEP_TEAL,.157,I,true)
	for j in 31:
		var y:=.558-j*.037
		var thick:=.023 if j%5==0 else .009
		var width:=.089 if j%5==0 else .061
		for s:float in [-1,1]:
			foil(f+Vector3((.052+width*.5)*s,y,0),width,thick,LACQUER if j<10 else DEEP_TEAL)
		if j%5==0:
			var deg:=20-2*j
			var x:=-.225 if j%10==0 else .225
			stamp(f+Vector3(x,y,.002),str(deg),.07,LACQUER if deg>0 else DEEP_TEAL,.142)
	for y in [-.981,.981]:
		bolt(Vector3(.0,y,.166),Z,.046,GOLD_LIGHT)
	soft(f+Z*.022,Vector3(.081,1.32,.061),0x92bacc,.028)
	soft(f+Vector3(.0,-.339,.057),Vector3(.051,.553,.027),CHERRY,.013)
	orb(f+Vector3(.0,-.719,.042),Vector3(.142,.147,.079),GOLDEN)
	orb(f+Vector3(.0,-.701,.101),Vector3(.106,.133,.067),0xe72e27)
	foil(f+Vector3(.016,.073,.071),.009,1.112,PORCELAIN)
	for s:float in [-1,1]:
		star(Vector3(.34*s,.0,.173),.041,GOLD_LIGHT)
		for y in [-.76,.751]:
			star(Vector3(.342*s,y,.166),.043,GOLD_LIGHT)
	arc(Vector3(0,1.169,-.011),Z,.138,.029,GOLD_LIGHT,0.,TAU,24)

func record():
	pose(-13,15,8)
	# Чёрная шеллачная пластинка в конверте с литографией духового оркестра.
	var disc:=Vector3(.459,.071,.043)
	drum(disc,Z,.917,.052,0x10162c,.023,88)
	var v:=disc+Z*.027
	for i in 28:
		var r:=.378+i*.0184
		ring(v,Z,r,.0041,.002,0x323d59 if i%7 else 0x666879,82)
	for j in 2:
		var a:=.936+j*PI
		for i in 9:
			var p:=v+Z*.003
			var d:=.033*i
			var left:=X.rotated(Z,a+d)
			var right:=X.rotated(Z,a+d+.032)
			var col:int=[0x28324d,0x273b54,0x38556b,0x577383,0x405b75,0x384465,0x2d3d5c,0x293d53,0x21243c][i]
			_paint(col).quad(p+left*.374,p+left*.884,p+right*.884,p+right*.374,Z)
		for i in 28:
			var r:=.389+i*.0174
			arc(v+Z*.005,Z,r,.003,0x232643,a,a+.297,9)
	drum(v+Z*.005,Z,.362,.014,0xd6462d,.004,46)
	drum(v+Z*.014,Z,.337,.009,ALMOND,.003,42)
	drum(v+Z*.018,Z,.311,.009,0xc5332e,.003,42)
	stamp(v+Vector3(0,.154,.025),"ОРКЕСТР",.077,PARCHMENT,.451,I,true)
	stamp(v+Vector3(0,-.159,.025),"СТРЕЛА",.068,ALMOND,.426,I,true)
	drum(v+Z*.026,Z,.067,.009,GOLDEN,.003,18)
	drum(v+Z*.034,Z,.034,.011,DARK,.003,18)
	for s:float in [-1,1]:
		foil(v+Vector3(.191*s,0,.026),.178,.009,GOLD_LIGHT)
	var cover:=Vector3(-.828,.007,.13)
	var b:=Basis(Z,.028)
	soft(cover,Vector3(1.37,1.986,.081),WINE,.028,b)
	var f:=cover+b.z*.041
	border(f,1.296,1.903,.016,PARCHMENT,b)
	border(f,1.227,1.846,.008,GOLDEN,b)
	foil(f+b.z*.002,1.166,1.061,0x202c52,b)
	stamp(f+b*Vector3(0,.741,.007),"ДЖАЗ",.212,PARCHMENT,1.041,b,true)
	stamp(f+b*Vector3(0,-.669,.007),"СЕВЕРНЫЙ",.106,PARCHMENT,1.077,b,true)
	stamp(f+b*Vector3(0,-.802,.007),"ЭКСПРЕСС",.073,0xf09a55,.904,b)
	var p:=f+b*Vector3(.0,.0,.012)
	drum(p,b.z,.474,.009,0xd54436,.003,42)
	drum(p+b.z*.003,b.z,.398,.008,0xf47730,.002,42)
	for j in 9:
		foil(p+b*Vector3(-.476+.034*j,-.422+.087*j,.011),.189,.016,PARCHMENT,b)
	var trumpet:=b*Basis(Z,.524)
	relief(p+b.z*.018,[-.518,.062,.157,.062,.288,.128,.455,.289,.478,.281,.478,-.176,
		.456,-.181,.295,-.043,.163,-.009,-.518,-.009],1.,GOLD_LIGHT,trumpet,.006)
	arc(p+trumpet*Vector3(-.016,-.062,.018),trumpet.z,.17,.028,GOLD_LIGHT,PI,TAU,18)
	for j in 3:
		foil(p+trumpet*Vector3(-.186+.089*j,.049,.026),.039,.292,GOLD_LIGHT,trumpet)
		foil(p+trumpet*Vector3(-.186+.089*j,.197,.028),.071,.021,PORCELAIN,trumpet)
	star(p+b*Vector3(-.274,.339,.022),.119,ALMOND,b)
	star(p+b*Vector3(.33,-.377,.022),.076,ALMOND,b)

func bridge():
	pose(-14,7,-9)
	# Колодка с шёлковыми лентами и рельефным пролётом моста на медальоне.
	var top:=Vector3(.0,.758,0)
	soft(top,Vector3(1.11,.562,.133),GOLDEN,.051)
	for i in 25:
		var col:=MARINE if i<5 or i>19 else LACQUER
		if i in [3,4,8,9,15,16,20,21]:
			col=PARCHMENT if i in [8,9,15,16] else GOLD_LIGHT
		soft(top+Vector3((i-12)*.041,.014,.078),Vector3(.043,.521,.048),col,.017)
	for y in [-.247,.273]:
		drum(top+Y*y+Z*.077,X,.056,1.139,GOLD_LIGHT)
	arc(top-Y*.394,Z,.154,.046,GOLDEN)
	var c:=Vector3(.0,-.385,.0)
	var contour_points:=[]
	for i in 32:
		var p:=Y.rotated(Z,i*TAU/32.)*(.761 if i%2==0 else .624)
		contour_points.append(p.x)
		contour_points.append(p.y)
	relief(c,contour_points,1.,PATINA,I,.118)
	relief(c+Z*.072,contour_points,.957,GOLD_LIGHT,I,.049)
	drum(c+Z*.107,Z,.63,.156,GOLDEN,.062,52)
	var d:=c+Z*.178
	drum(d,Z,.566,.052,DEEP_TEAL,.019,48)
	arc(d+Z*.029,Z,.521,.016,GOLD_LIGHT,0,TAU,44)
	var f:=d+Z*.038
	drum(f,Z,.425,.025,0x368ba2,.009,44)
	drum(f+Vector3(.0,.127,.013),Z,.212,.019,ORANGE,.006,32)
	relief(f+Z*.028,[-.403,-.068,-.21,.213,-.15,.095,.049,.256,.215,.039,.267,.137,.41,-.059],1.,PARCHMENT)
	for j in 4:
		foil(f+Vector3(.0,-.141-j*.049,.036),.651-.078*j,.017,0x8ddcec)
	for s:float in [-1,1]:
		var pier:=f+Vector3(s*.296,-.101,.061)
		soft(pier,Vector3(.066,.279,.042),GOLDEN,.009)
		soft(pier-Y*.119,Vector3(.109,.041,.046),GOLD_LIGHT,.009)
	for j in 8:
		var x:=-.362+j*.09
		var y:=.129*(1.-pow(x/.361,2))
		var y2:=.129*(1.-pow((x+.09)/.361,2))
		var p:=f+Vector3(x,y,.071)
		rod(p,p+Vector3(.09,y2-y,.0),.019,GOLD_LIGHT)
		rod(p,f+Vector3(x+.09,-.057,.069),.012,GOLDEN)
		rod(p,f+Vector3(x,-.057,.068),.012,GOLD_LIGHT)
	soft(f+Vector3(.0,-.065,.071),Vector3(.902,.057,.046),GOLD_LIGHT,.012)
	for i in 9:
		var b:=Basis(Z,(i-4.)*.257)
		star(f+b.y*.473+Z*.026,.024 if i!=4 else .043,GOLD_LIGHT,b,5)
	soft(f-Y*.398+Z*.051,Vector3(.963,.178,.057),GOLDEN,.027)
	soft(f-Y*.398+Z*.074,Vector3(.927,.148,.036),LACQUER,.023)
	stamp(f-Y*.398+Z*.097,"МОСТОСТРОИТЕЛЬ",.071,PORCELAIN,.882,I,true)

func lantern():
	pose(-23,13,5)
	# Спасательная лампа. Линза из красного стекла и каркас с поперечинами.
	var foot:=Vector3(.0,-.643,.0)
	lathe(foot,Y,[-.165,0.,-.165,.431,-.133,.459,-.051,.473,.016,.434,.071,.401,.145,.431,.198,.421,.209,.0],
		DEEP_TEAL,42)
	arc(foot-Y*.061,Y,.457,.029,GOLDEN,0,TAU,44)
	drum(foot+Y*.141,Y,.462,.132,GOLDEN,.044,44)
	var lens:=Y*-.049
	lathe(lens,Y,[-.405,.058,-.404,.314,-.369,.371,-.247,.389,.24,.384,.319,.353,.389,.302,.391,.0],
		0xdd2531,36)
	for i in 11:
		var y:=-.327+i*.061
		var col:int=[0x99162b,0xdb1732,0xec271e,0xff4631,0xff6d3c,0xff9a41,0xff6224,0xff4223,0xda1829,0xc41934,0xbc122c][i]
		drum(lens+Y*y,Y,.393+.023*cos(y*6.),.058,col|E if i in [4,5,6] else col,.013,40)
	for i in 7:
		var b:=Basis(Y,(i+.62)*TAU/7.)
		rod(lens+b*Vector3(0,-.43,.426),lens+b*Vector3(0,.42,.426),.021,GOLD_LIGHT)
		if i%2==1:
			foil(lens+b*Vector3(.082,.124,.417),.017,.263,0xffbb95,b)
	var glint:=lens+Vector3(.069,.079,.417)
	foil(glint,.026,.229,0xffd791)
	foil(glint+X*.028,.011,.217,0xffe6a3)
	for j in [-1.,1.]:
		arc(lens+Y*j*.253,Y,.433,.017,GOLDEN,0,TAU,42)
	for s:float in [-1,1]:
		var x:=s*.525
		hose([Vector3(.392*s,-.563,0),Vector3(x,-.44,0),Vector3(x,.321,0),Vector3(.406*s,.428,0)],.059,DEEP_TEAL)
		drum(Vector3(.515*s,.369,0),Z,.083,.167,GOLDEN)
		bolt(Vector3(.515*s,.369,.091),Z,.039,NICKEL)
	lathe(Y*.391,Y,[-.11,.01,-.11,.473,-.061,.486,.009,.395,.085,.299,.172,.252,.224,.251,.225,.0],DEEP_TEAL,44)
	for h:float in [.298,.526,.624]:
		drum(Y*h,Y,.493 if h<.4 else .279,.049,GOLDEN,.018,42)
	for j in 12:
		var b:=Basis(Y,j*TAU/12.)
		soft(Y*.57+b.z*.249,Vector3(.036,.103,.015),BLACK,.007,b)
	drum(Y*.643,Y,.193,.085,GOLD_LIGHT)
	orb(Y*.698,Vector3(.109,.081,.109),DEEP_TEAL)
	var handle:=[Vector3(.52,.367,0),Vector3(.603,.536,0),Vector3(.6,.678,0)]
	for i in 19:
		handle.append(Vector3(.591*cos(i*PI/18.),.673+.526*sin(i*PI/18.),.0))
	handle.append_array([Vector3(-.603,.536,0),Vector3(-.52,.367,0)])
	hose(handle,.029,PATINA,12)
	drum(Y*1.191,X,.068,.524,RED_OAK)
	for s:float in [-1,1]:
		drum(Y*1.191+X*.229*s,X,.073,.047,GOLDEN)
	drum(foot+Z*.467,Z,.113,.134,PATINA)
	drum(foot+Z*.529,Z,.106,.056,GOLD_LIGHT)
	foil(foot+Z*.561,.136,.024,HAZEL,Basis(Z,.419))
