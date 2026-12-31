"""Measure frame intervals and socket turnaround in an isolated ten-seat game.
Start a disposable localhost server first, using a private test OWNER_KEY.
Set BET_AUDIO=1 to test in-game mobile audio controls instead of timing frames.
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

def check_audio(page, entry, code):
    def tap(x, y):
        page.touchscreen.tap(x, y)
        page.wait_for_timeout(650)

    def expect(key, enabled):
        page.wait_for_function(
            "([key, value]) => JSON.parse(localStorage.getItem('rgpoker-audio'))?.[key] === value",
            arg=[key, enabled], timeout=6000)

    tap(601, 19)  # Quick mute
    expect("sound", False)
    tap(690, 19)  # Tournoi
    tap(414, 64)  # Audio
    tap(270, 263)
    expect("effects_enabled", False)
    tap(601, 19)
    expect("sound", True)
    expect("alerts_enabled", True)
    tap(702, 64)
    assert set(page.evaluate("actions")) <= {"resume", "ping", "state"}
    tap(70, 368)  # Time bank still usable
    page.wait_for_function("() => samples.reply>0", timeout=8000)

    page.set_viewport_size({"width":390, "height":844})
    page.wait_for_timeout(2100)
    tap(205, 19)
    expect("sound", False)
    tap(265, 19)
    tap(205, 94)
    tap(194, 404)
    expect("effects_enabled", True)
    tap(194, 404)
    expect("effects_enabled", False)

    page.reload()
    entry.fill(code)
    entry.press("Enter")
    page.wait_for_function("() => samples.active", timeout=18000)
    page.wait_for_timeout(1200)
    tap(205, 19)
    expect("sound", True)
    expect("effects_enabled", False)
    print("Audio OK: landscape, portrait, local preferences after reload, live time bank")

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
    test_audio = os.getenv("BET_AUDIO") == "1"
    if test_audio:
        page.add_init_script("""
        window.actions=[];
        const sendMessage=WebSocket.prototype.send;
        WebSocket.prototype.send=function(data) {
            if (typeof data==='string') actions.push(JSON.parse(data).a);
            return sendMessage.call(this, data);
        };
        """)
    page.goto("http://"+host)
    entry=page.locator("#rgpoker-entry-input")
    entry.fill(code)
    entry.press("Enter")
    page.wait_for_function("() => samples.active",timeout=18000)
    page.wait_for_timeout(2400)
    if test_audio:
        check_audio(page, entry, code)
    else:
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
