extends "res://train/tools/forge.gd"
## Навесное оборудование «Проводника». Размеры в метрах.

func panel() -> ArrayMesh:
	# Подвесной маршрутный указатель с собственным магнитным компасом.
	box(Vector3.ZERO,Vector3(.357,.126,.069),INK,.013)
	box(Vector3(0,0,.032),Vector3(.347,.113,.018),STEEL,.007)
	box(Vector3(0,0,.041),Vector3(.341,.108,.012),BLACK,.005)
	box(Vector3(.039,-.002,.048),Vector3(.153,.074,.009),0x113833,.004)
	box(Vector3(.039,-.002,.053),Vector3(.14,.059,.004),0x071f23,.002)
	for s:float in [-1,1]:
		for v:float in [-1,1]:
			var fastener := Vector3(.158*s,.041*v,.048)
			cyl(fastener,Vector3.BACK,.0048,.0068,BRASS,8)
			box(fastener+Vector3.BACK*.0035,Vector3(.007,.0016,.001),GUN,.0,Basis(Vector3.BACK,-.39*v))
		box(Vector3(.095*s,.0,-.045),Vector3(.033,.204,.023),GUN,.004)
		cyl(Vector3(.095*s,.0,-.036),Vector3.BACK,.024,.021,BRONZE,12)
		box(Vector3(.14,s*.024,.049),Vector3(.03,.017,.007),GUN,.003)
		box(Vector3(.14,s*.024,.054),Vector3(.021,.01,.004),DIODE_POWER if s>0 else DIODE_SWITCH,.002)
	for y in [-.01,0.,.01]:
		box(Vector3(.14,y,.048),Vector3(.032,.003,.005),STEEL)
	var p := Vector3(-.09,.0,.047)
	cyl(p,Vector3.BACK,.045,.009,BRONZE,24)
	cyl(p+Vector3.BACK*.004,Vector3.BACK,.041,.009,0x0d2937,24)
	for i in 12:
		var ray := Vector3.UP.rotated(Vector3.BACK,i*PI/6.)
		var at := p+Vector3.BACK*.009
		rod(at+ray*(.033 if not i%3 else .036),at+ray*.039,.0011,LIGHT if not i%3 else PAPER,5)
	letters(Vector3(.038,.041,.048),"ПРОВОДНИК",.0105,PAPER,.0,.114)
	return mesh()

func compass() -> ArrayMesh:
	var a := Vector3(0,.032,0)
	var b := Vector3(.012,-.018,0)
	var c := Vector3(0,-.009,0)
	tri(a,b,c,Vector3.BACK,JEWEL)
	tri(a,Vector3(-b.x,b.y,0),c,Vector3.BACK,TEAL)
	cyl(Vector3.ZERO,Vector3.BACK,.004,.006,GOLD,8)
	return mesh()

func speed_face() -> ArrayMesh:
	# Сменная шкала регулятора хода. «Вихрь» развивает 242,73 км/ч.
	cyl(Vector3.ZERO,Vector3.BACK,.071,.003,0x11283a,32)
	for i in 19:
		var theta := (-.73+i*1.46/18.)*PI
		var dep := Vector3.BACK*.002
		var d := Vector3.UP.rotated(Vector3.BACK,-theta)
		var col := RED if i>15 else (JEWEL if not i%3 else PEARL)
		rod(dep+d*(.052 if not i%3 else .059),dep+d*.067,.00185,col,5)
		if not i%3: letters(dep+d*.039,str(i*15),.0118,WHITE,.0,.023)
	return mesh()

func lamp_mount() -> ArrayMesh:
	cyl(Vector3(0,-.103,0),Vector3.UP,.115,.038,GUN,16)
	cyl(Vector3(0,-.087,0),Vector3.UP,.091,.022,LOWER,16)
	cyl(Vector3(0,-.069,0),Vector3.UP,.065,.028,BRONZE,14)
	for i in 6:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,PI*i/3.)*.099
		cyl(offset+Vector3.DOWN*.082,Vector3.UP,.01,.011,SILVER,6)
	return mesh()

func lamp() -> ArrayMesh:
	cyl(Vector3.ZERO,Vector3.BACK,.084,.144,ENAMEL,20)
	cyl(Vector3(0,0,.074),Vector3.BACK,.077,.037,GUN,20,.059)
	cyl(Vector3(0,0,-.069),Vector3.BACK,.095,.075,LOWER,20,.08)
	cyl(Vector3(0,0,-.11),Vector3.BACK,.096,.019,GUN,20)
	cyl(Vector3(0,0,-.12),Vector3.BACK,.084,.012,PAPER,20)
	cyl(Vector3(0,0,-.127),Vector3.BACK,.074,.009,LIGHT,20,.071)
	ring(Vector3(0,0,-.128),Vector3.BACK,.092,.008,.014,BRONZE,20)
	cyl(Vector3.ZERO,Vector3.RIGHT,.038,.203,STEEL,12)
	for side:float in [-1,1]:
		var s := Vector3.RIGHT*side
		cyl(s*.104,Vector3.RIGHT,.021,.015,BRASS,6)
		box(s*.084+Vector3.DOWN*.031,Vector3(.021,.092,.049),INK,.005)
		ring(Vector3(0,0,.011+.036*side),Vector3.BACK,.089,.009,.009,CHROME,20)
	for i in 5:
		var y := (i-2)*.028
		var width := sqrt(.086*.086-y*y)
		rod(Vector3(-width,y,-.132),Vector3(width,y,-.132),.0028,GUN,6)
	return mesh()

func optics() -> ArrayMesh:
	box(Vector3(0,-.026,0),Vector3(.24,.028,.113),GUN,.006)
	box(Vector3(0,.012,0),Vector3(.228,.072,.089),LOWER,.011)
	for s:float in [-1,1]:
		var q := Vector3(.065*s,.012,0.)
		cyl(q,Vector3.BACK,.037,.119,BRONZE,16)
		cyl(q-Vector3.BACK*.057,Vector3.BACK,.031,.034,INK,16)
		cyl(q-Vector3.BACK*.076,Vector3.BACK,.024,.01,0x416180,16)
		cyl(q-Vector3.BACK*.083,Vector3.BACK,.012,.007,JEWEL,12)
		box(q+Vector3.BACK*.064,Vector3(.04,.009,.009),JEWEL,.002)
	cyl(Vector3(0,.013,-.064),Vector3.BACK,.012,.061,SIGNAL,12)
	return mesh()

func plow() -> ArrayMesh:
	# Низкая откидная лопата. Верхний отворот задаёт струе направление.
	var shape := [Vector2(-.35,-.174), Vector2(-.281,-.067), Vector2(-.132,.033),
		Vector2(.091,.059), Vector2(.251,.014), Vector2(.324,-.076)]
	for i in range(shape.size()-1):
		var a:Vector2 = shape[i]
		var b:Vector2 = shape[i+1]
		var h := a.distance_to(b)
		var c := (a+b)*.5
		box(Vector3(0,c.x,c.y),Vector3(1.71,h+.009,.047),STEEL if i==0 else ENAMEL,.006,
			Basis(Vector3.RIGHT,atan2(b.y-a.y,b.x-a.x)))
	for k in 14:
		var x := -.794+k*.122
		var tooth := Vector3(x,-.352,-.183)
		box(tooth,Vector3(.087,.057,.091),YELLOW,.009,Basis(Vector3.RIGHT,-.39))
		cyl(tooth+Vector3(0,.063,.078),Vector3.BACK,.016,.047,SILVER,6)
	box(Vector3(0,.326,-.078),Vector3(1.751,.068,.084),GUN,.009)
	box(Vector3(0,.198,.087),Vector3(1.699,.087,.063),LOWER,.008)
	for i in 14:
		box(Vector3(-.78+i*.12,.198,.123),Vector3(.057,.071,.012),YELLOW,.0,Basis(Vector3.BACK,.475))
	for side:float in [-1,1]:
		var x := side*.828
		box(Vector3(x,.0,-.014),Vector3(.044,.636,.215),GUN,.011)
		beam(Vector3(side*.71,-.217,.04),Vector3(.0,.0,.163),.058,.061,LOWER)
		cyl(Vector3(x,.062,.1),Vector3.BACK,.044,.051,BRONZE,12)
		cyl(Vector3(x,.062,.134),Vector3.BACK,.022,.031,CHROME,6)
		box(Vector3(x,.466,-.02),Vector3(.029,.406,.026),AMBER,.005)
		for j in 3:
			box(Vector3(x,.642-.067*j,-.02),Vector3(.033,.032,.031),LIGHT,.002)
	cyl(Vector3(0,0,.124),Vector3.UP,.066,.235,GUN,12)
	return mesh()
