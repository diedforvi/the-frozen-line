extends "res://station/notebook.gd"
## Жители замечают предмет, затем проделанную работу. Реплики не выдают
## подписанное отправление, питание, проверку или инструмент сами по себе.

func _line_question(id:String)->Array:
	var line:Dictionary=run.d.chapter.line
	if preload("res://core/halts.gd").quiet(run.d):return []
	if id=="vera":
		# Вера получает ответ только при первом повороте ключа. Игрок
		# может сделать это и до встречи у кассы.
		if line.doors:return ["Заполнили графу ответа?","Да. Пока точилку нашла, оба ящика выдвинула. Села записать время, а написала «Слышу». Так и оставила."]
		if line.done>=6:return ["Вы сразу узнали этот звук?","Я с этой ложкой за стеной столько смен отсидела. Чай стынет, а она всё звенит и звенит."]
		if line.done>=1 or line.call_done:return ["Вам Соня с Ольховой ответила?","Нет. Я теперь после «приём» даже карандаш со стола убираю. Он катается, мешает слушать."]
		if run.d.halts.get(0,{}).get("done",false):return ["Как Лида, успевает?","Раньше по лестнице к нам наверх по два раза бегала. Теперь стоит у жёлоба и кричит. Мы в зале тоже каждый раз оборачиваемся."]
	elif id=="timur":
		if line.done>=3:return ["А старые номера ещё видно?","Конечно. Обвожу мелом сбоку. Старые под рукой нужны, а то мне теперь любую деталь два раза искать."]
		if line.done>=2:return ["Гриша вернул ключ на место?","Всё вытер насухо и тряпкой накрыл. Поднял я уголок, ещё раз стукнул. Хорошо идёт, легко."]
		if run.d.halts.get(1,{}).get("done",false):return ["Знаешь столяра с Сосновой?","Егор-то? Мне тиски к верстаку крепил. Пока по уровню не встало, весь цех без обеда сидел."]
	return []

func _talk(id:String,again:bool,back:bool=false)->void:
	var rows:=[]
	var text:=""
	var case:Dictionary=run.d.get("chapter",{})
	var together:bool=case.get("dialled",false)
	var news:=_line_question(id)
	if id=="vera":
		var answered:bool=case.line.doors
		var hello:="" if back else ("С возвращением. " if again else "Я Вера, дежурная. ")
		if not again and together:hello="Илья, вы как раз вовремя. "
		if fixed():
			if state.patrol==3.:text="Постойте здесь секунду. Из зала казалось, что крыло дрожит. А это у меня стекло дребезжит."
			elif run.d.personal.fox in ["sold","traded"]:text="Теперь стоит зажечь лампу, и на стекле у меня сразу две лисы."
			elif state.signed:text="За всю смену одна запись о приёме. И вот, наконец, сигнал за окном. Уже есть что передать."
			else:text="Огонь виден до поворота. Всё думаю, как он выглядит с той стороны."
			rows.append(["Сохранились старые вызовы?" if answered else "Как прошёл вызов?","air"])
			rows.append(["Мастерская уже открыта?","tools"])
		elif state.grid:
			if state.coil:
				text="Тимур вскинул руки, я уж испугалась. Оказывается, привод собран. Хотите увидеть, как у нас проверяли крыло?"
				rows.append(["Я к семафору. Вы со мной?","test"])
			elif state.part:
				text="Осторожнее с обмоткой. У Тимура на верстаке как раз разобрано реле."
				rows.append(["Он во дворе?","parts"])
			else:
				text="Смотрите, почерк в журнале выровнялся. Раньше я к стеклу подходила, чтобы разобрать собственные цифры."
				rows.append(["А почему сигнала всё ещё нет?","parts"])
		elif lit():
			if case.get("answer",false):
				text="Теперь я у аппарата дежурю. Тут бы тоже зажечь свет. Видите рубильник слева от стойки?"
			elif case.get("panel",false):
				text="Ушли из почтового, а мне всё слышно, как Тимур по плафону бьёт. Тут бы тоже зажечь свет. Видите рубильник слева от стойки?"
			else:
				text="В почтовом свет! Я уж решила, отсюда вижу своё отражение. Слева от стойки есть рубильник. Попробуем?"
			rows.append(["Я возьмусь за рубильник.","power"])
		else:
			if together:
				hello=""
				text="Ленту положила между страницами. Вот где нам пригодится свет. Летом от почтового весь вокзал горел." if case.ribbon else "Край ленты видите? Я подхвачу. Вот бы ещё зажечь в почтовом свет. Летом от него весь вокзал горел."
			else:
				text="Видите провод от почтового? Летом от него весь зал горел. Только как теперь добраться до щитка?"
			rows.append(["Попробую пробраться в вагон.","power"])
		if not state.signed and state.grid:
			rows.append(["В журнале есть моя отправка?" if shipped() else "А этот штамп для чего?","mail"])
		if not fixed():
			var air:="Кого вы вызываете по вечерам?" if state.noted.has("log") else "До соседей далеко?"
			rows.append(["Сохранились старые вызовы?" if answered else air,"air"])
		if not news.is_empty():rows.append([news[0],"return_question"])
		_offers(id,rows)
		rows.append(["До встречи." if fixed() or again else "Пока осмотрюсь.","leave"])
		_speak(0,hello+text,rows)
		return
	var hello:="" if back else ("Заходи. " if again else ("Лопатка-то цела? " if together else "Я Тимур. "))
	if fixed():
		if state.jig==1:text="Вижу, широкая пригодилась. По кромке у ступеней ей хорошо идти."
		elif state.jig==2:text="Глубокую в бок не веди. Смотри, как она в толщу идёт."
		else:text="Слышишь? Наконец-то можно работать. Ставь инструмент на верстак. За правку с тебя ничего."
		rows.append(["Что посоветуешь для льда?","tools"])
	elif state.coil:
		if state.grid:
			text="Крыло держится. Осталось проверить ключ. Вера ответит из зала."
			rows.append(["Как понять, что всё в порядке?","test"])
		else:
			text="Обмотка сидит плотно. Вот бы увидеть, как крыло пойдёт вверх. У Веры всё ещё темно."
			rows.append(["Откуда подать ток?","power"])
	elif state.part:
		text="Вот она, родная! Медь сухая? Отлично. Реле в тисках, подай-ка сюда."
		rows.append(["Куда её ставить?","parts"])
	elif knows():
		text="У всех трёх ящиков бумага отсырела. Пломбы целы. Хорошо, что ты снял оттиск с водомера." if state.plate else "Из почтового, говоришь? На обёртке глянь с изнанки. На свету там видно, с какого завода медь."
		rows.append(["Это ты ждал катушку?","parts"])
	else:
		text="На семафоре сгорела обмотка. Привезли новую. Вера даёт мне три ящика и говорит, вскрывать можно ровно один."
		rows.append(["Разберусь, который наш.","parts"])
	if state.noted.has("mittens"):rows.append(["Как там рукавицы?","mittens"])
	else:rows.append(["Зачем ты ходишь на башню?","tower_story"])
	if not news.is_empty():rows.append([news[0],"return_question"])
	_offers(id,rows)
	rows.append(["Зайду позже.","leave"])
	_speak(1,hello+text,rows)

func _case_reply()->void:
	var who:=1 if actor=="timur" else 0
	if not state.coil:track(1)
	if state.part:
		var words:="Прямо в колодку на верстаке. Видишь два медных усика? Только их и осталось поджать." if who==1 else "Идите через дверь за стойкой. По левую руку во дворе увидите вывеску мастерской."
		_speak(who,words,[["Понял.","leave"],["Ещё вопрос.","again"]])
		return
	if actor=="timur":
		remember("mechanic")
		var words:="Насос на башне и семафор — с одного завода. На водомере их знак. На ящике такой же, в сургуче."
		if state.plate:words="На насосе и на семафоре одна и та же обмотка. Сличи свой оттиск с рисунками в ведомости. Вера даже мелкие царапины срисовывает."
		elif pouch():words="Они мне пару мотали. Одну в насос, другую сюда. На пломбе ставят тот же знак, что на копии из почтовой сумки."
		_speak(1,words,[["Посмотрю ведомость.","leave"],["Ещё кое-что.","again"]])
	else:
		remember("vera_freight")
		_speak(0,"Сгорела катушка. На трёх посылках адреса поплыли. Я присвоила номера и срисовала пломбы. У Тимура есть с чем сверить.",[["Поговорю с ним.","leave"],["Ещё вопрос.","again"]])

func _conversation(code:String)->bool:
	if actor=="" and code not in ["listen","mail"]:return false
	var vera:=actor=="vera"
	match code:
		"again":_talk(actor,true,true)
		"return_question":
			var news:=_line_question(actor)
			if news.is_empty():return false
			_speak(0 if vera else 1,news[1],[["Ещё вопрос.","again"],["До встречи.","leave"]])
		"air":
			remember("air")
			var msg:="До Ольховой полчаса по рельсам. В 19:10 вызываю их. Сперва в журнале писала «нет ответа». Теперь просто оставляю место."
			if fixed() or state.calls>0 or state.log_read:msg="Ольховая всё молчит. Вчера Тимур предложил вписать прочерки. Я говорю, а куда же потом ставить время?"
			if run.d.chapter.line.doors:msg="Да. Вот эту запись я тогда трижды переслушала. Может, думаю, пропустила."
			_speak(0,msg,[["Дадите послушать?","listen"],["Вернёмся к делу.","again"],["Увидимся.","leave"]])
		"power":
			if state.grid:return false
			track(0)
			if vera:
				remember("vera_feed")
				var words:="За дверью почтового, справа, есть маленький щиток. Если там загорится хоть одна лампа, можно пробовать и в зале."
				if lit():words="Вы поднимайте, а я к окну. Помните, как раньше на станции открывали ставни с первым поездом?"
				_speak(0,words,[["Сейчас попробую.","leave"],["Хочу ещё спросить.","again"]])
			else:
				var words:="От почтового. Батарея у них своя. У Веры в зале есть второй ввод." if not lit() else "От почтового уже идёт. Осталось включить у Веры в зале. Сам я от станка не отойду."
				_speak(1,words,[["Зайду к Вере.","leave"],["Ещё одно дело.","again"]])
		"parts":_case_reply()
		"tower_story":
			_speak(1,"Рукавицы меняю. За неделю отсыревают.",[["Так туда же никто не ходит.","mittens"],["Вернёмся к работе.","again"],["Я побежал.","leave"]])
		"mittens":
			var already:bool=state.noted.has("mittens")
			remember("mittens")
			var rows:=[["Кого ты ждёшь?","waits"],["Вернёмся к делу.","again"]]
			if not state.part and not state.coil:rows.append(["А что с катушкой?","parts"])
			rows.append(["Зайду потом.","leave"])
			_speak(1,"Сухие. Я утром проверял." if already else "А если сегодня дойдёт?",rows)
		"waits":
			var text:="Он всегда говорит, что ему без них сподручнее. А потом руки трёт, чтоб ключ удержать."
			if run.d.personal.deliveries[0]>0:text="Узнал нитку, что ты принёс? Теми же руками связаны. Давай пока оставим там обе пары."
			_speak(1,text,[["Оставим.","leave"],["Я ещё по делу.","again"]])
		"tools":
			if not fixed():return false
			if vera:_speak(0,"Конечно. Тимур даже табурет с прохода убрал. Сказал, теперь будет очередь.",[["Зайду к нему.","leave"],["Можно ещё спросить?","again"]])
			else:_speak(1,"Перед дверью я бы взял широкую, по толстой корке — глубокую. Передумаешь, заходи. Править можно хоть каждый день.",[["Попробую.","leave"],["Есть вопрос.","again"]])
		"test":
			if fixed() or not state.grid or not state.coil:return false
			track(2)
			remember("keys")
			if state.winding:
				record_rule()
				record_sleeve()
			if vera:
				var condition:="Тимур на полях мне оставил пометку о реле. Копия под крышкой ключа." if state.winding else "Порядок такой же."
				_speak(0,"Дам три вспышки. "+condition+" Как поднимется крыло, выйду смотреть.",[["Договорились.","leave"],["Можно ещё спросить?","again"]])
			else:
				var note:="Слышишь, как щёлкает? Обратный контакт. Какой именно — глянь по рискам. Я оставил Вере запись." if state.winding else "Короткую верни короткой. Длинную — длинной."
				_speak(1,note,[["Проверю.","leave"],["Ещё вопрос.","again"]])
		"mail":
			if state.signed or not state.grid:return false
			track(3)
			remember("mail")
			if vera:
				var text:="Груз из почтового должен пройти через лоток у ступеней. Хоть горсть льда отправьте. Я придержу журнал."
				if shipped():text="Вот, есть запись. Можете поставить штамп в журнал, внизу под вызовами. Я люблю, когда человек сам это делает."
				_speak(0,text,[["Спасибо.","leave"],["Ещё кое-что.","again"]])
			else:_view("Квитанция № 001","ПОЧТА   /   ИНЕЙ","Внизу листа место для штампа. Рядом карандашом выведено «При первом грузе с порога почтового».",[["Проверю лоток","leave"]],"log")
		"listen":
			state.ring=run.d.elapsed
			remember("air")
			run.sound.emit("radio")
			var rows:=[["Тихо.","leave"]] if vera else [["Закрыть","leave"]]
			if vera:rows.push_front(["Спасибо. Вернёмся к работе.","again"])
			_view("Вечерний вызов","АРХИВ   /   19:10","Ветер трётся о крышу тамбура. За шумом приёмника ни голоса. Напротив этого вызова в журнале пусто.",rows,"log")
			card.air_archive=true
		_:return false
	return true
