extends "res://ui/depot.gd"
const Tech=preload("res://core/rail_tech.gd")
const EXTRAS=Tech.EXTRAS
const Parts=preload("res://core/projects.gd")
const HUBS=[
	[["bag","boots","swift"],["tempo","hold","jump"],["width","power","winch"]],
	[["melt","yield","geyser"],["tank","auto"],["cargo","speed","pilot"]],
	[["line","transfer","dispatch"],["robot","drill","relay"]],
	[["steel","filter"],["sonar","cutter"],["survey","post"]],
	[["field_lamp","field_magnet","field_prism"],["field_step","field_gloves","field_aim"],["field_bag","field_sharp","field_frost"]],
	[["swift_range","swift_sort","swift_extra"],["swift","swift_speed","swift_early"],["swift_grab","swift_lift","swift_dock"]],
	[["hook_reach","hook_magnet","hook_hammer"],["winch","hook_speed","hook_sling"],["hook_brake","hook_step","hook_suspend"]],
	[["heat_drive","heat_nozzle","heat_boost"],["geyser","heat_reserve","heat_idle"],["heat_salt","heat_pipes","heat_grid"]],
	[["relay_link","relay_pack","relay_team"],["relay","relay_seek","relay_shuttle"],["relay_return","relay_roof","relay_skip"]],
	[["pilot_brake","pilot_scan","pilot_blade"],["pilot","pilot_cruise","pilot_roof"],["pilot_track","pilot_lamp","pilot_snow"]],
	[["line_span","line_remote","line_hub"],["dispatch","line_pulse","line_furnace"],["line_buffer","line_pump","line_vault"]]
]
const GROUP_LABEL=["Снаряжение","Производство","Автоматика","Кристаллы","В пути","Стриж","Якорь","Гейзер","Эстафета","Проводник","Север"]
const GROUP_ORDER=[0,4,1,2,3,5,6,7,8,9,10]
const INDEX_PAGE=11
const SWIFT_PAGE=12
const CONTROL_PAGE=13
const GRAPH_PALETTE=[Color("#ab8948"),Color("#e79a50"),Color("#bb8e6e"),Color("#b99542"),Color("#87a77b")]
var hints_for_tech:=""
var last_sheet:=0
var tech_groups:Dictionary={}
var nav_nodes:Dictionary={}
var link_from:=-1
var network_page:=0
const AURORA=[Color("#58fce3"),Color("#c9ff91"),Color("#ffdd6d"),Color("#ef8ee9"),Color("#c291ff"),Color("#8ee0bb")]
var picked:="bag"
var drawing:Dictionary={}

func _level(key:String) -> int:
	return run.tier(key)

func _limit(key:String) -> int:
	if key in Parts.DB: return Parts.limit(key)
	if key in C.UPGRADES: return C.UPGRADES[key][3].size()
	return 1

func _full(key:String) -> bool:
	return _level(key)>=_limit(key)

func _short_price(key:String) -> int:
	return run.quote(key)

func _show_price(key:String) -> String:
	return "%d крист." % _short_price(key) if key in EXTRAS else C.money(_short_price(key))

func _gate(key:String) -> bool:
	return (key not in EXTRAS and not run.requirements_met(key)) and _level(key)==0

func _can_pay(key:String) -> bool:
	if _gate(key) or _full(key): return false
	var credit:float=run.d.crystals if key in EXTRAS else run.d.money+.0001
	return credit>=_short_price(key)

func _category(key:String) -> int:
	if tech_groups.is_empty():
		for j in range(HUBS.size()):
			for row in HUBS[j]:
				for name_text in row:
					if not tech_groups.has(name_text): tech_groups[name_text]=j
	return tech_groups.get(key,0)

func _pin_tech(key:String) -> void:
	picked=key
	if group>=HUBS.size() or not key in _members(group): group=_category(key)
	last_sheet=group
	buttons.clear()

func _members(k:int) -> Array:
	var a:=[]
	for row in HUBS[k]: a.append_array(row)
	return a

func _count(k:int) -> Vector2i:
	var tally:=Vector2i.ZERO
	for key in _members(k):
		if k>=5 and key in Tech.RARE: continue
		tally.x+=_level(key)
		tally.y+=_limit(key)
	return tally

func _head_for(key:String) -> int:
	return Parts.BRANCH.find(key)+5

func _branch_to(k:int) -> void:
	group=k
	if k<5:
		picked=HUBS[k][0][0]
	elif k<HUBS.size():
		picked=Parts.BRANCH[k-5]
		if run.enabled(picked):
			for node in _members(k):
				if node not in Tech.RARE and not _full(node) and not _gate(node):
					picked=node
					break
	if k<HUBS.size(): last_sheet=k
	buttons.clear()

func _deps(key:String) -> Dictionary:
	if key in Tech.RARE:return Tech.RARE[key][2]
	if key in Parts.DB:return Parts.DB[key][3]
	return {}

func _masked(key:String) -> bool:
	if key not in Parts.SECRET or _level(key)>0: return false
	for tag in _deps(key):
		if _level(tag)>=_deps(key)[tag]: return false
	return true

func _label(key:String) -> String:
	return Parts.DB[key][0] if key in Parts.DB else Tech.LABEL[key]

func _node_name(key:String) -> String:
	if key in Parts.DB: return Parts.DB[key][1]
	if key in Tech.RARE:return Tech.RARE[key][0]
	if key in EXTRAS:return EXTRAS[key][0]
	return C.UPGRADES[key][0]

func _featured(key:String) -> bool:
	return key in Tech.RARE or key in Parts.FEATURED

func _nav_key(code:int) -> bool:
	if code==KEY_HOME:
		_branch_to(INDEX_PAGE)
		return true
	if code in [KEY_PAGEUP,KEY_PAGEDOWN]:
		var j:=GROUP_ORDER.find(group)
		_branch_to(GROUP_ORDER[posmod(j+(1 if code==KEY_PAGEDOWN else -1),GROUP_ORDER.size())])
		return true
	if code==KEY_SPACE and picked in Tech.RARE and group<5:
		_branch_to(_head_for(picked))
		return true
	if group>=HUBS.size() or not nav_nodes.has(picked): return false
	if not code in [KEY_UP,KEY_LEFT,KEY_RIGHT,KEY_DOWN]:return false
	var dir:Vector2={KEY_UP:Vector2.UP,KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_DOWN:Vector2.DOWN}[code]
	var best:=INF
	var focus:=picked
	for tag in nav_nodes:
		var step:Vector2=nav_nodes[tag]-nav_nodes[picked]
		if step.dot(dir)<40.:continue
		var cost:=step.length()+absf(dir.cross(step))*2.5
		if cost<best:
			best=cost
			focus=tag
	_pin_tech(focus)
	return true

func _aurora_col(t:float) -> Color:
	var i:=fposmod(t,1.)*float(AURORA.size())
	return AURORA[floori(i)].lerp(AURORA[(floori(i)+1)%AURORA.size()],fposmod(i,1.))

func _arc_border(c:Vector2,width:float,radius:float=16.) -> void:
	var a:=PackedVector2Array()
	var cols:=PackedColorArray()
	var glow:=PackedColorArray()
	var t0:=clock*.061
	# Все цвета присутствуют в одном кадре. Смещение медленное и не мигает.
	for corner in range(4):
		var origin_corner:Vector2=c+Vector2(1.,1.).rotated(corner*PI*.5)*(width*.5-radius)
		for j in 17:
			var p:=origin_corner+Vector2.RIGHT.rotated((j/16.+corner)*PI*.5)*radius
			var tone:=_aurora_col((p-c).angle()/TAU+t0)
			a.append(p)
			cols.append(tone)
			glow.append(Color(tone,.14))
	a.append(a[0])
	cols.append(cols[0])
	glow.append(glow[0])
	draw_polyline_colors(a,glow,10.,true)
	draw_polyline_colors(a,cols,3.35,true)

func _tracks(pts:Array,tone:Color=LINE,lit:bool=false) -> void:
	var path:=PackedVector2Array(pts)
	draw_polyline(path,Color("#111110"),10.,true)
	draw_polyline(path,tone,5.,true)
	draw_polyline(path,INK,2.1,true)
	if lit: draw_polyline(path,Color(tone,.12),13.,true)

func _junction(p:Vector2,lit:bool=false) -> void:
	draw_circle(p,7.,DARK,true,-1.,true)
	draw_circle(p,5.,LIGHT if lit else DIM,false,2.,true)

func _pict(key:String,area:Rect2,solid:bool=true) -> void:
	if not drawing.has(key):
		var path:="res://ui/tech/"+key+".png"
		if ResourceLoader.exists(path): drawing[key]=load(path)
	if drawing.has(key):
		texture_fit(drawing[key],area,Color.WHITE if solid else Color("#c9c4b5df"),true)
		return
	var short_key:String={"bag":"pack","tempo":"clock","hold":"mouse","boots":"next","winch":"pin","melt":"water","power":"tools","swift":"factory"}.get(key,"other")
	if key in ["swift","robot","drill","relay","line","melt","auto","tank"]:
		tile("factory",{"swift":4,"robot":3,"drill":5,"relay":5,"line":2,"melt":0,"auto":4,"tank":1}[key],area)
	elif key in ["cargo","speed","geyser"]: tile("vehicles",{"cargo":2,"speed":1,"geyser":4}[key],area)
	elif key in ["hold","width","jump","power","steel","sonar","cutter"]: tile("tools",{"hold":5,"width":2,"jump":3,"power":4,"steel":1,"sonar":8,"cutter":9}[key],area)
	else:
		var factor:=area.size.x/32.
		draw_set_transform(area.get_center(),0.,Vector2.ONE*factor)
		icon(short_key,Vector2.ZERO,AMBER if solid else SUB)
		draw_set_transform(Vector2.ZERO)

func _station_icon(key:String,p:Vector2) -> void:
	var level:=_level(key)
	var special:=_featured(key)
	var locked:=_gate(key)
	var ready:=_can_pay(key)
	var done:=_full(key)
	var chosen:=picked==key
	var tilebox:=Rect2(p-Vector2(38.,38.),Vector2(76.,76.))
	var bounds:=Rect2(p-Vector2(94.,46.),Vector2(188.,140.))
	var over:=clickable(bounds,"tech_node",key)
	var tone:=LIGHT if level>0 else (AMBER if ready else (Color("#53514c") if locked else Color("#99968e")))
	if ready and not special: slab(tilebox.grow(5.),Color("#f2ad5416"),19)
	if chosen or over:
		var shade:=PAPER if chosen else Color("#b2aa9a")
		# Уголки выбора не подменяют ни статус покупки, ни рамку редкой цели.
		for dx in [-1,1]:
			for dy in [-1,1]:
				var c:=p+Vector2(47.*dx,47.*dy)
				draw_polyline(PackedVector2Array([c-Vector2(0,dy*12.),c,c-Vector2(dx*12.,0)]),shade,2.,true)
	var back:=Color("#554a3a") if over else (Color("#232322") if locked else PANEL)
	slab(tilebox,back,15,Color.TRANSPARENT if special else tone,2)
	if special: _arc_border(p,77.)
	if _masked(key):
		middle(p.x-34.,p.y+11.,68.,"?",33,BRASS,title)
	else:
		_pict(key,tilebox.grow(-8.),not locked or special)
	if over and not chosen:
		hint_rect=bounds
		hover_note="" if not _masked(key) else "Выберите узел, чтобы увидеть условия"
	if key in Tech.RARE and group<5:
		var r:=Rect2(p+Vector2(45.,-17.),Vector2(40.,38.))
		var h:=clickable(r,"branch",_head_for(key))
		panel(r.position.x,r.position.y,40.,38.,OVER if h else INK,8,LINE)
		icon("next",r.get_center(),BRASS)
		if h:
			hint_rect=r
			hover_note="Ветка «"+_label(key)+"»   ·   8 узлов"
	if locked or level>0 or ready:
		var center_icon:=p+Vector2(33.,-31.)
		draw_circle(center_icon,14.,DARK,true,-1.,true)
		if locked: icon("lock",center_icon,DIM)
		elif done or level>0: icon("ok",center_icon,LIGHT)
		else: icon("coin",center_icon,AMBER)
	var name_text:String="Скрытый путь" if _masked(key) else _label(key)
	middle(p.x-102.,p.y+67.,204.,name_text,18,PAPER if not locked or special else SUB,heavy)
	var cost:="Готово" if done else _show_price(key)
	if done and _limit(key)>1: cost="Ур. %d   ·   Готово"%level
	if done and key in Parts.TOGGLES and not run.enabled(key): cost="Выключено"
	if level>0 and not done: cost="Ур. %d  ·  "%level+cost
	middle(p.x-105.,p.y+90.,210.,cost,16,LIGHT if done else (AMBER if ready else SUB),heavy)

func _diagram(x:float,y:float) -> void:
	panel(x,y,862.,552.,Color("#141413"),14,Color("#4c4a43"))
	var rng:=RandomNumberGenerator.new()
	rng.seed=73981
	for i in range(242):
		var p:=Vector2(x+rng.randf_range(10.,852.),y+rng.randf_range(9.,540.))
		draw_circle(p,rng.randf_range(.6,1.6),Color("#e6d7b631"))
	var rows:Array=HUBS[group]
	var midpoint:=Vector2(x+51.,y+230.)
	var pos:Dictionary={}
	for j in rows.size():
		var a:Array=rows[j]
		for k in a.size():
			var dx:float=([150.,424.,697.] if group>=4 else [200.,443.,695.])[k] if a.size()==3 or group in [1,2] else [273.,608.][k]
			var dy:float=77.+j*155. if rows.size()==3 else 122.+j*208.
			pos[a[k]]=Vector2(x+dx,y+dy)
	if not pos.has(picked): picked=rows[0][0]
	nav_nodes=pos
	if group>=4:
		_branch_tracks(pos)
	else: _base_tracks(x,rows,midpoint,pos)
	for key in pos: _station_icon(key,pos[key])
	_legend(x,y)

func _base_tracks(x:float,rows:Array,midpoint:Vector2,pos:Dictionary) -> void:
	for row in rows:
		var prev:=midpoint
		var point:Vector2=pos[row[0]]
		var any_level:=false
		for k in row:
			if _level(k)>0: any_level=true
		var dy:float=point.y-prev.y
		var pivot:=prev+Vector2(40,0)
		var track:Array=[prev,pivot]
		if absf(dy)>.5:
			track.append(pivot+Vector2(24,signf(dy)*24.))
			track.append(Vector2(pivot.x+24.,point.y-signf(dy)*24.))
			track.append(Vector2(pivot.x+48.,point.y))
		track.append(point)
		_tracks(track,LIGHT if any_level else LINE,any_level)
		prev=point
		for m in range(1,row.size()):
			var endpoint:Vector2=pos[row[m]]
			var prev_level:bool=(_level(row[m-1])>0 or _level(row[m])>0)
			var col:=LIGHT if prev_level else LINE
			_tracks([prev,endpoint],col,prev_level)
			if prev_level: _junction(prev.lerp(endpoint,.53),true)
			prev=endpoint
	# Съезды к устройствам на смежных линиях.
	for pair in [["jump","winch"],["speed","geyser"]]:
		if not pos.has(pair[0]): continue
		var a:Vector2=pos[pair[0]]
		var b:Vector2=pos[pair[1]]
		var passed:=_level(pair[0])>0
		var out:=Vector2(x+815.,a.y)
		if pair[0]=="speed":
			# Соединение с Гейзером проходит через свободную полосу между столбцами.
			var turn:=Vector2(x+563.,a.y)
			_tracks([a,turn-Vector2(20.,0.),turn+Vector2(0.,-20.),Vector2(turn.x,b.y+20.),Vector2(turn.x+20.,b.y),b],LIGHT if passed else LINE,passed)
			_junction(turn.lerp(Vector2(turn.x,b.y),.5),passed)
			continue
		_tracks([a,out-Vector2(25.,0.),out+Vector2(0.,signf(b.y-a.y)*25.),Vector2(out.x,b.y-signf(b.y-a.y)*25.),Vector2(out.x-25.,b.y),b],LIGHT if passed else LINE,passed)
		_junction(out.lerp(Vector2(out.x,b.y),.5),passed)
	var passed:bool=1 in run.d.tools or group==3
	draw_circle(midpoint,30.,DARK,true,-1.,true)
	draw_circle(midpoint,27.,LIGHT if passed else LINE,false,3.,true)
	icon("train",midpoint,LIGHT if passed else DIM)
	_junction(midpoint+Vector2(40.,0.),passed)
	
func _legend(x:float,y:float) -> void:
	rule(x+21.,y+491.,820.,Color("#433e36"))
	var legend:=[["Есть",LIGHT],["Можно купить",AMBER],["Копим",SILVER],["Закрыто",DIM]]
	var tx:=x+24.
	for item in legend:
		var c:=Vector2(tx+11.,y+521.)
		if item[0]=="Закрыто": icon("lock",c,DIM)
		elif item[0]=="Есть": icon("ok",c,LIGHT)
		else: draw_circle(c,6.,item[1],true,-1.,true)
		txt(tx+31.,y+527.,item[0],15,SUB,heavy)
		tx+=length(item[0],15,heavy)+61.
	_arc_border(Vector2(x+652.,y+521.),20.,6.)
	txt(x+674.,y+527.,"Особый проект",15,SILVER,heavy)

func _branch_tracks(pos:Dictionary) -> void:
	# Ответвления показывают настоящие требования. Уход в соседний раздел
	# отмечаем у края, а в карточке есть прямая ссылка на недостающий узел.
	var starts:=[]
	var links:=[]
	for key in pos:
		var dep:=_deps(key)
		var seen:=false
		for source in dep:
			if not pos.has(source):continue
			seen=true
			var hot:bool=_level(source)>=dep[source]
			links.append([source,key,hot])
		if not seen: starts.append(key)
	for key in starts:
		var p:Vector2=pos[key]
		var ready:=_level(key)>0
		var point:=p-Vector2(103.,0.)
		_tracks([point,p],LIGHT if ready else LINE,ready)
		draw_circle(point,13.,DARK,true,-1.,true)
		draw_circle(point,11.,LIGHT if ready else LINE,false,2.,true)
		draw_circle(point,4.,LIGHT if ready else SUB,true,-1.,true)
	for lit in [false,true]:
		for pair in links:
			if pair[2]!=lit:continue
			var src:Vector2=pos[pair[0]]
			var dest:Vector2=pos[pair[1]]
			var path:=[src]
			var dot:Vector2
			var rev:float=signf(dest.y-src.y)
			var dx:float=signf(dest.x-src.x)
			if absf(src.x-dest.x)<.01:
				var col:float=1. if src.x-bx>=390. else -1.
				var a:=src+Vector2(110.*col,0.)
				var b:=Vector2(a.x,dest.y)
				path.append_array([a-Vector2(col*18.,0.),a+Vector2(0.,rev*18.),b-Vector2(0.,rev*18.),b-Vector2(col*18.,0.)])
				dot=a.lerp(b,.55)
			elif absf(src.y-dest.y)<.01 and absf(dest.x-src.x)<310.:
				dot=src.lerp(dest,.48)
			else:
				var a:=src+Vector2(dx*136.,0.)
				var b:=Vector2(a.x,dest.y)
				if absf(dest.x-src.x)>310.:
					# Дальний съезд идёт между подписями и следующим рядом.
					var z:=src.y-58.
					if dest.y>src.y: z=src.y+102.
					var d:=dest-Vector2(dx*137.,0.)
					var side:=signf(z-src.y)
					var to_next:=signf(dest.y-z)
					path.append_array([a-Vector2(dx*17.,0.),a+Vector2(0.,side*17.),Vector2(a.x,z-side*17.),Vector2(a.x+dx*17.,z),
						Vector2(d.x-dx*17.,z),Vector2(d.x,z+to_next*17.),d-Vector2(0.,to_next*17.),d+Vector2(dx*17.,0.)])
					dot=Vector2((a.x+d.x)*.5,z)
				else:
					path.append_array([a-Vector2(dx*17.,0.),a+Vector2(0.,rev*17.),b-Vector2(0.,rev*17.),b+Vector2(dx*17.,0.)])
					dot=a.lerp(b,.5)
			path.append(dest)
			_tracks(path,LIGHT if lit else LINE,lit)
			_junction(dot,lit)

func _show_upgrade_value(key:String,delta:int=0) -> String:
	if key in Parts.DB:
		var code:String=Parts.DB[key][5]
		if code=="":return "Включено" if _level(key)+delta>0 else "Нет"
		var amount:float=run.amount(key,delta)
		if key=="line_hub":return str(int(amount))+(" выход" if amount==1 else " выхода")
		return decimal(amount)+(code if code=="×" else " "+code)
	if key in ["hold","auto"]: return "Включено" if _level(key)+delta>0 else "Нет"
	var unit_code:String=C.UPGRADES[key][4]
	var val:float=run.value(key,delta)
	return decimal(val)+(unit_code if unit_code=="×" else " "+unit_code)

func _paths_to(key:String,x:float,y:float) -> void:
	var deps:=_deps(key)
	var w:=360.
	if deps.is_empty() and not 1 in run.d.tools and key not in EXTRAS:
		btn(x,y,w,42.,"Сначала нужен скребок","inspect",1,"",16)
		return
	for dep in deps:
		var n:int=deps[dep]
		var ok:bool=_level(dep)>=n
		var r:=Rect2(x,y,w,36.)
		var h:=clickable(r,"tech_node",dep)
		if h:slab(r,OVER,7)
		icon("ok" if ok else "lock",r.position+Vector2(13.,18.),LIGHT if ok else DIM)
		var extra:String=("  ·  ур. %d"%n) if _limit(dep)>1 else ""
		txt(x+34.,y+24.,_node_name(dep)+extra,16,LIGHT if ok else SILVER,heavy,w-62.)
		icon("next",r.position+Vector2(w-17.,18.),BRASS if h else DIM)
		y+=37.

func _tech_info(x:float,y:float) -> void:
	var key:=picked
	var rare:=key in Tech.RARE
	var crystal:=key in EXTRAS
	var part:=key in Parts.DB
	var masked:=_masked(key)
	var achieved:=_full(key)
	var ready:=_can_pay(key)
	var locked:=_gate(key)
	var level:=_level(key)
	var limit:=_limit(key)
	var price:=_short_price(key)
	panel(x,y,406.,552.,PANEL,14)
	x+=24.
	var w:=358.
	var heading:="ОСОБЫЙ ПРОЕКТ" if _featured(key) else ("МОДИФИКАЦИЯ" if crystal else "УЛУЧШЕНИЕ")
	if masked:heading="СЕКРЕТНАЯ ВЕТКА"
	txt(x,y+36.,heading,14,BRASS,heavy,214.)
	if _featured(key):hatch(x+1.,y+52.,8,BRASS,4.,12.)
	else:
		for q in limit: panel(x+q*29.,y+52.,23.,7.,BRASS if q<level else LINE,3)
	var lv_text:="Уровень %d из %d"%[level,limit]
	if limit==1:lv_text="Установлено" if level else ("Закрыто" if locked else "Доступно")
	if rare:lv_text="Проект собран" if level else ("Нужны детали" if locked else "Доступен")
	txt(x,y+93.,lv_text,17,LIGHT if level>0 else SILVER,heavy)
	if masked:
		draw_circle(Vector2(x+288.,y+54.),41.,DARK,true,-1.,true)
		middle(x+242.,y+68.,92.,"?",35,BRASS,title)
	else:_pict(key,Rect2(x+220.,y+5.,132.,108.))
	txt(x,y+141.,"Скрытый путь" if masked else _node_name(key),22,PAPER,title,w)
	var words:String=Tech.RARE[key][3] if rare else (EXTRAS[key][2] if crystal else (Parts.DB[key][6] if part else Tech.TIPS[key]))
	if masked:words="Соберите любой из указанных ниже узлов до нужного уровня. Откроется чертёж следующего устройства."
	lines(x,y+173.,words,w,16,SILVER,21.)
	rule(x,y+256.,w,LINE)
	if rare:
		_paths_to(key,x,y+268.)
		var idx:=_head_for(key)
		var section:=_count(idx)
		if group==idx:
			btn(x,y+355.,w,43.,"К основному проекту","group_back",key,"",16)
		else:
			btn(x,y+355.,w,43.,"Ветка «%s»     %d / %d    →"%[_label(key),section.x,section.y],"branch",idx,"focus" if achieved else "",16)
	elif crystal:
		icon("crystal",Vector2(x+12.,y+294.),BRASS)
		txt(x+37.,y+300.,"%d крист."%run.d.crystals,18,PAPER,heavy)
		lines(x,y+338.,"Кристаллы выдают за находки в вагонах, расчистку, маяки и работу на полигоне.",w,17,SUB,24.)
	else:
		if not part:
			txt(x,y+290.,C.UPGRADES[key][1],17,SUB,heavy,w)
		var sy:=y+(296. if part else 339.)
		txt(x,sy,_show_upgrade_value(key),21,SILVER,heavy,145.)
		if not achieved:
			icon("arrow",Vector2(x+168.,sy-8.),DIM)
			right(x+180.,sy,178.,_show_upgrade_value(key,1),22,BRASS,heavy)
		elif key in Parts.TOGGLES:
			right(x+162.,sy,196.,"Работает" if run.enabled(key) else "Выключено",16,LIGHT if run.enabled(key) else AMBER,heavy)
		if part:_paths_to(key,x,y+319.)
		elif locked:btn(x,y+360.,w,40.,"Нужен скребок","inspect",1,"",16)
		else:
			txt(x,y+391.,"Следующая ступень" if not achieved else "Все ступени собраны",16,SUB)
	rule(x,y+418.,w,Color("#514d45"))
	if achieved:
		icon("ok",Vector2(x+12.,y+450.),LIGHT)
		txt(x+34.,y+456.,"Установлено" if limit==1 else "Максимальный уровень",17,LIGHT,heavy)
		if key=="swift":
			btn(x,y+477.,167.,51.,"Пауза" if run.d.swift.active else "Запустить","swift_toggle",null,"",17)
			btn(x+179.,y+477.,179.,51.,"Настроить","drone_menu",null,"focus",17)
		elif key=="relay":btn(x,y+477.,w,51.,"Выбрать робота","tab","network","focus")
		elif key=="winch":btn(x,y+477.,w,51.,prefs.label("winch")+"   Зацепиться за лёд","back",null,"focus")
		elif key=="geyser":btn(x,y+477.,w,51.,"Открыть гараж","tab","vehicles","focus")
		elif key=="pilot":btn(x,y+477.,w,51.,"Выбрать маршрут" if run.d.riding>=0 else "Открыть гараж","tab","map" if run.d.riding>=0 else "vehicles","focus")
		elif key=="dispatch":btn(x,y+477.,w,51.,"Пункт управления","dispatch",null,"focus")
		elif key in Parts.TOGGLES:btn(x,y+477.,w,51.,"Приостановить" if run.enabled(key) else "Включить модуль","switch_part",key,"" if run.enabled(key) else "focus")
		elif group==5:btn(x,y+477.,w,51.,"Настроить звено","drone_menu",null,"focus")
		else:btn(x,y+477.,w,51.,"Уже куплено","",null,"muted")
		return
	txt(x,y+457.,_show_price(key),22,BRASS if crystal else AMBER,title,179.)
	var detail:="Можно купить" if ready else "Нужно "+(str(price-run.d.crystals)+" крист." if crystal else "ещё "+C.money(ceilf(price-run.d.money)))
	if locked:detail="Нужен скребок" if 1 not in run.d.tools else "Нужны узлы"
	right(x+182.,y+455.,176.,detail,16,LIGHT if ready else SUB,heavy)
	var verb:="Собрать" if rare else ("Установить" if crystal else "Улучшить")
	if not ready:verb="Проект закрыт" if locked else ("Мало кристаллов" if crystal else "Недостаточно средств")
	var save_width:=0. if masked else 119.
	if not masked:_wish_button(x+w-109.,y+477.,109.,51.,"upgrades",key)
	btn(x,y+477.,w-save_width,51.,verb,"buy_kit" if rare or crystal else ("invest" if part else "level"),key,"amber" if ready else "muted",17)

func _improve() -> void:
	var x:=lx+14.
	var y:=ly+145.
	var tx:=x
	if run.enabled("swift") and group!=SWIFT_PAGE:
		btn(lx+844.,ly+87.,213.,42.,"Лётное звено","drone_menu",null,"selected" if group==5 else "",16)
	if run.enabled("dispatch") and group!=CONTROL_PAGE:
		btn(lx+1071.,ly+87.,232.,42.,"Диспетчерская","dispatch",null,"selected" if group==10 else "",16)
	if not run.enabled("dispatch") and not run.enabled("swift"):
		right(lx+630.,ly+114.,668.,"Стрелки   ·   Выбор       Ввод   ·   Покупка       Home   ·   Вся схема",16,SUB,heavy)
	for i in [0,4,1,2,3]:
		var label:String=GROUP_LABEL[i]
		var w:=length(label,17,heavy)+33.
		var r:=Rect2(tx,y,w,43.)
		var h:=clickable(r,"group",i)
		var active:bool=group==i
		if h:slab(r,OVER,7)
		middle(tx+4.,y+27.,w-8.,label,17,PAPER if active or h else SUB,heavy)
		if active:panel(tx+12.,y+41.,w-24.,3.,AMBER,1)
		tx+=w+2.
	tx+=14.
	for i in Parts.BRANCH.size():
		var id:String=Parts.BRANCH[i]
		var r:=Rect2(tx,y-1.,51.,45.)
		var active:=group==i+5 or (group==SWIFT_PAGE and i==0) or (group==CONTROL_PAGE and i==5)
		var over:=clickable(r,"branch",i+5)
		slab(r,OVER if over or active else DARK,9,AMBER if active else (BRASS if run.enabled(id) else LINE),2 if active else 1)
		_pict(id,r.grow(-6.),true)
		if over:
			hint_rect=r
			hover_note="Ветка «"+_label(id)+"»   ·   8 узлов"
		tx+=59.
	var end_x:=lx+1305.
	var count:=C.UPGRADES.size()+Parts.DB.size()+Tech.RARE.size()+EXTRAS.size()
	btn(end_x-224.,y,224.,43.,"Вся схема   ·   %d узлов"%count,"branch",INDEX_PAGE,"selected" if group==INDEX_PAGE else "",17)
	if group==INDEX_PAGE: _overview(x,y+61.)
	elif group==SWIFT_PAGE: _drone_office(x,y+61.)
	elif group==CONTROL_PAGE: _dispatch_office(x,y+61.)
	else:
		_diagram(x,y+61.)
		_tech_info(x+882.,y+61.)

func _overview(x:float,y:float) -> void:
	var all:=Vector2i.ZERO
	for n in range(11):
		var k:int=GROUP_ORDER[n]
		var total:=_count(k)
		all+=total
		var c:=Rect2(x+(n%4)*325.,y+floorf(n/4.)*187.,315.,177.)
		var h:=clickable(c,"branch",k)
		slab(c,OVER if h else INK,11,AMBER if h else LINE)
		var xx:float=c.position.x
		var yy:float=c.position.y
		var set_on:=total.x>0
		txt(xx+16.,yy+28.,GROUP_LABEL[k],17,PAPER,heavy,199.)
		right(xx+218.,yy+28.,79.,"%d / %d"%[total.x,total.y],15,BRASS if set_on else DIM,heavy)
		bar(xx+16.,yy+40.,282.,float(total.x)/total.y,LIGHT,3.)
		var rows:Array=HUBS[k]
		for a in rows.size():
			var row:Array=rows[a]
			var z:=yy+(69.+a*40. if rows.size()==3 else 82.+a*53.)
			var u:=xx+28.
			var first:=Vector2(u,z)
			var tone:=LIGHT if _level(row[0])>0 else LINE
			draw_line(Vector2(xx+29.,yy+110.),first,tone,2.,true)
			for j in row.size():
				var id:String=row[j]
				var p:=Vector2(xx+75.+j*(96. if row.size()==3 else 180.),z)
				var active:=_level(id)>0
				draw_line(first,p,LIGHT if active else LINE,1.8,true)
				first=p
			for j in row.size():
				var id:String=row[j]
				var p:=Vector2(xx+75.+j*(96. if row.size()==3 else 180.),z)
				var active:=_level(id)>0
				var box:=Rect2(p-Vector2(16.5,16.5),Vector2(33.,33.))
				var hover:=clickable(box.grow(3.),"overview_node",[k,id])
				var shade:=LIGHT if active else (AMBER if _can_pay(id) else (DIM if not _gate(id) else LINE))
				slab(box,PANEL if not hover else Color("#5c564d"),8,PAPER if hover else shade,2)
				if _masked(id):middle(p.x-15.,p.y+6.,30.,"?",18,BRASS,title)
				else:_pict(id,box.grow(-4.),active or not _gate(id) or _featured(id))
				if _featured(id):_arc_border(p,34.,8.)
				if hover:
					hint_rect=box
					hover_note=("Секретный узел" if _masked(id) else _node_name(id))+"    ·    "+("Готово" if _full(id) else _show_price(id))
	var ox:=x+975.
	var oy:=y+374.
	panel(ox,oy,315.,177.,PANEL,12)
	txt(ox+20.,oy+38.,"Уровней   %d / %d"%[all.x,all.y],18,BRASS,title,276.)
	bar(ox+20.,oy+55.,275.,float(all.x)/all.y,LIGHT)
	lines(ox+20.,oy+92.,"Выберите раздел или отдельный узел. Рамка сияния отмечает особые возможности.",275.,16,SILVER,22.)

func _drone_office(x:float,y:float) -> void:
	var leader:Dictionary=run.d.swift
	var team=game.logistics.swarm
	var units:Array=team.units()
	var stats:={"ready":"На позиции","return":"Летит обратно","to_station":"Доставляет","blocked":"Ждёт приёмник"}
	panel(x,y,737.,552.,INK,12)
	txt(x+25.,y+44.,"Лётное звено",23,PAPER,title)
	right(x+397.,y+42.,315.,"%d из %d готовы к вылету" % [team.available(),units.size()],17,LIGHT if leader.active else SUB,heavy)
	for k in range(3):
		var top:=y+68.+k*129.
		panel(x+22.,top,693.,116.,PANEL if k<units.size() else DARK,9)
		_pict("swift",Rect2(x+34.,top+10.,117.,96.),k<units.size())
		txt(x+162.,top+39.,"Стриж   0%d"%(k+1),18,PAPER if k<units.size() else SUB,heavy)
		if k<units.size():
			var a:Dictionary=units[k]
			var kg:=S.weight(a.stock)
			txt(x+162.,top+73.,stats.get(a.phase,"На стоянке") if leader.active or kg>0. else "На паузе",17,BRASS)
			txt(x+377.,top+39.,C.mass(kg)+"    /    "+C.mass(team.capacity()),16,PAPER,heavy,306.)
			bar(x+377.,top+51.,308.,kg/team.capacity(),BRASS)
			var trips:int=a.trips
			var total:float=a.total
			if k==0:
				for helper in leader.get("wing",[]):
					trips-=helper.trips
					total-=helper.total
			var dest:String="Рейсов %d   ·   %s"%[trips,C.mass(total)]
			if kg>0. and a.delivery!=-1:dest="К машине" if a.delivery<0 else "На станцию № %d"%a.delivery
			txt(x+377.,top+90.,dest,16,SILVER)
		else:
			txt(x+162.,top+75.,"Нужен уровень %d"%k,16,DIM)
			btn(x+476.,top+35.,209.,46.,"Открыть чертёж","tech_node","swift_extra","",16)
	btn(x+22.,y+474.,334.,53.,"Приостановить" if leader.active else "Возобновить","swift_toggle",null,"" if leader.active else "focus")
	btn(x+370.,y+474.,345.,53.,"Улучшить звено","branch",5,"focus")
	x+=755.
	panel(x,y,535.,552.,PANEL,12)
	x+=24.
	txt(x,y+43.,"Задание на вылет",22,PAPER,title)
	txt(x,y+85.,"Радиус %d м   ·   Скорость %.1f м/с"%[team.range_m(),(12.5+run.d.levels.robot*3.25)*run.amount("swift_speed")],17,BRASS,heavy)
	rule(x,y+110.,487.,LINE)
	txt(x,y+145.,"При заполнении рюкзака",17,PAPER,heavy)
	for k in range(3):
		var val:float=[.5,.7,1.][k]
		var open:bool=run.enabled("swift_early")
		var current:float=leader.get("threshold",.7) if open else 1.
		btn(x+166.*k,y+160.,154.,47.,"%d %%"%roundi(val*100.),"threshold" if open else "tech_node",val if open else "swift_early","selected" if is_equal_approx(current,val) else ("" if open else "muted"))
	for k in range(2):
		var key:String=["swift_grab","swift_dock"][k]
		var opt:String=["vehicle","mobile"][k]
		var enabled:bool=run.enabled(key)
		var on:bool=enabled and leader.get(opt,true)
		var top:=y+242.+k*69.
		txt(x,top+29.,["Забирать из кузова","Доставка в машины"][k],17,SILVER,heavy)
		btn(x+304.,top,182.,44.,("Включено" if on else "Выключено") if enabled else "К чертежу","swift_setting" if enabled else "tech_node",opt if enabled else key,"selected" if on else "",16)
	rule(x,y+391.,487.,LINE)
	txt(x,y+429.,"Пункт назначения",16,SUB)
	right(x+182.,y+430.,304.,"Автовыбор" if leader.chosen==-1 else "Станция № %d"%leader.chosen,18,PAPER,heavy)
	btn(x,y+474.,487.,53.,"Выбрать приёмник","tab","network","focus")

func _dispatch_office(x:float,y:float) -> void:
	panel(x,y,533.,552.,PANEL,12)
	txt(x+23.,y+44.,"Диспетчерская",22,PAPER,title)
	var kg:=0.
	var blocked:=0
	for s in run.d.stations:
		kg+=S.weight(s.stock)
		if s.active and (s.phase=="blocked" or (s.kind<2 and run.room(s)<.001)):blocked+=1
	right(x+253.,y+43.,253.,C.mass(kg)+"    ·    Ждут %d"%blocked,16,AMBER if blocked else BRASS,heavy)
	for k in range(6):
		var n:=0
		var m:=0
		for s in run.d.stations:
			if s.kind!=k:continue
			n+=1
			if s.active:m+=1
		var yy:=y+79.+k*62.
		txt(x+23.,yy+27.,SHORTS.factory[k],17,PAPER,heavy)
		right(x+204.,yy+27.,77.,"%d / %d"%[m,n],16,BRASS)
		btn(x+303.,yy,100.,43.,"Пуск","batch",[k,true],"" if m<n else "muted",16)
		btn(x+411.,yy,100.,43.,"Стоп","batch",[k,false],"" if m>0 else "muted",16)
	btn(x+23.,y+477.,487.,51.,"Управлять по отдельности","tab","network","focus")
	x+=551.
	panel(x,y,739.,552.,INK,12)
	txt(x+25.,y+44.,"Прокладка конвейера",22,PAPER,title)
	if not run.enabled("line_remote"):
		lines(x+25.,y+124.,"Соберите модуль дистанционной прокладки. Вы сможете соединять контейнеры с приёмниками из любой точки маршрута.",535.,19,SILVER,28.)
		btn(x+25.,y+245.,310.,48.,"Открыть чертёж","tech_node","line_remote","focus")
		return
	var entries:=[]
	for s in run.d.stations:
		if (s.kind==1 or (link_from>=0 and s.kind==0)) and s.id!=link_from: entries.append(s)
	txt(x+25.,y+87.,"Выберите источник" if link_from<0 else "Из № %d    →    Выберите приёмник"%link_from,17,BRASS,heavy)
	right(x+536.,y+87.,178.,C.money(C.BUILD[2][1]),18,AMBER,heavy)
	if entries.is_empty():txt(x+25.,y+148.,"Сначала постройте контейнер и приёмник",17,SUB)
	network_page=clampi(network_page,0,maxi(0,entries.size()-6))
	for i in range(network_page,mini(network_page+6,entries.size())):
		var s:Dictionary=entries[i]
		var yy:=y+110.+(i-network_page)*57.
		var desc:String="№ %d    %s    ·    вагон %03d    ·    %s"%[s.id,SHORTS.factory[s.kind],C.index_at(s.pos.z)+1,C.mass(S.weight(s.stock))]
		btn(x+25.,yy,689.,48.,desc,"remote_link",s.id,"",16)
	btn(x+25.,y+477.,274.,51.,"Сменить источник" if link_from>=0 else "К развитию сети","remote_link",-1,"")
	btn(x+390.,y+477.,153.,51.,"Назад","line_page",network_page-6,"" if network_page>0 else "muted",16)
	btn(x+556.,y+477.,158.,51.,"Вперёд","line_page",network_page+6,"" if entries.size()>network_page+6 else "muted",16)
