extends RefCounted

# 제조업. 공장의 절반 이상을 가지면 경영권을 얻는다. 기술 개발과 가치사슬 시너지는 여기서 계산한다.
# 시너지는 원료를 만드는 우리 공장에서 우리 노선으로 실제로 날라 왔을 때만 붙는다. 그래서 운송이 중심에 남는다.

const ID: String = "mfg"
const RULES: Dictionary = {
	"RND_START": {"branch": ["str", true, ["yield", "quality", "green"]]},
	"RND_AUTO": {"on": ["bool", true, []]}
}
# 기술 갈래마다 다섯 단계. 단계가 오를수록 비싸고 오래 걸린다
const BRANCH: Dictionary = {
	"yield": {"step": 0.07, "cost": 180000, "months": 8},     # 생산량
	"quality": {"step": 0.05, "cost": 220000, "months": 10},  # 우리 공장 제품의 운임
	"green": {"step": 0.16, "cost": 160000, "months": 9}      # 탄소 규제 부담 줄이기
}
const TOP: int = 5
const LINK_BONUS: float = 0.12     # 이어진 단계마다 공장 이익
const LINK_MAX: int = 3
const FRESH_MONTHS: int = 4        # 이 안에 날라 온 원료만 이어진 것으로 친다


static func fresh(_eng: TycoonEngine) -> Dictionary:
	return {"level": {"yield": 0, "quality": 0, "green": 0}, "job": {}, "auto": false, "links": {}, "spent": 0}


static func worth(_eng: TycoonEngine) -> int:
	return 0


static func level(eng: TycoonEngine, branch: String) -> int:
	return int(((eng.state.get("ext", {}) as Dictionary).get(ID, {}) as Dictionary).get("level", {}).get(branch, 0))


static func cost_of(eng: TycoonEngine, branch: String) -> int:
	return int(float(BRANCH[branch]["cost"]) * pow(1.75, float(level(eng, branch))))


static func owns(ind: Dictionary) -> bool:
	return int(ind["owner_shares"].get("player", 0)) >= 50


static func plants(eng: TycoonEngine) -> Array:
	return (eng.state["industries"] as Array).filter(owns)


static func handle(eng: TycoonEngine, comp: Dictionary, cmd: Dictionary) -> Dictionary:
	if not comp["is_human"]:
		return Msg.fail("ERR_INVALID_COMPANY")
	var d: Dictionary = Ext.data(eng, ID)
	if cmd["type"] == "RND_AUTO":
		d["auto"] = cmd["on"]
		return Msg.ok("MSG_RND_AUTO_ON" if cmd["on"] else "MSG_RND_AUTO_OFF")
	return _start(eng, comp, d, cmd["branch"])


static func _start(eng: TycoonEngine, comp: Dictionary, d: Dictionary, branch: String) -> Dictionary:
	if plants(eng).is_empty():
		return Msg.fail("ERR_RND_PLANT")
	if not (d["job"] as Dictionary).is_empty():
		return Msg.fail("ERR_RND_BUSY")
	if level(eng, branch) >= TOP:
		return Msg.fail("ERR_RND_TOP")
	var cost: int = cost_of(eng, branch)
	if int(comp["cash"]) < cost:
		return Msg.fail("ERR_NEED_CASH", [Msg.money(cost)])
	comp["cash"] -= cost
	d["spent"] += cost
	d["job"] = {"branch": branch, "left": int(BRANCH[branch]["months"]) + level(eng, branch) * 2}
	return Msg.ok("MSG_RND_START", ["@RND_" + branch.to_upper(), int(d["job"]["left"])])


# 공장 하나가 앞 단계 우리 공장과 몇 단계까지 이어져 있나(0~3)
static func chain(eng: TycoonEngine, ind: Dictionary, depth: int = 0, seen: Array = []) -> int:
	if depth >= LINK_MAX or not owns(ind) or seen.has(ind["id"]):
		return 0
	var d: Dictionary = (eng.state.get("ext", {}) as Dictionary).get(ID, {})
	var best: int = 0
	for src: String in (d.get("links", {}) as Dictionary).get(ind["id"], {}):
		if Ext.month_no(eng) - int(d["links"][ind["id"]][src]) > FRESH_MONTHS:
			continue
		var up: Dictionary = eng._find_industry(src)
		if not up.is_empty() and owns(up) and not seen.has(src) and src != ind["id"]:
			best = maxi(best, 1 + chain(eng, up, depth + 1, seen + [ind["id"]]))
	return best


# 업종을 바꾼 공장은 앞뒤 이음을 처음부터 다시 쌓는다
static func forget(eng: TycoonEngine, id: String) -> void:
	var links: Dictionary = Ext.data(eng, ID)["links"]
	links.erase(id)
	for dst: String in links:
		(links[dst] as Dictionary).erase(id)


static func on_delivery(eng: TycoonEngine, src_id: String, dst: Dictionary) -> void:
	if src_id == "" or not owns(dst):
		return
	var src: Dictionary = eng._find_industry(src_id)
	if src.is_empty() or not owns(src):
		return
	var d: Dictionary = Ext.data(eng, ID)
	(d["links"].get_or_add(dst["id"], {}) as Dictionary)[src_id] = Ext.month_no(eng)


static func output_mult(eng: TycoonEngine, ind: Dictionary) -> float:
	return 1.0 + float(BRANCH["yield"]["step"]) * float(level(eng, "yield")) if owns(ind) else 1.0


static func fare_mult(eng: TycoonEngine, src: Dictionary) -> float:
	return 1.0 + float(BRANCH["quality"]["step"]) * float(level(eng, "quality")) if not src.is_empty() and owns(src) else 1.0


static func profit_mult(eng: TycoonEngine, ind: Dictionary) -> float:
	return 1.0 + LINK_BONUS * float(chain(eng, ind))


static func carbon_mult(eng: TycoonEngine) -> float:
	return maxf(0.0, 1.0 - float(BRANCH["green"]["step"]) * float(level(eng, "green")))


static func month(eng: TycoonEngine) -> void:
	var d: Dictionary = Ext.data(eng, ID)
	var job: Dictionary = d["job"]
	if not job.is_empty():
		job["left"] = int(job["left"]) - 1
		if int(job["left"]) <= 0:
			d["level"][job["branch"]] += 1
			eng._push_news("NEWS_RND_DONE", ["@RND_" + String(job["branch"]).to_upper(), int(d["level"][job["branch"]])], "corporate")
			d["job"] = {}
	elif d["auto"]:
		# 맡겨 두기: 가장 싼 갈래를 고르고, 현금이 넉넉할 때만 시작한다
		var best: String = ""
		for b: String in BRANCH:
			if level(eng, b) < TOP and (best == "" or cost_of(eng, b) < cost_of(eng, best)):
				best = b
		if best != "" and int(eng.get_player()["cash"]) > cost_of(eng, best) * 5:
			_start(eng, eng.get_player(), d, best)
