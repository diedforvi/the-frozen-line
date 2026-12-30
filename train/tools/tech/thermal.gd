extends "res://train/tools/tech/parts.gd"

func heat_drive():
	pose(-26,23,-6)
	# Блок с тремя цилиндрами и общим выпускным коллектором.
	soft(Y*-.266,Vector3(1.634,.767,1.008),IRON,.106)
	soft(Y*-.536,Vector3(1.739,.224,1.054),DARK,.053)
	for i in 3:
		var p:=Vector3((i-1)*.517,.202,-.022)
		drum(p,Y,.231,.57,SLATE,.042)
		for j in 3:
			drum(p+Y*(.083+j*.087),Y,.256,.063,CU,.019)
		drum(p+Y*.326,Y,.226,.183,SUN,.027)
		bolt(p+Y*.42,Y,.12,STEEL2)
		hose([p+Z*.221,p+Vector3(.0,.0,.464),p+Vector3(.0,-.073,.58),p+Vector3(.0,-.314,.642)],.081,ORANGE)
	drum(Vector3(.0,-.161,.621),X,.117,1.431,FIRE)
	for s:float in [-1,1]:
		drum(Vector3(.646*s,-.161,.621),X,.159,.119,HONEY)
		vent(Vector3(.819*s,-.239,.0),Basis(Y,s*PI*.5),.716,.481,4,NICKEL)
	stripes(Vector3(.0,-.414,.521),.976,.179,I,6)
	soft(Vector3(-.801,.123,-.183),Vector3(.233,.697,.304),BLAZE,.061)

func heat_reserve():
	pose(-19,16,11)
	# Термос с теплоизолированной колбой, винтовой крышкой и скобой.
	var c:=Vector3(-.091,.0,.0)
	drum(c,Y,.433,1.313,VERMILION,.112,36)
	drum(c-Y*.631,Y,.449,.201,STEEL2,.072)
	drum(c+Y*.543,Y,.427,.186,SUN,.054)
	drum(c+Y*.681,Y,.339,.219,IRON,.047)
	drum(c+Y*.834,Y,.37,.277,NICKEL,.071)
	drum(c+Y*.961,Y,.295,.06,ORANGE,.023)
	drum(c-Y*.043,Y,.459,.748,STORM,.059)
	for s:float in [-1,1]:
		ring(c+Y*(s*.301-.043),Y,.468,.033,.039,STEEL2,32)
	hose([c+Vector3(.377,.434,0),c+Vector3(.617,.392,0),c+Vector3(.715,.281,0),c+Vector3(.715,-.28,0),
		c+Vector3(.623,-.384,0),c+Vector3(.357,-.401,0)],.084,SUN,16)
	drum(c+Vector3(.711,-.013,.0),Y,.096,.406,LEATHER)
	var face:=c+Vector3(.042,-.067,.451)
	for j in 3:
		var p:=face+Vector3(-.144+.144*j,-.134,.034)
		hose([p,p+Vector3(.039,.075,.0),p+Vector3(.033,.121,.0),p+Vector3(-.021,.204,.0),p+Vector3(-.029,.251,.0),p+Vector3(.039,.347,.0)],
			.031,GLOW_B if j==1 else GLOW_T)
	soft(face-Y*.209,Vector3(.449,.046,.069),GLOW_T,.021)

func heat_idle():
	pose(-29,21,-4)
	var p:=Y*-.109
	soft(p,Vector3(1.432,1.147,.867),STORM,.109)
	soft(p+Y*.401,Vector3(1.543,.213,.924),FIRE,.054)
	soft(p+Y*.52,Vector3(1.413,.134,.799),SUN,.039)
	for s:float in [-1,1]:
		drum(p+Vector3(.453*s,.607,.029),Y,.163,.194,IRON)
		drum(p+Vector3(.453*s,.73,.029),Y,.141,.227,CHERRY if s>0 else NICKEL)
		vent(p+X*.726*s-Y*.137,Basis(Y,s*PI*.5),.593,.487,4,CU)
		soft(p+Vector3(.478*s,-.566,.0),Vector3(.309,.124,.693),IRON,.033)
	var f:=p+Vector3(.0,-.089,.451)
	soft(f,Vector3(1.169,.612,.083),STEEL2,.037)
	soft(f+Z*.051,Vector3(1.067,.517,.077),DARK,.031)
	for i in 4:
		soft(f+Vector3(-.368+i*.241,.0,.101),Vector3(.187,.392,.061),[VERMILION,ORANGE,HONEY,GLOW_B][i],.023)
	mark(f+Z*.169,"zap",.434,SLATE)
	mark(f+Z*.201,"zap",.366,GLOW_I)
	hose([p+Vector3(-.427,.604,-.094),p+Vector3(-.466,.813,-.339),p+Vector3(-.354,.931,-.394),
		p+Vector3(.201,.931,-.394),p+Vector3(.427,.791,-.264),p+Vector3(.459,.56,-.107)],.061,ORANGE)

func heat_nozzle():
	pose(-23,17,31)
	# Горячий пар, ребристая рукоять и узкий латунный раструб.
	drum(Vector3(-.537,.0,.0),X,.264,.846,STORM,.057)
	drum(-X*.941,X,.228,.247,STEEL2)
	for j in 5:
		drum(X*(-.843+j*.141),X,.289,.069,IRON,.021)
	drum(-X*.134,X,.377,.263,ORANGE)
	drum(-X*.073,X,.393,.117,SUN)
	cyl(X*.197,X,.287,.422,CU,24,.149)
	drum(X*.41,X,.226,.191,SLATE)
	drum(X*.476,X,.247,.097,FIRE)
	drum(X*.528,X,.176,.093,GLOW_B)
	soft(Vector3(-.126,-.32,.0),Vector3(.258,.601,.257),DARK,.067,Basis(Z,-.218))
	soft(Vector3(-.141,-.596,.0),Vector3(.309,.141,.339),ORANGE,.039)
	var root:=X*.552
	for j in 3:
		var b:=Basis(Z,(j-1)*.276-PI*.5)
		steam(root+b.y*(.109*j),b,1.109)
	for s:float in [-1,1]:
		soft(root+Vector3(.394,.258*s,.0),Vector3(.54,.04,.031),GLOW_B,.014,Basis(Z,.316*s))

func heat_pipes():
	pose(-29,21,-4)
	# Цельная медная трубка, намотанная на цилиндр. Два штуцера на концах.
	var pts:=[Vector3(.874,-.652,.0),Vector3(.672,-.652,.0),Vector3(.526,-.638,-.047)]
	for i in 114:
		var t:=float(i)/113.
		var a:=t*4.5*TAU
		pts.append(Vector3(.443*cos(a),-.611+1.219*t,.443*sin(a)))
	pts.append_array([Vector3(-.523,.632,-.046),Vector3(-.733,.646,-.047),Vector3(-.922,.646,-.047)])
	hose(pts,.102,CU,16)
	for s:float in [-1,1]:
		var f:=Vector3(.831*s,-.651*s,.0)
		drum(f,X,.171,.221,STORM)
		cyl(f+X*.049*s,X,.195,.16,SUN,6)
		drum(f+X*.139*s,X,.141,.09,STEEL2)
		drum(f+X*.184*s,X,.107,.041,DARK)
	soft(-Y*.756,Vector3(.621,.143,1.161),SLATE,.047)
	for s:float in [-1,1]:
		var f:=Vector3(.32*s,-.022,.42)
		soft(f,Vector3(.187,.629,.131),SLATE,.054)
		for y:float in [-.189,.189]:
			bolt(f+Vector3(.0,y,.067),Z,.051,SUN)
			
func heat_grid():
	pose(-33,23,4)
	# Радиатор с боковыми коллекторами и вентилятором обдува.
	for s:float in [-1,1]:
		soft(X*.693*s,Vector3(.266,1.199,.507),BLAZE,.079)
		for y:float in [-.469,.469]:
			soft(Vector3(.701*s,y,.0),Vector3(.292,.099,.539),SUN,.037)
		var port:=Vector3(.698*s,.562*s,.0)
		drum(port+Y*.1*s,Y,.111,.31,CU)
		drum(port+Y*.198*s,Y,.149,.153,NICKEL)
		drum(port+Y*.269*s,Y,.087,.047,DARK)
	for j in 9:
		var x:=-.509+.127*j
		soft(Vector3(x,.0,.0),Vector3(.083,1.163,.347),STEEL2,.032)
		soft(Vector3(x,-.027,.179),Vector3(.071,.869,.07),ORANGE,.019)
	for y in [-.508,.508]:
		soft(Y*y,Vector3(1.386,.079,.436),DARK,.032)
	hub(Vector3(.0,.0,.314),I,.459,SUN,GLOW_T,6)

func heat_salt():
	pose(-19,16,12)
	# Колба с розовой солью, пробкой и металлической мерной ложкой.
	var glass:=0x73c7e4
	cyl(Y*.008,Y,.637,.931,glass,24,.24)
	drum(-Y*.438,Y,.63,.159,0x459ebb,.064,32)
	drum(Y*.51,Y,.255,.331,FROST)
	drum(Y*.647,Y,.318,.142,STEEL2)
	drum(Y*.791,Y,.227,.221,LEATHER)
	drum(Y*.91,Y,.244,.079,ORANGE)
	# Передняя стенка и видимая кристаллическая масса.
	cyl(Vector3(.0,-.209,.033),Y,.641,.441,0xe34994,24,.46)
	for i in 27:
		var a:=2.39996*i
		var r:=.492*sqrt((i+.5)/27.)
		var p:=Vector3(r*cos(a),-.009+sin(i*2.761)*.073,r*sin(a)+.082)
		var col:int=[0xed59ad,0xff85be,0xffb7cd,0xff73ab][i%4]
		cyl(p,Vector3(.36*cos(a),1,.36*sin(a)),.129,.187,col,5,.036)
	for j in 8:
		var b:=Basis(Y,j*TAU/8.)
		rod(Y*.317+b.z*.307,Y*.438+b.z*.261,.021,COLD)
	drum(-Y*.459,Y,.657,.146,IRON)
	arc(-Y*.406,Y,.644,.023,NICKEL)
	var f:=Vector3(.104,-.219,.58)
	soft(f,Vector3(.439,.247,.067),ALMOND,.029)
	mark(f+Z*.047,"spark",.096,0xcc217c)
	var scoop:=Vector3(.653,-.287,.171)
	orb(scoop,Vector3(.173,.259,.102),NICKEL,Basis(Z,-.319),18)
	rod(scoop,scoop+Vector3(.314,.637,-.128),.05,STEEL2)
	drum(scoop+Vector3(.291,.588,-.126),Vector3(.314,.637,-.128),.081,.299,SUN)
	mark(Vector3(-.513,.286,.247),"spark",.123,GLOW_I)

func heat_boost():
	pose(-31,19,-9)
	# Раскалённый обод маховика и видимые противовесы.
	var c:=O
	drum(c,Z,.783,.486,SLATE,.066,42)
	drum(c+Z*.184,Z,.737,.214,0x6b2120,.042,42)
	arc(c+Z*.234,Z,.709,.09,VERMILION,0,TAU,42)
	arc(c+Z*.283,Z,.633,.052,GLOW_B,0,TAU,44)
	for i in 9:
		var b:=Basis(Z,(i+.11)*TAU/9.)
		var p:=c+b*Vector3(.0,.441,.277)
		soft(p,Vector3(.172,.431,.091),FIRE,.037,b*Basis(Z,.352))
		var rim:=c+b*Vector3(.0,.777,.073)
		soft(rim,Vector3(.336,.129,.421),ORANGE,.061,b)
		bolt(rim+b.z*.218,Z,.047,HONEY)
	drum(c+Z*.321,Z,.298,.249,STEEL2)
	drum(c+Z*.447,Z,.236,.101,DARK)
	drum(c+Z*.501,Z,.176,.071,GLOW_T)
	bolt(c+Z*.549,Z,.086,SUN)
	for j in 3:
		var b:=Basis(Z,.043+j*2.084)
		arc(c,Z,.961,.037,GLOW_T,j*2.084+.281,j*2.084+1.621,18)
		mark(c+b.y*.962,"spark",.087,GLOW_B)
