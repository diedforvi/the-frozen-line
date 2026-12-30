extends "res://train/tools/interiors.gd"
## Купе и обеденный зал. На спинках настоящие откидные столики и карманы.
## У подлокотников швы потёрты, в одной паре кресел прервана шахматная партия.
const ROWS:=[-5.289,-3.474,-1.32,.469,2.1,3.912]
const TABLES:=[-4.431,.54,3.543]
const IVORY:=0xf3dcab
const JAM:=0xb0392d
const BUTTER:=0xebbb70
const CRUST:=0x9a4f27
const OLIVE:=0x597154

func _details(kind:int):
	var dining:=kind==L.DINER
	for s:float in [-1,1]:
		for row in 6:
			var facing:=1. if row%2==0 else -1.
			var z:float=TABLES[row/2]-.901*facing if dining else ROWS[row]
			var x:=(.936 if dining else .928)*s
			_seat(Vector3(x,1.696,z-.331*facing),facing,s,row,dining)
		if dining:
			for i in TABLES.size():
				_setting(Vector3(s*.936,1.683,TABLES[i]),s,i)
		else:
			_nets(s)
	if dining:
		_tea_stand()
	else:
		_passengers()

func _seat(back:Vector3,facing:float,s:float,row:int,dining:bool):
	var seat:=Basis(Y,0. if facing>0. else PI)
	var rear:=Basis(Y,PI if facing>0. else .0)
	var pos:=back+seat.z*.145
	var seam:=0xbe7755 if dining else 0x7ba28c
	for edge:float in [-1,1]:
		# Вшитые канты, складки и швы у утопленных пуговиц.
		patch(pos+X*.396*edge,seat,.008,.743,seam)
		patch(pos+Y*.354*edge,seat,.792,.007,seam)
		for j in 4:
			var x:=-.308+j*.208
			var at:=pos+X*x+Y*(.013+.1095*edge)
			for k:float in [-1,1]:
				rule(at,seat,Vector2(.0,.0),Vector2(.093*k,-.098*edge),.0025,seam)
		var bar:=back+Vector3(.407*edge,.428,.0)
		cyl(bar,Y,.022,.023,BRASS,8)
	# Расшитый полотняный чехол поверх подголовника.
	var head:=back+Y*.367+seat.z*.162
	for i in 2:
		patch(head-Y*(.046+.016*i),seat,.429,.004 if i else .009,BRONZE if i else seam)
	for i in 3:
		patch(head+X*.042*(i-1)+Y*.016,seat*Basis(Z,PI/4.),.023,.023,SEAL if dining else TEAL)
	box(back+Vector3(0,.468,0),Vector3(.481,.016,.197),CLOTH,.006)
	var arm:=Vector3(back.x-s*.409,1.664,back.z+facing*.331)
	for j:float in [-.27,.27]:
		cyl(arm+Z*j,Y,.013,.011,BRONZE,6)
	# Потёртая полировка и несколько вытянутых нитей на выступающем крае сиденья.
	var cap:=back+seat.z*.724-Y*.443
	patch(cap,seat,.828,.011,seam)
	for i in 9:
		var step:=i*.012
		var point:=pos+X*s*(.37-step)-Y*(.213+.027*sin(i+row))
		rule(point,seat,Vector2(0,0),Vector2(.015,.011*sin(i)),.0025,THREAD)
	# Обратная сторона спинки.
	var q:=back+rear.z*.089
	var index:=row+1+(6 if s<0. else 0)
	if dining:
		box(q,Vector3(.748,.587,.029),CHESTNUT,.014)
		patch(q+rear.z*.019,rear,.677,.511,WALNUT)
		for edge:float in [-1,1]:
			patch(q+rear.z*.02+Y*.176*edge,rear,.591,.009,BRONZE)
			patch(q+rear.z*.02+X*.282*edge,rear,.009,.357,BRONZE)
		if row==5:
			plate(q+rear.z*.021,rear,.466,.147,"ЧАЙ" if s<0. else "ВЫПЕЧКА",SEAL,BRASS)
		else:
			var pin:=q+rear.z*.024
			cyl(pin,rear.z,.098,.014,BRONZE,12)
			cyl(pin+rear.z*.009,rear.z,.081,.017,SEAL,12)
			print_at(pin+rear.z*.02,rear,"%02d"%index,.059,BRASS)
		return
	var holder:=(row+int(s))%3!=0 and (row<5 or s<0.)
	if not holder:
		var table:=q-Y*.066
		box(table,Vector3(.711,.554,.044),OAK,.019)
		patch(table+rear.z*.024,rear,.648,.489,CHESTNUT)
		corners(table+rear.z*.026,rear,.611,.457,.023,BRONZE)
		for dx:float in [-.207,.207]:
			cyl(table+X*dx-Y*.273+rear.z*.021,X,.018,.112,BRASS,8)
		cyl(table+Y*.283+rear.z*.029,rear.z,.043,.039,DARK_BRASS,10)
		box(table+Y*.241+rear.z*.051,Vector3(.037,.129,.03),BRASS,.009)
		plate(table+rear.z*.025,rear,.418,.105,"СТОЛИК",PINE,PAPER)
	else:
		# Кармашек для расписания и журнал с рисунком горного перевала.
		box(q-Y*.173,Vector3(.663,.27,.078),SADDLE,.016)
		var book:=q+Vector3(-s*.133,.063,0)+rear.z*.031
		var frame:=rear*Basis(Z,-.137*s)
		patch(book,frame,.277,.341,VELLUM)
		patch(book+rear.z*.0015,frame,.25,.314,BLUEPRINT if row%2 else SEAL)
		var page:=book+rear.z*.003
		print_at(page+frame.y*.105,frame,"СЕВЕР",.041,VELLUM,.227)
		for k in 3:
			var p:=page+frame.x*(k-1)*.063+frame.z*.0007*k
			tri(p-frame.x*.06-frame.y*.061,p+frame.y*(.056-k*.013),p+frame.x*.057-frame.y*.061,frame.z,SKY if k%2 else AZURE)
		var map:=q-rear.x*.103*signf((book-q).dot(rear.x))+Y*.032+rear.z*.025
		var axes:=rear*Basis(Z,.076)
		patch(map,axes,.172,.291,PAPER)
		for i in 7:
			patch(map+axes.y*(.119-i*.021)+axes.z*.002,axes,.136,.004,SEAL if i==0 else BLUEPRINT)
		patch(q-Y*.118+rear.z*.041,rear,.609,.014,BRONZE)
		for j in 12:
			patch(q-Y*.206+rear.z*.041+X*(.05*j-.275),rear,.019,.004,LINEN)
	var placard:=q+Y*.326+X*(.311*s)+rear.z*.008
	plate(placard,rear,.176,.093,"%02d"%index,TEAL,BRASS)

func _nets(s:float):
	# Верёвочная сетка провисает между держателями на 38 мм. Мелкие узлы
	# остаются в одном пакете с остальной отделкой даже у пустой полки.
	var b:=wall(s)
	for section in 6:
		var p:=Vector3(s*.929,3.018,-5.658+section*1.678)
		for j in 12:
			var t:=float(j)/12.
			var q:=(j+1)/12.
			var foot:=p+Z*1.678*t
			var next:=p+Z*1.678*q
			var a:=foot+Y*(.247-.038*sin(t*PI))+b.z*.029*sin(t*PI)
			var other:=next+Y*(.247-.038*sin(q*PI))+b.z*.029*sin(q*PI)
			var mid:=a.lerp(next,.5)
			rod(a,other,.007,BRONZE,5)
			for ends in [[foot,other],[a,next]]:
				var from:Vector3=ends[0]
				var to:Vector3=ends[1]
				face((from+to)*.5,(from-to)*.5,(from-to).normalized().cross(b.z)*.0037,b.z,THREAD)
			patch(mid+b.z*.003,b,.013,.012,BRASS)
		if section%2==0:
			_roll(Vector3(s*1.142,3.117,p.z+.738),FELT if section==2 else SEAL)
		else:
			var bag:=Vector3(s*1.131,2.987,p.z+.535)
			trunk(bag,Vector3(.339,.237,.415),MAPLE if s<0. else PINE)
			var v:=bag+b.z*.184+Y*.168
			patch(v,b,.092,.057,PAPER)
			print_at(v+b.z*.001,b,"07",.022,INK,.069)
	for j in 7:
		var corner:=Vector3(s*.953,3.261,-5.658+j*1.678)
		box(corner,Vector3(.097,.052,.044),GOLD,.009)
		cyl(corner+b.z*.047,b.z,.014,.026,STEEL,6)
	for i in 2:
		var edge:=Vector3(s*.947,2.926,-6.018 if i==0 else 4.77)
		cyl(edge+Y*.114,Y,.019,.21,BRONZE,8)
		cyl(edge+Y*.202,Y,.029,.041,BRASS,12,.013)
	_scattered_scarf(s,3.632 if s<0. else -2.146)

func _roll(p:Vector3,tint:int):
	cyl(p,Z,.128,.624,tint,16)
	for side:float in [-1,1]:
		var edge:=p+Z*.313*side
		for i in 3:
			ring(edge,Z,.035+.037*i,.011,.007,HIDE,12)
		var strap:=p+Z*.189*side
		cyl(strap,Z,.135,.041,WALNUT,16)
		box(strap+Y*.134,Vector3(.057,.014,.056),BRASS,.003)

func _scattered_scarf(s:float,z:float):
	var b:=wall(s)
	var c:=Vector3(s*.851,2.952,z)
	var color:=BERRY if s<0. else 0xd8903b
	# Край шарфа перекинут через ограждение.
	var path:=[Vector2(1.184,3.238),Vector2(.943,3.274),Vector2(.889,3.213),
		Vector2(.845,3.086),Vector2(.86,2.979),Vector2(.846,2.811),Vector2(.892,2.593),Vector2(.884,2.512)]
	var prev:=PackedVector3Array()
	for i in path.size():
		var row:=PackedVector3Array()
		for j in 7:
			var q:Vector2=path[i]
			var point:=Vector3(s*(q.x+.009*cos(j*2.091+i*.24)),q.y,z+(j-3)*.035+sin(i)*.009)
			row.append(point)
		if i>0:
			for j in 6:
				var p:Vector3=prev[j]
				var n:=(prev[j+1]-p).cross(row[j]-p).normalized()
				var sheet:=_paint(color if j not in [1,4] else CLOTH)
				sheet.quad(p,prev[j+1],row[j+1],row[j],n)
				sheet.quad(p,prev[j+1],row[j+1],row[j],-n)
		prev=row
	for edge in prev:
		rod(edge,edge+Vector3(.003,-.059,.01),.004,THREAD,5)
	for j in 3:
		var q:=c+Y*(-.416+j*.031)-b.z*.013
		patch(q,b,.204,.014,BRASS if j==1 else IVORY)

func _passengers():
	# Плёночный аппарат в чехле, оставленный рядом со сложенной курткой.
	var seat:=Vector3(.897,1.386,3.964)
	var camera:=seat+Y*.093
	box(camera,Vector3(.253,.184,.128),HIDE,.021)
	box(camera+Vector3(.0,.059,-.041),Vector3(.238,.052,.083),SILVER,.008)
	for i in 3:
		cyl(camera-Z*(.07+i*.024),Z,.072-i*.006,.026,GUN if i%2==0 else SILVER,16)
	cyl(camera-Z*.134,Z,.042,.022,AZURE,16)
	cyl(camera+Vector3(.073,.092,0.),Y,.033,.026,SILVER,10)
	pipe([camera-X*.119,camera+Vector3(-.178,-.065,.017),seat+Vector3(-.198,.011,-.161),
		seat+Vector3(-.04,.011,-.282),seat+Vector3(.168,.011,-.181),camera+X*.115],.008,SADDLE,6)
	var hat:=Vector3(-.931,1.389,3.878)
	cyl(hat+Y*.014,Y,.162,.026,NAVY,18,.137)
	cyl(hat+Y*.079,Y,.137,.119,BLUEPRINT,16,.097)
	cyl(hat+Y*.135,Y,.093,.037,BLUEPRINT,16,.061)
	cyl(hat+Y*.041,Y,.138,.049,SADDLE,16)
	cyl(hat+Y*.042-Z*.135,Z,.029,.011,BRASS,8)
	cyl(hat+Y*.155,Y,.017,.017,BRASS,8)
	for s:float in [-1,1]:
		var table:=Vector3(1.087*s,1.667,-.435)
		# Очки и билеты лежат рядом с остывшим чаем.
		var paper:=table+Vector3(-.073*s,.046,-.093)
		var b:=on_table(s,.198)
		patch(paper,b,.164,.081,VELLUM)
		patch(paper-b.y*.024+b.z*.001,b,.163,.009,SEAL)
		print_at(paper+b.z*.002+b.y*.012,b,"БИЛЕТ  07",.017,INDIGO,.141)
		var specs:=table-.18*s*X+Z*.124+Y*.015
		for i:float in [-1,1]:
			ring(specs+Z*.039*i,Y,.032,.003,.006,BRONZE,16)
			rod(specs+Z*.071*i,specs+X*.094*s-Z*.031*i,.0027,BRONZE,5)
		rod(specs-Z*.014,specs+Z*.014,.003,BRONZE,6)
	# Книга с раскрытой схемой сети.
	var book:=Vector3(-.934,1.399,-3.422)
	var page:=on_table(-1.,-.095)
	for s:float in [-1,1]:
		var p:=book+page.x*.092*s
		box(p,Vector3(.187,.248,.021),SADDLE,.005,page)
		box(p+Y*.016,Vector3(.172,.227,.017),VELLUM,.005,page)
		for i in 10:
			patch(p+Y*.026+page.y*(.081-.017*i),page,.126+.014*cos(i*2.03),.003,BLUEPRINT)
	print_at(book-Y*.001+page.y*.115,page,"ПУТЬ",.014,SEAL,.061)
	# Зимний дорожный шарф и запасная дорожная сумка.
	trunk(Vector3(.944,1.386,-5.179),Vector3(.412,.312,.367),0xa26942)
	letter(Vector3(-.991,1.396,-1.287),on_table(-1.,-.241),.219,false)

func _setting(c:Vector3,s:float,index:int):
	var table:=Basis(X,-PI/2.)
	var is_reward:=index==1 and s<0.
	for edge:float in [-1,1]:
		for j in 2:
			patch(c+Z*(.107+.021*j)*edge+Y*.014,table,.831,.008 if j==0 else .004,BRASS)
		if is_reward: continue
		var dish:=c+Vector3(-s*.131,.05,edge*.244)
		ring(dish-Y*.014,Y,.153,.008,.005,BRASS,24)
		ring(dish-Y*.006,Y,.121,.005,.006,AZURE,24)
		var choice:=(index+int(edge)+int(s)+4)%3
		_pastry(dish,choice)
		var fork:=c+Vector3(-s*.336,.024,edge*.267)
		box(fork,Vector3(.054,.01,.238),CLOTH,.004)
		rod(fork-Z*.091*edge+Y*.013,fork+Z*.046*edge+Y*.013,.008,CHROME,8)
		box(fork+Z*.051*edge+Y*.012,Vector3(.027,.009,.027),CHROME,.003)
		for k in 3:
			rod(fork+Vector3(-.011+.011*k,.012,.059*edge),fork+Vector3(-.011+.011*k,.012,.103*edge),.003,CHROME,5)
	if is_reward: return
	var sign_base:=c+Vector3(.05*s,.019,.0)
	if index==2 and s<0.:
		var floral:=sign_base
		cyl(floral+Y*.047,Y,.053,.094,AZURE,16,.074)
		cyl(floral+Y*.118,Y,.074,.052,TEAL,16,.029)
		ring(floral+Y*.148,Y,.034,.008,.019,GOLD,14)
		for k in 5:
			var bloom:=floral+Vector3(.081*cos(k*2.443),.273+.105*sin(k*1.97),.051*sin(k*2.443))
			rod(floral+Y*.104,bloom,.004,OLIVE,6)
			for petal in 5:
				var d:=Z.rotated(Y,petal*TAU/5.)
				cyl(bloom+d*.019,Y,.017,.019,VELLUM if k%2 else RED,8,.01)
			cyl(bloom+Y*.009,Y,.012,.017,BRASS,9)
	else:
		var frame:=wall(s)
		box(sign_base+Y*.013,Vector3(.091,.027,.207),WALNUT,.006)
		var p:=sign_base+Y*.14
		box(p,Vector3(.015,.237,.183),BRONZE,.006)
		patch(p+frame.z*.009,frame,.161,.219,VELLUM)
		print_at(p+Y*.08+frame.z*.012,frame,"МЕНЮ",.027,SEAL,.136)
		for k in 3:
			print_at(p+Y*(.031-.038*k)+frame.z*.012,frame,["ЧАЙ","ПИРОГ","МЁД"][k],.018,INDIGO,.124)
		patch(p-Y*.081+frame.z*.012,frame,.112,.006,GOLD)
	var shaker:=c+Vector3(-s*.274,.014,.0)
	for col in 2:
		var p:=shaker+Z*(.037-.074*col)
		cyl(p+Y*.043,Y,.027,.086,CERAMIC if col else NAVY,12,.023)
		cyl(p+Y*.091,Y,.025,.018,SILVER,10,.017)

func _pastry(p:Vector3,k:int):
	match k:
		0:
			cyl(p+Y*.017,Y,.076,.034,CRUST,16,.099)
			cyl(p+Y*.039,Y,.091,.012,JAM,16)
			ring(p+Y*.044,Y,.099,.014,.019,BUTTER,16)
			for j in 5:
				var at:=p+Y*.051+Z*.045*sin(j*TAU/5.)+X*.045*cos(j*TAU/5.)
				cyl(at,Y,.019,.022,0x732f49,8,.015)
				cyl(at+Y*.012,Y,.007,.008,CLOTH,6,.001)
		1:
			for i in 3:
				var center:=p+Z*(.018-.049*i)+X*(.024-.044*(i%2))+Y*(.013+.021*i)
				cyl(center,Y,.061,.024,BUTTER,12,.057)
				for m in 5:
					cyl(center+Y*.012+Z.rotated(Y,m*TAU/5.)*.037,Y,.008,.007,CRUST,6)
		_:
			cyl(p+Y*.037,Y,.068,.071,0xbe7938,20,.102)
			cyl(p+Y*.079,Y,.101,.019,VELLUM,16,.092)
			cyl(p+Y*.103,Y,.081,.036,VELLUM,16,.029)
			cyl(p+Y*.131,Y,.025,.032,JAM,10,.018)
			rod(p+Y*.146,p+Vector3(.021,.177,.0),.003,OLIVE,5)

func _tea_stand():
	for data in [Vector3(-.997,1.719,-1.918),Vector3(1.,1.703,7.93)]:
		var s:=signf(data.x)
		var b:=wall(s)
		var p:Vector3=data
		for row in 12:
			var d:=Z.rotated(Y,row*PI/6.)
			rod(p+d*.205+Y*.216,p+d*.241+Y*.427,.009,BRONZE,6)
		ring(p+Y*.49,Y,.189,.009,.019,GOLD,24)
		ring(p+Y*.592,Y,.082,.011,.029,BRONZE,16)
		var medallion:=p+b.z*.233+Y*.339
		cyl(medallion,b.z,.06,.021,PINE,16)
		ring(medallion+b.z*.014,b.z,.057,.006,.014,BRASS,16)
		print_at(medallion+b.z*.019,b,"07",.036,BRASS)
	for i in 3:
		var c:=Vector3(.686,1.778,-2.556+i*.573)
		plate(c,wall(1.),.341,.091,["ХЛЕБ","ПИРОГ","ПРЯНИК"][i],SEAL,PAPER)
		box(c+X*.013,Vector3(.021,.096,.347),MAHOGANY,.007)
		rod(c-Y*.074,c+Y*.016,.011,BRASS,6)
	# Доска меню с отпечатанной сменой на окне между шторами.
	var p:=Vector3(1.288,2.493,-2.741)
	box(p,Vector3(.047,.682,.535),CHESTNUT,.017)
	patch(p-X*.026,wall(1.),.482,.627,0x203b39)
	print_at(p+Y*.226-X*.029,wall(1.),"К ЧАЮ",.06,CLOTH,.366)
	for j in 4:
		var line:=p+Y*(.109-.089*j)-X*.029
		print_at(line,wall(1.),["МЁД","ПРЯНИК","ПИРОГ","МОЛОКО"][j],.033,VELLUM,.312)
	for delta:float in [-1.,1.]:
		var at:=p+Y*.339+Z*.203*delta
		rod(at,at+Y*.286,.006,BRONZE,6)
