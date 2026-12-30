extends "res://train/tools/interiors.gd"
## В машинном отделении у каждой секции свой кабель и щит контроля.
## У пульта хранится график последнего рейса и журнал машиниста.
func _details(_kind:int):
	_driver()
	_machine_hall()
	_logbook()

func _driver():
	var front:=Basis.IDENTITY
	var dash:=Vector3(0,1.774,-7.76)
	box(dash,Vector3(2.7,.081,.072),WALNUT,.022)
	box(dash+Vector3(0,.026,.031),Vector3(2.665,.012,.014),BRASS)
	for s:float in [-1,1]:
		var desk:=Vector3(s*.808,2.127,-8.156)
		# Вторичный щит световой сигнализации стоит над основными шкалами.
		box(desk+Y*.067,Vector3(.961,.142,.135),GUN,.021)
		box(desk+Y*.067+Z*.069,Vector3(.918,.107,.019),INK,.005)
		var units:=["КМ/Ч","А","°C"] if s<0. else ["БАР","В","БАР"]
		var maxima:=[120,800,120] if s<0. else [12,600,8]
		var labels:=["СКОРОСТЬ","ТОК","ВОДА"] if s<0. else ["ВОЗДУХ","СЕТЬ","ТОРМОЗ"]
		for j in 3:
			var x:=s*(.487+.316*j)
			var gauge:=Vector3(x,1.957,-8.062)
			calibration(gauge,front,.139,units[j],maxima[j])
			plate(Vector3(x,2.193,-8.074),front,.268,.078,labels[j],PINE if j!=2 else SEAL,LIGHT,BRONZE)
			for k in 2:
				cyl(gauge+Vector3(-.133+.266*k,-.116,.003),Z,.01,.017,BRASS,6)
			var locker:=Vector3(x,1.312,-7.885)
			corners(locker,front,.243,.492,.014,SILVER)
			box(locker+Y*.189,Vector3(.152,.054,.014),BRONZE,.005)
			print_at(locker+Y*.189+Z*.008,front,"0%d"%(j+1),.027,PAPER)
			if j==1:
				var lever:=Vector3(x,1.818,-7.913)
				for k in 6:
					cyl(lever+Vector3(0,.043*k,.02*k),Y,.026,.015,GUN,8)
				for offset:float in [-.071,.071]:
					cyl(lever+Vector3(offset,.267,.139),X,.041,.013,BRASS,10)
			else:
				ring(Vector3(x,1.818,-7.913),Y,.058,.012,.021,BRONZE,16)
		# Крепление козырька и солнцезащитная шторка на валу.
		var visor:=Vector3(.72*s,3.179,-9.097)
		cyl(visor,X,.041,1.214,GUN,12)
		for p:float in [-1,1]:
			cyl(visor+X*.566*p,X,.051,.056,BRASS,12)
			box(visor+X*.566*p-Z*.061,Vector3(.063,.094,.127),BRONZE,.009)
		box(visor-Y*.098,Vector3(1.055,.186,.014),FELT,.005)
		cyl(visor-Y*.191,X,.013,1.091,GOLD,8)
		var hand:=Vector3(1.301*s,2.377,-9.167)
		pipe([hand-Z*.064,hand,hand+Y*.422,hand+Y*.422-Z*.064],.017,BRASS)
		cyl(hand+Y*.211,Y,.022,.203,RUBBER,10)
		# Подножка и педаль.
		var pedal:=Vector3(.764*s,.953,-7.662)
		box(pedal,Vector3(.343,.067,.182),STEEL,.013,Basis(X,.191))
		for j in 7:
			box(pedal+Vector3(-.131+j*.044,.039,0),Vector3(.019,.017,.145),INK,.0,Basis(X,.191))
	# Штампованный кожух кнопки без перекрытия рабочей поверхности.
	var button:=L.IGNITION
	corners(button-Z*.028,front,.411,.328,.022,BRASS)
	ring(button+Z*.036,Z,.135,.009,.027,CHROME,24)
	var base:=Vector3(.0,1.372,-7.872)
	box(base,Vector3(.56,.516,.051),TEAL,.017)
	plate(base+Vector3(.0,.173,.027),front,.489,.129,"МАШИНИСТ",INK,BRASS)
	corners(base+Z*.029,front,.523,.471,.018,SILVER)
	for j in 5:
		var x:=-.187+j*.094
		var point:=base+Vector3(x,-.014,.033)
		cyl(point,Z,.038,.023,INK,12)
		cyl(point+Z*.017,Z,.027,.02,HOT if j==3 else LIGHT if j<3 else STEEL,12)
		rod(point+Z*.05-Y*.106,point+Z*.087-Y*.158,.009,CHROME,8)
		cyl(point+Z*.073-Y*.169,X,.014,.046,RED if j==3 else RUBBER,8)
	# Часы над разделителем лобовых стёкол.
	var clock:=Vector3(.0,3.21,-9.159)
	cyl(clock,Z,.154,.099,MAHOGANY,32)
	cyl(clock+Z*.052,Z,.137,.016,PAPER,32)
	ring(clock+Z*.063,Z,.138,.011,.014,BRASS,24)
	for i in 12:
		var dir:=Y.rotated(Z,i*PI/6.)
		cyl(clock+Z*.061+dir*.112,Z,.007 if i%3==0 else .004,.009,INK,6)
	cyl(clock+Z*.068,Z,.012,.021,BRONZE,8)
	rod(clock+Z*.066,clock+Vector3(-.072,.011,.066),.006,INK,6)
	rod(clock+Z*.071,clock+Vector3(.071,.064,.071),.004,RED,6)
	# Связь со станцией, трубка радиопереговоров на подвесе.
	var radio:=Vector3(1.155,2.348,-8.49)
	box(radio,Vector3(.322,.27,.249),NAVY,.024)
	box(radio+Z*.124,Vector3(.291,.24,.029),GUN,.013)
	box(radio+Vector3(.061,.053,.138),Vector3(.129,.085,.014),PAPER,.004)
	for k in 13:
		box(radio+Vector3(.005+.009*k,.058,.147),Vector3(.003,.051 if k%4==0 else .027,.006),BLACK)
	box(radio+Vector3(.041,.052,.152),Vector3(.006,.069,.004),RED)
	for k in 3:
		cyl(radio+Vector3(.001+k*.056,-.055,.157),Z,.022,.053,BRONZE,12)
	for k in 8:
		box(radio+Vector3(-.087,-.049+.018*k,.143),Vector3(.081,.009,.008),INK)
	box(radio-Y*.181,Vector3(.152,.172,.177),STEEL,.019)
	pipe([radio-X*.159,radio+Vector3(-.224,-.113,.032),radio+Vector3(-.173,-.239,.012), radio+Vector3(-.113,-.229,.028)],.011,BLACK)

func _machine_hall():
	for s:float in [-1,1]:
		var b:=wall(s)
		var wires:=Vector3(.502*s,3.317,-.556)
		for k in 2:
			var trunk:=wires-X*s*.044*k
			cyl(trunk,Z,.023,7.598,OXIDE if k==1 else BRONZE,8)
			for j in 6:
				cyl(trunk+Z*(-3.661+j*1.471),Z,.031,.053,GUN,8)
		for j in 3:
			var level:=-2.289+2.212*j
			var bottom:=Vector3(.539*s,1.066,level)
			plate(bottom,b,.306,.093,"МОТОР",STEEL,BRASS)
			for i in 6:
				var slat:=bottom+b.x*(.318+.095*i)
				patch(slat,b*Basis(Z,.442),.044,.101,INK)
				patch(slat+b.z*.004,b*Basis(Z,.442),.032,.094,GOLD)
			# Шпильки защитной решётки, заземление и отбортовка под кожухом.
			for edge:float in [-1,1]:
				var side:=Vector3(.466*s,1.676,level+.458*edge)
				for d:float in [-1,1]:
					box(side+Z*.379*d,Vector3(.016,.663,.03),STEEL)
					for h:float in [-.291,.291]:
						cyl(side+Vector3(-.011*s,h,.379*d),X,.014,.014,BRASS,6)
			for row in 5:
				var pipe_at:=Vector3(.981*s,2.553,level+(row-2)*.381)
				cyl(pipe_at,Y,.121,.046,STEEL,12)
				cyl(pipe_at+Y*.054,Y,.096,.073,BRONZE,12)
				cyl(pipe_at+Y*.173,Y,.087,.033,OXIDE if s<0. else TEAL,12)
				cyl(pipe_at+Y*.31,Y,.089,.044,SILVER,12)
				if row%2==0:
					pipe([pipe_at+Y*.086,pipe_at+Vector3(-.159*s,.084,0),pipe_at+Vector3(-.439*s,.524,0),Vector3(.502*s,3.317,pipe_at.z)],.017,RUBBER,6)
			for offset:float in [-.72,.72]:
				cyl(Vector3(.532*s,2.356,level+offset),b.z,.018,.041,SILVER,6)
		var faceplate:=Vector3(s*.981,1.789,3.166)
		box(faceplate,Vector3(.638,1.171,.051),TEAL if s<0. else OXIDE,.017)
		corners(faceplate+Z*.029,Basis.IDENTITY,.571,1.09,.024,SILVER)
		plate(faceplate+Vector3(0.,.462,.029),Basis.IDENTITY,.492,.114,"ОХЛАЖДЕНИЕ" if s<0. else "ТЯГОВАЯ СЕТЬ")
		var instrument:=faceplate+Y*.171+Z*.04
		dial(instrument,Z,.172,.854*s)
		calibration(instrument,Basis.IDENTITY,.172,"°C" if s<0. else "В",120 if s<0. else 600)
		if s<0.:
			cyl(faceplate-Y*.256+Z*.078,Z,.038,.146,BRASS,12)
			valve(faceplate-Y*.256+Z*.144,Z,.165)
		else:
			for k in 3:
				var dial_at:=faceplate+Vector3(-.151+k*.151,-.122,.041)
				cyl(dial_at,Z,.049,.043,GUN,12)
				cyl(dial_at+Z*.031,Z,.033,.021,LIGHT if k<2 else HOT,12)
				var fuse:=dial_at-Y*.196
				box(fuse,Vector3(.091,.236,.071),CERAMIC,.011)
				box(fuse+Z*.047,Vector3(.052,.137,.063),BLACK,.01)
				cyl(fuse+Z*.085-Y*.047,X,.026,.099,SEAL,8)
		for j in 2:
			var offset:=X*(.096-j*.192)
			pipe([faceplate-Y*.569+offset,faceplate-Y*.722+offset,faceplate+Vector3(.142*s,-.768,-.036)+offset],.029,RUBBER)

func _logbook():
	# Стол помощника. Журнал и билет на обратный поезд не закрывают находку.
	gridded_form(Vector3(-.794,1.787,-5.631),on_table(-1.,-.096),"ЖУРНАЛ СМЕН",["ИНЕЙ","ЗАРЕЧЬЕ","ДЕПО"],false)
	var c:=Vector3(-.807,1.773,-3.913)
	cup(c,VELLUM)
	letter(Vector3(-.832,1.779,-4.251),on_table(-1.,.165),.18,false)
	# Оптика в латунном корпусе у боковой стойки.
	var scope:=Vector3(-.801,1.831,-5.983)
	for s:float in [-1,1]:
		var p:=scope+X*s*.052
		cyl(p,Z,.037,.152,BLACK,14,.048)
		cyl(p+Z*.073,Z,.053,.027,BRONZE,14)
		cyl(p+Z*.088,Z,.039,.005,AZURE,14)
		cyl(p-Z*.084,Z,.029,.044,BRASS,12)
		cyl(p-Z*.111,Z,.033,.017,GUN,12)
	cyl(scope,X,.021,.11,BRONZE,10)
	for j in 5:
		var gauge:=Vector3(.728,2.014,-5.231+j*.279)
		calibration(gauge,wall(1.),.113,"БАР" if j<3 else "В",12 if j<3 else 600)
	plate(Vector3(.729,2.232,-4.669),wall(1.),1.293,.118,"КОНТРОЛЬНАЯ ПАНЕЛЬ")
