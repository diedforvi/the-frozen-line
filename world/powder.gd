extends RefCounted
## Мягкий наст поверх неизменного твёрдого основания. Один участок на вагон.
## Сетки совместно используются на всём маршруте, карты контакта живут вблизи.
const C=preload("res://core/catalog.gd")
const Treads=preload("res://world/treads.gd")
const WIND=preload("res://world/wind.res")
static var surfaces:Dictionary={}
var game
var loaded:Dictionary={}
var floor_tiles:Dictionary={}
var foot:=-1.
var previous:=9999
var detail:=1
var timer:=0.
var visuals:=DisplayServer.get_name()!="headless"

func attach(session):
	game=session
	if not Treads.clean(game.d.get("snow_pass",null)):game.d.snow_pass={}
	if not game.d.get("snow_cut") is Dictionary:game.d.snow_cut={}

# У дальних поверхностей реже поперечные ряды. Вдоль общего края
# используются одни и те же X и одинаковые значения в мировых координатах.
static func surface(bridge:bool,dense:bool)->ArrayMesh:
	var key:=(2 if bridge else 0)+(1 if dense else 0)
	if surfaces.has(key):return surfaces[key]
	var side:=PackedFloat32Array()
	for x in range(1,75 if bridge else 97):side.append(float(x)/6.)
	if bridge:side.append(12.36)
	else:
		for j in range(1,33):side.append(16.+j*.87)
		side.append(78.)
	var width:=side.size()*2+1
	var rows:=111 if dense else 11
	var n:=width*rows
	var positions:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var tris:=PackedInt32Array()
	positions.resize(n)
	normals.resize(n)
	normals.fill(Vector3.UP)
	tris.resize((rows-1)*(width-1)*6)
	var at:=0
	for z in rows:
		var y:=-10.+float(z)*20./(rows-1)
		for x in width:
			var delta:=x-side.size()
			var xx:=.0 if delta==0 else signi(delta)*side[absi(delta)-1]
			var a:=z*width+x
			positions[a]=Vector3(xx,.006 if bridge else 0.,y)
			if z==rows-1 or x==width-1:continue
			tris[at]=a
			tris[at+1]=a+1
			tris[at+2]=a+width+1
			tris[at+3]=a
			tris[at+4]=a+width+1
			tris[at+5]=a+width
			at+=6
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=tris
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	surfaces[key]=m
	return m

func place(i:int,node:Node3D,z:float,template:ShaderMaterial):
	if not visuals:return
	var zone:=C.zone(i)
	var m:=MeshInstance3D.new()
	m.name="Снег_"+str(i+1)
	var mat:ShaderMaterial=template.duplicate()
	m.mesh=surface(zone==3,false)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin=.58
	m.position.z=z
	node.add_child(m)
	m.material_override=mat
	var lamp:=C.lamp_x(i)
	var hut:=i==0 or i==211 or (zone in [0,4] and i%8==4)
	var outside:=1. if zone not in [3,6] else (.36 if zone==3 else .10)
	var wall:=1.59+C.thickness(i)*1.02 if i>=0 and i<500 else .0
	mat.set_shader_parameter("shape_info",Vector4(wall,lamp,1. if hut else 0.,outside))
	if lamp>0.:mat.set_shader_parameter("lamp_z",C.LAMP_Z)
	var yard_z:float=node.get_meta("yard_z",INF)
	var yard:=absf(node.position.z+z-yard_z)<36.
	if yard:mat.set_shader_parameter("yard_z",yard_z)
	mat.set_shader_parameter("segment",float(i))
	mat.set_shader_parameter("relief",true)
	mat.set_shader_parameter("wind_map",WIND)
	floor_tiles[i]=m
	loaded[i]=Treads.new(i,mat,yard and zone not in [3,6])
	previous=9999

func drop(key:int):
	for j in 3:
		var i:=key*3+j
		loaded.erase(i)
		floor_tiles.erase(i)
	previous=9999

func stamp(p:Vector3,yaw:float,riding:bool,travel:float=.4):
	if p.y>.09 or absf(p.x)<1.9 or not game:return
	if p.x< -16.3 or p.x>44.3 or p.z>48.0 or p.z< -10082.:return
	var amount:=1.25+clampf(travel,.2,1.48)
	if not riding:
		foot=-foot
		var n:=game.d.snow_pass.get(roundi(-p.z/20.),PackedVector4Array()).size() as int
		# Лёгкий разнос носков зависит от отдельных шагов, без обращения
		# к генератору погоды и находок.
		p+=Vector3(cos(yaw),0.,-sin(yaw))*(.116*foot+.021*sin(n*3.94))
		yaw-=foot*(.054+.068*cos(2.256*n))
		amount=foot
	var i:=roundi(-p.z/20.)
	var data:Dictionary=game.d.snow_pass
	var mark:=Vector4(p.x,p.z,yaw,amount)
	for j in range(i-1,i+2):
		if absf(p.z+j*20.)>11.2:continue
		var reset:=Treads.add(data,j,mark)
		if loaded.has(j) and loaded[j].now_near:
			if reset:
				# Самый свежий шаг рисуем сразу, пока убираем старые.
				loaded[j].press(mark)
				loaded[j].refresh(data[j])
			else:loaded[j].press(mark)

func _contacts(center:int):
	var anchors:={}
	for dev in game.d.stations:
		if dev.kind>1:continue
		var p:Vector3=dev.pos
		var nearest:=roundi(-p.z/20.)
		if absi(center-nearest)>3:continue
		for i in range(nearest-1,nearest+2):
			if absf(p.z+i*20.)>13. or not loaded.has(i):continue
			if not anchors.has(i):anchors[i]=[]
			anchors[i].append(Vector4(p.x,p.z,dev.rot,0. if dev.kind==1 else (2. if dev.active else 1.)))
	for i in loaded:
		var t=loaded[i]
		if t.now_near:t.update_layout(anchors.get(i,[]))

func tick(where:Vector3,dt:float):
	if loaded.is_empty() or not game:return
	var center:=roundi(-where.z/20.)
	if center!=previous:
		previous=center
		for i in loaded:
			var t=loaded[i]
			var high:=absi(center-i)<=(1 if detail==0 else 2)
			if high==t.now_near:continue
			t.now_near=high
			floor_tiles[i].mesh=surface(C.zone(i)==3,high)
			if not high:t.release()
			elif game.d.snow_pass.has(i):t.refresh(game.d.snow_pass[i])
		timer=0.
	timer-=dt
	if timer<=0.:
		_contacts(center)
		timer=.18
	# За один кадр восстанавливаем не больше пяти шагов в сумме,
	# начиная с участка под наблюдателем, даже при загрузке нескольких карт.
	var budget:=5
	for offset in [0,-1,1,-2,2]:
		var part=loaded.get(center+offset)
		if not part or not part.replay:continue
		var amount:=mini(budget,part.records.size()-part.cursor)
		part.continue_refresh(amount)
		budget-=amount
		if budget<=0:break
	for i in loaded:
		var t=loaded[i]
		# При расчистке отступает снег именно у линии ледяной оболочки.
		# Трап и подход к нему открыты всегда, даже в самом начале игры.
		var mask:=cut_mask(i)
		if mask!=t.last_carve:
			t.mat.set_shader_parameter("swept",Vector2i(mask&1073741823,(mask>>30)&1073741823))
			t.last_carve=mask
		if t.now_near:t.upload()

func cut_mask(i:int)->int:
	if i<0 or i>=500:return 0
	var part:float=game.d.progress.get(i,.0)
	if part>=1.:return -1
	var mask=game.d.snow_cut.get(i,-1 if part>0. else 0)
	return mask if mask is int else -1

func uncover(i:int,p:Vector3,radii:Vector3,finished:bool):
	if i<0 or i>=500 or not game:return
	if finished:
		game.d.snow_cut.erase(i)
		return
	var mask:=cut_mask(i)
	if mask==-1:return
	# Высокий взмах у окна не должен изменять снег вдоль всего борта.
	# У самой земли оставляем зазор под кромкой только после реальной выемки.
	var extent:=maxf(radii.x,maxf(radii.y,radii.z))
	if p.y<extent+.61:
		var z:=p.z+20.*i
		var length_m:=extent+1.01
		var start:=clampi(floori((z-length_m+10.)*1.5),0,29)
		var end:=clampi(ceili((z+length_m+10.)*1.5),0,29)
		for j in range(start,end+1):
			if p.x+extent>0.:mask|=1<<j
			if p.x-extent<0.:mask|=1<<(j+30)
	game.d.snow_cut[i]=mask
