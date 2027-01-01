extends Node3D
## Тот же житель Инея. Вставка управляет позой через абсолютное время,
## из анимации прогулки сюда не попадают интеграторы шага или взгляда.
const Resident=preload("res://station/resident.gd")
const PALM=Vector3(0.,-.101,-.061)
## Огибающие данных реплик. Один шаг в 1/30 с, А — закрытый рот, Z —
## открытый. Сила слога рассчитана по 35 мс речи с нормировкой и сглаживанием.
const SYLLABLES={
	"v25":"AAAADSVRMOSWTSEAAAAAABGSQGFCFZZSXWWUQLJGAAAAAACHJHXXWSHBLRRQPONNLJHDAAAAAA",
	"v26":"AAAAGORPJFARZVYYYXROLDAAAABRWFDKSZYYSDBHLSOFBAAAAAAAAFJSUSTTRSVQGEETZYKONPMEFLOKCAAAAAA",
	"v27":"AAAAAFQRQQPSTTTQLFBAAAAAAAAAAAAAAAAAAAAAABIXWWVVUUWZZUKRUXXWSQLPIPTOEKNHEDHOLMOMOOOPRUTOJEAAAAAA",
	"v20":"AAAAAAADOVYZYXXVQSWSNTXWRGBEPTUXZXUSNGFLSTQLKOTVWWTQJCAAAAAAAAAAAAAAAAAABIROHFOVVXSEFUXRKHGSXVXYYUNMRRPMKJGDAAAAAAAAABFMSWWWUTTSOKNPKJLMRWVWRHFJNKJOWYWRPRQPOQRQKDDGECFDBAAAAAA",
	"v21":"AAAAACIPTXZXRLJNVXTMEBAAEKQTQLKKMQUUTRKCAAABFJNUYYVSSSQPMGBAAAAA",
	"v28":"AAAAAACJQXZWSQMKRUSVYTHGSWTPORVWTQMKIFBAAAAAAAAAAAAAAAACGMVZUJCDJOMFJTVPNKPUTQOLKQVUTSOIFFEFKPPNJCABAAAAAAAA",
	"v22":"AAAAACJSXSHKTRFFSYYYYYVRMFBAAAAAAAAAAAAAAAAAAAAADNUUVRMJGRXWVWUSRSRLEAAAAA",
	"v23":"AAAAADNXZYYYWSMJKQUTRQMFBAABFORRKDGKLFBBITVUVWXXYYYWNDAAAAAA",
	"v29":"AAABHUZYUMLUXVXYXUWYYUMIPSMILMPTQLJFCGKHBAAAAAAAAAAAAADOTWZZZYXWXYYYYXTRVYYTPMDGSUSUVPIKNOLIIIHIHDAAAAAAAAAAAAAABIRTRQMKNPMIECBAAAAAAAA",
	"v30":"AAACKPRQQPQTUVUTSROLLJHJRYZXXXXWXXXXXXXXXYZYVOKHCCIMONIFJONLFDHKJGGFCAAAAAA",
	"v31":"AADMMJJNQROKJJKIEBAAAAAAAAAAAAAAAAAAADKMPQNNNQRMJECITYZZYXXYVOIOUVTRPNJGDBAAAAAA"
}
var person:Resident
var mechanic:bool
var error:float
var joints:Array[Node3D]=[]
var rest:Array[Transform3D]=[]
var grip:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]

## Подготовить жителя Инея. Принимает «vera» или «timur» после add_child.
func make(who:String) -> void:
	person=Resident.new()
	add_child(person)
	person.setup(who)
	bind_body(person)

func bind_body(body:Resident)->void:
	person=body
	person.stage_pose=true
	mechanic=person.mechanic
	person.contact.collision_layer=0
	for chain in person.arm+person.leg:
		for j in 3:
			joints.append(chain[j])
			rest.append(chain[j].transform)

## Основная поза на t секундах. Сначала вызывается play, затем по желанию
## feet, focus, reach и spanner в этом порядке. Позиция у подошв и цель
## взгляда относительно родителя актёра. Повороты в радианах, voice от 0 до 1.
func play(t:float,local:Vector3,yaw:float,look:Vector3,lean:Vector3,voice:=.0,manual_focus:=false) -> void:
	transform=Transform3D(Basis(Vector3.UP,yaw),local)
	# Godot пересчитывает локальную точку кости при записи global_basis.
	# Возвращаем длины из исходного рига до решения обратной кинематики,
	# иначе погрешность обратного преобразования накапливается за повторы.
	for i in joints.size():joints[i].transform=rest[i]
	var base:Node3D=get_parent()
	var target:=base.to_global(look)
	person.pose(0.,t,"idle",0.,0.,target,false,true)
	var wind:=sin(t*2.71)
	person.bust.rotation=lean+Vector3(.007*wind,.013*cos(1.7*t),.006*wind)
	person.bust.position.y=.003*sin(t*2.11)
	person.pelvis.rotation=Vector3.ZERO
	for prop in person.props.values():prop.visible=false
	for i in 2:person.relax(i)
	for limb in person.arm:
		var s:float=limb[3]
		limb[0].rotation=Vector3(.139+.02*wind,-s*.086,s*.173)
		limb[1].rotation=Vector3(.384,.0,-s*.027)
		limb[2].rotation=Vector3(.0,s*.072,.0)
	if not manual_focus:focus(t,look,voice)
	error=.0

static func blink_at(t:float,instant:float)->float:
	return smoothstep(instant-.076,instant,t)*(1.-smoothstep(instant+.015,instant+.127,t))

## Проводим цель по дуге с центром на высоте глаз. У близкой руки
## и дальнего собеседника линейная интерполяция дала бы рывок.
func sweep(a:Vector3,b:Vector3,u:float)->Vector3:
	if u<=.0:return a
	if u>=1.:return b
	var parent:Node3D=get_parent()
	var pivot:=parent.to_local(person.head.global_position)+Vector3.UP*.089*person.length
	return pivot+(a-pivot).slerp(b-pivot,u)

## Поворот от шеи с учётом высоты глаз. Во время перевода взгляда
## глаза первыми находят новую опору, затем доворачивается голова.
func focus(t:float,look:Vector3,voice:=.0,eyes_at:=Vector3.INF,
		feeling:=Vector3.ZERO,gesture:=Vector3.ZERO,blink:=-1.) -> void:
	var base:Node3D=get_parent()
	var target:=base.to_global(look)
	var head:=person.head
	var v:=person.bust.global_basis.orthonormalized().transposed()*(target-head.global_position)
	var angle:=atan2(-v.x,-v.z)
	var pitch:=atan2(v.y,maxf(.001,Vector2(v.x,v.z).length()))
	var height:float=person.portrait.EYE.y*head.global_basis.y.length()
	pitch-=asin(clampf(height/maxf(v.length(),.119),.0,.889))
	var horizontal:=clampf(angle*(.711+.157*smoothstep(.4,1.37,absf(angle))),-1.206,1.206)
	var vertical:=clampf(pitch*.746,-.691,.828)
	head.rotation=Vector3(vertical,horizontal,.015*sin(2.44*t)+.014*voice)+gesture
	var face:=person.portrait
	face.look(t,base.to_global(eyes_at) if eyes_at.is_finite() else target,feeling,blink)
	face.say(voice*(.45+.32*sin(t*24.6)+.19*sin(t*36.23)))

## Проставить рот точно по записи. Вызывать после play и focus.
## seconds от начала звучания кода, отрицательное время закрывает рот.
func speak(code:String,seconds:float) -> void:
	person.portrait.say(aperture(code,seconds))

static func aperture(code:String,seconds:float)->float:
	var word:String=SYLLABLES.get(code,"")
	var at:=seconds*30.
	var n:=floori(at)
	var jaw:=.0
	if n>=0 and n+1<word.length():
		jaw=(lerpf(word.unicode_at(n),word.unicode_at(n+1),at-n)-65.)/25.
	return jaw

## Высота таза от пола. Центры щиколоток относительно самого актёра
## по Y примерно на 0,099 м выше опоры. Индексы слева направо по локальной X.
func feet(height:float,left:Vector3,right:Vector3) -> void:
	var human=person
	human.pelvis.position.y=height
	for j in 2:
		var bone:Array=human.leg[j]
		var foot:Vector3=left if j==0 else right
		var knee:=_joint(bone[0],bone[1],bone[2],to_global(foot),global_basis*Vector3(0.,.03,-1.))
		_align(bone[0],bone[1],knee)
		_align(bone[1],bone[2],to_global(foot))
		bone[2].global_basis=global_basis*Basis(Vector3.UP,.086*bone[3])*human.length

func _joint(a:Node3D,b:Node3D,c:Node3D,goal:Vector3,pole:Vector3,extra:=.0) -> Vector3:
	var d:=goal-a.global_position
	var length:=maxf(.0001,d.length())
	var normal:=d/length
	var one:=b.position.length()*person.length
	var two:float=(c.position.length()+extra)*person.length
	var span:=clampf(length,absf(one-two)+.0001,one+two-.0001)
	var projection:float=(span*span+one*one-two*two)/(2.*span)
	var radius:=sqrt(maxf(.0,one*one-projection*projection))
	return a.global_position+normal*projection+pole.slide(normal).normalized()*radius

func _align(joint:Node3D,child:Node3D,goal:Vector3,stretch:=1.) -> void:
	var outer:=global_basis.orthonormalized()
	var aim:=outer.transposed()*(goal-joint.global_position).normalized()
	var rotate:=Quaternion(child.position.normalized(),aim)
	joint.global_basis=outer*Basis(rotate)*(person.length*stretch)

## Подвести ладонь к предмету. В пространстве родителя актёра задаются
## точка захвата и направление локтя. Кисти 0 и 1 соответствуют −X и +X
## до поворота корпуса. Фактическая точка доступна в grip[which].
func reach(which:int,spot:Vector3,pole:Vector3,twist:=.0) -> void:
	var basis_space:Node3D=get_parent()
	var target:=basis_space.to_global(spot)
	var limb:Array=person.arm[which]
	var arm:Node3D=limb[0]
	var elbow:Node3D=limb[1]
	var hand:Node3D=limb[2]
	var axis:=basis_space.global_basis*pole
	var length:=person.length
	var fold:=_joint(arm,elbow,hand,target,axis,PALM.length())
	_align(arm,elbow,fold)
	var extension:=target-elbow.global_position
	var pointing:=extension.normalized()
	var reach_scale:=clampf((extension.length()/length-PALM.length())/hand.position.length(),.93,1.127)
	_align(elbow,hand,target,reach_scale)
	var from_hand:=PALM.normalized()
	var local:=global_basis.transposed()*pointing
	var turn:=Basis(Quaternion(from_hand,local))
	hand.global_basis=Basis(pointing,twist)*global_basis*turn*length
	grip[which]=basis_space.to_local(hand.to_global(PALM))
	error=maxf(error,grip[which].distance_to(spot))

## После reach положить ключ Тимура в его руку. axis указывает от хвата
## к рабочей головке, normal направлена от плоскости ключа к наблюдателю.
func spanner(which:int,axis:Vector3,normal:Vector3) -> void:
	var base:Node3D=get_parent()
	var key:MeshInstance3D=person.props.spanner
	key.visible=true
	var y:=axis.normalized()
	var z:=normal.slide(y).normalized()
	var basis:=Basis(y.cross(z),y,z)
	close_on(which,y,18,.0,Vector3(.0,-.56,-.92))
	key.global_transform=base.global_transform*Transform3D(basis,grip[which])

# Пальцы строятся от оси предмета. Запястье получает опору на перчатке,
# после чего локоть и рукав подводятся к этой опоре второй итерацией.
func close_on(which:int,axis:Vector3,mm:int,open:=.0,approach:=Vector3.ZERO)->void:
	var base:Node3D=get_parent()
	var limb:Array=person.arm[which]
	var contact:Vector3=base.to_global(grip[which])
	var y:Vector3=(base.global_basis*axis).normalized()
	var elbow:Node3D=limb[1]
	var normal:Vector3=base.global_basis*approach if not approach.is_zero_approx() else elbow.global_position-contact
	var x:=normal.slide(y).normalized()
	if x.length_squared()<.96:x=global_basis.x.slide(y).normalized()
	var z:=x.cross(y)*(1. if which==1 else -1.)
	var glove_basis:=Basis(x,y,z)
	var wrist:=contact+glove_basis*Resident.Grip.wrist(mm)
	var arm:Node3D=limb[0]
	var hand:Node3D=limb[2]
	var pole:=elbow.global_position-arm.global_position
	var fold:=_joint(arm,elbow,hand,wrist,pole)
	_align(arm,elbow,fold)
	var extension:=wrist-elbow.global_position
	var reach_scale:=clampf(extension.length()/(person.length*hand.position.length()),.95,1.22)
	_align(elbow,hand,wrist,reach_scale)
	hand.global_basis=global_basis*person.length
	person.clutch(which,Transform3D(glove_basis,contact),mm,open)
