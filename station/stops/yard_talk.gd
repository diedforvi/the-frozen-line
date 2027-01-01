extends RefCounted
## Короткие разговоры на ходу. Игрок может пройти мимо, подойти ближе
## или перебить собеседников. Дочитанная реплика даёт тему для беседы.
## У поручений, помощи и наград свой учёт.
const H=preload("res://core/halts.gd")
const CONTINUING:={2:[1],4:[1],5:[0],6:[2]}
const EXCHANGES:=[
	[
		[["lida","По одной варежке на руку. А вторая пара где?"],
		 ["stoker","Не тронь, они над печкой сами стоят."]]],
	[
		[["cook","Коль, ты хоть шапку от опилок отряхни."],["sawyer","Да я уже. Это с бороды."]],
		[["stacker1","До сучка. Дальше не доедет."],["stacker2","Да ты ногу-то убери."]]],
	[
		[["boy","Бабушка! Он наш повёз!"],["granny","Гражданин, у вашего там бантик?"],
		 ["porter","У меня их уже два с бантиками."]],
		[["vendor","Пять букв, поезда пропускает."],["cleaner","Я. Как раз сегодня один пропустил."]]],
	[
		[["welder","Гриш! Кабель сматываю. Ты там точно всё видишь?"]],
		[["trolley","Вот тебе и дрезина. Только и проку, что руки погреть."]]],
	[
		[["foreman","Здесь у меня белая стояла."],["crane","Белая у тебя в рукаве. Покажи руку."]],
		[["miner1","Этот уже мыл? Подай другой."],["miner2","Свою ногу сначала найди."]]],
	[
		[["radio","Левее! Есть. Замри."],["tech","Я-то замер. С ветром сам договорись."]],
		[["observer","Семь, восемь, де…"],["chef","Хоть налить успею?"],["observer","Раз, два…"]]],
	[
		[["rescue1","До синей метки осталось сколько?"],["rescue2","Варежка. Ещё полварежки… Всё!"]],
		[["seamstress","Руку дай. Согни. Видишь, резинка жмёт."]],
		[["driver","Пока нижнюю дочистил, верхней опять не видать."]]],
	[
		[["helper","Вон у пристани видишь мужика в красной шапке?"],
		 ["dock1","Вижу."],["helper","Это моя шапка."]],
		[["dock2","Тяни ровно, а то опять всё в воду."],["dock1","Да у меня тут пол-озера в рукавах."]]]]
const SECOND:=[
	[["lida","Лови!"],["stoker","Погоди, я только налил…"]],
	[["cook","Всем хватило? Егор, тебя из-за стола не видно."],["sawyer","Вон его ложка."]],
	[["boy","Бабушка, давай теперь мы его повезём."],["porter","Меня или чемодан?"]],
	[["trolley","Ну, раз проезд свободен, пора. А ведь только согрелся."]],
	[["foreman","И как она туда попала?"],["crane","Так ты её кружкой и подвинул."]],
	[["observer","Девять, десять!"],["chef","Ну как?"],["observer","Горячий!"]],
	[["rescue2","Ловко ты резинку пришила."],["seamstress","А где вторая рукавица?"]],
	[["boatman","Да верну я тебе шапку!"],["helper","Я вообще-то про лодку спрашивал."]]]
var heard:={}
var lines:=[]
var index:=-1
var delay:=.0
var candidate:=-1
var linger:=.0
var wait:=.0

func current()->Array:
	return lines[index] if index>=0 else []

func bookmark(zone:int)->Dictionary:
	if index<0 or candidate<0:return {}
	return {"zone":zone,"scene":candidate,"row":index,"left":delay,"heard":heard.keys()}

func resume(note:Dictionary,stop,player)->void:
	if not note.get("zone") is int or note.zone!=stop.zone or not stop.here(player.position):return
	if not note.get("scene") is int or not note.get("row") is int or not note.get("left") is float:return
	var menu:Array=EXCHANGES[stop.zone]
	var k:int=note.scene
	if k!=10 and (k<0 or k>=menu.size()):return
	var group:Array=SECOND[stop.zone] if k==10 else menu[k]
	if note.row<0 or note.row>=group.size() or not is_finite(note.left):return
	for row in group:
		if not stop.residents.has(row[0]):return
	var actor=stop.residents[group[note.row][0]].person
	if actor.global_position.distance_squared_to(player.position)>100.:return
	if note.get("heard") is Array and note.heard.size()<=menu.size()+1:
		for i in note.heard:
			if i is int and (i==10 or (i>=0 and i<menu.size())):heard[i]=true
	lines=group
	candidate=k
	heard[k]=true
	index=note.row
	# Даём время вновь найти строку взглядом, даже если оставался один кадр.
	delay=clampf(note.left,1.35,maxf(2.4,.85+lines[index][1].length()*.063))

func silence(finished:=false)->void:
	if index>=0:
		wait=6.
		# После перерыва можно услышать разговор целиком, если
		# задержаться у тех же людей. До конца прочитанный не зацикливаем.
		if not finished:heard.erase(candidate)
	index=-1
	lines=[]
	candidate=-1
	linger=.0
	delay=.0

func _visible(group:Array,stop,player)->bool:
	var eye:Vector3=player.camera.global_position
	for row in group:
		if not stop.residents.has(row[0]):continue
		var head:Vector3=stop.residents[row[0]].person.head.global_position
		var direction:=head-eye
		if direction.length_squared()>33.64 or direction.normalized().dot(-player.camera.global_basis.z)<.77:continue
		var query:=PhysicsRayQueryParameters3D.create(eye,head,1)
		if player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():return true
	return false

func tick(game,stop,dt:float)->void:
	var player=game.player
	var d:Dictionary=game.run.d
	# Н и «Подсказки» управляют помощью в пути. Разговоры остаются
	# доступны и без неё, в том числе при нулевой громкости эффектов.
	if d.riding>=0 or not stop.here(player.position) or game.placement>=0 or H.quiet(d) or player.hit_time>.0 or not game.chapter.channel.caption.is_empty():
		if index>=0 or candidate>=0:silence()
		return
	var target=player.cross.get("collider")
	if is_instance_valid(target) and target.get_meta("point","") in H.DEVICES[stop.zone]:
		silence()
		return
	if index>=0:
		var actor=stop.residents[lines[index][0]].person
		if actor.global_position.distance_squared_to(player.position)>100.:
			silence()
			return
		delay-=dt
		if delay<=.0:
			var who:String=lines[index][0]
			if who not in H.CONTACTS[stop.zone]:
				if not stop.state.has("overheard"):stop.state.overheard={}
				stop.state.overheard[who]=true
			if index+1>=lines.size():silence(true)
			else:
				index+=1
				delay=maxf(2.4,.85+lines[index][1].length()*.063)
		return
	if wait>.0:
		wait-=dt
		return
	var later:bool=stop.state.returned if stop.zone in [1,2] else stop.state.done
	if stop.zone==4:later=bool(stop.state.lights&4)
	var menu:Array=EXCHANGES[stop.zone]
	# Коротко задержать взгляд. Вдали и при движении не бросаем лучи.
	if player.speed>3.1:
		candidate=-1
		linger=.0
		return
	var found:=-1
	if later and not heard.has(10) and _visible(SECOND[stop.zone],stop,player):found=10
	for i in menu.size():
		if found>=0:break
		if heard.has(i):continue
		# Спор у кассы и работа у крана не прекращаются от того,
		# что игрок помог соседней группе. Заменяем только её реплики.
		if later and i not in CONTINUING.get(stop.zone,[]):continue
		if _visible(menu[i],stop,player):
			found=i
			break
	if found<0 or found!=candidate:
		candidate=found
		linger=.0
		wait=.15
		return
	linger+=dt
	if linger<.34:return
	heard[found]=true
	lines=SECOND[stop.zone] if found==10 else menu[found]
	index=0
	delay=maxf(2.4,.85+lines[0][1].length()*.063)
