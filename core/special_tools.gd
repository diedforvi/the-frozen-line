extends RefCounted
## Режимы по месту работы. Выбор делается при замахе, контакт проверяет
## прицел, запас льда и получателя ещё раз. Без подтверждения нет выемки.
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const F=preload("res://fleet/layout.gd")
const Scan=preload("res://core/soundings.gd")
const Trace=preload("res://hands/tool_trace.gd")
const TOSS_LIMIT=14.
const LABEL=["Сани","Снегоход","Прицеп","Рысь","Борей","Вихрь"]
const EPS=.0001
var player
var run
var selected:Dictionary={}
var trace:Trace
var _aim:Dictionary={}
var _next:=.0
var _tool:=-1
var _notice:=""
var _flash:=.0

func _init(pl) -> void:
	player=pl
	run=pl.run

func cancel() -> void:
	selected={}
	_aim={}
	_next=.0
	_flash=.0
	if is_instance_valid(player.hands):
		player.hands.sight_cut=false
		player.hands.work_style=""
	if trace:trace.stop()

func preview() -> Dictionary:
	return _aim

func hint() -> String:
	if not _usable() or _tool!=run.d.tool:return ""
	if _flash>.0 and not _notice.is_empty():return _notice
	if _aim.is_empty():return ""
	var key:String=player.prefs.label("secondary")
	if _aim.mode=="echo":
		if S.weight(run.d.bag)>=run.value("bag")-EPS:return ""
		var count:int=_aim.sites.size()
		return key+"   Импульс по стали   ·   "+str(count)+(" точка" if count==1 else (" точки" if count<5 else " точек"))
	var span:=("%.1f м"%_aim.range).replace(".",",")
	return key+"   Рез "+span+"   ·   Кузов «"+LABEL[_aim.vehicle]+"»"

func _usable() -> bool:
	return run.d.tool in [8,9] and run.d.tool in run.d.tools and run.d.riding<0 and player.game.placement<0

func _view() -> Trace:
	if not trace:
		trace=Trace.new()
		trace.name="След инструмента"
		player.add_child(trace)
		trace.top_level=true
		trace.global_transform=Transform3D.IDENTITY
	return trace

func tick(dt:float) -> void:
	if not _usable():
		if _tool>=0:
			cancel()
			_tool=-1
		return
	if _tool!=run.d.tool:
		cancel()
		_tool=run.d.tool
	_flash=maxf(.0,_flash-dt)
	if trace:trace.advance(dt)
	player.hands.sight_cut=(_tool==9 and (not _aim.is_empty() or (trace and trace.pouring())))
	_next-=dt
	if _next>.0:return
	_next=.094
	var ray:Dictionary=player.probe
	if not ray.is_empty() and player.camera.global_position.distance_squared_to(ray.position)>pow(run.range_of(_tool),2):ray={}
	_aim=plan(player.contact(ray),-player.camera.global_basis.z,selected.get("vehicle",-1))
	if not _aim.is_empty() or trace:
		var show:bool=player.prefs.opts.hints or run.enabled("field_aim")
		if _tool==9 and run.enabled("field_aim") and player.miner.rest>.0 and not player.miner.alt:show=false
		_view().show_plan(_aim if show else {})

func start(alternate:bool) -> bool:
	selected={}
	player.hands.work_style=""
	if not alternate or not _usable():
		_next=.0
		return false
	if _tool!=run.d.tool:
		cancel()
		_tool=run.d.tool
	var ray:Dictionary=player.look_ray(run.range_of(run.d.tool))
	selected=plan(player.contact(ray),-player.camera.global_basis.z)
	_next=.0
	player.hands.work_style=selected.get("mode","")
	return player.hands.work_style=="rotor"

func _receiver(point:Vector3,only:int=-1) -> Dictionary:
	var best:=INF
	var found:Dictionary={}
	for v in run.d.vehicles:
		var k:int=v.kind
		if only>=0 and k!=only:continue
		if run.d.riding==k or not v.active or absf(v.get("drive",.0))>.001:continue
		if run.d.get("shift",{}).get("kind",-1)==k:continue
		var bin:Vector3=v.pos+Basis(Vector3.UP,v.rot)*(F.ORIGIN_BIN[k]+Vector3.UP*F.BIN[k].y*.81)
		var gap:=Vector2(point.x,point.z).distance_to(Vector2(bin.x,bin.z))
		if gap>TOSS_LIMIT or bin.y>=point.y-.4:continue
		var room:float=run.intake_space(v)
		if room<=EPS:continue
		# При двух машинах у разных бортов прицел сдвигает приоритет.
		# Первой заполняем ту, в которую помещается рабочая порция.
		var score:=gap+(.0 if absf(point.x)<.24 or bin.x*point.x>=.0 else 3.8)
		score+=clampf(1.-room/1400.,.0,1.)*6.5
		if score>=best:continue
		best=score
		found={"vehicle":k,"bin":bin,"rot":v.rot,"capacity":room}
	return found

func plan(hit:Dictionary,dir:Vector3,only:int=-1) -> Dictionary:
	if hit.is_empty() or not is_instance_valid(hit.get("collider")) or not _usable():return {}
	var eye:Vector3=player.camera.global_position
	var feet:Vector3=player.position
	var id:int=run.d.tool
	var point:Vector3=hit.position
	var body=hit.collider
	var reach:float=run.range_of(id)
	if eye.distance_squared_to(point)>reach*reach+.0001:return {}
	var k:=-1
	var receiver:Dictionary={}
	if id==8:
		# Общая с магнитной лапой проверка отделяет окна и интерьер от металла.
		k=player.anchor._metal_index(hit)
		# Контакт с потолком из салона лежит ниже наружного свода.
		# Эта плоскость проводит звук, но не становится упором «Якоря».
		if k<0 and absf(eye.x)<1.55 and 3.42<=point.y and point.y<=3.57 and hit.normal.y<-.93 and not body.has_meta("action"):
			var section:=C.index_at(point.z)
			if body.get_parent()==player.game.route.cars.get(section):k=section
	else:
		if feet.y<3.65 or absf(feet.x)>2.43 or absf(point.x)>2.12 or point.y<3.87:return {}
		if absf(dir.z)<absf(dir.x)*1.47 or absf(point.z-feet.z)<1.17:return {}
		if not body.has_meta("ice_id") or hit.normal.y<.22:return {}
		k=body.get_meta("ice_id")
		if k!=C.index_at(feet.z):return {}
		receiver=_receiver(point,only)
		if receiver.is_empty():return {}
	if k<0 or k>=C.COUNT or run.clear_fraction(k)>=1.:return {}
	var route=player.game.route
	if not route.detailed.has(k) or not route.fields.has(k):return {}
	var ice=route.fields[k]
	var permit:bool=run.d.get("permits",{}).get("echo",false)
	var result:=Scan.resonance(ice,point,dir,eye,reach,permit) if id==8 else Scan.roof_cut(ice,point,feet,reach,permit)
	if result.is_empty():return {}
	result.merge(receiver)
	if id==9:result.gap=point.distance_to(receiver.bin)
	result.vehicle=result.get("vehicle",-1)
	result.mode="echo" if id==8 else "rotor"
	result.index=k
	result.kind=run.ice_kind(k)
	result.point=point
	result.normal=hit.normal
	return result

func _geometry(action:Dictionary,site:Vector3,tip:Vector3=Vector3.INF) -> Array:
	var kind:int=action.kind
	var width:float=run.value("width")
	var power:float=run.value("power")
	var scale:=1.33 if run.d.mods.has("sonar") else 1.
	if action.mode=="echo":
		var h:float=.82 if kind==5 else C.HARD[kind]
		var radial:=width/pow(h,.21)
		var r:=Vector3(1.48*power/h,1.51*radial,1.42*scale*radial)
		var normal:=Vector3.UP if site.y>=4.03 else Vector3.RIGHT*signf(site.x)
		return [site,r,normal,Vector3.RIGHT]
	# Последовательность коротких перекрывающихся эллипсоидов. Нижняя
	# кромка остаётся у металла крыши даже на высокой снежной шапке.
	var top:=maxf(site.y,4.14)
	var y:=maxf(.46,(top-3.88)*.5+.18)
	var across:=.85*scale*width/pow(C.HARD[kind],.21)
	var length:=maxf(.93,action.step*.5+.71*power)
	var center:=Vector3(site.x,3.83+y,site.z)
	# На тонком выступе у границы секции подвести нож на несколько
	# сантиметров к найденному узлу. Не углубляться ниже металла.
	if tip.is_finite() and ((tip-center)/Vector3(across,y,length)).length_squared()>.89:
		center.x=lerpf(center.x,tip.x,.57)
		center.z=lerpf(center.z,tip.z,.57)
	return [center,Vector3(length,y,across),Vector3.UP,Vector3.FORWARD]

func resolve(route,hit:Dictionary,direction:Vector3) -> Dictionary:
	var old:=selected
	selected={}
	_aim={}
	_next=.0
	if trace:trace.show_plan({})
	var action:=plan(hit,direction,old.vehicle)
	if action.is_empty() or action.index!=old.index or action.mode!=old.mode or old.vehicle!=action.vehicle:
		_notice="Кузов или линия реза недоступны" if old.mode=="rotor" else "Наведите раструб на сталь"
		_flash=.74
		return {}
	var receiver:Dictionary=run.vehicle(action.vehicle) if action.vehicle>=0 else {}
	var stock:Array=run.d.bag if receiver.is_empty() else receiver.stock
	var room:float=run.value("bag")-S.weight(stock) if receiver.is_empty() else run.intake_space(receiver)
	var total:=.0
	var sites:Array[Vector3]=[]
	var portions:=PackedFloat32Array()
	var tracks:Array[Vector3]=[]
	for number in action.sites.size():
		var site:Vector3=action.sites[number]
		var point:Vector3=action.tracks[number] if action.mode=="rotor" else site
		if room<=EPS or run.clear_fraction(action.index)>=1.:break
		var shape:=_geometry(action,point,site)
		var source:="player" if total==.0 else "wave"
		var amount:float=route.mine(action.index,shape[0],shape[1],room,source,shape[2],shape[3])
		if amount<=.0:continue
		# Один взмах отмечаем один раз. Вклад последующих участков
		# в ручную добычу такой же, как у отражённой волны из мастерской.
		if source=="wave":run.d.manual+=amount
		stock[action.kind]+=amount
		total+=amount
		room-=amount
		sites.append(site)
		if action.mode=="rotor":tracks.append(point)
		portions.append(amount)
	if total<=.0:return {}
	action.amount=total
	action.sites=sites
	if action.mode=="rotor":action.tracks=tracks
	action.portions=portions
	if action.mode=="echo":
		_notice="По стали   ·   Снят 1 участок" if sites.size()==1 else "По стали   ·   Снято с %d участков"%sites.size()
	else:_notice="В кузов «"+LABEL[action.vehicle]+"»   +"+C.mass(total)
	_flash=.79
	_view().launch(action)
	return action
