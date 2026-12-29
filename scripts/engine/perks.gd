class_name Perks
extends RefCounted

# 경영 철학. 경력이 쌓이면 열리고, 새 게임을 시작할 때 몇 가지를 고른다. 효과는 새 게임 설정에 적혀 저장과 재현에 그대로 남는다.
const LIST: Dictionary = {
	"mason": {"level": 2, "kind": "build", "mult": 0.93, "name": {"ko": "선로 장인", "en": "Track Mason"}, "text": {"ko": "선로와 도로 건설비 7% 절감", "en": "Track and road costs -7%"}},
	"clock": {"level": 3, "kind": "load", "mult": 0.85, "name": {"ko": "시계공", "en": "Clockmaker"}, "text": {"ko": "정차 시간 15% 단축", "en": "Station stops 15% shorter"}},
	"host": {"level": 5, "kind": "fare_pax", "mult": 1.06, "name": {"ko": "환대", "en": "Hospitality"}, "text": {"ko": "여객 운임 6% 증가", "en": "Passenger fares +6%"}},
	"hauler": {"level": 7, "kind": "fare_freight", "mult": 1.06, "name": {"ko": "짐꾼의 자부심", "en": "Hauler's Pride"}, "text": {"ko": "화물 운임 6% 증가", "en": "Freight fares +6%"}},
	"thrift": {"level": 9, "kind": "run", "mult": 0.93, "name": {"ko": "검소함", "en": "Thrift"}, "text": {"ko": "차량 운영비 7% 절감", "en": "Running costs -7%"}},
	"seed": {"level": 11, "kind": "start_cash", "mult": 1.2, "name": {"ko": "든든한 종잣돈", "en": "Seed Money"}, "text": {"ko": "시작 자금 20% 증가", "en": "Starting cash +20%"}},
	"swift": {"level": 14, "kind": "speed", "mult": 1.05, "name": {"ko": "바람길", "en": "Tailwind"}, "text": {"ko": "모든 차량 속도 5% 증가", "en": "All vehicles 5% faster"}},
	"mayor": {"level": 17, "kind": "growth", "mult": 1.25, "name": {"ko": "시장의 친구", "en": "Friend of the Mayor"}, "text": {"ko": "연결된 도시 성장 25% 증가", "en": "Linked cities grow 25% faster"}},
	"banker": {"level": 20, "kind": "interest", "mult": 0.8, "name": {"ko": "신용", "en": "Good Credit"}, "text": {"ko": "대출 이자 20% 절감", "en": "Loan interest -20%"}},
	"dream": {"level": 25, "kind": "fare_pax", "mult": 1.12, "name": {"ko": "세기의 노선", "en": "Line of the Century"}, "text": {"ko": "여객 운임 12% 증가", "en": "Passenger fares +12%"}}
}


# 경력 단계마다 동시에 고를 수 있는 수
static func slots(level: int) -> int:
	return 1 + int(level >= 8) + int(level >= 16) if level >= 2 else 0


static func mult(eng: TycoonEngine, cid: String, kind: String) -> float:
	if cid != "player":
		return 1.0
	var m: float = 1.0
	for id: String in (eng.state["config"] as Dictionary).get("perks", []):
		if LIST.has(id) and LIST[id]["kind"] == kind:
			m *= float(LIST[id]["mult"])
	# 연구소의 기술과 임원의 솜씨도 같은 자리에서 곱한다
	var ext: Dictionary = eng.state.get("ext", {})
	for id: String in ["lab", "staff"]:
		if ext.has(id):
			m *= float((ext[id]["fx"] as Dictionary).get(kind, 1.0))
	return m
