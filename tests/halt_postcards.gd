extends "res://tests/halt_perf.gd"
## Снимки дворов без интерфейса и рук. В отличие от halt_perf, этот
## сценарий не измеряет время. Точка зрения на высоте глаз игрока.
## --fixed-fps 60 --resolution 1280x800 -- postcard high
## С флагом night используются те же точки после наступления ночи.
const LOOK:=[
	[10.,-22.,16.,-26.,.024],[11.71,1.56,20.72,-2.16,.093],
	[13.,-.41,20.74,-4.43,.09],[12.12,3.54,22.43,-1.98,.074],
	[8.41,3.34,22.35,1.47,.182],[13.2,-4.62,23.8,-5.7,.061],
	[16.44,.0,23.73,-2.386,.021],[13.31,.43,23.71,-2.52,.045]]

func _inspect(n:int)->void:
	game.travel(H.SPOTS[n],-1,true)
	game.ui.hide()
	p.hands.show_hands(false)
	var halt=game.route.land.halt
	var v:Array=LOOK[n]
	var point:Vector3=halt.global_position+Vector3(v[0],.07,v[1])
	var delta:=Vector2(v[2]-v[0],v[3]-v[1])
	p.warp(point,atan2(-delta.x,-delta.y),v[4])
	d.clock=22.03 if night else 10.83
	await _wait(83)
	if not halt or halt.zone!=n or halt.residents.size()!=H.ROSTER[n].size():
		printerr("Двор не загрузился ",n)
		failures+=1
		bad=true
		return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.is_empty() or img.save_jpg(folder+"%d.jpg"%n,.94)!=OK:failures+=1
	results.append(n)
	print(H.NAMES[n]," · ",p.position-halt.global_position," · ",img.get_size())
