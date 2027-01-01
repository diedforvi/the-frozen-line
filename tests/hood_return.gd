extends "res://tests/hood_lane.gd"
## Быстрый проход мимо плотного участка, затем задняя передача и
## возврат под тем же зажатым рычагом. Не меняем ни лёд, ни инвентарь.
func _run()->void:
	var h=fleet.comb.hood
	for q in 25:
		_look()
		await _step()
	if not _ok(h.info.get("ready",false),"прибор на подходе"):return
	_key("jump",true)
	_key("secondary",true)
	await _move(-C.STEP*last-8.,1.,true)
	var first_pass:int=run.d.cleared-origin
	var partial_mass:float=h.total
	var partial_shots:int=h.shots
	_ok(first_pass>0 and first_pass<last+1-origin,"остался лёд")
	_ok(h.info.get("skipped",-1)>=first,"прибор сообщает о пропуске после съезда")
	_ok(h.active,"подача готова к обратному проходу")
	if faults:return
	_key("sprint",true)
	await _move(-C.STEP*first+23.4,1.,true)
	_release()
	await _step(3)
	_ok(run.d.cleared-origin==last+1-first,"полный возврат")
	_ok(not h.active and h.shots>partial_shots and h.total>partial_mass,"дополнительные физические срезы")
	_ok(absf(h.total-run.d.mined+at_start.mined)<.001 and calls==1,"один рычаг, только снятая масса")
	var shots:int=h.shots
	var kg:float=run.d.mined
	await _reload("обратный проход")
	await _step(6)
	_ok(run.d.mined==kg and fleet.comb.hood.info.is_empty(),"после загрузки все вагоны свободны")
	print("Первый проход %d из %d · возврат с тем же рычагом %d · %d срезов на возврате"%[first_pass,last+1-origin,run.d.cleared-origin,shots-partial_shots])
