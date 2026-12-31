extends "res://station/builder.gd"
## Общие детали станционного двора. Клеймо читается в мире до осмотра.
## Плоскость бирки обращена к путям, по −X. Знак одинаков на обоих носителях.

const VERMILION:=Color("ad3527")
const INK:=Color("35291f")
const LINEN:=Color("f2deb0")
const LEATHER:=Color("693722")
const TWINE:=Color("d9b685")
const FOREST:=Color("315749")
const PATINA:=Color("406d61")
const WAKE:=Color("d7e2e8")
const ZINC:=Color("98948a")
const WOOL:=Color("a98b69")
const FRONT:=Vector3.LEFT
const SIDE:=Vector3.BACK
const PIN:=Vector3.UP

func face(p:Vector3,r:float,h:float,paint:Color,sides:int=14,edge:float=-1.) -> void:
	g.tube(p,p+FRONT*h,r,edge if edge>0. else r,paint,sides)

func plate(p:Vector3,wide:float,high:float,tone:Color,trim:Color=BRASS) -> void:
	g.box(p+Vector3.RIGHT*.012,Vector3(.023,high,wide),trim)
	g.box(p+Vector3.RIGHT*.003,Vector3(.011,high-.018,wide-.018),tone)
	for s:int in [-1,1]:
		for t:int in [-1,1]:
			face(p+Vector3(0,t*(high*.5-.026),s*(wide*.5-.026)),.008,.005,trim,6)

func label_mark(p:Vector3,n:int,metal:bool=false) -> void:
	# Высота 29 см, ширина 61 см. На бирке из бумаги сургуч затёк на
	# кромку. У водомера тот же пуансон оставил оттиск на медной плашке.
	plate(p,.613,.294,GOLD if metal else LINEN,IRON if metal else LEATHER)
	var q:=p+Vector3(-.004,0,-.157)
	if metal:
		face(q,.13,.013,BRASS,24,.124)
		face(q+FRONT*.013,.12,.005,INK,24)
	else:
		var last:=q+SIDE*.136
		for i in range(1,31):
			var a:=TAU*i/30.
			var r:=.135+.007*sin(3.*a)+.004*sin(11.*a+.31)
			var next:=q+Vector3(0.,sin(a),cos(a))*r
			g.tri(q+FRONT*.013,last,next,Color("9e231a") if i%4==0 else Color("8b211b"))
			last=next
		face(q+FRONT*.003,.126,.012,VERMILION,26,.122)
		face(q+FRONT*.015,.116,.003,Color("811e1b"),26)
	_mark_shape(q+FRONT*.021,n,Color("ffda90") if metal else Color("ffdca0"))
	var letter:=INK
	caption("24 В" if metal else Course.TAGS[n],p+Vector3(-.008,.053,.125),.097,-PI*.5,letter,13.)
	caption("ОБМОТКА" if metal else Course.SYMBOLS[n],p+Vector3(-.008,-.064,.125),.043,-PI*.5,letter,7.)
	g.box(p+Vector3(-.005,-.014,.125),Vector3(.002,.003,.263),BRASS)

func _mark_shape(p:Vector3,n:int,col:Color) -> void:
	match n:
		0:
			# Ель на трёх уступах со штамповым нижним срезом.
			for i in 3:
				var a:=p+FRONT*.0008*i+PIN*(.095-.044*i)
				var hem:=a-PIN*(.077+.004*i)
				var width:=SIDE*(.052+.017*i)
				g.tri(a,hem-width,hem+width,col)
			g.box(p-PIN*.063,Vector3(.002,.063,.029),col)
		1:
			var last:=p+PIN*.098
			for i in range(1,11):
				var a:=TAU*i*.1
				var next:=p+Vector3(0.,cos(a),sin(a))*(.098 if i%2==0 else .045)
				g.tri(p+FRONT*.006,next,last,col)
				last=next
		2:
			var last:=SIDE
			for i in range(1,25):
				var a:=TAU*i/24.
				var next:=Vector3(0.,sin(a),cos(a))
				g.quad(p+last*.078,p+last*.094,p+next*.094,p+next*.078,col)
				if i%3==0:
					g.rod(p+next*.013,p+next*.083,.012,col,.004)
				last=next
			face(p,.029,.006,col,12)
			face(p+FRONT*.006,.011,.002,INK,8)

func dial(p:Vector3,r:float,base:String) -> MeshInstance3D:
	face(p,r,.027,RUBBER,28)
	face(p+FRONT*.021,r*.958,.021,BRASS,28)
	face(p+FRONT*.042,r*.842,.007,PAPER,28)
	var c:=p+FRONT*.051-PIN*r*.19
	for i in 23:
		var a:=lerpf(-1.06,1.06,float(i)/22.)
		var d:=Vector3(0.,cos(a),sin(a))*r
		var deep:=.74 if i%5==1 else .813
		g.rod(c+d*deep,c+d*.921,.004,VERMILION if i>17 else IRON,.003)
	caption(base,c+Vector3(-.007,-r*.249,0.),r*.245,-PI*.5,INK,6.)
	var pointer=G.new()
	pointer.rod(-PIN*r*.15,PIN*r*.842,.006,VERMILION,.004)
	pointer.tube(Vector3.ZERO,FRONT*.008,.1*r,.103*r,IRON,10)
	pointer.tube(FRONT*.008,FRONT*.014,.067*r,.068*r,GOLD,8)
	var result:=G.instance(shell,pointer.finish(surface("iron")),c+FRONT*.009,false)
	result.visibility_range_end=18.
	# Утопленная стрелка за отдельным стеклом.
	glass.tube(p+FRONT*.076,p+FRONT*.078,r*.833,r*.833,Color("cbe4de"),22)
	return result

func deck_lamp(p:Vector3,arm:float,radius:float) -> void:
	g.rod(p+PIN*.247,p+Vector3(arm,.247,0),.038,IRON)
	g.rod(p+Vector3(.083,.247,0),p+Vector3(arm,.047,0),.026,IRON)
	g.drum(p+PIN*.198,.031,.107,BRASS,8)
	g.drum(p+PIN*.111,.177,.117,FOREST,14,.054)
	g.drum(p+PIN*.122,.178,.113,SNOW,14,.054)
	g.drum(p+PIN*.052,.173,.013,BRASS,14)
	light.drum(p,.086,.129,Color("ffdda5"),12,.102)
	g.drum(p-PIN*.071,.099,.034,IRON,12)
	for i in 4:
		var a:=i*PI*.5+.623
		g.drum(p+Vector3(.099*sin(a),0.,.099*cos(a)),.008,.121,IRON,5)
	bulb(p+Vector3(-.071,-.26,0),1.817,radius,Color("ffd897"),true)

# Кэш хранит только начальную сборку. При возвращении в секцию экземпляр
# получает новые тела и фонари, но буферы геометрии уже загружены на GPU.
# Положения крышек и стрелок ставятся из Course после каждого создания.
static var layouts:Dictionary={}

func remember(id:String,parts:Array) -> void:
	var refs:=PackedInt32Array()
	for node in parts:
		assert(node.get_parent()==shell)
		refs.append(node.get_index())
	for node in shell.find_children("*","",true,false):
		node.owner=shell
	var layout:=PackedScene.new()
	if layout.pack(shell)==OK:
		layouts[id]=[layout,refs]
	wood=G.new()
	g=G.new()
	light=G.new()
	glass=G.new()

func recall(parent:Node3D,id:String) -> Array:
	if not layouts.has(id):return []
	var data:Array=layouts[id]
	shell=data[0].instantiate()
	parent.add_child(shell)
	touch=shell.get_node("Несущие конструкции")
	for node in shell.get_children():
		if node is OmniLight3D:
			lamps.append([node,node.light_energy])
		elif node is StaticBody3D and node.has_meta("point"):
			props[node.get_meta("point")]=node
	var parts:=[]
	for index in data[1]:
		parts.append(shell.get_child(index))
	return parts

const SOFT=preload("res://landmarks/iney_shade.gdshader")
var footprints=G.new()
func seat(pos:Vector3,x:float,z:float,strength:float) -> void:
	var p:=pos+PIN*.009
	var a:=SIDE*z
	var b:=FRONT*x
	var cut:int=footprints.paint.size()
	footprints.quad(p-b-a,p+b-a,p+b+a,p-b+a,Color.WHITE)
	footprints.paint[cut]=Color(0,0,0,strength)
	footprints.paint[cut+1]=Color(1,0,0,strength)
	footprints.paint[cut+2]=Color(1,1,0,strength)
	footprints.paint[cut+3]=Color(0,1,0,strength)

func shadows() -> void:
	if footprints.verts.is_empty():return
	var mat:=ShaderMaterial.new()
	mat.shader=SOFT
	var shade:MeshInstance3D=footprints.node(shell,mat,false)
	shade.visibility_range_end=26.
	footprints=G.new()
