// 웹 시험대: 사파리와 같은 엔진(WebKit)으로 게임을 열고 켜짐, 꺼짐, 메모리, 초당 화면 수를 잰다.
// 만들기: swiftc -O tools/lab/webkit_lab.swift -o /tmp/lsm-lab/webkit_lab
// 쓰기:   webkit_lab <주소> <iphone|ipad|mac> <가로> <세로> <초> <결과 앞이름> [초:x,y ...누를 자리]
import Cocoa
import WebKit

let A = CommandLine.arguments
let url = URL(string: A[1])!, kind = A[2]
let W = Double(A[3])!, H = Double(A[4])!, limit = Double(A[5])!, out = A[6]
let taps: [(Double, Double, Double)] = A.dropFirst(7).map { s in
    let p = s.split(separator: ":"), q = p[1].split(separator: ",")
    return (Double(p[0])!, Double(q[0])!, Double(q[1])!)
}
let UA = [
    "iphone": "Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1",
    "ipad": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15",
    "mac": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"]
let ceiling = Int(ProcessInfo.processInfo.environment["CEIL"] ?? "2600")!
let extra = ProcessInfo.processInfo.environment["HOOK"].flatMap { try? String(contentsOfFile: $0, encoding: .utf8) } ?? ""
let hook = """
window.__log=[];window.__f=0;
for(const k of ['log','warn','error']){const o=console[k];console[k]=(...a)=>{__log.push(k[0]+':'+a.join(' ').slice(0,300));o.apply(console,a)}}
addEventListener('error',e=>__log.push('X:'+(e.message||e)));addEventListener('unhandledrejection',e=>__log.push('R:'+(e.reason&&e.reason.message||e.reason)));
addEventListener('webglcontextlost',e=>__log.push('GLLOST'),true);
(function t(){__f++;requestAnimationFrame(t)})();
""" + (kind == "mac" ? "" : "Object.defineProperty(navigator,'maxTouchPoints',{get:()=>5});const __mm=window.matchMedia.bind(window);window.matchMedia=q=>q.includes('coarse')?{matches:true,addEventListener(){},addListener(){}}:__mm(q);")

func footprint(_ pid: Int32) -> Int {
    var info = rusage_info_v4()
    let r = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) } }
    return r == 0 ? Int(info.ri_phys_footprint / 1_048_576) : -1
}

class Lab: NSObject, NSApplicationDelegate, WKNavigationDelegate {
    var win: NSWindow!, web: WKWebView!, t0 = Date(), last = 0, crashes = 0, peakW = 0, peakG = 0, up = -1.0, done = Set<Int>(), fps: [Int] = []
    func applicationDidFinishLaunching(_ n: Notification) {
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .nonPersistent()
        c.userContentController.addUserScript(WKUserScript(source: hook, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        if extra != "" { c.userContentController.addUserScript(WKUserScript(source: extra, injectionTime: .atDocumentStart, forMainFrameOnly: true)) }
        web = WKWebView(frame: NSRect(x: 0, y: 0, width: W, height: H), configuration: c)
        web.customUserAgent = UA[kind]; web.navigationDelegate = self
        // 창이 다른 창에 가려도 계속 그리게 한다
        let occ = NSSelectorFromString("_setWindowOcclusionDetectionEnabled:")
        if web.responds(to: occ) { web.perform(occ, with: nil) }
        win = NSWindow(contentRect: NSRect(x: 40, y: 60, width: W, height: H), styleMask: [.titled], backing: .buffered, defer: false)
        win.title = "게임 자동 시험 \(kind)"; win.contentView = web; win.level = .floating; win.orderFrontRegardless()
        web.load(URLRequest(url: url))
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in self.tick() }
    }
    func pid(_ k: String) -> Int32 { web.responds(to: NSSelectorFromString(k)) ? (web.value(forKey: k) as? NSNumber)?.int32Value ?? 0 : 0 }
    func tick() {
        let s = Date().timeIntervalSince(t0)
        let w = footprint(pid("_webProcessIdentifier")), g = footprint(pid("_gpuProcessIdentifier"))
        peakW = max(peakW, w); peakG = max(peakG, g)
        // 아이폰은 이쯤에서 웹 화면을 강제로 끈다. 맥의 메모리를 다 쓰기 전에 여기서 멈춘다
        if w > ceiling { crashes += 1; print(String(format: "!!! %4.0f초 메모리 %dMB: 휴대폰이면 꺼졌다", s, w)); finish() }
        for (i, t) in taps.enumerated() where s >= t.0 && !done.contains(i) {
            done.insert(i)
            for ty in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let e = NSEvent.mouseEvent(with: ty, location: NSPoint(x: t.1, y: H - t.2), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: win.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
                DispatchQueue.main.asyncAfter(deadline: .now() + (ty == .leftMouseUp ? 0.12 : 0)) { self.win.sendEvent(e) }
            }
            print(String(format: "%4.0f초 누름 %.0f,%.0f", s, t.1, t.2))
        }
        web.evaluateJavaScript("JSON.stringify({f:__f,b:!!document.getElementById('boot'),n:(document.getElementById('note')||{}).textContent||'',l:__log.splice(0),c:(c=>c?c.width+'x'+c.height:'')(document.getElementById('canvas'))})") { r, e in
            guard let t = r as? String, let j = try? JSONSerialization.jsonObject(with: t.data(using: .utf8)!) as? [String: Any] else { print(String(format: "%4.0f초 응답 없음", s)); return }
            let f = j["f"] as! Int, d = max(0, f - self.last); self.last = f
            if self.up < 0, !(j["b"] as! Bool), j["c"] as! String != "" { self.up = s }
            if self.up >= 0 { self.fps.append(d) }
            print(String(format: "%4.0f초 웹 %dMB 그래픽 %dMB 화면 %d장 %@ %@", s, w, g, d, j["c"] as! String, j["n"] as! String))
            for l in j["l"] as! [String] { print("      ", l); if l.contains("SOAK 끝") { self.finish() } }
            fflush(stdout)
        }
        if Int(s) % 10 == 0 { shot("\(Int(s))") }
        if s > limit { finish() }
    }
    func shot(_ n: String) {
        web.takeSnapshot(with: nil) { i, _ in
            guard let i = i, let r = NSBitmapImageRep(data: i.tiffRepresentation!) else { return }
            try? r.representation(using: .jpeg, properties: [.compressionFactor: 0.7])!.write(to: URL(fileURLWithPath: "\(out)_\(n).jpg"))
        }
    }
    func webViewWebContentProcessDidTerminate(_ w: WKWebView) {
        crashes += 1; print(String(format: "!!! %4.0f초 웹 화면이 꺼졌다 (%d번째)", Date().timeIntervalSince(t0), crashes)); fflush(stdout)
        if crashes < 3 { last = 0; w.reload() } else { finish() }
    }
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { print("!!! 열지 못함", e.localizedDescription) }
    func finish() {
        let s = fps.sorted(), mid = s.isEmpty ? 0 : s[s.count / 2], low = s.isEmpty ? 0 : s[s.count / 20]
        print("결과 {\"kind\":\"\(kind)\",\"boot_s\":\(Int(up)),\"crash\":\(crashes),\"web_mb\":\(peakW),\"gpu_mb\":\(peakG),\"fps_mid\":\(mid),\"fps_low\":\(low)}")
        exit(0)
    }
}
let app = NSApplication.shared, lab = Lab()
app.setActivationPolicy(.accessory); app.delegate = lab; app.run()
