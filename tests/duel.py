import os
from playwright.sync_api import sync_playwright
import time,json
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader'])
 p=b.new_page(viewport={'width':960,'height':540})
 p.on('console',lambda m:print(m.text[:250],flush=True) if m.type in ['error','warning'] else None)
 p.on('pageerror',lambda m:print(m))
 links=[];states=[];drops=[]
 def route(ws):
  remote=ws.connect_to_server()
  links.append(ws)
  def receive(m):
   if ws in drops:return
   d=json.loads(m)
   if "users" in d and d["me"]==0: states.append(d)
   ws.send(m)
  def send(m):
   if ws in drops:return
   print(json.loads(m)['a'],flush=True)
   remote.send(m)
  ws.on_message(send);remote.on_message(receive)
 p.route_web_socket('**/*',route)
 p.goto('http://127.0.0.1:8080')
 p.wait_for_timeout(6500)
 p.mouse.click(735,182)
 p.wait_for_timeout(800)
 p.mouse.click(480,223)
 p.keyboard.type(os.environ['OWNER_KEY'],delay=80)
 p.mouse.click(480,320)
 def until(f,seconds=25):
  end=time.time()+seconds
  while not f():
   p.wait_for_timeout(200)
   assert time.time()<end,(len(states),len(links))
 until(lambda:states)
 initial=states[-1]
 print('lobby',initial['code'],flush=True)
 p.evaluate("""code=>{
 window.friend=new WebSocket('ws://127.0.0.1:8080')
 let put=m=>friend.send(JSON.stringify(m))
 friend.onopen=()=>put({a:'join',name:'Isa',skin:8,code})
 friend.onmessage=e=>{
 let s=JSON.parse(e.data)
 if(s.token)put({a:'ready'})
 if(s.g?.legal){
 let g=s.g
 put({a:g.legal.call?'call':'check',seq:g.seq,id:g.id})
 }
 }
 }""",initial['code'])
 until(lambda:len(states[-1]['users'])==2 and states[-1]['users'][1]['ready'])
 p.wait_for_timeout(800)
 p.mouse.click(732,462)  # Valider le mode
 p.wait_for_timeout(800)
 p.mouse.click(489,110)
 p.wait_for_timeout(800)
 p.screenshot(path='/tmp/admin.png')
 p.mouse.click(235,241)
 until(lambda:states[-1]['locked'])
 p.wait_for_timeout(800)
 p.mouse.click(797,64)
 p.wait_for_timeout(800)
 p.mouse.click(210,475)
 until(lambda:states[-1]['users'][0]['ready'])
 p.wait_for_timeout(800)
 p.mouse.click(630,475)
 until(lambda:states[-1].get('g',{}).get('legal'))
 p.wait_for_timeout(1600)
 p.screenshot(path='/tmp/duel.png')
 p.mouse.click(784,24)
 p.wait_for_timeout(1200)
 p.screenshot(path='/tmp/rank.png')
 p.mouse.click(651,88)
 until(lambda:states[-1]['g'].get('paused'))
 p.wait_for_timeout(1100)
 p.screenshot(path='/tmp/pause.png')
 p.mouse.click(480,266)
 until(lambda:states[-1]['g'].get('legal'))
 p.wait_for_timeout(1000)
 p.mouse.click(697,464)
 p.wait_for_timeout(800)
 p.mouse.click(847,483)
 until(lambda:states[-1]['g']['phase']=='runout')
 p.wait_for_timeout(2200)
 p.screenshot(path='/tmp/reveal.png')
 until(lambda:states[-1]['g']['phase'] in ['pause','end'])
 p.wait_for_timeout(1200)
 p.screenshot(path='/tmp/award.png')
 p.wait_for_timeout(4700)
 print(states[-1]['g']['phase'])
 p.screenshot(path='/tmp/final.png')
