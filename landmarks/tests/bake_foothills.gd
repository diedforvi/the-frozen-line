extends SceneTree
## Средняя гряда и хвойные заросли. Прирельсовые деревья полностью объёмные,
## а здесь уже за границей доступной игроку части горной долины видны кроны.
const OUTPUT="res://landmarks/"
const PREVIEW="res://landmarks/tests/qa.tmp/terrain/"
const ROCK=preload("res://landmarks/schist.gdshader")
const SCHIST=preload("res://landmarks/schist.res")
const WOODS=preload("res://landmarks/taiga.gdshader")
const LENGTH:=240.
const WIDTH:=96.
const ROOT:=49.
const ROWS:=144
const COLS:=52
const VARIANTS:=12
const PIXELS:=128
var detail:=FastNoiseLite.new()
var masses:=FastNoiseLite.new()
var cover:=FastNoiseLite.new()
var rng:=RandomNumberGenerator.new()
var canopy:=Image.create_empty(PIXELS*VARIANTS,PIXELS*2,false,Image.FORMAT_RGBA8)
var depth:=PackedFloat32Array()
var firs:=0
var work:=OUTPUT

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_run.call_deferred()

func _run() -> void:
	if "preview" in OS.get_cmdline_user_args():
		work=PREVIEW
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PREVIEW))
	rng.seed=34159258
	masses.seed=83218
	masses.frequency=.0191
	masses.fractal_octaves=3
	masses.fractal_gain=.44
	detail.seed=7853752
	detail.frequency=.066
	detail.fractal_octaves=4
	detail.fractal_gain=.436
	detail.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	cover.seed=497
	cover.frequency=.047
	cover.fractal_octaves=3
	for variant in VARIANTS:
		_pine(variant)
	if canopy.generate_mipmaps()!=OK:
		push_error("Не удалось создать уровни детализации крон")
		quit(2)
		return
	canopy.save_png(PREVIEW+"trees.png")
	var terrain_material:=ShaderMaterial.new()
	terrain_material.shader=ROCK
	terrain_material.set_shader_parameter("bedrock",SCHIST)
	terrain_material.set_shader_parameter("distant",true)
	var grove_material:=ShaderMaterial.new()
	grove_material.shader=WOODS
	grove_material.set_shader_parameter("evergreen",ImageTexture.create_from_image(canopy))
	var group:=Node3D.new()
	group.name="Отроги"
	for side in [-1.,1.]:
		var terrain:=_slopes(side)
		_attach(group,terrain,terrain_material)
		_attach(group,_trees(side,terrain),grove_material)
	var scene:=PackedScene.new()
	var path:=work+"foothills.scn"
	if scene.pack(group)!=OK or ResourceSaver.save(scene,path,ResourceSaver.FLAG_COMPRESS)!=OK:
		group.free()
		push_error("Не удалось сохранить "+path)
		quit(2)
		return
	print("Крон ",firs,"    ",path,"   %.2f МБ"%(FileAccess.get_file_as_bytes(path).size()*.000001))
	group.free()
	quit()

func _attach(parent:Node3D,mesh:ArrayMesh,material:ShaderMaterial) -> void:
	var model:=MeshInstance3D.new()
	model.name="План%d"%parent.get_child_count()
	model.mesh=mesh
	model.material_override=material
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.extra_cull_margin=3.0
	parent.add_child(model)
	model.owner=parent

func _stamp(tile:int,p:Vector3,radius:float,snow:float,hit:float,leaf:float) -> void:
	var x0:=maxi(0,floori(p.x-radius))
	var x1:=mini(PIXELS-1,ceili(p.x+radius))
	var y0:=maxi(0,floori(p.y-radius))
	var y1:=mini(PIXELS*2-1,ceili(p.y+radius))
	var shade:=Color(snow,hit*.5+.5,leaf,1.)
	for y in range(y0,y1+1):
		for x in range(x0,x1+1):
			var d2:=Vector2(x,y).distance_squared_to(Vector2(p.x,p.y))
			if d2<=radius*radius:
				var level:=p.z+sqrt(maxf(.0,radius*radius-d2))
				if depth[x+y*PIXELS]>level:
					continue
				depth[x+y*PIXELS]=level
				canopy.set_pixel(tile*PIXELS+x,y,shade)

func _pine(tile:int) -> void:
	depth.resize(PIXELS*PIXELS*2)
	depth.fill(-200.)
	var gust:=rng.randf_range(-6.,6.)
	var width:=rng.randf_range(.68,1.)
	var lean:=rng.randf_range(.05,.46)
	var snow_amount:=rng.randf_range(.31,.82)
	var bottom:=rng.randf_range(.74,.97)
	for y in range(3,252):
		_stamp(tile,Vector3(64.+gust*(1.-y/252.),y,0),1.+y*.009,.12,.15,.25)
	for k in range(0,27):
		var ratio:=float(k)/27.
		var y:=ratio*bottom*248.+7.+rng.randf_range(-1.,1.)
		var branches:=rng.randi_range(5,9)
		var rot:=rng.randf_range(.0,TAU)
		for j in branches:
			var angle:=rot+(j+rng.randf_range(-.25,.25))*TAU/branches
			var right:=Vector3(sin(angle),0.,cos(angle))
			var lateral:=Vector3(cos(angle),0.,-sin(angle))
			var crown:=Vector3(64.+gust*(1.-y/252.),y,0.)
			var size:=(5.4+pow(ratio,.84)*48.)*width*rng.randf_range(.75,1.14)
			var drift:=rng.randf_range(.13,.41)+lean
			var snowy:=rng.randf()<snow_amount
			for i in range(2,ceili(size)+1):
				var t:=float(i)/size
				var root:=crown+right*float(i)
				root.y+=drift*size*t*(1.46-.61*t)
				_stamp(tile,root,1.76-t*.64,.24,right.x,.34)
				var tuft:=rng.randf_range(3.,10.)*(1.27-t*.70)
				var blade:=lateral*tuft*rng.randf_range(.1,.76)*(1. if i%2==0 else -1.)+right*1.4
				blade.y=rng.randf_range(-2.2,6.)
				var icy:=snowy and rng.randf()>.22
				for l in range(4):
					var tip:=root+blade*(l*.33)
					var r:=rng.randf_range(1.3,2.4)*(1.-l*.11)
					_stamp(tile,tip,r,rng.randf_range(.068,.39),right.x,.23+.08*l)
					if icy:
						_stamp(tile,tip+Vector3.UP*(-r*.84)+Vector3.BACK*.74,r*.946,rng.randf_range(.6,.97),right.x*.85,.775)

func _shape(side:float,x:float,z:float) -> Vector2:
	# Шум задан на поверхности цилиндра, поэтому и форма, и лес
	# непрерывно переходят через шов между двумя копиями гряды.
	var t:=TAU*fposmod(z,LENGTH)/LENGTH
	var u:=sin(t)*LENGTH/TAU
	var v:=cos(t)*LENGTH/TAU
	var m:=masses.get_noise_3d(side*(x-49.+760.),u,v)
	var crag:=detail.get_noise_3d(side*x,u,v)
	var fen:=cover.get_noise_3d(side*x,u,v)
	var crown:=smoothstep(49.,113.,x)*(1.-smoothstep(121.,145.,x))
	var mountain:=36.4+7.13*sin(3.*t+1.6*side)+3.71*sin(5.*t+.37)+m*19.7+(crag-.28)*6.41
	var height:=-3.48+mountain*crown
	var grove:=clampf(.78+.61*fen+.16*sin(4.*t+side)-smoothstep(23.+m*6.,39.+m*6.,height),0.,1.)
	return Vector2(height,grove)

func _slopes(side:float) -> ArrayMesh:
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var count:=COLS+1
	for j in ROWS+1:
		var z:=j*LENGTH/ROWS-LENGTH*.5
		for i in count:
			var x:=ROOT+i*WIDTH/COLS
			var value:=_shape(side,x,z)
			vertices.append(Vector3(side*x,value.x,z))
			colors.append(Color(value.y,0.,0.,1.))
			if i==0 or j==0:
				continue
			var d:=vertices.size()-1
			var b:=d-count
			if side>0.:
				indices.append_array(PackedInt32Array([b-1,b,d,d,d-1,b-1]))
			else:
				indices.append_array(PackedInt32Array([b-1,d,b,d,b-1,d-1]))
	for j in ROWS+1:
		for i in count:
			var id:=i+j*count
			var dx:=vertices[id+int(i<COLS)]-vertices[id-int(i>0)]
			var dz:=vertices[posmod(j+1,ROWS)*count+i]-vertices[posmod(j-1,ROWS)*count+i]
			dz.z=2.*LENGTH/ROWS
			normals.append(dz.cross(dx).normalized()*side)
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _root(samples:PackedVector3Array,x:float,z:float) -> float:
	var u:=(x-ROOT)*COLS/WIDTH
	var t:=(z+LENGTH*.5)*ROWS/LENGTH
	var j:=clampi(floori(t),0,ROWS-1)
	var k:=clampi(floori(u),0,COLS-1)
	var a:=j*(COLS+1)+k
	var b:=a+COLS+1
	u-=k
	t-=j
	if u>=t:
		return samples[a].y*(1.-u)+samples[a+1].y*(u-t)+samples[b+1].y*t
	return samples[a].y*(1.-t)+samples[b].y*(t-u)+samples[b+1].y*u

func _trees(side:float,terrain:ArrayMesh) -> ArrayMesh:
	var samples:PackedVector3Array=terrain.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var vertices:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var sizes:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for q in 3490:
		var z:=rng.randf_range(-120.,120.)
		var x:=rng.randf_range(61.,122.)
		var value:=_shape(side,x,z)
		if value.x<.18 or rng.randf()>value.y:
			continue
		var p:=Vector3(side*x,_root(samples,x,z)-.39,z)
		var tile:=rng.randi_range(0,VARIANTS-1)
		var height:=rng.randf_range(3.43,7.77)*lerpf(.722,1.,value.y)
		var w:=height*rng.randf_range(.19,.267)
		var brightness:=rng.randf_range(.695,1.113)
		var b:=vertices.size()
		firs+=1
		for corner in [Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]:
			vertices.append(p+Vector3.UP*height*(1.-corner.y))
			uv.append(Vector2((tile+.023+.954*corner.x)/VARIANTS,corner.y))
			sizes.append(Vector2(w*(2.*corner.x-1.),brightness))
		indices.append_array(PackedInt32Array([b,b+1,b+2,b+2,b+3,b]))
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=sizes
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

