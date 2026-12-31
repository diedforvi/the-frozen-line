extends "res://hands/tests/bake.gd"
## Пересборка только новых деталей плавильни. Общие сетки парка и
## каскадные бойлеры этим сценарием не перезаписываются.
const Frame=preload("res://works/foundry/frame.gd")
const Heater=preload("res://works/foundry/heater.gd")
const Intake=preload("res://works/foundry/intake.gd")
const Plumbing=preload("res://works/foundry/plumbing.gd")
const PLANS:={"frame":[Frame,4],"heater":[Heater,7],"intake":[Intake,7],"line":[Plumbing,7]}

func build():
	var options:=OS.get_cmdline_user_args()
	var count:=0
	for kind in PLANS:
		for i in PLANS[kind][1]:
			if kind=="line" and i==0: continue
			var id:String="%s_%d"%[kind,i]
			if not options.is_empty() and not id in options and not kind in options: continue
			var m:ArrayMesh=PLANS[kind][0].new().construct(i)
			var path:="res://works/baked/foundry_"+id+".res"
			var requested:=AABB(Vector3(-1.2,-.001,-.98),Vector3(2.4,3.153,1.96))
			var bounds:=m.get_aabb()
			if not requested.encloses(bounds):
				printerr("Выступ за площадку ",id,"   ",bounds," … ",bounds.end)
				quit(2)
				return
			var output:=await bake(m,.173,id)
			var result:=ResourceSaver.save(output,path,ResourceSaver.FLAG_COMPRESS)
			if result!=OK:
				printerr("Ошибка при записи ",id,"   ",result)
				quit(2)
				return
			print(id,"   ",m.surface_get_array_index_len(0)/3," треуг.   ",bounds.position," … ",bounds.end)
			count+=1
	print("Сохранено деталей   ",count)
	await process_frame
	quit(0 if count>0 else 2)
