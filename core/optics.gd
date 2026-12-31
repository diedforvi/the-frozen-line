extends RefCounted
## Рабочие насадки на фонарь и рамка указателя. Прогноз удара не мутирует
## поле и не порождает дальнюю геометрию даже при поиске ценного льда.
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
var lamp:=-1
var item:Dictionary={}
var seam:Dictionary={}
var sample:Dictionary={}
var blade:Dictionary={}
var delay:=.0
var visible:=false

func adjust(pl) -> void:
	var lv:int=pl.run.tier("field_lamp")
	if lamp==lv:return
	lamp=lv
	pl.lantern.spot_range=pl.run.amount("field_lamp")
	pl.lantern.spot_angle=[38.,49.,58.][lv]

func observe(pl,dt:float) -> void:
	adjust(pl)
	var run=pl.run
	var game=pl.game
	var working:bool=run.d.riding<0 and game.placement<0
	blade={}
	sample={}
	if working and run.enabled("field_aim") and S.weight(run.d.bag)<run.value("bag")-.0001:
		var hit:Dictionary=pl.probe
		if not hit.is_empty() and pl.camera.global_position.distance_to(hit.position)>run.range_of(run.d.tool):hit={}
		var alt:bool=(pl.miner.alt if pl.miner.rest>.0 else Input.is_action_pressed("secondary"))
		blade=pl.miner.blade(pl.contact(hit),-pl.camera.global_basis.z,alt)
	visible=working and pl.lantern.visible
	if not visible:
		delay=.0
		item={}
		seam={}
		return
	if run.enabled("field_prism") and not pl.probe.is_empty() and pl.probe.collider.has_meta("ice_id"):
		var i:int=pl.probe.collider.get_meta("ice_id")
		var ice=game.route.monolith if i==-1 else game.route.fields.get(i)
		if ice and pl.camera.global_position.distance_to(pl.probe.position)<pl.lantern.spot_range:
			var kg:float=ice.remaining_kg()
			if kg>.0:sample={"left":kg,"revenue":kg*run.price_per_litre(run.ice_kind(i))}
	delay-=dt
	if delay>0.:return
	delay=.1
	item=_nearest(pl) if run.enabled("field_magnet") else {}
	seam=_valuable(pl) if run.enabled("field_prism") else {}

func _nearest(pl) -> Dictionary:
	var run=pl.run
	var from:Vector3=pl.camera.global_position
	var best:float=run.amount("field_magnet")
	var result:={}
	var near:int=C.index_at(from.z)
	for i in range(maxi(0,near-2),mini(500,near+3)):
		if not pl.game.route.detailed.has(i):continue
		var car=pl.game.route.cars[i]
		var state:Dictionary=run.d.cars.get(i,{})
		var candidates:=[]
		if not state.get("loot",false):candidates.append(["Чемодан",car.loot_pos()])
		if not state.get("bonus",false):
			if state.get("secret",false):candidates.append(["Тайник",car.bonus_pos()])
			else:candidates.append(["Рычаг",car.secret_pos()])
		if S.Waybill.present(run,i):candidates.append(["Посылка" if i else "Сумка",S.Waybill.target(i)])
		for pair in candidates:
			var dist:=from.distance_to(pair[1])
			if dist>=best:continue
			best=dist
			result={"i":i,"label":pair[0],"point":pair[1],"dist":dist}
	return result

func _valuable(pl) -> Dictionary:
	var run=pl.run
	var from:Vector3=pl.camera.global_position
	var best:=106.
	var result:={}
	var near:int=C.index_at(from.z)
	for i in range(maxi(0,near-5),mini(C.COUNT,near+6)):
		var kind:=C.sort_id(i)
		if C.PRICE[kind]<1.6 or run.clear_fraction(i)>=1.:continue
		var point:=Vector3(0.,2.8,-20.*i)
		var dist:=from.distance_to(point)
		if dist>=best:continue
		best=dist
		result={"i":i,"label":C.ICE[kind],"point":point,"dist":dist,"price":run.price_per_litre(kind)}
	return result

## Пересечение ориентированного ковша и касательной плоскости льда.
## Масштаб при почти полном рюкзаке всё ещё ограничит само поле.
func outline() -> Array:
	if blade.is_empty():return []
	var axis:Vector3=blade.axis
	if axis.is_zero_approx():return []
	var v:=Vector3.UP.slide(axis)
	if v.length_squared()<.00001:v=Vector3.RIGHT.slide(axis)
	v=v.normalized()
	var form:=Basis(axis,v,axis.cross(v))*Basis.from_scale(blade.radius)
	var n:Vector3=form.transposed()*Vector3(blade.normal)
	if n.is_zero_approx():return []
	var height:float=blade.normal.dot(blade.point-blade.origin)/n.length()
	if absf(height)>=1.:return []
	n=n.normalized()
	var tangent:=n.cross(Vector3.RIGHT if absf(n.x)<.95 else Vector3.UP).normalized()
	var r:=sqrt(1.-height*height)
	return [blade.origin+form*(n*height),form*tangent*r,form*n.cross(tangent)*r]
