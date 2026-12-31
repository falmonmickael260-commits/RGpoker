import os
from PIL import Image
from playwright.sync_api import sync_playwright
import time,json
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path='/usr/bin/chromium',args=['--no-sandbox','--enable-unsafe-swiftshader','--use-angle=swiftshader'])
 p=b.new_page(viewport={'width':844,'height':390},has_touch=True,is_mobile=True,device_scale_factor=1)
 errors=[]
 p.on("pageerror",lambda e: errors.append(str(e)))
 p.on("console",lambda m: errors.append(m.text) if "SCRIPT ERROR" in m.text or "Dropping data" in m.text else None)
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
 def until(fn,seconds=32):
  end=time.time()+seconds
  while not fn():
   p.wait_for_timeout(120)
   assert time.time()<end
 def tap(x,y):
  p.touchscreen.tap(x,y)
  p.wait_for_timeout(650)
 def shot(n):
  p.wait_for_timeout(850)
  p.screenshot(path='/tmp/royale-'+n+'.png')
 def check_felt(w,h):
  # Preflop, the center of the cloth is clear of seats and board cards.
  with Image.open('/tmp/royale-'+str(w)+'.png') as capture:
   assert capture.size==(w,h)
   x=.38 if w>=1150 else .5
   sample=capture.crop((int((x-.125)*w),int(.42*h),int((x+.125)*w),int(.48*h)))
   colors=sample.convert('RGB')
   pixels=[colors.getpixel((x,y)) for x in range(colors.width) for y in range(colors.height)]
   blue=sum(b>g+18 and b>r+18 for r,g,b in pixels)
   assert blue>len(pixels)*.5, (w,h,blue,len(pixels))
 p.wait_for_timeout(10500)
 shot('menu')
 tap(620,136)
 p.wait_for_timeout(800)
 p.mouse.click(420,160)
 p.keyboard.type(os.environ['OWNER_KEY'],delay=80)
 p.mouse.click(420,234)
 until(lambda:states)
 p.wait_for_timeout(1450)
 tap(325,110)  # Turbo
 tap(580,258)  # Bomb Pot
 assert states[-1]['rules']['mode']=='Classique' and states[-1]['rules']['variant']=='No Limit'
 shot('options')
 tap(643,340)
 until(lambda:states[-1]['rules']['mode']=='Turbo' and states[-1]['rules']['variant']=='Bomb Pot')
 p.wait_for_timeout(800)
 tap(158,76)  # Mode de jeu
 tap(135,110)
 tap(135,258)
 tap(643,340)
 until(lambda:states[-1]['rules']['mode']=='Classique' and states[-1]['rules']['variant']=='No Limit')
 p.evaluate("""code=>{
 window.friends=Array.from({length:9},(_,i)=>{
 const s=new WebSocket('ws://127.0.0.1:8080')
 let put=m=>s.send(JSON.stringify(m))
 s.onopen=()=>put({a:'join',name:'Joueur '+(i+2),skin:(i+3)%12,code})
 s.onmessage=e=>{
 let m=JSON.parse(e.data)
 if(m.token)put({a:'ready'})
 if(m.g?.legal)put({a:m.g.legal.call?'call':'check',seq:m.g.seq,id:m.g.id})
 }
 return s
 })
 }""",states[0]['code'])
 until(lambda:sum(u['ready'] for u in states[-1]['users'])==9)
 shot('lobby')
 tap(215,346)
 until(lambda:states[-1]['users'][0]['ready'])
 tap(625,346)
 until(lambda:states[-1].get('g',{}).get('legal'))
 shot('mobile')
 tap(70,368)
 until(lambda:states[-1]['g'].get('extension')==30000)
 for w,h in [(667,375),(1024,768),(1280,720),(390,844),(844,390)]:
  p.set_viewport_size({'width':w,'height':h})
  shot(str(w))
  check_felt(w,h)
 tap(614,332)
 shot('raise')
 tap(746,352)
 # Nine simulated callers share the browser's software renderer. Allow time for all responses.
 until(lambda:states[-1]['g']['phase'] in ['pause','end'],seconds=75)
 assert {len(s['g']['board']) for s in states if s.get('g',{}).get('phase')=='runout'}=={0,3,4}
 assert sum(q['stack'] for q in states[-1]['g']['ps'])==200000
 p.wait_for_timeout(1200)
 p.evaluate('friends.forEach(s=>s.close())')
 p.wait_for_timeout(1000)
 b.close()
 assert not errors,errors
 print('OK')
