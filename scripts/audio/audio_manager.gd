class_name AudioManager
extends Node

# 음악, 주변 소리, 차량 소리, 효과음. 소리 파일은 모두 tools/audio/make_audio.py가 만든 것이다.
# 주변 소리는 카메라 높이와 아래 땅에 따라 섞이고, 차량 소리는 가까운 몇 대만 낸다.

const DIR: String = "res://assets/audio/"
const SFX: Dictionary = {"ui_click": "sfx_click", "build_rail": "sfx_build", "build_station": "sfx_station", "cash": "sfx_cash", "fanfare": "sfx_goal", "error": "sfx_error", "horn": "horn_diesel", "bulldoze": "sfx_bulldoze"}
const MUSIC: Dictionary = {1: "music_era1", 2: "music_era2", 3: "music_era3", 4: "music_era4", 5: "music_era4"}
const AMBS: Array = ["nature", "night", "city", "sea", "rain", "space", "factory"]
const NEAR: float = 46.0       # 차량 소리가 들리는 거리
const VOICES: int = 5
const REST: float = 38.0       # 곡과 곡 사이의 쉼(초)

var muted: bool = false:
	set(v):
		muted = v
		AudioServer.set_bus_mute(0, v)
var levels: Dictionary = {"music": 0.7, "world": 0.9, "sfx": 0.9}

var engine: TycoonEngine
var world: WorldBuilder3D
var rig: CameraRig3D
var fleet: FleetView

var _shots: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _song: String = ""
var _rest: float = 0.0
var _amb: Dictionary = {}
var _want: Dictionary = {}
var _voices: Array = []
var _scan: float = 0.0
var _last_state: Dictionary = {}
var _thunder: float = 9.0
var _cache: Dictionary = {}


func _ready() -> void:
	for b: String in ["Music", "World", "Sfx"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	set_levels(levels)
	for _i: int in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_shots.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM   # 웹에서 노래 전체를 풀어 두지 않고 흘려 듣는다
	_music.finished.connect(func() -> void: _rest = REST; _song = "")
	add_child(_music)
	for _i: int in range(VOICES):
		var v := AudioStreamPlayer3D.new()
		v.bus = "World"
		v.unit_size = 7.0
		v.max_distance = NEAR * 1.3
		v.attenuation_filter_cutoff_hz = 9000.0
		add_child(v)
		_voices.append({"node": v, "id": "", "sound": ""})


func set_levels(l: Dictionary) -> void:
	levels.merge(l, true)
	for pair: Array in [["Music", "music"], ["World", "world"], ["Sfx", "sfx"]]:
		var i: int = AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, float(levels[pair[1]]))))
		AudioServer.set_bus_mute(i, float(levels[pair[1]]) <= 0.001)


func bind(eng: TycoonEngine, wb: WorldBuilder3D, cam: CameraRig3D, fv: FleetView) -> void:
	engine = eng
	world = wb
	rig = cam
	fleet = fv


func _load(name: String, looping: bool) -> AudioStream:
	if not _cache.has(name):
		var s: AudioStream = load(DIR + name + ".ogg") if ResourceLoader.exists(DIR + name + ".ogg") else null
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = looping
		_cache[name] = s
	return _cache[name]


func play(sfx: String, vol_db: float = -7.0, pitch: float = 1.0) -> void:
	var s: AudioStream = _load(SFX.get(sfx, sfx), false)
	if muted or s == null:
		return
	var use: AudioStreamPlayer = _shots[0]
	for p: AudioStreamPlayer in _shots:
		if not p.playing:
			use = p
			break
	use.stream = s
	use.volume_db = vol_db
	use.pitch_scale = pitch
	use.play()


# ===== 음악 =====
func _music_step(delta: float, title: bool) -> void:
	var want: String = "music_title" if title else ("music_space" if Lands.world(engine) == "space" else String(MUSIC[clampi(int(engine.state["era"]), 1, 5)]))
	if _song != "" and _song != want:
		# 시대나 화면이 바뀌면 천천히 줄이고 갈아탄다
		_music.volume_db -= delta * 14.0
		if _music.volume_db < -40.0:
			_music.stop()
			_song = ""
			_rest = 0.5
	elif _song == "":
		_rest -= delta
		if _rest <= 0.0:
			_song = want
			_music.stream = _load(want, title)
			_music.volume_db = -9.0
			_music.play()
	elif _music.volume_db < -9.0:
		_music.volume_db = minf(-9.0, _music.volume_db + delta * 14.0)


# ===== 주변 소리 =====
func _measure() -> void:
	for a: String in AMBS:
		_want[a] = 0.0
	var c: Vector2i = world.world_to_grid(rig.target_pos)
	var close: float = clampf(1.0 - (rig.distance - 14.0) / 110.0, 0.0, 1.0)
	var town: float = 0.0
	var sea: float = 0.0
	var green: float = 0.0
	var plant: float = 0.0
	var n: float = 0.0
	var r: int = 6
	for dy: int in range(-r, r + 1, 2):
		for dx: int in range(-r, r + 1, 2):
			var q := c + Vector2i(dx, dy)
			if not world.on_map(Vector2(q)):
				sea += 1.0
				n += 1.0
				continue
			var t: Dictionary = engine.tile_at(q)
			n += 1.0
			town += 1.0 if t["town_id"] != "" or t.get("lot", "") != "" else 0.0
			sea += 1.0 if t["terrain"] == "water" else 0.0
			plant += 1.0 if t["industry_id"] != "" else 0.0
			green += 1.0 if t["terrain"] in ["grass", "forest", "hill"] else 0.0
	var night: float = rig.sky.get_night_factor() if rig.sky != null else 0.0
	if Lands.world(engine) == "space":
		_want["space"] = 0.7
		_want["factory"] = clampf(plant / n * 6.0, 0.0, 1.0) * close * 0.35
		return
	_want["city"] = clampf(town / n * 1.6, 0.0, 1.0) * close * lerpf(1.0, 0.5, night)
	_want["sea"] = clampf(sea / n * 1.7, 0.0, 1.0) * lerpf(0.35, 1.0, close)
	_want["factory"] = clampf(plant / n * 5.0, 0.0, 1.0) * close * 0.7
	_want["nature"] = clampf(green / n, 0.0, 1.0) * lerpf(0.35, 0.9, close) * (1.0 - night) * (1.0 - float(_want["city"]) * 0.6)
	_want["night"] = clampf(green / n + 0.2, 0.0, 1.0) * night * 0.8
	var wx: String = String(engine.state["weather"])
	_want["rain"] = 0.8 if wx in ["rain", "storm"] else 0.0
	if _want["rain"] > 0.0:
		_want["nature"] *= 0.3
		_want["night"] *= 0.2


func _amb_step(delta: float) -> void:
	for a: String in AMBS:
		var w: float = _want.get(a, 0.0)
		if not _amb.has(a):
			if w < 0.02:
				continue
			var p := AudioStreamPlayer.new()
			p.bus = "World"
			p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
			p.stream = _load("amb_" + a, true)
			p.volume_db = -60.0
			add_child(p)
			p.play(randf() * 10.0)
			_amb[a] = {"node": p, "v": 0.0}
		var rec: Dictionary = _amb[a]
		rec["v"] = move_toward(float(rec["v"]), w, delta * 0.7)
		var node: AudioStreamPlayer = rec["node"]
		node.volume_db = linear_to_db(maxf(0.0005, float(rec["v"]))) - 9.0
		# 바뀔 때만 건드린다. 웹에서는 같은 값을 다시 넣어도 소리 전체를 새로 복사해서, 매 화면 수십 MB가 샜다(아이폰이 꺼진 원인)
		var hush: bool = float(rec["v"]) < 0.004
		if node.stream_paused != hush:
			node.stream_paused = hush


# ===== 차량 =====
static func sound_of(v: Dictionary) -> String:
	match String(GameData.get_vehicle_spec(v["spec_id"]).get("look", "")):
		"steam": return "veh_steam"
		"diesel": return "veh_diesel"
		"electric", "hsr", "space", "pod": return "veh_electric"
		"bus", "truck": return "veh_electric" if String(v["spec_id"]).contains("_ev_") else "veh_truck"
		"rover": return "veh_electric"
		"ship", "ferry": return "veh_ship"
		"plane": return "veh_prop" if v["spec_id"] == "air_prop_1" else "veh_jet"
	return "veh_jet"


static func horn_of(v: Dictionary) -> String:
	match String(GameData.get_vehicle_spec(v["spec_id"]).get("look", "")):
		"steam": return "horn_steam"
		"diesel": return "horn_diesel"
		"electric", "hsr": return "horn_electric"
		"ship", "ferry": return "horn_ship"
	return ""


func _pick_vehicles() -> void:
	var ear: Vector3 = rig.camera.global_position
	var near: Array = []
	for v: Dictionary in engine.state["vehicles"]:
		var at: Vector3 = fleet.position_of(v["id"])
		var d: float = at.distance_to(ear)
		if d < NEAR:
			near.append([d, v["id"], sound_of(v), v])
		# 역을 떠날 때 짧게 울린다
		var was: String = _last_state.get(v["id"], "")
		if was == "loading" and v["state"] == "moving" and d < NEAR * 0.9:
			var h: String = horn_of(v)
			if h != "" and randf() < 0.5:
				play(h, -13.0 - d * 0.35, randf_range(0.97, 1.03))
		_last_state[v["id"]] = v["state"]
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	near = near.slice(0, VOICES)
	var ids: Array = near.map(func(x: Array) -> String: return x[1])
	for rec: Dictionary in _voices:
		if rec["id"] != "" and not ids.has(rec["id"]):
			rec["id"] = ""
	for x: Array in near:
		if _voices.any(func(r: Dictionary) -> bool: return r["id"] == x[1]):
			continue
		for rec: Dictionary in _voices:
			if rec["id"] == "":
				rec["id"] = x[1]
				var node: AudioStreamPlayer3D = rec["node"]
				node.stream = _load(x[2], true)
				node.volume_db = -40.0
				node.play(randf() * 3.0)
				break


func _voice_step(delta: float) -> void:
	for rec: Dictionary in _voices:
		var node: AudioStreamPlayer3D = rec["node"]
		if rec["id"] == "":
			if node.playing:
				node.volume_db -= delta * 60.0
				if node.volume_db < -50.0:
					node.stop()
			continue
		node.global_position = fleet.position_of(rec["id"])
		var pace: float = fleet.speed_of(rec["id"])     # 월드 단위/초
		var run: float = clampf(pace / 9.0, 0.0, 1.6)
		var steam: bool = node.stream == _load("veh_steam", true)
		node.pitch_scale = lerpf(node.pitch_scale, (0.35 + run * 1.1) if steam else (0.72 + run * 0.55), clampf(delta * 3.0, 0.0, 1.0))
		var idle: float = -30.0 if steam else -17.0
		node.volume_db = lerpf(node.volume_db, lerpf(idle, -5.0, clampf(pace / 3.0, 0.0, 1.0)), clampf(delta * 3.0, 0.0, 1.0))


func _process(delta: float) -> void:
	if engine == null or muted or rig == null or rig.camera == null:
		return
	var hud: HudController = get_parent().get("hud")
	_music_step(delta, hud != null and hud.title.visible)
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.3
		_measure()
		_pick_vehicles()
		if engine.state["weather"] == "storm":
			_thunder -= 0.3
			if _thunder <= 0.0:
				_thunder = randf_range(6.0, 18.0)
				play("sfx_thunder", randf_range(-12.0, -5.0), randf_range(0.85, 1.1))
	if int(engine.state["speed"]) == 0:
		for rec: Dictionary in _voices:
			rec["id"] = ""
	_amb_step(delta)
	_voice_step(delta)
