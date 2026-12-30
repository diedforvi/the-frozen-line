extends SceneTree
## Подготовка настоящих трёхмерных склонов и карты рельефа для дальней цепи.
## В самой игре ничего не генерируется. По координатной сетке строятся
## несколько секторов, которые Godot может по отдельности отсечь пирамидой вида.
const ROCK = preload("res://landmarks/alpine.gdshader")
const OUTPUT := "res://landmarks/"
const PREVIEW := "res://landmarks/tests/qa.tmp/terrain/"
const ANGLES := 4608
const BANDS := 384
const INNER := 104.
const OUTER := 298.
const SECTORS := 8
const STEP := TAU/ANGLES
const DR := (OUTER-INNER)/(BANDS-1)
# Азимут, радиус и высота выражены в системе координат дальнего плана.
# Две продольные ложбины видны между грядами над железной дорогой.
const KNOTS := [
	[-176.,229.,73.], [-162.,219.,82.], [-156.,242.,105.],
	[-147.,226.,102.], [-143.,226.,110.], [-135.,243.,91.], [-129.,224.,121.],
	[-116.,253.,83.], [-110.,223.,78.], [-93.,261.,95.], [-82.,232.,103.],
	[-76.,236.,122.], [-69.,246.,101.], [-63.,248.,96.], [-56.,238.,82.],
	[-45.,217.,69.], [-37.,220.,93.], [-26.,236.,92.], [-20.,231.,106.],
	[-16.4,222.,113.], [-11.9,231.,100.], [-6.,239.,69.], [1.,225.,46.],
	[7.,241.,58.], [13.,228.,77.], [17.,249.,78.], [29.,231.,81.],
	[34.,222.,105.], [41.,236.,116.], [48.,224.,104.], [57.,237.,85.],
	[61.,228.,100.], [65.,216.,108.], [72.,242.,88.], [82.,251.,75.],
	[96.,235.,103.], [101.,223.,112.], [109.,245.,97.], [122.,252.,115.],
	[134.,242.,126.], [140.,229.,105.], [146.,223.,91.], [156.,231.,83.],
	[164.,242.,81.], [170.,259.,62.]
]
var heights := PackedFloat32Array()
var tectonic := FastNoiseLite.new()
var fault := FastNoiseLite.new()
var rock := FastNoiseLite.new()
var grain := FastNoiseLite.new()
var snow := FastNoiseLite.new()
var details := PackedByteArray()
var rotation := PackedVector2Array()
var peaks: Array[Vector4] = []
var start_usec := 0
var work := OUTPUT
var failures := 0

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_build.call_deferred()

func _time(label: String) -> void:
	print("%s %.2f с" % [label,(Time.get_ticks_usec()-start_usec)*1e-6])

func _build() -> void:
	if "preview" in OS.get_cmdline_user_args():
		work=PREVIEW
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PREVIEW))
	start_usec=Time.get_ticks_usec()
	_init_noise()
	_shape()
	_time("Геометрия")
	_paint()
	_time("Покрытие")
	_save()
	_time("Всего")
	quit(1 if failures>0 else 0)

func _init_noise() -> void:
	for info: Array in [[tectonic,470688,.0123,3,.475], [fault,742021,.0237,5,.505], [rock,23892,.044,6,.487], [grain,12243,.188,4,.486], [snow,4728,.061,5,.5]]:
		var gen: FastNoiseLite=info[0]
		gen.seed=info[1]
		gen.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		gen.frequency=info[2]
		gen.fractal_octaves=info[3]
		gen.fractal_type=FastNoiseLite.FRACTAL_FBM
		gen.fractal_gain=info[4]
		gen.fractal_lacunarity=2.03
	rock.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	rock.noise_type=FastNoiseLite.TYPE_PERLIN
	rock.fractal_weighted_strength=.72
	fault.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	fault.noise_type=FastNoiseLite.TYPE_SIMPLEX
	rotation.resize(ANGLES)
	for i in ANGLES:
		var theta:=i*STEP-PI
		rotation[i]=Vector2(sin(theta),-cos(theta))
	var rand_gen:=RandomNumberGenerator.new()
	rand_gen.seed=16271
	for k: Array in KNOTS:
		var theta:=deg_to_rad(k[0])
		peaks.append(Vector4(sin(theta)*k[1],-cos(theta)*k[1],k[2],rand_gen.randf_range(.89,1.2)))

func _shape() -> void:
	heights.resize(ANGLES*BANDS)
	var jobs := WorkerThreadPool.add_group_task(_column,ANGLES,5)
	WorkerThreadPool.wait_for_group_task_completion(jobs)

func _column(i: int) -> void:
	var direction:=rotation[i]
	var across:=Vector2(-direction.y,direction.x)
	var local: Array[Vector4]=[]
	for p:Vector4 in peaks:
		var offset:=Vector2(p.x,p.y)
		var dist:=offset.dot(direction)
		var dx:=offset.dot(across)
		if dist>92. and absf(dx)<168.:
			local.append(Vector4(dx,dist,p.z,p.w))
	for j in BANDS:
		var r:=INNER+j*DR
		var point:=direction*r
		var x:=point.x
		var y:=point.y
		var warp_x:=tectonic.get_noise_2d(x,y)
		var warp_y:=tectonic.get_noise_2d(y+891.,x+273.)
		var s:=warp_x*7.
		var t:=r+warp_y*5.
		var value:=-200.
		for peak: Vector4 in local:
			var dx:=(peak.x-s)*peak.w
			var dr:=peak.y-t+.33*dx
			var h:=peak.z-sqrt(1.08*dx*dx+1.94*dr*dr)+.338*dr
			if dr>3.:
				var guide:=dx+dr*.333
				h-=maxf(0.,dr*.018-.01)*minf(.30*absf(guide),4.4)
			if h>value:
				value=h
		var sx:=x+warp_x*7.
		var sy:=y+warp_y*7.
		var massif:=fault.get_noise_2d(sx,sy)
		var gneiss:=rock.get_noise_2d(sx+.51*sy,.73*sy-.212*sx)
		var grain_h:=grain.get_noise_2d(x,y)
		value+=(massif-.305)*6.8+(gneiss-.617)*7.4+1.05*grain_h
		var mask:=smoothstep(104.,145.,r)*(1.-smoothstep(271.,298.,r))
		heights[i+j*ANGLES]=lerpf(-27.,value,mask)

func _paint() -> void:
	details.resize(ANGLES*BANDS*4)
	var jobs:=WorkerThreadPool.add_group_task(_shade_column,ANGLES,5)
	WorkerThreadPool.wait_for_group_task_completion(jobs)

func _shade_column(i: int) -> void:
	var dir:=rotation[i]
	var normal_dir:=Vector2(-dir.y,dir.x)
	for j in BANDS:
		var id:=i+j*ANGLES
		var h:=heights[id]
		var r:=INNER+j*DR
		var ds:=STEP*r
		var a:=heights[posmod(i-1,ANGLES)+j*ANGLES]
		var b:=heights[posmod(i+1,ANGLES)+j*ANGLES]
		var c:=heights[i+maxi(0,j-1)*ANGLES]
		var d:=heights[i+mini(BANDS-1,j+1)*ANGLES]
		var u:=(b-a)*.5/ds
		var v:=(d-c)*.5/DR
		var n:=normal_dir*(-u)+dir*(-v)
		var rg:=n*(.5/(1.+absf(n.x)+absf(n.y)))+Vector2(.5,.5)
		var fine:=1./sqrt(u*u+v*v+1.)
		var curve:=h-(a+b+c+d)*.25
		a=heights[posmod(i-4,ANGLES)+j*ANGLES]
		b=heights[posmod(i+4,ANGLES)+j*ANGLES]
		c=heights[i+maxi(0,j-3)*ANGLES]
		d=heights[i+mini(BANDS-1,j+3)*ANGLES]
		u=(b-a)*.125/ds
		v=(d-c)/6./DR
		var medium:=1./sqrt(u*u+v*v+1.)
		var shelf:=h-(a+b+c+d)*.25
		a=heights[posmod(i-18,ANGLES)+j*ANGLES]
		b=heights[posmod(i+18,ANGLES)+j*ANGLES]
		c=heights[i+maxi(0,j-12)*ANGLES]
		d=heights[i+mini(BANDS-1,j+12)*ANGLES]
		u=(b-a)/36./ds
		v=(d-c)/24./DR
		var general:=1./sqrt(1.+u*u+v*v)
		var cirque:=h-(a+b+c+d)*.25
		var drift:=snow.get_noise_2d(dir.x*r,dir.y*r)
		var slope:=.376*fine+.40*medium+.224*general
		var cover:=smoothstep(.485,.618,slope-.073*shelf-.13*curve+.19*drift+.041*smoothstep(38.,110.,h))
		var occlusion:=clampf(.62+.23*general+.135*shelf+.068*cirque+.19*curve+.047*drift,.32,1.)
		details[id*4]=clampi(roundi(rg.x*255.),0,255)
		details[id*4+1]=clampi(roundi(rg.y*255.),0,255)
		details[id*4+2]=clampi(roundi(cover*255.),0,255)
		details[id*4+3]=clampi(roundi(occlusion*255.),0,255)

func _elevation(p: Vector3,heading: float) -> float:
	var dir:=Vector2(sin(heading),-cos(heading))
	var best:=0.
	var step:=1.52
	for k in 18:
		var q:=Vector2(p.x,p.z)+dir*step
		var band:=roundi((q.length()-INNER)/DR)
		if band<0 or band>=BANDS:
			break
		var column:=posmod(roundi((atan2(q.x,-q.y)+PI)/STEP),ANGLES)
		best=maxf(best,(heights[band*ANGLES+column]-p.y-.42)/step)
		step*=1.276
	return atan(best)*2./PI

func _tile(tile: int) -> ArrayMesh:
	const COLUMNS := ANGLES/SECTORS/4
	const ROWS := 40
	var vertices:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for col in COLUMNS+1:
		var u:=tile*COLUMNS*4+col*4
		var s:=u%ANGLES
		for row in ROWS+1:
			var j:=int(roundf(lerpf(0.,BANDS-1.,float(row)/ROWS)))
			# В узкой вершине сохраняем гребень внутри интервала, иначе
			# при уменьшении сетки срезается самая высокая точка скалы.
			var a:=maxi(j-4,0)
			var b:=mini(j+4,BANDS-1)
			if heights[s+a*ANGLES]<heights[s+j*ANGLES] and heights[s+b*ANGLES]<heights[s+j*ANGLES]:
				for v in range(a,b+1):
					if heights[s+v*ANGLES]>heights[s+j*ANGLES]:
						j=v
			var r:=INNER+DR*j
			var y:=heights[s+j*ANGLES]
			var p:=Vector3(rotation[s].x*r,y,rotation[s].y*r)
			vertices.append(p)
			uvs.append(Vector2((u+.5)/ANGLES,(j+.5)/BANDS))
			var light:=Color()
			for k in 4:
				light[k]=_elevation(p,(k-1.5)*.6514)
			colors.append(light)
			if row>0 and col>0:
				var pos:=vertices.size()-1
				var prev:=pos-ROWS-1
				indices.append_array(PackedInt32Array([prev-1,prev,pos,pos, pos-1,prev-1]))
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	arrays[Mesh.ARRAY_COLOR]=colors
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _save() -> void:
	var image:=Image.create_from_data(ANGLES,BANDS,false,Image.FORMAT_RGBA8,details)
	if image.generate_mipmaps()!=OK:
		failures+=1
		push_error("Нет уровней детализации")
		return
	var panorama:=Node3D.new()
	panorama.name="Горная цепь"
	var mat:=ShaderMaterial.new()
	mat.shader=ROCK
	mat.set_shader_parameter("geological",ImageTexture.create_from_image(image))
	for index in SECTORS:
		var section:=MeshInstance3D.new()
		section.name="Сектор_%d" % index
		section.mesh=_tile(index)
		section.material_override=mat
		section.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panorama.add_child(section)
		section.owner=panorama
	var packed:=PackedScene.new()
	var path:=work+"alps.scn"
	if packed.pack(panorama)!=OK or ResourceSaver.save(packed,path,ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error("Не удалось сохранить "+path)
		failures+=1
	else:
		print(path,"   %.2f МБ" % (FileAccess.get_file_as_bytes(path).size()*.000001))
	panorama.free()

