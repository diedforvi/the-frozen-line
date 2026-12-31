extends "res://tests/chapter_contacts.gd"
## Носилки в проёме с грузом только собственной массы. Оба варианта
## геометрии, после остановки кадра позы не зависят от предыдущего времени.
const Team=preload("res://story/brigade.gd")
func go():
	var people:=Team.new()
	root.add_child(people)
	await process_frame
	var references:={}
	for good in [true,false]:
		id="трапы" if good else "подход"
		people.permit=good
		var prev:=[]
		for f in 215:
			at=f/60.
			people.sample(at)
			var pos:=[]
			for k in 2:
				var who=people.rescue[k]
				for j in 2:
					var item:=_fist(who,j,18,"Рука "+str(k))
					var target:Vector3=people.holds[k][j]
					var foot:Vector3=who.person.leg[j][2].global_position
					var aim:Vector3=people.boots[k][j]
					_measure("Рукоять "+str(k),item.global_position.distance_to(target))
					_measure("Стопа "+str(k),foot.distance_to(aim),.003)
					if not prev.is_empty():_measure("Шаг "+str(k),prev[k*2+j].distance_to(foot),.056)
					pos.append(foot)
				if not good:_measure("Не на ступенях",maxf(.0,3.46-who.position.x),.0)
			prev=pos
			if f%23==1:references[f]=pos
		for f in range(208,-1,-23):
			at=f/60.
			people.sample(at)
			for k in 2:
				for j in 2:
					var foot:Vector3=people.rescue[k].person.leg[j][2].global_position
					_measure("Повтор",foot.distance_to(references[f][2*k+j]),.0001)
	for key in peak:print(key,"   ",peak[key])
	print("Проверок ",checks,"   ошибок ",errors)
	people.free()
	quit(0 if errors==0 else 1)
