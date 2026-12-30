extends SceneTree
## Бесшовные карты мелкого рельефа. Периодическое поле без исходных фотографий.
## У кожи и твила RG задают наклон, B высоту, A неоднородность волокон.
## У износа R пятна пигмента, G царапины, B солевые кристаллы, A зерно.
const N=512
const COUNT=N*N
const PATH="res://hands/baked/"
var random:=RandomNumberGenerator.new()

func _initialize() -> void:
	random.seed=338147
	var start:=Time.get_ticks_msec()
	var fine:=_noise(209)
	var medium:=_noise(89)
	var clumps:=_noise(29)
	var coat:=_noise(13)
	var stains:=_noise(5)
	var fuzz:=_noise(346)
	var leather:=PackedFloat32Array()
	var cloth:=PackedFloat32Array()
	var nap:=PackedFloat32Array()
	var wear:=Image.create(N,N,false,Image.FORMAT_RGBA8)
	leather.resize(COUNT)
	cloth.resize(COUNT)
	nap.resize(COUNT)
	var thin:=_crackle(90,medium,fine)
	var deep:=_crackle(27,clumps,coat)
	var damage:=_scuff()
	for y in N:
		for x in N:
			var i:=y*N+x
			var fleck:=random.randf()-.5
			var w:=fuzz[i]-.5
			var fibres:float=clampf(.50+fleck*.38+w*.39+(fine[i]-.5)*.59,.0,1.)
			nap[i]=fibres
			leather[i]=clampf(.41+thin[i]*.16+deep[i]*.20+(fibres-.5)*.26+(clumps[i]-.5)*.1,.03,.97)
			# Диагональный саржевый рубчик. У каждой четвёртой нити усиленная прядь.
			var u:float=(float(x)+.95*(clumps[i]-.5)+.6*medium[i])*(88./N)
			var v:float=(float(y)+.82*(coat[i]-.5)+.32*fine[i])*(88./N)
			var braid:=sin(TAU*(u+v)*.25)
			var thread:=sin(TAU*v) if braid>.0 else sin(TAU*u)
			var stitch:=maxf(0.,cos(TAU*u*.125))**18.+maxf(.0,cos(TAU*v*.125))**18.
			cloth[i]=clampf(.43+thread*.154+absf(braid)*.133+stitch*.121+fleck*.053,.05,.97)
			var pigment:=clampf(.5+(.7*stains[i]+.41*coat[i]+.32*clumps[i]+.25*medium[i]+.17*fine[i]-.925),0.,1.)
			var crust:=clampf(.5+.70*(clumps[i]-.5)+.59*(medium[i]-.5)+.58*(fuzz[i]-.5)+fleck*.39,0.,1.)
			var dust:=clampf(.50+w*.33+fleck*.35+(fine[i]-.5)*.7+(medium[i]-.5)*.28,0.,1.)
			wear.set_pixel(x,y,Color(pigment,damage[i],crust,dust))
	_save("grain",_relief(leather,nap,2.2))
	_save("weave",_relief(cloth,nap,1.28))
	_save("wear",wear)
	print("Собраны три карты 512 × 512 за ",Time.get_ticks_msec()-start," мс")
	quit()

func _save(name:String,pic:Image) -> void:
	pic.generate_mipmaps()
	var texture:=ImageTexture.create_from_image(pic)
	var result:=ResourceSaver.save(texture,PATH+name+".res",ResourceSaver.FLAG_COMPRESS)
	assert(result==OK)

func _relief(height:PackedFloat32Array,albedo:PackedFloat32Array,factor:float) -> Image:
	var pic:=Image.create(N,N,false,Image.FORMAT_RGBA8)
	for y in N:
		var low:=(y-1)&(N-1)
		var high:=(y+1)&(N-1)
		for x in N:
			var i:=y*N+x
			var dx:=(height[y*N+((x-1)&(N-1))]-height[y*N+((x+1)&(N-1))])*factor
			var dy:=(height[low*N+x]-height[high*N+x])*factor
			pic.set_pixel(x,y,Color(clampf(.5+dx,0.,1.),clampf(.5+dy,.0,1.),height[i],albedo[i]))
	return pic

func _noise(period:int) -> PackedFloat32Array:
	var g:=PackedFloat32Array()
	g.resize(period*period)
	for i in g.size(): g[i]=random.randf()
	var result:=PackedFloat32Array()
	result.resize(COUNT)
	for y in N:
		var v:=float(y*period)/N
		var b:=floori(v)
		var c:=(b+1)%period
		v=smoothstep(.0,1.,v-b)
		for x in N:
			var u:=float(x*period)/N
			var a:=floori(u)
			var d:=(a+1)%period
			u=smoothstep(.0,1.,u-a)
			result[y*N+x]=lerpf(lerpf(g[b*period+a],g[b*period+d],u),lerpf(g[c*period+a],g[c*period+d],u),v)
	return result

func _crackle(period:int,a:PackedFloat32Array,b:PackedFloat32Array) -> PackedFloat32Array:
	var cells:=PackedVector2Array()
	cells.resize(period*period)
	for i in cells.size():
		cells[i]=Vector2(random.randf_range(.04,.96),random.randf_range(.04,.96))
	var result:=PackedFloat32Array()
	result.resize(COUNT)
	for y in N:
		for x in N:
			var i:=y*N+x
			var start:=Vector2(x,y)*(float(period)/N)+Vector2(a[i]-.5,b[i]-.5)*.31
			var point:=Vector2i(floori(start.x),floori(start.y))
			var first:=10.
			var second:=10.
			for j in range(point.y-1,point.y+2):
				for k in range(point.x-1,point.x+2):
					var center:=cells[posmod(j,period)*period+posmod(k,period)]+Vector2(k,j)
					var d:=center.distance_squared_to(start)
					if d<first:
						second=first
						first=d
					elif d<second:
						second=d
			var joint:=smoothstep(.0,.145,sqrt(second)-sqrt(first))
			result[i]=joint*.85-.48*sqrt(first)
	return result

func _scuff() -> PackedFloat32Array:
	var pixels:=PackedFloat32Array()
	pixels.resize(COUNT)
	for mark in 310:
		var center:=Vector2(random.randf()*N,random.randf()*N)
		var angle:=random.randf_range(0.,PI)
		var radius:=random.randf_range(4.,47.)*random.randf_range(.38,1.)
		var tangent:=Vector2.from_angle(angle)
		var across:=tangent.orthogonal()
		var bend:=random.randf_range(-.0022,.0022)
		var density:=random.randf_range(.41,1.)
		for line in random.randi_range(1,3):
			var weight:=random.randf_range(.32,1.)*density
			var offset:=random.randf_range(-2.2,2.2)
			var length:=radius*random.randf_range(.52,1.)
			var width:=random.randf_range(.62,1.30)
			for idx in ceili(length*2.):
				var t:=idx*.5
				var p:=center+tangent*t+across*(offset+bend*t*t+random.randf_range(-.2,.2))
				var v:=weight*sin(PI*t/length)**.40*random.randf_range(.65,1.05)
				for y in range(floori(p.y)-1,floori(p.y)+2):
					for x in range(floori(p.x)-1,floori(p.x)+2):
						var j:=(y&(N-1))*N+(x&(N-1))
						var a:=1.-smoothstep(.18,width,p.distance_to(Vector2(x,y)))
						pixels[j]=maxf(pixels[j],a*v)
	return pixels
