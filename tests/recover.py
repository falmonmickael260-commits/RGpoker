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
   if 'users' in d: states.append(d)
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
 drops.append(links[0])
 until(lambda:len(links)>1 and len(states)>1,40)
 assert states[-1]['me']==initial['me'] and states[-1]['code']==initial['code']
 print('recovered silent loss',flush=True)
 p.reload()
 p.wait_for_timeout(8500)
 assert len(links)==2
 p.mouse.click(470,234)
 p.keyboard.type(initial['code'],delay=80)
 p.mouse.click(468,329)
 until(lambda:len(links)>2 and len(states)>2,35)
 assert states[-1]['code']==initial['code']
 print('recovered reload',flush=True)
