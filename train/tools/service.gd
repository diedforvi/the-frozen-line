extends "res://train/tools/fixtures.gd"
## Электрооборудование для кабины. Ноль щитка на обшивке, лицевая сторона по +Z.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const BOLT:=0xd7b775
const CERAMIC:=0xeee4ca
const COIL:=0x5c3122
const MINT:=0x28645e

func breaker()->ArrayMesh:
	indoor=true
	# Распределительный шкаф из штампованной стали и жгуты в трубках.
	box(Vector3(0,.034,.022),Vector3(.357,.649,.047),INK,.013)
	box(Vector3(0,.035,.063),Vector3(.341,.619,.099),MINT,.017)
	box(Vector3(0,.036,.106),Vector3(.331,.591,.022),BRONZE,.009)
	box(Vector3(0,.036,.115),Vector3(.314,.574,.017),0x21544f,.006)
	for s:float in [-1,1]:
		var duct:=X*(.093*s)+Z*.047
		cyl(duct+Y*.755,Y,.014,.876,STEEL,10)
		cyl(duct+Y*.357,Y,.027,.063,BRONZE,8)
		for y:float in [.483,.838,1.087]:
			box(duct+Y*y,Vector3(.056,.026,.037),GUN,.005)
			cyl(duct+Y*y+Z*.018,Z,.009,.016,SILVER,6)
		for y:float in [-.224,.298]:
			cyl(Vector3(.129*s,y,.13),Z,.009,.014,BRASS,8)
			box(Vector3(.129*s,y,.138),Vector3(.013,.0017,.002),GUN,0.,Basis(Z,.357*s))
		# Упругие прижимы дверцы.
		for y:float in [-.147,.151]:
			box(Vector3(.171*s,y,.078),Vector3(.027,.059,.059),STEEL,.006)
			cyl(Vector3(.17*s,y,.109),Y,.013,.067,BRONZE,8)
	var f:=Vector3(.0,.267,.127)
	box(f,Vector3(.239,.066,.014),PAPER,.004)
	letters(f+Z*.008,"ПИТАНИЕ",.033,INK,0.,.207)
	box(Vector3(.0,.192,.124),Vector3(.261,.008,.009),BRONZE)
	for i in 2:
		var s:=1.0 if i>0 else -1.0
		var p:=Vector3(.073*s,.141,.129)
		cyl(p,Z,.042,.019,BRONZE,20)
		cyl(p+Z*.014,Z,.036,.019,BLACK,20)
		# Условный цвет источника считывает train/paint.gdshader.
		cyl(p+Z*.027,Z,.029,.017,DIODE_SWITCH if i==1 else DIODE_POWER,18,.024)
		cyl(p+Vector3(-.007,.008,.036),Z,.005,.002,WHITE,8)
		letters(p+Vector3(0,-.066,.001),"СВЯЗЬ" if i else "СЕТЬ",.017,PAPER,0.,.102)
	var base:=Vector3(.0,-.056,.133)
	box(base,Vector3(.218,.208,.023),OAK,.009)
	box(base+Z*.011,Vector3(.193,.191,.021),RUBBER,.009)
	for s:float in [-1,1]:
		var joint:=base+X*(.068*s)
		box(joint+Z*.036,Vector3(.037,.135,.078),CERAMIC,.007)
		cyl(joint+Z*.073,X,.034,.042,BRASS,12)
		cyl(joint+Z*.073,X,.017,.05,GUN,8)
		for d:float in [-1,1]:
			cyl(joint+Y*.051*d+Z*.076,Z,.008,.011,STEEL,6)
		var bar:=base+Vector3(.126*s,.0,.001)
		box(bar,Vector3(.015,.157,.007),YELLOW)
		for j in 4:
			box(bar+Y*(.04*j-.06)+Z*.004,Vector3(.019,.011,.004),INK,0.,Basis(Z,-.42))
	box(base+Vector3(.0,-.156,.0),Vector3(.211,.046,.014),BLACK,.003)
	letters(base+Vector3(0,-.156,.009),"ГЛАВНЫЙ",.019,BRASS,0.,.179)
	return mesh()

func switch_lever()->ArrayMesh:
	indoor=true
	cyl(O,X,.022,.142,STEEL,12)
	for s:float in [-1,1]:
		box(Vector3(.033*s,.0,.057),Vector3(.019,.019,.129),GOLD,.004)
	cyl(Z*.111,X,.014,.169,BRONZE,12)
	cyl(Z*.111,X,.021,.159,0xe04927,14)
	for x:float in [-.073,-.049,.049,.073]:
		cyl(Vector3(x,0,.111),X,.022,.006,0xffbd4a,12)
	return mesh()

func fan_basket()->ArrayMesh:
	indoor=true
	# Крепление, электродвигатель и сплетённое из стальной проволоки ограждение.
	box(-Z*.161,Vector3(.238,.349,.067),TEAL,.014)
	cyl(-Z*.094,Z,.097,.152,BRONZE,16)
	cyl(-Z*.069,Z,.104,.033,GUN,16)
	for s:float in [-1,1]:
		cyl(Vector3(.0,.147*s,-.122),Z,.012,.026,CHROME,6)
		var edge:=Z*.04*s
		ring(edge,Z,.183,.011,.014,0x405e56,36)
		for j in 6:
			var dir:=X.rotated(Z,j*TAU/6.)
			rod(dir*.181+edge,dir*.181-edge,.005,BRONZE)
	for j in 12:
		var dir:=X.rotated(Z,j*TAU/12.)
		rod(dir*.18+Z*.051,dir*.031+Z*.078,.0031,BRONZE,5)
	for h:float in [.07,.118,.158]:
		ring(Z*(.083-.178*h),Z,h,.004,.006,STEEL,32)
	cyl(Z*.074,Z,.044,.017,BRASS,16)
	cyl(Z*.083,Z,.036,.009,PINE,16)
	letters(Z*.089,"07",.022,WHITE,0.,.044)
	return mesh()

func fan_rotor()->ArrayMesh:
	indoor=true
	cyl(O,Z,.039,.037,BRONZE,20)
	for i in 4:
		var b:=Basis(Z,i*TAU/4.)
		box(b*Vector3(.0,.088,.0),Vector3(.066,.123,.016),0x6daaa0,.007,b*Basis(Z,.137)*Basis(Y,-.271))
		box(b*Vector3(-.014,.146,.0),Vector3(.057,.014,.015),PAPER,.004,b*Basis(Z,.137)*Basis(Y,-.271))
	return mesh()
