extends MeshInstance3D
## Лента целиком в мире сцены. Зеркален только рисунок лисы, номер
## на обоих клише читается одинаково. Никакой надписи поверх кадра.
const Cloth=preload("res://station/tailor.gd")
const Paper=preload("res://story/switchboard/paper.gdshader")
const Fiber=preload("res://hands/baked/weave.res")
const Speckle=preload("res://hands/baked/wear.res")
const WIDTH=.514
const HIGH=.144
const FOX="""
<path d="M-21 -23 C-24 -68 -5 -111 13 -125 L31 -91 L68 -94 L100 -127 L92 -65 L121 -40 L77 0 L57 17 L25 13 Z" fill="black"/>
<path d="M12 -106 L17 -75 L27 -80 Z M90 -107 L72 -80 L86 -74 Z M5 -55 Q34 -52 45 -33 Q57 -60 80 -53 Q70 -25 50 -11 Z" fill="white"/>
<path d="M15 -54 L36 -44 L18 -42 Z M74 -54 L53 -44 L71 -42 Z M39 -25 L53 -25 Q48 -13 45 -17 Z" fill="black"/>
<path d="M-11 -26 Q-51 -6 -27 19 Q-4 44 43 23 Q-98 92 -128 -26 C-150 -118 -48 -143 -36 -111 Q-99 -108 -77 -43 Q-75 -6 -29 -14 Z" fill="black"/>
<path d="M-122 -11 Q-134 -49 -114 -77 L-103 -42 L-96 -63 L-86 -28 L-106 -39 L-91 -12 L-111 -23 L-91 -3Z" fill="white"/>
<path d="M49 -1 L78 5 L74 32 L38 32 L13 48 L-11 38 L29 19 Z" fill="black"/>
<path d="M-51 -146 L-45 -130 L-29 -127 L-43 -119 L-42 -104 L-54 -115 L-68 -111 L-60 -125 L-68 -138 L-53 -135 Z"/>
"""
const NUMBER="""
<g fill="none" stroke="black" stroke-width="15" stroke-linecap="round" stroke-linejoin="round" transform="translate(0 58)">
<path d="M-63 1 Q-84 1 -84 32 Q-84 63 -63 63 Q-42 63 -42 32 Q-42 1 -63 1 Z"/>
<path d="M-19 6 Q-9 -1 4 1 C25 4 26 29 1 30 Q22 28 21 47 Q18 64 1 64 Q-10 65 -21 57"/>
<path d="M44 11 Q54 -2 69 1 Q84 4 84 19 Q84 27 72 38 L43 62 L86 62"/>
</g>
"""
static var print_texture:ImageTexture
var sheet:=ShaderMaterial.new()
var pins:Array[MeshInstance3D]=[]

static func _stamp(mirror:bool) -> String:
	var press:='<circle r="167" stroke="black" stroke-width="9" fill="none"/>'
	press+='<circle r="154" stroke="black" stroke-width="3" fill="none"/>'
	for i in 12:
		var v:=i*30
		press+='<path d="M0 -163 L0 -152" stroke="black" stroke-width="5" transform="rotate(%d)"/>'%v
	for s:int in [-1,1]:
		press+='<g transform="scale(%d 1)"><path d="M141 49 H91 M132 62 H100" stroke="black" stroke-width="5"/><circle cx="128" cy="33" r="6"/></g>'%s
	press+='<g transform="translate(0 2) scale(%d 1)">'%(-1 if mirror else 1)+FOX+'</g>'
	return press+NUMBER

static func _ink() -> ImageTexture:
	if print_texture:return print_texture
	var xml:='<svg xmlns="http://www.w3.org/2000/svg" width="1536" height="432" viewBox="0 0 1536 432"><rect width="1536" height="432" fill="white"/>'
	for y in [41,391]:xml+='<path d="M0 %d h1536" fill="none" stroke="#888" stroke-width="2"/>'%y
	for j in 2:
		var left:="405 215" if j==0 else "1119 217"
		xml+='<g transform="translate('+left+') rotate('+("-5" if j==0 else "3")+')">'+_stamp(j==1)+'</g>'
	for x in [173,611,914,1346]:
		for i in 4:
			xml+='<path d="M%d %d h64" stroke="#515151" stroke-width="4"/>'%[x-32,173+i*24]
	for k in 6:
		for i in 8:
			var p:=58+k*7
			if (i+k)%3==0:continue
			for x in [p,1536-p]:xml+='<circle cx="%d" cy="%d" r="3" fill="#666"/>'%[x,126+i*25]
	xml+='</svg>'
	var ink:=Image.new()
	var result:=ink.load_svg_from_string(xml)
	if result!=OK:
		push_error("Не получилось собрать штемпель")
		return null
	ink.generate_mipmaps()
	print_texture=ImageTexture.create_from_image(ink)
	return print_texture

func _ready() -> void:
	var strip:=QuadMesh.new()
	strip.size=Vector2(WIDTH,HIGH)
	strip.subdivide_width=70
	strip.subdivide_depth=21
	mesh=strip
	sheet.shader=Paper
	sheet.set_shader_parameter("paper",Fiber)
	sheet.set_shader_parameter("flecks",Speckle)
	sheet.set_shader_parameter("ink",_ink())
	material_override=sheet
	extra_cull_margin=.2
	# В ближнем плане виден изгиб больших пальцев на краях листа.
	# Геометрия скрывает стык у ладони, позволяя бумаге гнуться отдельно.
	for side:float in [-1,1]:
		var hand:=Cloth.new()
		var leather:=Color("#7b573b")
		var welt:=Color("#b28a5b")
		var knuckle:=Vector3(.269*side,-.034,-.012)
		var middle:=Vector3(.258*side,-.027,.007)
		var tip:=Vector3(.238*side,-.019,.011)
		hand.round_part(knuckle,Vector3(.021,.024,.036),leather.darkened(.094),14,9,Basis(Vector3.RIGHT,-.181))
		hand.round_part(middle,Vector3(.021,.019,.018),leather,15,9)
		hand.round_part(tip,Vector3(.028,.0165,.0147),leather,16,10,Basis(Vector3.BACK,-.371*side))
		hand.cord([knuckle+Vector3(.017*side,-.003,.009),middle+Vector3(.011*side,-.002,.014),
			tip+Vector3(.001*side,.0,.0148),tip+Vector3(-.015*side,.004,.012),
			tip+Vector3(-.023*side,.01,.004)],.00093,welt)
		pins.append(hand.build(self))

func bend(amount:float,fold:float,warm:float) -> void:
	sheet.set_shader_parameter("curling",amount)
	sheet.set_shader_parameter("fold",fold)
	sheet.set_shader_parameter("warmth",warm)
	for i in 2:
		var side:=float(i*2-1)
		pins[i].position=Vector3(.0015*side,-.004*fold,.004-.0095*amount*side)
