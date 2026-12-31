"""Local web smoke test: no production connections; server listens on 8080."""
import os, time, json
from playwright.sync_api import sync_playwright

with sync_playwright() as pw:
    browser = pw.chromium.launch(
        executable_path=os.environ.get("CHROMIUM", "/usr/bin/chromium"),
        args=["--no-sandbox", "--enable-unsafe-swiftshader", "--use-angle=swiftshader"],
    )
    for mobile in (False, True):
        size = {"width": 844, "height": 390} if mobile else {"width": 960, "height": 540}
        page = browser.new_page(viewport=size, has_touch=mobile, is_mobile=mobile, device_scale_factor=1)
        links, states, errors = [], [], []
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.on("console", lambda m: errors.append(m.text) if "SCRIPT ERROR" in m.text else None)
        def route(ws):
            remote = ws.connect_to_server()
            links.append((ws, remote))
            def receive(raw):
                msg = json.loads(raw)
                if "users" in msg:
                    states.append(msg)
                ws.send(raw)
            remote.on_message(receive)
            ws.on_message(remote.send)
        page.route_web_socket("**/*", route)
        def until(fn, seconds=30):
            deadline = time.monotonic() + seconds
            while not fn():
                page.wait_for_timeout(100)
                assert time.monotonic() < deadline, (mobile, len(states), len(links), errors)
        def click(x, y):
            if mobile: page.touchscreen.tap(x, y)
            else: page.mouse.click(x, y)
            page.wait_for_timeout(500)
        page.goto("http://127.0.0.1:8080")
        page.wait_for_timeout(7000)
        click(*( (620,136) if mobile else (735,182) ))
        click(*( (420,160) if mobile else (480,223) ))
        page.keyboard.type(os.environ["OWNER_KEY"], delay=50)
        click(*( (420,234) if mobile else (480,320) ))
        until(lambda: states)
        initial = states[-1]
        # Receiving the network frame precedes the next Godot frame.
        page.wait_for_function("() => !!sessionStorage.getItem('rgpoker-session')")
        credentials = page.evaluate("JSON.parse(sessionStorage.getItem('rgpoker-session'))")
        assert credentials["code"] == initial["code"] and credentials["token"]
        old_count = len(states)
        links[0][0].close()
        links[0][1].close()
        until(lambda: len(links) > 1 and len(states) > old_count)
        assert states[-1]["code"] == initial["code"] and states[-1]["me"] == initial["me"]
        page.reload()
        page.wait_for_timeout(8000)
        assert page.evaluate("JSON.parse(sessionStorage.getItem('rgpoker-session'))") == credentials
        old_count = len(states)
        # Fill the real HTML entry field used by Godot's mobile/desktop web build.
        entry = page.locator("#rgpoker-entry-input")
        entry.fill(initial["code"])
        entry.press("Enter")
        until(lambda: len(states) > old_count)
        assert states[-1]["code"] == initial["code"] and states[-1]["me"] == initial["me"]
        assert not errors, errors
        print("Web", "mobile emulated" if mobile else "desktop", "create / reconnect / reload / resume OK", flush=True)
        page.close()
    browser.close()
