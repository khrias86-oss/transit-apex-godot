class_name Cloud
extends Node

# 아이디로 저장을 이어 간다. 켜 둔 기기가 올린 판에 번호를 매기고, 번호가 어긋나면 덮어쓰지 않고 사람에게 묻는다.
# 서버는 server/cloud_save.sql. 여기 적힌 열쇠는 누구나 볼 수 있는 공개용이고, 표에는 직접 닿지 못한다.
# 비밀번호는 기기에 남기지 않는다. 로그인할 때 받은 표(token)만 남긴다.

signal changed

const URL: String = "https://c--84ff7fcd-7c74-4952-b849-80cc2a396696-prod.lovable.cloud/rest/v1/rpc/"
const KEY: String = "sb_publishable_bmcWOGB5zMG1myGqGoE4hA_zyT-Ov9F"
const PATH: String = "user://account.save"
const GAP: float = 90.0        # 노는 동안 올리는 간격(초)
const HINT: Dictionary = {"signup": "CL_RULE", "login": "CL_LOGIN_B", "erase": "CL_ERASE_B"}
const MINE: Array = ["options", "audio"]   # 화면과 소리 설정은 기기마다 따로 둔다

var main: Node
var path: String = PATH
var acct: Dictionary = {}      # id, token, rev, mark(마지막으로 맞춘 때의 진행 표시)
var status: String = "off"     # off, ok, busy, offline, ask
var synced_at: int = 0
var send: Callable = _http     # 시험에서는 가짜 서버로 바꿔 끼운다
var _busy: bool = false
var _tried: float = -1000.0
var _seen: float = 0.0
var _hold: Array = []


func setup(m: Node) -> void:
	main = m
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(path):
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		var v: Variant = f.get_var() if f != null else null
		if v is Dictionary and String(v.get("token", "")) != "":
			acct = v
			status = "ok"


func signed_in() -> bool:
	return String(acct.get("token", "")) != ""


func _keep() -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_var(acct)
		f.close()


func _set_status(s: String) -> void:
	status = s
	changed.emit()


# 놀이가 나아갔는지 보는 표시. 켜 두기만 한 시간이나 설정은 세지 않는다
func mark() -> String:
	var c: Dictionary = Career.d.duplicate()
	for k: String in MINE + ["seconds"]:
		c.erase(k)
	var s: Dictionary = main.engine.state
	return JSON.stringify([c, s["tick"], s["config"]["seed"], main.engine.get_player()["cash"], s["routes"].size(), s["vehicles"].size(), s["stations"].size()], "", true).md5_text()


func has_play() -> bool:
	return int(Career.d.get("games", 0)) > 0 or int(Career.d.get("xp", 0)) > 0


func note() -> Dictionary:
	var p: Dictionary = main.engine.get_player()
	return {"co": String(p["name"]).left(40), "lv": Career.level(), "day": "%d. %d" % [main.engine.state["year"], main.engine.state["month"]], "cash": int(p["cash"]), "h": snappedf(float(Career.d.get("seconds", 0.0)) / 3600.0, 0.1), "tick": int(main.engine.state["tick"])}


static func device() -> String:
	var n: String = OS.get_name()
	if n == "Web":
		n = "iPad" if OS.has_feature("web_ios") and DisplayServer.screen_get_size().x > 1500 else ("iPhone" if OS.has_feature("web_ios") else ("Android" if OS.has_feature("web_android") else ("Mac" if OS.has_feature("web_macos") else "PC")))
	return n


# ===== 서버와 말하기 =====
func _http(what: String, body: Dictionary) -> Dictionary:
	var r := HTTPRequest.new()
	r.timeout = 30.0
	r.accept_gzip = not OS.has_feature("web")
	add_child(r)
	var err: Error = r.request(URL + what, ["Content-Type: application/json", "apikey: " + KEY], HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		r.queue_free()
		return {"ok": false, "why": "offline"}
	var got: Array = await r.request_completed
	r.queue_free()
	if got[0] != HTTPRequest.RESULT_SUCCESS or int(got[1]) != 200:
		return {"ok": false, "why": "offline"}
	var v: Variant = JSON.parse_string((got[3] as PackedByteArray).get_string_from_utf8())
	return v if v is Dictionary else {"ok": false, "why": "offline"}


func _call(what: String, body: Dictionary) -> Dictionary:
	_set_status("busy")
	var r: Dictionary = await send.call(what, body)
	var why: String = String(r.get("why", ""))
	if why == "token":
		acct = {}
		_keep()
		_set_status("off")
		main.hud.toast(tr("CL_E_TOKEN"), "alert")
	else:
		_set_status("offline" if why == "offline" else ("ok" if signed_in() else "off"))
	return r


# ===== 가입과 로그인 =====
func enter(fresh: bool, id: String, pw: String, match_now: bool = true) -> String:
	if _busy:
		return "busy"
	_busy = true
	var r: Dictionary = await _call("te_signup" if fresh else "te_login", {"p_id": id, "p_pw": pw, "p_device": device()})
	_busy = false
	if not bool(r.get("ok", false)):
		return String(r.get("why", "offline"))
	acct = {"id": r["id"], "token": r["token"], "rev": 0, "mark": ""}
	_keep()
	_set_status("ok")
	if match_now:
		await check()
	return ""


func sign_out() -> void:
	var t: String = String(acct.get("token", ""))
	acct = {}
	_keep()
	_set_status("off")
	send.call("te_logout", {"p_token": t})


func erase(pw: String) -> String:
	var r: Dictionary = await _call("te_delete", {"p_token": acct.get("token", ""), "p_pw": pw})
	if bool(r.get("ok", false)):
		acct = {}
		_keep()
		_set_status("off")
		return ""
	return String(r.get("why", "offline"))


# ===== 맞추기 =====
# 서버에 더 새 판이 있는지 본다. 켤 때, 로그인할 때, 화면으로 돌아올 때 부른다
func check() -> void:
	if not signed_in() or _busy or status == "ask":
		return
	_busy = true
	var r: Dictionary = await _call("te_peek", {"p_token": acct["token"]})
	_busy = false
	if not bool(r.get("ok", false)):
		return
	var top: int = int(r["rev"])
	var same: bool = mark() == String(acct["mark"])
	if top == int(acct["rev"]):
		if not same:
			await push()
		return
	if top < int(acct["rev"]):
		acct["rev"] = top
		await push()
	elif main.hud.title.visible and (same or not has_play()):
		await pull()
	else:
		_ask(r)


# 저장할 때마다 불린다. 너무 잦으면 쉬었다가 다음에 올린다
func nudge(leaving: bool = false) -> void:
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if not signed_in() or _busy or status == "ask" or now - _tried < (8.0 if leaving else GAP) or mark() == String(acct["mark"]):
		return
	push()


# 화면으로 돌아왔다. 그 사이 다른 기기에서 했을 수 있으니 가끔 본다
func returned() -> void:
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if now - maxf(_seen, _tried) > 60.0:
		_seen = now
		check()


func push() -> bool:
	if _busy:
		return false
	_busy = true
	_tried = float(Time.get_ticks_msec()) / 1000.0
	main.save_now()
	var m: String = mark()
	var r: Dictionary = await _call("te_put", {"p_token": acct["token"], "p_base": int(acct["rev"]), "p_data": Marshalls.raw_to_base64(SaveBundle.pack()), "p_note": note(), "p_device": device()})
	_busy = false
	if bool(r.get("ok", false)):
		acct["rev"] = int(r["rev"])
		acct["mark"] = m
		synced_at = int(Time.get_unix_time_from_system())
		_keep()
		changed.emit()
		return true
	if String(r.get("why", "")) == "newer":
		var p: Dictionary = await _call("te_peek", {"p_token": acct["token"]})
		if bool(p.get("ok", false)):
			_ask(p)
	return false


func pull() -> bool:
	if _busy:
		return false
	_busy = true
	var r: Dictionary = await _call("te_get", {"p_token": acct["token"]})
	_busy = false
	if not bool(r.get("ok", false)):
		return false
	var own: Dictionary = {}
	for k: String in MINE:
		if Career.d.has(k):
			own[k] = Career.d[k]
	if not SaveBundle.unpack(Marshalls.base64_to_raw(String(r["data"]))):
		main.hud.toast(tr("CL_E_BAD"), "alert")
		return false
	Career.load_file()
	for k: String in MINE:
		if own.has(k):
			Career.d[k] = own[k]
		else:
			Career.d.erase(k)
	Career.save_file()
	main.reload_saves()
	acct["rev"] = int(r["rev"])
	acct["mark"] = mark()
	synced_at = int(Time.get_unix_time_from_system())
	_keep()
	changed.emit()
	main.hud.toast(tr("CL_PULLED"))
	return true


func _line(n: Dictionary) -> String:
	return tr("CL_NOTE") % [n.get("co", "?"), n.get("day", "?"), int(n.get("lv", 1)), Msg.money(int(n.get("cash", 0))), float(n.get("h", 0.0))]


# 두 기기가 따로 나아갔다. 어느 쪽을 이을지는 사람이 고른다
func _ask(r: Dictionary) -> void:
	_set_status("ask")
	var there: Dictionary = r["note"] if r.get("note") is Dictionary else {}
	var ago: int = maxi(0, int((Time.get_unix_time_from_system() - float(r.get("saved_at", 0.0))) / 60.0))
	var when: String = tr("CL_AGO_M") % ago if ago < 60 else (tr("CL_AGO_H") % (ago / 60) if ago < 2880 else tr("CL_AGO_D") % (ago / 1440))
	var body: String = "%s\n%s\n\n%s\n%s\n\n%s" % [tr("CL_THERE") % [r.get("device", "?"), when], _line(there), tr("CL_HERE"), _line(note()), tr("CL_ASK_B")]
	main.hud.choose(tr("CL_ASK"), body, [
		[tr("CL_TAKE"), func() -> void:
			_set_status("ok")
			await pull(), "Primary"],
		[tr("CL_KEEP"), func() -> void:
			_set_status("ok")
			acct["rev"] = int(r["rev"])
			await push(), ""]])


# ===== 아이디 적는 창 =====
# 브라우저에서는 진짜 입력칸을 띄운다. 그래야 휴대폰 자판, 한글, 암호 자동 채움이 제대로 된다
func open_form(mode: String) -> void:
	if OS.has_feature("web"):
		_web_form(mode)
	else:
		_native_form(mode)


func _try(mode: String, id: String, pw: String, again: String, done: Callable) -> void:
	if mode == "signup" and pw != again:
		done.call(tr("CL_E_AGAIN"))
		return
	var why: String = await erase(pw) if mode == "erase" else await enter(mode == "signup", id, pw, false)
	done.call("" if why == "" else tr("CL_E_" + why.to_upper()))
	if why == "":
		main.hud.toast(tr("CL_ERASED") if mode == "erase" else tr("CL_HELLO") % acct.get("id", ""))
		check()


func _native_form(mode: String) -> void:
	var id := LineEdit.new()
	id.placeholder_text = tr("CL_ID")
	id.max_length = 20
	var pw := LineEdit.new()
	var again := LineEdit.new()
	for e: Array in [[pw, "CL_PW"], [again, "CL_PW2"]]:
		e[0].placeholder_text = tr(e[1])
		e[0].secret = true
		e[0].max_length = 72
	var err: Label = UiKit.label(tr(HINT[mode]), "Dim", true)
	var parts: Array = [pw] if mode == "erase" else [id, pw]
	if mode == "signup":
		parts.append(again)
	for e: LineEdit in parts:
		e.custom_minimum_size.y = 44
	var go: Button = UiKit.button(tr("CL_" + mode.to_upper()), func() -> void:
		err.text = tr("CL_WAIT")
		_try(mode, id.text, pw.text, again.text, func(msg: String) -> void:
			if not is_instance_valid(err):
				return
			if msg == "":
				if status != "ask":
					main.hud._modal.visible = false
			else:
				err.text = msg), "Primary")
	parts.append_array([err, go, UiKit.button(tr("UI_CANCEL"), func() -> void: main.hud._modal.visible = false)])
	main.hud._open_modal(tr("CL_" + mode.to_upper()), "", parts)
	(parts[0] as LineEdit).grab_focus()


func _web_form(mode: String) -> void:
	var cb: JavaScriptObject = JavaScriptBridge.create_callback(func(a: Array) -> void:
		_try(mode, String(a[0]), String(a[1]), String(a[2]), func(msg: String) -> void:
			JavaScriptBridge.eval("window.teForm&&teForm(%s)" % JSON.stringify(msg), true)))
	_hold = [cb]
	JavaScriptBridge.get_interface("window").teSign = cb
	var t: Dictionary = {"fresh": mode == "signup", "erase": mode == "erase", "title": tr("CL_" + mode.to_upper()), "id": tr("CL_ID"), "pw": tr("CL_PW"), "pw2": tr("CL_PW2"), "rule": tr(HINT[mode]), "wait": tr("CL_WAIT"), "cancel": tr("UI_CANCEL")}
	JavaScriptBridge.eval("""(t=>{const E=(n,c,p)=>{const e=document.createElement(n);e.style.cssText=c;p&&p.appendChild(e);return e};
const w=E('div','position:fixed;inset:0;z-index:9;display:flex;align-items:flex-start;justify-content:center;overflow:auto;padding:max(24px,8vh) 16px 24px;background:rgba(5,12,20,.88);font:16px system-ui,sans-serif;color:#f2f5f9;touch-action:auto',document.body);
for(const n of ['touchstart','touchmove','touchend','pointerdown','keydown','keyup','keypress','wheel'])w.addEventListener(n,e=>e.stopPropagation());
const f=E('form','width:min(360px,100%%);background:#13202f;border-radius:16px;padding:20px;display:flex;flex-direction:column;gap:12px;box-sizing:border-box',w);
const h=E('div','font-weight:700;font-size:20px',f);h.textContent=t.title;
const I=(l,ty,n,ac)=>{const b=E('label','display:flex;flex-direction:column;gap:5px;font-size:14px;color:#b4c2d3',f);b.append(l);const i=E('input','font-size:17px;padding:12px;border-radius:10px;border:1px solid #3a5472;background:#0d1826;color:#fff;-webkit-user-select:text;user-select:text',b);i.type=ty;i.name=n;i.autocomplete=ac;i.required=true;i.autocapitalize='off';i.spellcheck=false;return i};
const i=t.erase?{value:''}:I(t.id,'text','username','username');i.maxLength=20;const p=I(t.pw,'password','password',t.fresh?'new-password':'current-password');const q=t.fresh?I(t.pw2,'password','password2','new-password'):null;
const m=E('div','font-size:14px;line-height:1.5;color:#b4c2d3',f);m.setAttribute('role','status');m.textContent=t.rule;
const B=(s,ty,c)=>{const b=E('button','padding:14px;border:0;border-radius:12px;font:600 16px system-ui;'+c,f);b.type=ty;b.textContent=s;return b};
const go=B(t.title,'submit','background:#ffc53d;color:#0d1826');const x=B(t.cancel,'button','background:#29425f;color:#f2f5f9');
const end=()=>{w.remove();window.teForm=null;const c=document.querySelector('canvas');c&&c.focus()};x.onclick=end;
window.teForm=s=>{if(!s)return end();m.textContent=s;m.style.color='#ff9d94';go.disabled=false;go.style.opacity=1};
f.onsubmit=e=>{e.preventDefault();go.disabled=true;go.style.opacity=.6;m.style.color='#b4c2d3';m.textContent=t.wait;window.teSign(i.value,p.value,q?q.value:'')};(t.erase?p:i).focus()})(%s)""" % JSON.stringify(t), true)
