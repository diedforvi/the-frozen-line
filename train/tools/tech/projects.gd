extends "res://train/tools/tech/parts.gd"

func pilot():
	pose(-23,23,-8)
	# Круглый штурвал над панелью. Зелёный индикатор показывает включённый автопилот.
	var board:=Vector3(.0,.053,-.165)
	soft(board,Vector3(1.649,1.176,.593),STORM,.169)
	soft(board+Z*.178,Vector3(1.696,1.183,.352),SEA,.149)
	soft(board+Z*.303,Vector3(1.511,1.031,.163),SLATE,.061)
	for i in 2:
		var seat:=board+Vector3((i-.5)*.564,.234,.412)
		disc(seat,I,.269,.079,STEEL2)
		disc(seat+Z*.04,I,.223,.071,DARK)
		for j in 7:
			var b:=Basis(Z,(j-3)*.463)
			soft(seat+b*Vector3(0,.176,.083),Vector3(.029,.069,.021),GLOW_D if j<5 else GLOW_T,.009,b)
		var arrow:=Basis(Z,-.765 if i==0 else .914)
		rod(seat+Z*.094,seat+Z*.094+arrow.y*.169,.022,GLOW_B)
		orb(seat+Z*.094,Vector3.ONE*.039,VERMILION)
	for x:float in [-.667,.667]:
		for j in 3:
			soft(board+Vector3(x,.304-.166*j,.411),Vector3(.073,.092,.057),[GLOW_T,GLOW_B,GLOW_A][j],.026)
	var c:=Vector3(.0,-.331,.687)
	drum(c-Z*.291,Z,.17,.669,IRON)
	arc(c,Z,.538,.108,DARK,0,TAU,44)
	for a:float in [-.373,1.977,3.911]:
		var b:=Basis(Z,a)
		var inner:=c+b*Vector3(.0,.312,.0)
		soft(inner,Vector3(.121,.449,.131),NICKEL,.043,b)
		arc(c,Z,.539,.116,ORANGE,a+1.23,a+1.956,11)
	drum(c,Z,.269,.257,SUN,.057)
	drum(c+Z*.128,Z,.208,.087,DARK,.037)
	mark(c+Z*.189,"tick",.171,ACID)
	soft(board-Y*.673,Vector3(1.45,.272,.527),DARK,.06)
	var lever:=Vector3(.79,-.179,.413)
	rod(lever,lever+Vector3(.144,.389,.036),.063,NICKEL)
	orb(lever+Vector3(.144,.389,.036),Vector3.ONE*.14,FIRE)
	mark(Vector3(-.813,.469,.262),"spark",.131,GLOW_I)
	mark(Vector3(.799,-.597,.578),"spark",.091,GLOW_C)

func dispatch():
	pose(-27,20,-2)
	# Диспетчерский пост под радиомачтой с параболической антенной.
	var c:=Vector3(.0,-.529,.0)
	soft(c-Y*.327,Vector3(1.46,.21,1.186),SLATE,.054)
	soft(c-Y*.233,Vector3(1.342,.112,1.047),SUN,.037)
	soft(c,Vector3(1.191,.667,.954),0x226992,.089)
	soft(c+Y*.297,Vector3(1.229,.171,1.056),IRON,.036)
	for s:float in [-1,1]:
		for j in 2:
			var p:=c+Vector3((.124+j*.217)*s,.0,.483)
			soft(p,Vector3(.191,.269,.063),DARK,.025)
			soft(p+Z*.032,Vector3(.139,.21,.03),GLOW_B if j==0 else GLOW_A,.013)
		vent(c+X*.606*s,Basis(Y,s*PI*.5),.581,.336,3,NICKEL)
		for k in 2:
			var a:=c+Vector3(.351*s,.379,.297*(1-2*k))
			var d:=Vector3(.084*s,.771,.079*(1-2*k))
			rod(a,d,.048,NICKEL)
		for j in 2:
			var p:=Vector3(.289*s*(1.-j*.316),-.109+j*.344,.273-.086*j)
			var q:=Vector3(-.211*s*(1.-j*.406),.267+j*.344,.184-.066*j)
			beam(p,q,.064,.061,ORANGE,.009)
	drum(Y*.741,Y,.163,.269,FIRE)
	orb(Y*.889,Vector3(.122,.129,.122),GLOW_T)
	var face:=Vector3(-.069,.298,.221)
	var b:=Basis(Y,-.224)*Basis(X,-.524)
	cyl(face,b.z,.179,.31,HYACINTH,32,.413)
	disc(face+b.z*.153,b,.437,.103,ALMOND)
	disc(face+b.z*.222,b,.347,.062,FROST)
	for i in 3:
		var v:=b*X.rotated(Z,i*TAU/3.)
		rod(face+b.z*.251+v*.296,face+b.z*.539,.021,STEEL2)
	orb(face+b.z*.527,Vector3.ONE*.079,GLOW_C)
	waves(face+Vector3(.129,.424,-.082),Basis(Z,-1.093),.468,GLOW_A,2)
	mark(Vector3(-.473,.827,.112),"spark",.119,GLOW_B)
