"""Measure frame intervals and socket turnaround in an isolated ten-seat game.
Start a disposable localhost server first, using a private test OWNER_KEY.
"""
import json, os, statistics, time
from contextlib import ExitStack
from playwright.sync_api import sync_playwright
from websockets.sync.client import connect

port = int(os.environ.get("PORT","18177"))
host = f"127.0.0.1:{port}"

def receive(ws, predicate):
    while True:
        msg = json.loads(ws.recv(timeout=5))
        if "error" in msg:
            raise RuntimeError(msg["error"])
        if predicate(msg):
            return msg

def send(ws, **msg):
    ws.send(json.dumps(msg))

with ExitStack() as stack, sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.environ.get("CHROMIUM","/usr/bin/chromium"),
        args=["--no-sandbox","--enable-unsafe-swiftshader","--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width":844,"height":390},is_mobile=True,
                            has_touch=True,device_scale_factor=float(os.getenv("DPR","1")))
    errors=[]
    page.on("pageerror",lambda e: errors.append(str(e)))
    page.on("console",lambda m: errors.append(m.text) if "SCRIPT ERROR" in m.text else None)
    players=[]
    tokens=[]
    code=""
    for i in range(10):
        ws=stack.enter_context(connect("ws://"+host,close_timeout=.2,max_queue=None))
        players.append(ws)
        send(ws,a="join" if i else "create",name=f"Joueur {i+1}",skin=i,code=code,
             ownerKey=None if i else os.environ["OWNER_KEY"])
        join=receive(ws,lambda s:"token" in s)
        code=join["code"]
        tokens.append(join["token"])
        if i==0:
            send(ws,a="settings",buy=20000,first=0,locked=False,turnMs=60000)
        send(ws,a="ready")
    owner=players[0]
    receive(owner,lambda s:len(s.get("users",[]))==10 and all(u["ready"] for u in s["users"]))
    send(owner,a="start")
    opening=receive(owner,lambda s:"g" in s)
    player=opening["g"]["turn"]
    players[player].close()
    page.add_init_script('sessionStorage.setItem("rgpoker-session",'+json.dumps(json.dumps(
        {"code":code,"token":tokens[player]}))+');')
    page.add_init_script("""
    window.samples={frames:[],rtt:[],tap:0,sent:0,reply:0,active:false};
    const m=window.samples;
    let last=0,ping=0;
    requestAnimationFrame(function tick() {
      const t=performance.now();
      if(last && m.active) m.frames.push(t-last);
      last=t;
      requestAnimationFrame(tick);
    });
    addEventListener('pointerdown',()=>m.tap=performance.now(),true);
    window.WebSocket=class extends WebSocket {
      constructor(...args) {
        super(...args);
        this.addEventListener('message',e=>{
          if(typeof e.data!=='string') return;
          const d=JSON.parse(e.data);
          if(d.g?.legal)m.active=true;
          if(d.pong && ping)m.rtt.push(performance.now()-ping);
          if(d.g?.extension && !m.reply)m.reply=performance.now();
        });
      }
      send(s) {
        if(typeof s==='string'){
          const a=JSON.parse(s).a;
          if(a==='ping')ping=performance.now();
          if(a==='bank')m.sent=performance.now();
        }
        return super.send(s);
      }
    };
    """)
    page.goto("http://"+host)
    entry=page.locator("#rgpoker-entry-input")
    entry.fill(code)
    entry.press("Enter")
    page.wait_for_function("() => samples.active",timeout=18000)
    page.wait_for_timeout(2400)
    page.evaluate("samples.frames=[]")
    page.wait_for_timeout(10000)
    page.touchscreen.tap(70,368)
    page.wait_for_function("() => samples.reply>0",timeout=8000)
    m=page.evaluate("samples")
    frames=m["frames"]
    assert frames and m["rtt"] and m["sent"]>=m["tap"]>0,m
    print("Frames",len(frames),"median ms",round(statistics.median(frames),1),
          "p90 ms",round(sorted(frames)[int(len(frames)*.9)],1),
          "socket ms",[round(t,1) for t in m['rtt']],
          "bank press to send ms",round(m["sent"]-m["tap"],1),
          "bank press to reply ms",round(m["reply"]-m["tap"],1),flush=True)
    if os.getenv("SHOT"):page.screenshot(path=os.environ["SHOT"])
    browser.close()
    assert not errors,errors
