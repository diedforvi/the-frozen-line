extends RefCounted
## Только изолированные испытания оборудования. Сюжет проверяется отдельно
## с пустого профиля через действия игрока. Не экспортируется.
const Ch=preload("res://core/chapter.gd")
static func clearances(d:Dictionary)->void:
	var v:Dictionary=d.chapter
	v.introduced=true
	v.ribbon=true
	v.panel=true
	v.answer=true
	v.exchange=true
	v.first_log=[0]
	v.receiver=1
	v.tape_mark=Ch.Wire.CALL_MARK
	v.crew_hold=false
	v.trace.merge({6:true,20:true,52:true},false)
	var a:Dictionary=v.line
	a.done=7
	a.call_done=true
	a.first=0
	a.side=0
	a.pending=-1
	a.held.clear()
	for i in Ch.RouteLine.OBJECTS:a.pieces[i]=true
	Ch.RouteLine.flush(d,true)

