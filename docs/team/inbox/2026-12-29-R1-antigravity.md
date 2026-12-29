# R1 보고 (Antigravity, Mac 명령줄)

- 브랜치: `ag-R1`
- 대상: `scripts/engine/*.gd`(28개), `scripts/ext/*.gd`(8개), `scripts/content/*.gd`(11개), 호출부 규칙 대조(`scripts/main.gd`, `scripts/ui/*`, `scripts/subgame/*`, `scripts/arcade/*`, `scripts/world/*`, `scripts/vehicles/*`)
- 코드 수정 없음(카드의 '고칠 파일' 제한 준수).

## 찾은 버그 (심각도순)

### 1. 구 저장(v1·v2) 불러오기 후 모든 기존 역의 `cover`가 빈 사전으로 남아 여객·우편 공급과 도시 연결이 끊김
- 파일과 줄: `scripts/engine/save_codec.gd:46-55`, `scripts/engine/save_codec.gd:138-146` (영향: `scripts/engine/supply_system.gd:26-28`, `109`, `scripts/engine/goal_system.gd:127`)
- 재현과 틀린 값: v1(레거시 JSON) 또는 v2 저장을 `load_from_file`로 불러오면 `_from_v2`가 기존 역마다 `"cover": {}`만 채우고 `BuildSystem.refresh_station_catchment`를 부르지 않는다. 이후 `SupplySystem.produce_daily`가 `st["cover"].get(town["id"], 0.0)`로 `0.0`을 얻어 모든 기존 역에 여객·우편 생산이 `0`이 되고, `SupplySystem.credit_town`과 `GoalSystem.connected_towns`도 기존 역 전체를 미연결로 처리한다(작은 지도는 도시 `lots` 성장이 없어 시대가 바뀌지 않는 한 영구 복구 불가).
- 고치는 방법: `SaveCodec.read`에서 `version < 3` 변환을 거친 경우 `eng.state["stations"]` 전체에 `BuildSystem.refresh_station_catchment(eng, st)`를 호출한다.
- 심각도: 높음
- 확신: 확인함

### 2. 다칸 역(2~8칸 철도역·5×4 공항)의 `path` 밖 칸을 철거하면 운행 중인 역이 삭제되어 노선에 끊긴 `station_id`가 남음
- 파일과 줄: `scripts/engine/build_system.gd:307-318` (연쇄 오류: `scripts/engine/ai_system.gd:66-67`, `119-121`)
- 재현과 틀린 값: 큰 지도(`width > 60`)에서 5×4 공항이나 길이 3 이상 종착 철도역에 노선을 연결한 뒤, 중심 `(st["x"], st["y"])`가 아닌 `route["path"]` 밖의 역 칸 `pos`에 `BULLDOZE`를 보내면 `routes_using(eng, pos)`가 빈 배열을 돌려 통과한다. 역이 `state["stations"]`에서 지워지지만 노선의 `station_ids`에는 지워진 id가 남아 영구 단절되고, 역 칸의 `fast_rail`·`fast_road`·`damaged`도 남는다. AI 노선에 지워진 `station_id`가 남으면 `AiSystem._manage_lines`(66줄)와 `rank_pairs`(119-121줄)가 빈 `{}`에서 `["waiting"]`/`["x"]`를 인덱싱해 런타임 오류가 난다.
- 고치는 방법: `cmd_bulldoze`의 역 사용 검사를 `routes_using(eng, pos)` 대신 전체 노선의 `station_ids.has(st["id"])`와 `cells_of(st)` 검사로 바꾸고, 철거 시 `fast_rail`·`fast_road`·`damaged`도 초기화한다.
- 심각도: 높음
- 확신: 확인함

### 3. 경쟁사 파산(`_liquidate`) 시 다칸 역의 중심 외 칸에 지워진 `station_id`가 남고, 타사 도로 노선·도로 속성이 정리되지 않음
- 파일과 줄: `scripts/engine/finance_system.gd:332-355`
- 재현과 틀린 값: 큰 지도에서 다칸 역·공항·고속도로·교량을 보유한 AI 경쟁사가 파산해 `_liquidate`가 실행되면:
  1. 341줄이 중심 칸 `(s["x"], s["y"])`의 `station_id`만 비워 `cells_of(s)`의 나머지 칸에 삭제된 `station_id`와 `st_axis`가 영구 잔존한다. 해당 칸은 건설(`ERR_SITE_BLOCKED`)·철거(`ERR_NOT_OWNER`)·경로 탐색(`-1`) 모두 영구 차단된다.
  2. 338줄이 `road_owner`만 지워 `fast_road`·도로 `bridge`/`tunnel`이 남고, 336줄은 타사 도로가 겹친 칸의 `bridge`/`tunnel`까지 지운다.
  3. 354줄이 `notify_infra_changed(cid)`로 파산한 회사 노선만 갱신하므로, 파산한 경쟁사의 도로를 지나던 플레이어·다른 AI의 도로 노선(`SmartPathfinder._can_traverse`가 타사 도로 통행 허용)이 끊기지 않고 도로 없는 땅을 계속 달린다.
- 고치는 방법: `_liquidate`에서 `BuildSystem.cells_of(s)` 전체의 `station_id`·`st_axis`를 비우고, `fast_road`와 교량·터널은 남은 소유자 유무를 확인해 정리한 뒤 `eng.notify_infra_changed("")`를 호출한다.
- 심각도: 높음
- 확신: 확인함

### 4. 우주 지도 산소 공장(`oxygen_plant`)이 수요처 없는 `hydrogen`을 계속 쌓아 역 평점 하락과 AI 차량 과다 구매를 일으킴
- 파일과 줄: `scripts/engine/game_data.gd:71`, `105` (영향: `scripts/engine/supply_system.gd:82-84`, `92-95`, `scripts/engine/ai_system.gd:65-69`)
- 재현과 틀린 값: 달·화성 지도에서 `oxygen_plant` 옆 역에 노선을 연결하면 `produces: ["oxygen", "hydrogen"]`에 따라 매일 두 화물이 역에 쌓인다. 그러나 `SPACE_ACCEPTED`와 모든 우주 산업(`world == "space"`) 중 `hydrogen`을 받는 곳이 전혀 없어 `st["waiting"]["hydrogen"]`이 상한 `320.0`에 고정된다. 이로 인해 역 평점의 혼잡 보정이 항상 `-10`(정상 `+18` 대비 `-28`점 손실)에 묶이고, `st["made"]`가 2배 부풀며, AI가 `piled == 320.0 > cap * 1.6`으로 판단해 쓸모없는 차량을 최대 5대까지 계속 추가 구매한다.
- 고치는 방법: `SPACE_ACCEPTED`나 우주 산업의 `accepts`에 `"hydrogen"`을 추가하거나, 우주 `oxygen_plant`의 `produces`에서 `"hydrogen"`을 제외한다.
- 심각도: 높음
- 확신: 확인함

### 5. 단선→복선 개량 시 `Traffic.reseat`가 열차 꼬리가 걸친 단선 칸을 `occ_run`에 복구하지 않아 정면 교착 가능
- 파일과 줄: `scripts/engine/traffic.gd:324-340`
- 재현과 틀린 값: 길이 2칸 이상 열차 A의 선두(`at`)가 새로 복선(`DOUBLE`)이 된 칸에 있고 꼬리(`at - dir` .. `at - (len-1)*dir`)는 아직 단선(`SINGLE`)에 걸친 상태에서 `RouteSystem.refresh` → `Traffic.reseat`가 불리면, `release_track`이 기존 `occ_run`을 지운 뒤 337줄 루프가 `at`에서 진행 방향 앞으로만 `SINGLE`을 훑어 `v["run"]`이 빈 배열로 남는다. 꼬리가 점유한 단선 칸의 `occ_run`이 비어 반대편 열차 B가 그 단선에 진입하고 A의 꼬리(`occ_body`)와 마주쳐 교착된다.
- 고치는 방법: `reseat`에서 `_occupy`가 점유한 꼬리 칸(`at`에서 뒤로 `tiles_of(v) - 1`칸) 중 `SINGLE`인 칸도 `occ_run`과 `v["run"]`에 함께 등록한다.
- 심각도: 높음
- 확신: 확인함

### 6. 외부 무역(`foreign_trade.gd`) 계약 체결·종료 시 항구·공항 인접 철도·도로 역의 `accepts`를 갱신하지 않음
- 파일과 줄: `scripts/ext/foreign_trade.gd:66-85`, `121`
- 재현과 틀린 값: `extra_accepts`(71-85줄)는 항구·공항 6칸 이내의 플레이어 철도·도로 역도 계약 화물을 받게 정의되어 있으나, `TRADE_SIGN`과 `_close`가 부르는 `refresh_gates`(66-68줄)는 `gates(eng)`(항구·공항만)만 `refresh_station_catchment`한다. 그 결과 (1) 계약 전부터 있던 인접 철도·도로 역은 `st["accepts"]`에 계약 화물이 추가되지 않아 열차·트럭이 수출 화물을 싣지 못하고, (2) 계약 중에 새로 지어진 인접 철도·도로 역은 계약 종료·파기 뒤에도 `st["accepts"]`에 그 화물이 영구히 남아 수요 없는 화물로 계속 운임을 번다.
- 고치는 방법: `refresh_gates`가 항구·공항뿐 아니라 인접한 플레이어 철도·도로 역까지 `refresh_station_catchment`하도록 바꾸고, 항구·공항 신설·철거 시에도 호출한다.
- 심각도: 높음
- 확신: 확인함

### 7. AI 적자 누적 달수(`bad_months`)가 한 달(300틱)에 최대 4번 계산되어 6개월보다 훨씬 빨리 노선을 닫음
- 파일과 줄: `scripts/engine/ai_system.gd:16-24`, `53-55`
- 재현과 틀린 값: 한 달은 300틱이지만 `AiSystem._think`는 난이도별 260/170/110/70틱마다 실행된다. 적자가 난 달(`last_rev < last_cost`) 동안 `_manage_lines`가 실행될 때마다 `r["bad_months"] += 1`을 하므로, `cutthroat`(70틱 주기)에서는 한 달 적자만으로 `bad_months`가 4까지 증가해 약 1.4개월(420틱) 만에 6개월 기준(`>= 6`)을 넘어 노선을 삭제한다(`aggressive` 약 2.2개월, `balanced` 약 3.4개월).
- 고치는 방법: `r["bad_months"]` 갱신을 `_manage_lines`에서 제거하고 `FinanceSystem.settle_month`의 월말 노선 정산에서 달마다 1회만 계산한다.
- 심각도: 중간
- 확신: 확인함

### 8. 자유 플레이에서 경영 철학 '든든한 종잣돈'(`seed`, 시작 자금 +20%)이 적용되지 않음
- 파일과 줄: `scripts/engine/tycoon_engine.gd:66-68`, `scripts/engine/mission_system.gd:8-12`, `scripts/engine/perks.gd:11`
- 재현과 틀린 값: `perks: ["seed"]`를 고르고 자유 플레이(`mission == ""`)를 시작하면 `MissionSystem.begin`이 10줄에서 바로 돌아가고, `TycoonEngine.new_game`은 시작 자금에 `Perks.mult(self, "player", "start_cash")`를 곱하지 않아 기대값 `$864,000` 대신 `$720,000`으로 시작한다(시대 1 기준).
- 고치는 방법: `TycoonEngine.new_game`에서 플레이어 초기 현금을 정할 때(또는 `MissionSystem.begin`의 자유 플레이 분기에서) `Perks.mult(self, "player", "start_cash")`를 곱한다.
- 심각도: 중간
- 확신: 확인함

### 9. 고속선로(`fast_rail`) 월 유지비가 0원으로 누락되고, 자산 평가(`hard_assets`)에 유지비 상수 `90`이 잘못 들어감
- 파일과 줄: `scripts/engine/finance_system.gd:18-22`, `251-256` (비교: `scripts/engine/balance.gd:60`, `scripts/engine/line_planner.gd:325-327`)
- 재현과 틀린 값: 고속선로를 지으면 `LinePlanner` 견적은 칸당 `Balance.UPKEEP_FAST`(90)를 포함하지만, `FinanceSystem.monthly_upkeep` 251-253줄은 `fast_rail`에 `UPKEEP_FAST`를 더하지 않아 매달 유지비가 적게 빠진다(`fast_road`는 255줄에서 정상 청구). 반대로 `FinanceSystem.hard_assets` 19줄은 `fast_rail` 건설비 차액 대신 월 유지비 상수 `Balance.UPKEEP_FAST`(90)를 더해 자산가치가 과소 계산된다(`fast_road`도 21줄에서 일반 도로 건설비 3,200만 반영됨).
- 고치는 방법: `monthly_upkeep`의 철도 분기에 `(Balance.UPKEEP_FAST if t.get("fast_rail", false) else 0)`를 추가하고, `hard_assets`에는 `GameData.COSTS["rail_fast"]`와 `GameData.COSTS["road_fast"]`를 반영한다.
- 심각도: 중간
- 확신: 확인함

### 10. 우주 지도(달·화성)에서도 지구 날씨·지구 산업·지구 차량·지구 해외 무역이 막히지 않음
- 파일과 줄: `scripts/engine/event_system.gd:23-44`, `scripts/engine/industry_system.gd:86-91`, `scripts/engine/ops_system.gd:11-18`, `scripts/ext/foreign_trade.gd:126-156` (참고 UI: `scripts/ui/panels.gd:94-97`)
- 재현과 틀린 값:
  1. 달(`airless: 1.0`)·화성 지도에서 `EventSystem.on_day`가 `Lands.world(eng)`를 검사하지 않아 비·눈·폭풍이 발생하고 차량 속도가 최대 28% 떨어지며 폭풍 선로 피해가 난다.
  2. 시대 5에서 `FUND_INDUSTRY`와 `BUY_VEHICLE`이 `world`를 검사하지 않아 우주 지도에 지구 산업(탄광·농장 등)과 지구 차량(증기기관차·버스·제트기 등)을, 지구 지도에 우주 산업·차량을 만들 수 있다(`panels.gd:94`도 `world`를 거르지 않고 노출).
  3. 우주 지도에서 `foreign_trade.month`가 그대로 돌아 부산·함부르크·오사카 등 지구 도시의 수출 주문이 달·화성에 들어온다.
- 고치는 방법: `EventSystem.on_day`에서 우주 지도 날씨 규칙을 분리하고, `cmd_fund_industry`·`cmd_buy_vehicle`에 `world` 일치 검사를 추가하며, `foreign_trade.month`는 우주 지도에서 건너뛴다.
- 심각도: 중간
- 확신: 확인함

### 11. 적대적 인수(`cmd_hostile_takeover`)와 파산 후 공장 우선권·보조금·비활성 주주 배당 처리 누락
- 파일과 줄: `scripts/engine/finance_system.gd:227-236`, `386-393`, `scripts/engine/ops_system.gd:283-288`
- 재현과 틀린 값:
  1. 플레이어 25% + 경쟁사 25% 지분을 가진 공장이 있을 때 그 경쟁사를 인수하면 플레이어 지분이 50%가 되지만, 234줄은 `priority_company == target_id`만 옮겨 합산 50% 이상이어도 `priority_company`가 빈 문자열로 남는다.
  2. 경쟁사가 따낸 보조금(`sub["awarded_to"] == target_id`)이 인수·파산 뒤에도 그대로 남아 만료 때까지 아무 회사도 보조금을 받지 못한다.
  3. `settle_quarter` 386-393줄은 주식 배당 시 주주 회사 `h["active"]`를 확인하지 않아(공장 배당 373줄과 불일치), 비활성 회사가 주주로 남아 있으면 발행사 현금만 빠지고 죽은 회사로 사라진다.
- 고치는 방법: 인수 시 합산 지분이 50% 이상이면 `priority_company`를 갱신하고, 인수·파산 시 `subsidies`의 `awarded_to`를 이전/초기화하며, `settle_quarter` 주식 배당에서 `not h["active"]`를 건너뛴다.
- 심각도: 중간
- 확신: 확인함

### 12. 직접 운전 중인 차량이 매각·노선 삭제·되돌리기·노선 단절되어도 `state["driving"]`이 남음
- 파일과 줄: `scripts/engine/drive_system.gd:14-35`, `scripts/engine/ops_system.gd:41-52`, `scripts/engine/route_system.gd:44-60`, `155-161`, `scripts/engine/build_system.gd:271-281`
- 재현과 틀린 값: `START_DRIVING`으로 차량을 모는 중 해당 차량을 `SELL_VEHICLE`·`DELETE_ROUTE`·`UNDO`로 없애거나 선로 철거로 `stranded` 상태가 되어도 `eng.state["driving"]`이 지워지지 않는다. 엔진에서 `DRIVE_CONTROL`·`STOP_DRIVING`이 지워진 차량 id에 대해 계속 `ok: true`를 반환하고, `stranded` 상태에서는 `main.gd:560-578`이 차량이 목록에 남아 있다고 보고 운전 모드를 끝내지 못한다.
- 고치는 방법: `DriveSystem.clear_if(eng, vehicle_id)`를 추가해 차량 삭제(`cmd_sell_vehicle`, `cmd_delete_route`, `cmd_undo`)와 단절(`RouteSystem._strand`) 시 호출한다.
- 심각도: 중간
- 확신: 확인함

### 13. 제조 가치사슬(`manufacturing.gd`)에서 공장 전환(retrofit) 후 `links` 미정리·순환 미검사로 2개 공장으로 3단계 시너지(+36%) 가능
- 파일과 줄: `scripts/ext/manufacturing.gd:74-85`, `scripts/engine/industry_system.gd:60-79`
- 재현과 틀린 값: 플레이어가 지분 50% 이상을 가진 농장 A→목장 B로 곡물을 배달해 `links[B][A]`를 남긴 뒤, 4개월 안에 A를 목장·B를 농장으로 `RETROFIT_INDUSTRY`하고 B→A로 곡물을 배달하면 `links[A][B]`도 기록된다. `chain()`은 방문 집합 없이 `depth < 3`까지 재귀해 `B→A→B→A` 순환을 3단계로 계산하여 이익 `+36%`와 3단계 가치사슬 업적을 얻는다(운송 도중 단일 공장을 전환하면 자기 루프 `links[A][A]`도 가능).
- 고치는 방법: `chain()`에 방문 집합(`visited`)을 넘겨 순환을 막고, `cmd_retrofit_industry`에서 해당 공장의 `links` 항목을 지운다.
- 심각도: 낮음
- 확신: 확인함

### 14. 분기 시세 변동(`EventSystem.on_quarter`)이 정렬되지 않은 `market_mult.keys()` 순서로 난수를 소비함
- 파일과 줄: `scripts/engine/event_system.gd:129-131` (비교: `113-114`, `scripts/engine/save_codec.gd:142`)
- 재현과 틀린 값: `on_quarter`가 `eng.state["market_mult"].keys()`를 정렬 없이 순회하며 `eng.rng.randf_range(-0.08, 0.08)`를 호출한다. 구 저장(v2→v3 변환의 `get_or_add`나 JSON 저장)에서 키 삽입 순서가 달라지면 같은 시드·같은 난수 상태에서도 화물별 시세 변동과 이후 난수 결과가 달라진다.
- 고치는 방법: `_offer_subsidy`(113-114줄)처럼 `keys`를 복사해 `sort()`한 뒤 순회한다.
- 심각도: 낮음
- 확신: 확인함

### 15. 도전 과제 금지 수단(`Trials.banned`) 검사가 `BUY_VEHICLE`에 걸리지 않음
- 파일과 줄: `scripts/engine/tycoon_engine.gd:181-183`, `scripts/engine/ops_system.gd:7-18`
- 재현과 틀린 값: `dispatch`는 명령의 `mode`·`kind` 필드로만 `Trials.banned`를 검사한다. `BUY_VEHICLE`은 `route_id`와 `spec_id`만 가져 검사를 통과하므로, 수단 금지 도전 과제(`wheels`·`steel`·`skyward`)에서 경쟁사가 만든 금지 수단 노선을 `HOSTILE_TAKEOVER`로 인수하면 금지된 수단의 차량을 새로 살 수 있다.
- 고치는 방법: `OpsSystem.cmd_buy_vehicle`에서 `Trials.banned(eng, comp["id"], spec["mode"])`를 확인해 `ERR_BANNED`를 반환한다.
- 심각도: 낮음
- 확신: 확인함

---

## 한 일
- `scripts/engine/*.gd`(28개), `scripts/ext/*.gd`(8개), `scripts/content/*.gd`(11개) 전체를 읽고 R1 점검 항목(0 나눗셈, 끊긴 id, 저장·불러오기 불일치, 돈 누수·생성, 같은 달 중복 계산, 자릿수 넘침, 미정렬 사전 순회, 우주 지도 전용 오류, 경쟁사 파산·합병 처리)을 전수 확인했다.
- `scripts/main.gd`, `scripts/ui/*`, `scripts/subgame/*`, `scripts/arcade/*`, `scripts/world/*`, `scripts/vehicles/*`를 대조해 `AGENTS.md` 규칙(엔진 상태는 `dispatch`로만 변경, 화면이 보상·회사 ID를 정하지 않음)을 확인했고 위반은 발견되지 않았다.
- 0 나눗셈과 정수 넘침 경로도 전체 `/`·`%` 연산 및 저장 코덱 크기 제한 기준으로 점검했고 실제 오류 경로는 없었다.
- 확인한 15건의 버그를 심각도순으로 정리했다(코드는 수정하지 않음).
- `tools/ag/test.sh`를 실행해 기존 단위 시험 전체 통과(Tests 133, Passing Tests 133, Asserts 10510, SCRIPT ERROR 0)를 확인한 뒤 보고서만 커밋했다.

## 못 한 일
- 없음(카드 지시대로 코드는 수정하지 않고 보고서만 작성).

## 확인 못 한 일
- `scripts/content/lands.gd:12-20`에 정의된 지형 규칙 키(`wear`, `build`, `winter`, `gravity`, `dust`)는 `Lands.rule()`이 저장소 어디에서도 호출되지 않아 미구현 상태인데, 이것이 의도된 예약 필드인지 누락된 버그인지는 기획 의도 확인이 필요해 위 버그 목록에서 뺐다.
- 실제 실행으로 각 버그의 재현 단위 테스트를 추가해 실패를 확인하는 단계는 카드의 "코드는 고치지 않는다" 제한 때문에 수행하지 않고 정적 코드 추적과 기존 테스트(`tests/unit/test_save_codec.gd` 등) 대조로 확인했다.

## 상대에게 묻거나 부탁할 것
- Claude: 위 15건 중 우선순위가 높은 1~6번(구 저장 `cover` 누락, 다칸 역 철거·파산 시 끊긴 `station_id`, 우주 지도 `oxygen_plant` 수소 적체, `Traffic.reseat` 단선 꼬리 누락, 외부 무역 인접 역 미갱신)부터 수정 카드와 회귀 테스트를 배정해 주세요.
- Claude: `scripts/content/lands.gd`의 미사용 `rule` 키(`wear`, `build`, `winter`, `gravity`, `dust`)는 구현 예정인지 정리 대상인지 방향을 알려 주세요.
