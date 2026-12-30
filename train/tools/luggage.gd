extends "res://train/tools/interiors.gd"
## Багаж. Положение замков и клипс следует габаритам реальных чемоданов.
## Самый старый, с наклейкой маяка, оставлен напротив механических весов.
const DEEP_BLUE:=0x28517a
const SKY_BLUE:=0x89b8c5
const TRIM:=0xe0b476
const PURPLE:=0x552c48
const MILK:=0xf3ead9

func _details(_kind:int):
	for s:float in [-1,1]:
		var b:=wall(s)
		for j in 5:
			var z:=-5.323+2.115*j
			var x:=s*.999
			var sign_pos:=Vector3(.623*s,2.695,z+.196)
			plate(sign_pos,b,.343,.103,"ПОЛКА %02d"%(1+j+(5 if s>0 else 0)),PINE)
			var marker:=Vector3(.639*s,2.602,z+1.013)
			for k in 6:
				cyl(marker-Y*k*.269,X,.014,.025,BRONZE,6)
			for k in 3:
				var p:=Vector3(x,1.365+.672*k,z)
				if j==4:
					if s<0. and k==1:continue
					if s>0. and k<2:
						if k==0:
							_leather(Vector3(x,1.363,z+.348),b,24,true)
						else:
							# Винтажная фототехника на отдельной полке.
							_camera(p+Z*.484+Y*.018,b)
							_tripod(p-Z*.226+Y*.043)
						continue
				for l in 3:
					if j==4 and s<0. and k==0 and l==1:continue
					var at:=p+Z*(l*.642-.644)
					var code:=j*9+k*3+l+1+(45 if s>0. else 0)
					if (j+k+l)%3==1:
						_hat(at,b,code)
					elif (j*7+k+l)%4==2:
						_paper(at,b)
					else:
						_leather(at,b,code)
	_skis()

func _leather(at:Vector3,b:Basis,code:int,large:=false):
	var h:=.35 if large else .333
	var w:=.744 if large else .551
	var p:=at+Y*h*.5+b.z*.237
	for s:float in [-1,1]:
		var lock:=p+Z*s*w*.282+Y*.03+b.z*.028
		patch(lock,b,.047,.045,DARK_BRASS)
		patch(lock+b.z*.001,b,.031,.023,BRASS)
		var clip:=p+b.x*s*.063+b.z*.036+Y*.033
		rod(clip-b.z*.023,clip+b.z*.022,.011,BRONZE,6)
		for edge:float in [-1,1]:
			var q:=p+b.x*s*(w*.5-.056)+Y*(h*.5-.051)*edge
			patch(q,b,.063,.029,DARK_BRASS)
			patch(q-b.x*s*.017-Y*.012*edge,b,.022,.053,DARK_BRASS)
			patch(q+b.z*.002,b,.016,.012,GOLD)
	var handle:=p+Y*.033+b.z*.058
	rod(handle-Z*.069,handle+Z*.069,.013,HIDE,8)
	if code%3==0 or large:
		var tag:=handle+b.x*.085-Y*.095
		_label(tag,b,code)
	else:
		patch(p-Y*.049,b,.202,.013,BRONZE)
	if large:
		_decal(p-b.x*.111-Y*.052,b*Basis(Z,.032))

func _label(at:Vector3,b:Basis,code:int):
	var frame:=b*Basis(Z,.169+.371*sin(code))
	var hole:=at+frame.y*.047
	patch(at,frame,.089,.129,CLOTH)
	patch(at-frame.y*.038+frame.z*.001,frame,.089,.025,0xb64c2e if code%2==0 else PINE)
	cyl(hole,b.z,.009,.005,BRONZE,8)
	rod(hole,hole+Y*.047-b.x*.043,.0029,HIDE,5)
	print_at(at+frame.z*.001,frame,"%02d"%code,.023,INDIGO,.076)

func _decal(p:Vector3,b:Basis):
	# Наклейка со светлым силуэтом маяка, чайкой и волной.
	patch(p,b,.163,.125,VELLUM)
	var v:=p+b.z*.0007
	patch(v,b,.149,.111,SKY_BLUE)
	cyl(v+b.x*.039+b.y*.012+b.z*.001,b.z,.021,.001,LEMON,12)
	patch(v+b.z*.002-b.y*.021,b,.149,.035,DEEP_BLUE)
	patch(v+b.z*.002-b.y*.047,b,.149,.017,SEAL)
	var q:=p-b.x*.023+b.z*.004
	tri(q-b.x*.027-b.y*.021,q+b.y*.043,q+b.x*.023-b.y*.021,b.z,VELLUM)
	patch(q+b.z*.001+b.y*.018,b,.029,.009,SEAL)
	patch(q+b.z*.001+b.y*.029,b,.019,.012,PAPER)
	for i in 3:
		patch(q+b.z*.002+b.x*.047-b.y*(.009+.009*i),b,.041-.009*i,.002,CLOTH)

func _hat(at:Vector3,b:Basis,code:int):
	var p:=at+b.z*.236+Y*.129
	var tie:=p+b.z*.023
	if code%2==1:
		patch(tie,b,.151,.073,CARD)
		print_at(tie+b.z*.001,b,"%02d"%code,.022,SEAL,.12)
	for s:float in [-1,1]:
		var y:=at+Y*.058+b.x*.207*s
		rod(y,y+Y*.195,.007,BRONZE,5)
	if code%4==0:
		pipe([at+Y*.318+Z*.091,at+Y*.363+Z*.064,at+Y*.363-Z*.064,at+Y*.318-Z*.091],.008,HIDE,6)

func _paper(at:Vector3,b:Basis):
	var q:=at+Y*.136+b.z*.216+Z*.092
	patch(q,b,.136,.098,VELLUM)
	patch(q+b.y*.012+b.z*.001,b,.106,.007,SEAL)
	for i in 3:
		patch(q-b.y*(.006+i*.009)+b.z*.001,b,.096-.015*i,.003,INDIGO)

func _camera(c:Vector3,b:Basis):
	var center:=c+Y*.136
	box(c,Vector3(.436,.042,.355),SADDLE,.012)
	box(center,Vector3(.175,.224,.316),BLACK,.018)
	for s:float in [-1,1]:
		box(center+Y*.092*s,Vector3(.177,.037,.319),SILVER,.012)
		cyl(center+Y*.121+b.x*.114*s,Y,.033,.022,BRONZE,12)
		cyl(center+Y*.135+b.x*.114*s,Y,.027,.014,STEEL,10)
		var peg:=center+Z*.161*s
		cyl(peg,Z,.019,.027,BRASS,8)
		pipe([peg,peg+b.x*.012*s+b.z*.139,c+b.z*.163+b.x*.155*s,c+b.z*.18],.008,HIDE,6)
	var lens:=center+b.z*.087
	cyl(lens+b.z*.054,b.z,.094,.111,GUN,22,.079)
	for j in 4:
		cyl(lens+b.z*(.026+.024*j),b.z,.097-.004*j,.01,BRONZE if j==3 else STEEL,20)
	cyl(lens+b.z*.115,b.z,.077,.016,INK,24)
	cyl(lens+b.z*.129,b.z,.061,.014,DEEP_BLUE,24)
	cyl(lens+b.z*.138,b.z,.044,.008,0x243b51,20)
	cyl(lens+b.z*.143+Y*.023-b.x*.017,b.z,.014,.007,SKY_BLUE,10)
	var hood:=center+Y*.141
	box(hood,Vector3(.161,.069,.113),GUN,.009)
	box(hood+b.z*.079,Vector3(.018,.049,.071),BRONZE,.005)
	patch(hood+b.z*.091,b,.056,.037,DEEP_BLUE)
	plate(center+b.z*.089-b.x*.122+Y*.056,b,.064,.033,"СМ",INK,PAPER,BRONZE)

func _tripod(c:Vector3):
	# Складной деревянный штатив, связанные ножки и шаровая головка.
	for i in 3:
		var p:=c+X*.059*(i-1)+Y*(.022+.054*(i%2))
		box(p,Vector3(.058,.109,.802),OAK,.011)
		box(p+Y*.041,Vector3(.019,.032,.771),WALNUT,.003)
		cyl(p-Z*.429,Z,.047,.06,BRONZE,8,.014)
	for s:float in [-1,1]:
		box(c+Z*.282*s+Y*.041,Vector3(.224,.179,.053),SADDLE,.021)
		box(c+Z*.282*s+Y*.038-X*.114,Vector3(.014,.069,.069),GOLD,.003)
	cyl(c+Z*.468+Y*.046,Z,.114,.131,GUN,12,.062)
	cyl(c+Z*.541+Y*.056,Z,.063,.029,BRONZE,12)

func _skis():
	for j in 4:
		var z:=7.166+.183*j
		var x:=1.265-.081*(j%2)
		var start:=Vector3(x-.215,.91,z)
		var end:=Vector3(x,2.688,z)
		var color:=BERRY if j<2 else OCHRE
		var b:=wall(1.)*Basis(X,-.12)
		var face_mid:=(start+end)*.5-X*.018
		for s:float in [-1,1]:
			patch(face_mid+Z*.053*s,b,.009,1.717,color)
			patch(face_mid+Z*.063*s,b,.005,1.718,CLOTH)
		for h:float in [.455,.543]:
			patch(face_mid+b.y*h,b,.097,.043,color)
		plate(face_mid+b.y*.691,b,.096,.118,"07",PINE,PAPER)
		var heel:=Vector3(x-.152,1.739,z)
		box(heel-X*.052,Vector3(.016,.16,.089),SILVER,.006)
		for s:float in [-1,1]:
			cyl(heel-X*.064+Y*.037*s,X,.013,.013,BRONZE,6)
			rod(heel+Z*.044*s-Y*.039,heel+Z*.044*s-Y*.22,.009,BRONZE,6)
		pipe([heel+Z*.051,heel-X*.099+Z*.05,heel-X*.099-Z*.05,heel-Z*.051],.012,SADDLE,6)
		var stop:=heel-Y*.226
		box(stop,Vector3(.068,.056,.099),STEEL,.006)
		box(stop-X*.027+Y*.018,Vector3(.05,.024,.094),BRONZE,.008)
	for i in 2:
		var base:=Vector3(.928+.04*i,.933,7.255+.246*i)
		var cap:=base+Vector3(-.016,1.193,.131-.106*i)
		rod(base,cap,.013,MAPLE,8)
		ring(base+Y*.173,Y,.084,.013,.011,STEEL,12)
		for axis:Vector3 in [X,Z]:
			rod(base+Y*.172-axis*.08,base+Y*.172+axis*.08,.006,BRONZE,5)
		cyl(cap+Y*.039,Y,.024,.202,SADDLE,8)
		cyl(cap+Y*.147,Y,.026,.026,BRASS,8)
		pipe([cap+Y*.137,cap+Y*.119-X*.06,cap-X*.062-Y*.096,cap-X*.052-Y*.106,cap+Y*.107],.005,FELT,5)
