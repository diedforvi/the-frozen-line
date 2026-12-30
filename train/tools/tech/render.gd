extends RefCounted
## Ортографический рендер миниатюр в памяти. Работает в Godot --headless
## без окна и графического устройства. В игре используются уже готовые PNG.
const SUN := Vector3(-0.541, 0.716, 0.439)
const FILL := Vector3(0.809, 0.349, 0.462)
const RIM := Vector3(0.709, 0.42, -0.568)
const H := Vector3(-0.319, 0.422, 0.848)
const DIM := 320
var n: int
var depth := PackedFloat32Array()
var normal := PackedVector3Array()
var color := PackedColorArray()
var pixels := PackedVector3Array()
var sampler := PackedVector3Array()
var contact := PackedFloat32Array()
var fast := false
var polish := false
var rays := TriangleMesh.new()
var unit := 1.0

func draw(item, preview: bool, target_size := DIM) -> Image:
	fast = preview
	n = 424 if preview else 736
	if target_size > DIM:
		n = target_size + 53 if preview else roundi(target_size * 2.26)
		polish = not preview
	unit = 2.0 / float(n-20)
	var sheet = item.opaque
	var vertices := PackedVector3Array()
	var lighting := PackedVector3Array()
	var bounds := AABB()
	for i in sheet.verts.size():
		var p: Vector3 = item.view*sheet.verts[i]
		var direction: Vector3 = item.view*sheet.normal[i]
		vertices.append(p)
		lighting.append(direction)
		bounds = AABB(p,Vector3.ZERO) if i == 0 else bounds.expand(p)
	var center := bounds.get_center()
	var scale := 2.0/maxf(bounds.size.x,bounds.size.y)
	for i in vertices.size():
		vertices[i] = (vertices[i]-center)*scale
	depth.resize(n*n)
	depth.fill(-INF)
	normal.resize(n*n)
	color.resize(n*n)
	pixels.resize(n*n)
	if polish:
		contact.resize(n*n)
	var index: PackedInt32Array = sheet.indices
	if not fast:
		var faces := PackedVector3Array()
		faces.resize(index.size())
		for j in index.size():
			faces[j] = vertices[index[j]]
		rays.create_from_faces(faces)
	for i in vertices.size():
		var p := vertices[i]
		vertices[i] = Vector3(p.x/unit+n*0.5,p.y/unit+n*0.5,p.z)
	for j in range(0,index.size(),3):
		var a := index[j]
		var b := index[j+1]
		var c := index[j+2]
		var pigment: Color = sheet.paints[a]
		var finish: Vector2 = sheet.spec[a]
		pigment.a = finish.x + 2.0*finish.y
		_stamp(vertices[a],vertices[b],vertices[c],lighting[a],lighting[b],lighting[c],pigment)
	var result := _light()
	result.flip_y()
	result = result.get_region(result.get_used_rect())
	result.fix_alpha_edges()
	var ratio := float(target_size)/maxi(result.get_width(),result.get_height())
	result.resize(roundi(result.get_width()*ratio),roundi(result.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
	result.fix_alpha_edges()
	return result

func _stamp(a: Vector3,b: Vector3,c: Vector3,na: Vector3,nb: Vector3,nc: Vector3,tint: Color):
	var ab := b-a
	var ac := c-a
	var area := ab.x*ac.y - ab.y*ac.x
	if area >= -1e-8:
		return
	var low := a.min(b).min(c)
	var high := a.max(b).max(c)
	var min_x := ceili(low.x - 0.5)
	var max_x := floori(high.x - 0.5)
	var du := ac.y/area
	var dv := -ab.y/area
	for y in range(ceili(low.y - 0.5),floori(high.y - 0.5)+1):
		var ya := y+0.5-a.y
		var xa := min_x+0.5-a.x
		var u := (xa*ac.y-ya*ac.x)/area
		var v := (ya*ab.x-xa*ab.y)/area
		var row := n*y
		for x in range(min_x,max_x+1):
			if u >= -1e-7 and v >= -1e-7 and u+v <= 1.0000001:
				var p := row+x
				var z := a.z+ab.z*u+ac.z*v
				if depth[p] < z:
					depth[p] = z
					normal[p] = (na*(1-u-v)+nb*u+nc*v).normalized()
					color[p] = tint
			u += du
			v += dv

func _light() -> Image:
	for i in 41:
		var phi := i*2.39996323
		var a := (i+0.5)/41.0
		sampler.append(Vector3(cos(phi)*sqrt(a),sin(phi)*sqrt(a),sqrt(1.-a))*0.218)
	var output := Image.create_empty(n,n,false,Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := y*n+x
			var z := depth[p]
			if z < -100:
				continue
			var q := Vector3((x+0.5-n*0.5)*unit,(y+0.5-n*0.5)*unit,z)
			var N := normal[p]
			var swatch := color[p]
			var metal := swatch.a == 1.0
			var light := swatch.a > 1.0
			var base := Vector3(swatch.r,swatch.g,swatch.b)
			var key := maxf(0.,N.dot(SUN))
			var bounce := maxf(0.,N.dot(FILL))
			var contour := clampf(1.0-N.z,0.,1.)
			var rim := maxf(0.,N.dot(RIM))
			var gloss := maxf(N.dot(H),0.)
			var occ := 0.
			var direct := 1.
			if not fast and not light:
				var from := q + N*0.002
				if key > 0.001 and not rays.intersect_segment(from,from + SUN*3.0).is_empty():
					direct = 0.32
				var a := N.cross(Vector3.UP if absf(N.y)<.9 else Vector3.RIGHT).normalized()
				var b := N.cross(a)
				# Разные подпиксели используют разные направления полусферы.
				for k in 4:
					var v := sampler[(x*17+y*11+k*9+x*y*19)%41]
					var hit := rays.intersect_segment(from,from+a*v.x+b*v.y+N*v.z)
					if not hit.is_empty():
						occ += maxf(0.,1.-from.distance_to(hit.position)/.218)*.132
			var shade := Vector3(.538,.612,.708) + Vector3(.629,.564,.473)*(direct*key) + Vector3(.126,.143,.161)*bounce
			var rgba := base*shade
			var spec := pow(gloss,38.)*0.409 + pow(gloss,9.)*0.084
			if metal:
				var band := clampf(1.0-absf(N.y-0.44)*2.8,0.,1.)
				rgba *= 0.916 + 0.21*band*band
				spec = 0.36*pow(band,9.) + pow(gloss,13.)*0.44 + pow(gloss,80.)*0.64
			rgba += Vector3(1.,.959,.841)*spec*direct
			rgba += Vector3(.344,.609,.87)*(rim*rim+.256*contour*contour)
			if light:
				rgba = base*1.092+Vector3.ONE*0.112
			if polish:
				# Крупная иллюстрация для журнала. Полировка эмали и
				# приглушённый отражённый блик от стенок витрины.
				var sheen := pow(maxf(0.,1.0-absf(N.y-.027)*4.0),2.0)
				if metal:
					rgba += Vector3(.048,.043,.039)*sheen*(.65+.35*sin(q.y*13.+q.x*5.7))
				elif not light:
					rgba *= 1.034
				contact[p] = occ
				occ = 0.0
			var ambient := 1.0-occ
			rgba *= Vector3(ambient,ambient,ambient+occ*0.103)
			rgba = rgba.clamp(Vector3.ZERO,Vector3.ONE)
			pixels[p]=rgba
	# Лёгкая тень вдоль перепадов глубины подчёркивает силуэт при уменьшении.
	for y in range(2,n-2):
		for x in range(2,n-2):
			var p := y*n+x
			if depth[p] < -100.0:
				continue
			var edge := 0.0
			var light := Vector3.ZERO
			for i in [p-2,p+2,p-2*n,p+2*n]:
				if depth[i] < -100.:
					edge += .123
				elif depth[i]-depth[p] > .051:
					edge += .154
				elif color[i].a > 1.0 and color[p].a < 2.0:
					light += pixels[i]*.139
			var c := pixels[p]*maxf(.57,1.0-edge)+light
			if polish:
				var occlusion := contact[p]*2.0
				var amount := 2.0
				for q in [p-1,p+1,p-n,p+n,p-n-1,p+n+1,p+n-1,p-n+1]:
					if absf(depth[q]-depth[p]) < .017:
						occlusion += contact[q]
						amount += 1.0
				c *= 1.0 - occlusion/amount
			output.set_pixel(x,y,Color(c.x,c.y,c.z,1))
	return output
