extends SceneTree
const Session=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
var failures := 0

func check(result:bool,what:String) -> void:
	if not result:
		failures+=1
		push_error(what)

func _init() -> void:
	var run=Session.new()
	run.save_path="user://railway_unit_"+str(OS.get_process_id())+".sav"
	var s=run.d.stations[0]
	check(run.d.money==0 and run.d.tools==[0],"initial")
	run.d.bag=[17.,0.,0.,10.,0.,4.]
	check(is_equal_approx(Session.move_stock(run.d.bag,s.stock,19.5),19.5),"transfer partially")
	check(is_equal_approx(run.d.bag[3],7.5),"preserve sort")
	Session.move_stock(run.d.bag,s.stock)
	check(Session.weight(run.d.bag)==0.,"empty bag")
	run.melt(s,.4)
	check(is_equal_approx(s.water,4.4),"gradual")
	run.melt(s,5.)
	check(is_equal_approx(s.water,31.),"melt complete")
	run.sell(s)
	check(is_equal_approx(run.d.money,17.+2.1*10+4*3.8),"yield")
	run.earn(C.TOOLS[1][1]+C.UPGRADES.bag[3][0]+2.)
	check(not run.improve("bag") and run.equip(1),"scraper first")
	check(run.improve("bag") and run.d.money>0,"buy upgrade")
	check(run.write_save(),"save")
	run.find_in_car(0)
	run.find_in_car(0)
	check(run.d.finds==1,"loot once")
	run.progress(7,.5)
	run.progress(7,1.)
	run.progress(7,1.)
	check(run.d.cleared==1 and run.d.train==1.,"count once")
	check(run.write_save(),"second save")
	var clone=Session.new()
	clone.save_path=run.save_path
	check(clone.load_save() and clone.d==run.d,"load")
	FileAccess.open(run.save_path,FileAccess.WRITE).store_32(0)
	check(clone.load_save() and clone.d.finds==0 and clone.d.tools==[0,1],"backup")
	for ext in ["",".bak"]: DirAccess.remove_absolute(run.save_path+ext)
	for i in range(C.COUNT):
		check(C.index_at(-20*i)==i and C.thickness(i)>=.39 and C.zone(i)<8 and C.sort_id(i)<6,"route")
		run.progress(i,1.)
	check(run.d.train==500 and run.d.cleared==500 and run.d.beacons.size()==8,"finish")
	print("SESSION failures=",failures)
	quit(failures)

