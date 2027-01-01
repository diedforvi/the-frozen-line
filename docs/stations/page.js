"use strict"
const clips = [
  ["hood", "Камера на капоте", "Сначала на металл опускается фляга. Через 2,62 секунды после начала записи камера касается капота."],
  ["note", "Журнал", "Палец подхватывает край листа. Бумага шуршит, обложка опускается с более плотным звуком."],
  ["boxes", "Коробка с плёнкой", "Резинка соскальзывает с коробки. Слышно жестяную крышку, затем сложенный лист бумаги."],
  ["bell", "Телефонная трубка", "Звонок заканчивается в момент, когда трубка сходит с рычага. У этого движения теперь есть собственный звук."],
  ["pull", "Рубильник", "Сначала варежка обхватывает рукоять. В конце хода щёлкает механизм."],
  ["patch", "Коммутатор", "Штекер выходит из гнезда. Слышно движение кабеля, затем короткий щелчок фиксатора."],
  ["hand", "Ручной инструмент", "Восемь ударов четырьмя инструментами. Сравните первый стук и то, как осыпаются осколки разной массы."],
  ["power", "Дробление льда", "Несколько инструментов подряд. У коротких повторных ударов меняется звучание скола."],
  ["cab", "В кабине", "Машина трогается и сбрасывает ход. Слышно, как удары по разным слоям льда сочетаются с двигателем."],
  ["motor", "Привод", "Послушайте переходы между оборотами. Мотор слышно и на малом ходу."],
  ["inside", "Шаги в вагоне", "Шесть шагов по твёрдому полу через одинаковые интервалы. Внутри вагона подошва звучит иначе, чем снаружи."],
  ["snow", "Шаги по снегу", "Контрольная запись. Хруст снега сохранён. Небольшая разница во времени между шагами связана с запуском игрового микшера."]
]
const stations = [
  ["001","Иней","У грузового навеса сохнут варежки. Обойдите ступеньки со стороны тележки."],
  ["066","Сосновая","За лесопилкой накрывают на стол. Егор снова достал рулетку и меряет ножки скамьи."],
  ["149","Ольховая","У касс можно согреться и свериться с расписанием. С улицы видна нижняя площадка канатной дороги."],
  ["194","Высокий мост","С будки обходчика дорога уходит под настил. Мимо опоры опускается люлька."],
  ["236","Заречье","В шахтном дворе домывают сапоги. У верстака кто-то поставил одинаковые судки с обедом."],
  ["281","Северная","Под вышкой разворачивают запасную антенну. На площадке Тамары можно сравнить снимки гор."],
  ["353","Горная","Спасатели проверяют трос. У входа в тёплый зал слышен вентилятор."],
  ["500","Зеркальная","Пока рабочие выбирают мокрый канат, у смотрителя есть время показать мастерскую у маяка."]
]
const $ = id => document.getElementById(id)
const num = (n,k=2) => n.toFixed(k).replace(".",",")
const pad = n => String(n).padStart(2,"0")
const set = (id,text) => { $(id).textContent=text }
const buttons = (root,selected) => {
  Array.from(root.children).forEach((el,i) => el.setAttribute("aria-pressed",i===selected))
}
const row = (n,title,callback) => {
  const b=document.createElement("button")
  b.type="button"
  const span=document.createElement("span")
  span.textContent=n
  b.append(span,document.createTextNode(title))
  b.addEventListener("click", callback)
  return b
}
const deck=$("player")
const sides=["old","new"]
let clip=0, playing="", paired=false, wait=0, ticking=0, serial=0
let positions={old:0,new:0}
const source = side => "stations/"+side+"/"+clips[clip][0]+".wav"
const record = side => audioPeaks[clips[clip][0]][side]
const label = side => side==="old" ? "До изменений" : "После изменений"
function paint(side) {
  const {seconds,peak,samples}=record(side)
  const strip=$(side)
  const p=Math.min(1,positions[side]/seconds)
  const ctx=strip.querySelector("canvas").getContext("2d")
  ctx.clearRect(0,0,864,116)
  const x=p*864
  samples.forEach((v,i)=>{
    const h=Math.max(2,v*1.12)
    ctx.fillStyle=i*6<x ? "#fbf6e5" : side==="old" ? "#ffca88" : "#87e8b9"
    ctx.fillRect(i*6,58-h,4,2*h)
  })
  if(p>0){
    ctx.fillStyle="#ffffff"
    ctx.fillRect(Math.min(861,x),0,3,116)
  }
  const input=strip.querySelector("input")
  input.value=Math.round(p*1000)
  input.setAttribute("aria-valuetext",num(positions[side])+" из "+num(seconds)+" с")
  strip.querySelector("output").textContent=num(positions[side])+" / "+num(seconds)+" с"
  strip.querySelector(".marks span").textContent="пик "+num(peak,1)+" dBFS"
}
function state(text) {
  for (const id of sides) {
    const active=playing===id
    $(id).classList.toggle("playing",active)
    $(id).querySelector("button").setAttribute("aria-label",(active?"Пауза. ":"Слушать. ")+label(id))
  }
  $("stop").disabled=!playing&&!wait&&!positions.new&&!positions.old
  set("status",text)
}
function stop(reset=true) {
  ++serial
  clearTimeout(wait)
  wait=0
  cancelAnimationFrame(ticking)
  deck.pause()
  if(playing)positions[playing]=deck.currentTime
  playing=""
  paired=false
  if(reset)positions={old:0,new:0}
  sides.forEach(paint)
  state(reset ? "Готово к прослушиванию" : "Пауза")
}
function advance() {
  if(!playing)return
  positions[playing]=deck.currentTime
  paint(playing)
  ticking=requestAnimationFrame(advance)
}
function play(side,pair=false) {
  if(!pair&&playing===side){stop(false);return}
  const when=positions[side]
  stop()
  const generation=serial
  playing=side
  paired=pair
  deck.src=source(side)
  deck.currentTime=when
  state(label(side))
  deck.play().then(()=>{
    if(serial===generation)advance()
  }).catch(()=>{
    if(serial!==generation)return
    stop()
    state("Откройте запись по ссылке WAV")
  })
}
deck.addEventListener("ended",()=>{
  if(!playing)return
  const another=paired&&playing==="old"
  stop()
  if(another){
    wait=setTimeout(()=>play("new"),370)
    state("Следом — новая запись")
  } else state("Прослушано")
})
for(const id of sides){
  const strip=$(id)
  strip.querySelector("button").onclick=()=>play(id)
  strip.querySelector("input").addEventListener("input",e=>{
    const time=record(id).seconds*Math.min(.999,Number(e.target.value)/1000)
    if(playing!==id)stop()
    else deck.currentTime=time
    positions[id]=time
    paint(id)
    state(playing?label(id):"Выбран фрагмент")
  })
}
$("both").onclick=()=>{stop();play("old",true)}
$("stop").onclick=()=>stop()
document.addEventListener("keydown",event=>{if(event.key==="Escape")stop()})
window.addEventListener("pagehide",()=>stop())
function selectClip(i){
  clip=i
  stop()
  const [key,title,note]=clips[i]
  set("counter","Запись "+pad(i+1)+" / 12")
  set("sound-title",title)
  set("sound-note",note)
  buttons($("playlist"),i%6)
  sides.forEach(id=>{
    const link=$(id).querySelector("a")
    link.href=source(id)
    link.download=key+"-"+id+".wav"
    link.setAttribute("aria-label","Скачать WAV. "+title+". "+label(id))
  })
}
function group(g){
  const list=$("playlist")
  list.replaceChildren()
  for(let i=6*g;i<6*g+6;i++){
    const b=row(pad(i+1),clips[i][1],()=>selectClip(i))
    b.className="choice"
    list.append(b)
  }
  buttons(document.querySelector(".groups"),g)
  selectClip(g*6)
}
document.querySelectorAll("[data-group]").forEach(b=>b.onclick=()=>group(Number(b.dataset.group)))
group(0)

let station=1,night=false
function visit(i){
  station=(i+8)%8
  const [wagon,name,line]=stations[station]
  $("yard").src="stations/yards/"+(night?"night-":"")+station+".jpg"
  $("yard").alt=name+". Вид со стороны пути "+(night?"ночью":"днём")
  set("yard-place","Вагон № "+wagon)
  set("yard-name",name)
  set("yard-line",line)
  buttons($("stations"),station)
}
stations.forEach(([n,title],i)=>$("stations").append(row(n,title,()=>visit(i))))
$("prev").onclick=()=>visit(station-1)
$("next").onclick=()=>visit(station+1)
$("night").onclick=()=>{
  night=!night
  $("night").setAttribute("aria-pressed",night)
  visit(station)
}
visit(1)

const modes=["Без местных дел","Открыли и проехали обычным способом","Использовали оба приёма"]
const durations=["177,45","177,48","135,20"]
const tones=["#d2d7ca","#ffca88","#87e8b9"]
const timelines=allStops.map(series=>new Map(series))
function probe(n){
  $("wagon").value=n
  set("wagon-id","№ "+n)
  document.querySelectorAll(".cursor").forEach(el=>el.style.left=((n-409)*100/92)+"%")
  const labels=timelines.map(row=>row.has(n)?num(row.get(n)/60)+" с":"без остановки")
  set("times","Обычный проезд — "+labels[0]+". С оборудованием в запасе — "+labels[1]+". С применением — "+labels[2]+".")
}
timelines.forEach((track,index)=>{
  const panel=document.createElement("div")
  panel.style.setProperty("--tone",tones[index])
  const header=document.createElement("div")
  header.className="track-name"
  const title=document.createElement("b")
  title.textContent=modes[index]
  const summary=document.createElement("span")
  const total=document.createElement("strong")
  total.textContent=track.size+(track.size===41?" остановка":" остановок")
  summary.append(total," · "+durations[index]+" с")
  header.append(title,summary)
  const lane=document.createElement("div")
  lane.className="line"
  lane.setAttribute("aria-hidden","true")
  for(let j=409;j<=500;j++){
    const mark=document.createElement("span")
    if(track.has(j)){
      mark.className="stop"
      mark.style.height=Math.round(Math.min(41,track.get(j)/5))+"px"
    }
    lane.append(mark)
  }
  const cursor=document.createElement("span")
  cursor.className="cursor"
  lane.append(cursor)
  lane.addEventListener("click",e=>{
    const box=lane.getBoundingClientRect()
    probe(409+Math.max(0,Math.min(91,Math.floor((e.clientX-box.left)*92/box.width))))
  })
  const axis=document.createElement("div")
  axis.className="ticks"
  for(const n of ["409","432","455","478","500"]){
    const t=document.createElement("span")
    t.textContent=n
    axis.append(t)
  }
  panel.append(header,lane,axis)
  $("tracks").append(panel)
})
$("wagon").oninput=e=>probe(Number(e.target.value))
probe(423)

// Вторая серия с двумя посещениями. Только такты прогона Mac из
// measurements/audit/late.json, без дополнительных проверок загрузки.
const trips = [
  {label:"Прямой маршрут", work:10648, visits:0, stops:41},
  {label:"Два визита и обычная расчистка", work:10652, visits:838+945, stops:41},
  {label:"Два визита и оба приёма", work:8115, visits:838+945, stops:17}
]
for(const trip of trips){
  const row = document.createElement("div")
  row.className="trip-row"
  row.innerHTML='<div class="track-name"><b></b><span></span></div><div class="trip-bar" aria-hidden="true"><div class="trip-field"></div><div class="trip-visit"></div><div class="trip-delay"></div></div>'
  row.querySelector("b").textContent=trip.label
  $("trips").append(row)
  trip.row=row
}
function compareTrips(){
  const extra=Number($("reading").value)
  set("extra",extra+" с")
  $("reading").setAttribute("aria-valuetext",extra+" с")
  const totals=trips.map(t=>t.work+t.visits+(t.visits?extra*60:0))
  const limit=Math.max(...totals)
  trips.forEach((trip,n)=>{
    const time=document.createElement("strong")
    time.textContent=num(totals[n]/60)+" с"
    trip.row.querySelector("span").replaceChildren(trip.stops===41?"41 остановка · ":"17 остановок · ",time)
    const bars=trip.row.querySelector(".trip-bar").children
    const delays=[trip.work,trip.visits,trip.visits?extra*60:0]
    delays.forEach((ticks,i)=>bars[i].style.width=(ticks*100/limit)+"%")
  })
  const diff=(totals[0]-totals[2])/60
  const phrase=diff>0?"С обоими приёмами поездка короче на ":diff<0?"Прямой маршрут короче на ":""
  set("difference",(diff===0?"Время совпадает.":phrase+num(Math.abs(diff))+" с.")+
    " На расчистке удалось сэкономить "+num((trips[0].work-trips[2].work)/60)+" с. Два визита в этом расчёте занимают "+num(trips[2].visits/60+extra)+" с.")
}
$("reading").oninput=compareTrips
$("reset-trip").onclick=()=>{$("reading").value="0";compareTrips()}
compareTrips()
