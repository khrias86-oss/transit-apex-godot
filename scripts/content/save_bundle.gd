class_name SaveBundle
extends RefCounted

# 저장된 게임과 경력을 파일 하나로 묶어 다른 기기로 옮긴다.
# 브라우저는 오래 안 쓴 사이트의 저장을 지우기도 하므로 웹에서 특히 쓸모가 있다.

const MAGIC: String = "TTSV"
const LIMIT: int = 24 * 1024 * 1024
const NAMES: Array = ["career", "auto", "manual"]


static func _path(name: String) -> String:
	return {"career": Career.path, "auto": TycoonEngine.AUTOSAVE_PATH, "manual": TycoonEngine.SAVE_PATH}[name]


static func pack() -> PackedByteArray:
	var files: Dictionary = {}
	for n: String in NAMES:
		if FileAccess.file_exists(_path(n)):
			files[n] = FileAccess.get_file_as_bytes(_path(n))
	var out: PackedByteArray = MAGIC.to_ascii_buffer()
	out.append_array(var_to_bytes({"v": 1, "files": files}))
	return out


# 바깥에서 온 파일이므로 표식, 크기, 이름, 속까지 확인한 뒤에만 덮어쓴다. 쓰기 전의 것은 따로 남긴다
static func unpack(raw: PackedByteArray) -> bool:
	if raw.size() < 12 or raw.size() > LIMIT or raw.slice(0, 4).get_string_from_ascii() != MAGIC:
		return false
	var d: Variant = bytes_to_var(raw.slice(4))
	if not d is Dictionary or not (d as Dictionary).get("files") is Dictionary:
		return false
	var files: Dictionary = d["files"]
	for n: Variant in files:
		if not NAMES.has(n) or not files[n] is PackedByteArray:
			return false
	if files.has("career") and not bytes_to_var((files["career"] as PackedByteArray).slice(4)) is Dictionary:
		return false
	for n: String in files:
		if n != "career" and (files[n] as PackedByteArray).slice(0, 4).get_string_from_ascii() != SaveCodec.MAGIC:
			return false
	if files.is_empty():
		return false
	for n: String in files:
		if FileAccess.file_exists(_path(n)):
			DirAccess.copy_absolute(_path(n), _path(n) + ".before")
		var f: FileAccess = FileAccess.open(_path(n), FileAccess.WRITE)
		if f == null:
			return false
		f.store_buffer(files[n])
		f.close()
	return true


# ===== 브라우저 =====
static var _hold: Array = []     # 되부름은 붙들고 있지 않으면 사라진다


static func web_save() -> void:
	JavaScriptBridge.download_buffer(pack(), "transport-tycoon.ttsave", "application/octet-stream")


static func web_load(done: Callable) -> void:
	var got: JavaScriptObject = JavaScriptBridge.create_callback(func(args: Array) -> void:
		var raw: PackedByteArray = Marshalls.base64_to_raw(String(args[0])) if String(args[0]) != "" else PackedByteArray()
		done.call(unpack(raw)))
	_hold = [got]
	JavaScriptBridge.get_interface("window").ttLoaded = got
	# 브라우저는 사람이 직접 누른 단추에서만 파일 고르기를 연다. 그래서 화면 위에 진짜 단추를 하나 띄운다
	JavaScriptBridge.eval("""(()=>{const w=document.createElement('div');w.id='ttpick';
w.style.cssText='position:fixed;inset:0;z-index:9;display:flex;flex-direction:column;gap:14px;align-items:center;justify-content:center;background:rgba(5,12,20,.86);font:600 17px system-ui,sans-serif';
const css='min-width:240px;padding:15px 22px;border:0;border-radius:12px;text-align:center;font:inherit;box-sizing:border-box;cursor:pointer;';
const l=document.createElement('label');l.textContent=%s;l.style.cssText=css+'background:#ffc53d;color:#0d1826';
const i=document.createElement('input');i.type='file';i.style.cssText='position:absolute;opacity:0;width:1px;height:1px';l.appendChild(i);
const x=document.createElement('button');x.textContent=%s;x.style.cssText=css+'background:#29425f;color:#f2f5f9';x.onclick=()=>w.remove();
i.onchange=()=>{const f=i.files[0];w.remove();if(!f)return;if(f.size>%d){window.ttLoaded('');return;}
const r=new FileReader();r.onload=()=>window.ttLoaded(String(r.result).split(',')[1]||'');r.onerror=()=>window.ttLoaded('');r.readAsDataURL(f);};
w.append(l,x);document.body.appendChild(w);})()""" % [JSON.stringify(TranslationServer.translate("UI_S_CHOOSE")), JSON.stringify(TranslationServer.translate("UI_CANCEL")), LIMIT], true)
