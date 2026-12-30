extends "res://ice/field.gd"
## Монолит на полигоне депо. Границы и разрушение остаются в той же
## метрической решётке. Форму определяет номер поставки, цвет — сорт льда.

const DEPTH := 2.67
const FORMS := ["Утёс", "Грот", "Два пика", "Гребень", "Колодец"]
const REVISION := 1
var source_seed: int

static func compatible(seed_id: int, state: Dictionary) -> Dictionary:
	if state.get("quarry_seed") == seed_id and state.get("quarry_revision") == REVISION:
		return state
	return {"quarry_seed":seed_id, "quarry_revision":REVISION}

func setup(index: int, thickness: float, state: Dictionary, canceled: Callable = Callable(),
		immediate: bool = false) -> void:
	source_seed = index
	super.setup(index,thickness,compatible(index,state),canceled,immediate)

func snapshot() -> Dictionary:
	var state := super.snapshot()
	state.quarry_seed = source_seed
	state.quarry_revision = REVISION
	return state

## Небольшая сетка дальнего вида строится независимо от полного объёма.
func preview(seed_id: int, canceled: Callable) -> void:
	mesh_step = STEP * 3.
	dimensions = Vector3i(25,24,41)
	stride_y = dimensions.x
	stride_z = stride_y * dimensions.y
	origin = Vector3(-12.,-1.,-20.)*mesh_step
	_generate(seed_id,DEPTH,canceled)

func _generate(index: int, _thickness: float, canceled: Callable, begin: int = 0, end: int = -1) -> void:
	if end < 0:
		end = dimensions.z
	# Все продольные участки получают одни и те же параметры. Порядок
	# построения не влияет на стыки, массу и восстановление начальной формы.
	var rng := RandomNumberGenerator.new()
	rng.seed = index ^ 0x64d3b1a
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi_range(0,0x7fffffff)
	noise.frequency = .235
	noise.fractal_octaves = 3
	noise.fractal_gain = .43
	var form := posmod(index,FORMS.size())
	var length := rng.randf_range(6.88,8.29)
	var width := rng.randf_range(3.29,4.092)
	var peak: float = [6.16,7.54,8.39,7.16,7.95][form] + rng.randf_range(-.47,.36)
	var phase := rng.randf_range(-PI,PI)
	var offset := rng.randf_range(-.42,.42)
	var lean := rng.randf_range(-.29,.29)
	var arch_x := rng.randf_range(-.68,.68)
	var arch_z := rng.randf_range(-1.06,1.26)
	var step := mesh_step
	var inv := 1./step
	var half := step*.5
	var roof := PackedFloat32Array()
	var trim := PackedFloat32Array()
	roof.resize(stride_y)
	trim.resize(stride_y)
	values.resize(stride_z*(end-begin))
	signs.resize(2*dimensions.y*(end-begin))
	var volume := 0.
	for iz in range(maxi(begin,1),mini(end,dimensions.z-1)):
		if canceled.is_valid() and canceled.call():
			return
		if iz%SLAB == 0 and iz < PARTS*SLAB:
			initial_kg += volume * SAMPLE_MASS
			volume = 0.
		var z := iz*step + origin.z
		var az := absf(z)
		if az > length+.39:
			continue
		var tip := clampf((az-length+2.72)/2.72,0.,1.15)
		var taper := tip*tip
		var base := width*(1.-.327*taper) + .31*noise.get_noise_2d(z,-17.24)
		var spine := .188*sin(z*.59+phase)+.218*noise.get_noise_2d(-8.04,z)
		var crest := peak-.94*taper+.39*noise.get_noise_2d(87.73,z)
		var ridge := spine+offset
		var pitch := .328
		match form:
			0:
				# Широкая спина с одной крутой и одной пологой стороной.
				crest -= .14*absf(z+2.61)
				ridge += .32*z/length
				pitch = .256
			1:
				crest -= .171*absf(z+1.72)
				pitch = .417
			2:
				# Седло между вершинами остаётся проходимым после сквозной выемки.
				var valley := maxf(0.,1.-az*.565)
				crest -= .68*absf(az-length*.441) + 1.55*valley*valley
				ridge += .56*sin(z*.446)
				pitch = .594
			3:
				crest -= .163*absf(z-1.11)
				ridge += .967
				pitch = .438
			4:
				crest -= .204*absf(az-length*.289)
				pitch = .39
		var highest := 0.
		var start_x := maxi(1,ceili((-4.48-half-origin.x)*inv))
		var stop_x := mini(stride_y-1,floori((4.48+half-origin.x)*inv)+1)
		for ix in range(start_x,stop_x):
			var x := ix*step+origin.x
			var flank := absf(x-ridge)
			if form == 4:
				flank = absf(flank-1.33)
			var rough := .51*noise.get_noise_2d(z,x+48.)+.17*noise.get_noise_2d(x*2.7,z*2.7)
			var h := minf(8.86,crest - pitch*flank + rough)
			roof[ix] = h
			trim[ix] = .051*(x-spine)*(x-spine)+.115*noise.get_noise_2d(-x,z-34.)
			highest = maxf(highest,h)
		var limit_y := mini(dimensions.y-1,ceili(highest*inv+1.5))
		for iy in range(1,limit_y):
			var y := iy*step+origin.y
			var u := y/peak
			var warp := .097*sin(3.97*y+.72*z+phase) + .175*noise.get_noise_2d(z*1.89,y*1.94)
			var center := spine+lean*(u-.16)
			var cross_section := base-(.48 if form!=2 else .95)*u*u + warp
			if form == 3:
				center += .52*sin((u-.39)*3.864)
			var low_x := maxf(-4.48,center-cross_section+.383*noise.get_noise_2d(z,y+32.))
			var high_x := minf(4.48,center+cross_section+.383*noise.get_noise_2d(z,y-71.))
			var first := maxi(start_x,ceili((low_x-half-origin.x)*inv))
			var last := mini(stop_x,floori((high_x+half-origin.x)*inv)+1)
			var cap := minf(8.49-az,length-az-.81*u*u+.177*noise.get_noise_2d(189.,y))
			var bottom := y+.065
			var hollow := false
			var hollow_x := 0.
			var hollow_r := 1.
			var hollow_yz := 0.
			# Впадины открыты наружу. Ни одна не повторяет контуры вагона.
			if form==1 and z < -length+5.25 and y<3.76:
				# Южный грот с вертикальным входом и округлым сводом.
				var dz := (z+length-.41)/4.21
				var dy := maxf(0.,y-1.1)/2.05
				hollow_x = arch_x+.23*sin(z*.91)
				hollow_r = 1.697+.18*warp
				hollow_yz = dz*dz + dy*dy
				hollow = true
			elif form==3 and absf(z-arch_z)<3.58 and y<4.07:
				# Большая боковая выемка под нависающим гребнем.
				var dz := (z-arch_z)/3.12
				var dy := maxf(0.,y-.748)/2.75
				hollow_x = width+.265+.14*warp
				hollow_r = width*.872
				hollow_yz = dz*dz + dy*dy
				hollow = true
			elif form==4:
				if y>3.01 and absf(z-arch_z)<2.18:
					# Открытый вертикальный колодец с целым ледяным дном.
					var dz := (z-arch_z-.28*u)/1.44
					var dy := maxf(0.,4.91-y)/1.51
					hollow_x = arch_x-.35*u
					hollow_r = 1.264+.15*warp
					hollow_yz = dz*dz + dy*dy
					hollow = true
				elif y<=3.01 and absf(z-arch_z)<2.92:
					var dz := (z-arch_z)/2.36
					var dy := maxf(0.,y-.75)/1.957
					hollow_x = -width-.068
					hollow_r = 2.78
					hollow_yz = dz*dz + dy*dy
					hollow = true
			var row := (iz-begin)*stride_z+iy*stride_y
			var low := 0
			var high := 0
			for ix in range(first,last):
				var x := ix*step+origin.x
				var dx := minf(x-low_x,high_x-x)
				var dy := roof[ix]-y
				var corner := maxf(0.,.793-absf(dx-dy))
				var side := minf(dx,dy)-.31526*corner*corner
				var phi := minf(bottom,minf(side,cap-trim[ix]))
				if hollow:
					var q := (x-hollow_x)/hollow_r
					phi = minf(phi,(sqrt(q*q+hollow_yz)-1.)*hollow_r)
				if phi<=-half:
					continue
				var amount := minf(1.,.5+phi*inv)
				values[row+ix] = amount
				volume += amount
				if values[row+ix] >= .5:
					if ix<WORD:
						low |= 1<<ix
					else:
						high |= 1<<(ix-WORD)
			var mark := ((iz-begin)*dimensions.y+iy)*2
			signs[mark] = low
			signs[mark+1] = high
	initial_kg += volume*SAMPLE_MASS
	left_kg = initial_kg
