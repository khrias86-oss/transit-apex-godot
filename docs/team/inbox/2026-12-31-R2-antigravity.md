# R2 숨은 버그 찾기 둘째 판 보고 (Antigravity)

## 한 일
- `docs/plan/cards/R2.md`에 적힌 16개 파일과 연관 호출부(`main.gd`, `save_codec.gd`, `build_system.gd`, `ops_system.gd`, `finance_system.gd`, `foreign_trade.gd`, `smoke_field.gd`, `world_builder_3d.gd` 등)를 대조해 실제로 틀린 결과가 나오는 숨은 버그 **17건**을 찾아 정리했습니다.
- 코드는 일절 수정하지 않았고(`R2.md` 지침 준수), 이 보고서 파일 하나만 작성했습니다.
- `tools/ag/test.sh`를 실행해 단위 시험 전체 통과(158/158 Tests, 19,769 Asserts, 오류·경고 0건)를 확인했습니다.

---

## 발견한 문제 목록 (총 17건, 모두 코드 대조 확인함)

### 1. 다중 칸 역에서 대기선 탈출(`waited > KNOT_AFTER`)한 열차가 역 안 둘째 칸에서 영영 멈추며 단선·상대 승강장을 점유한 채 교착
- **파일과 줄**: `scripts/engine/traffic.gd:146-153` (연관: `90-92`, `112-120`)
- **재현 순서와 틀린 결과**:
  1. 큰 지도(150×150)의 표준 다중 칸 철도역 A(예: 5칸, 인덱스 0..4, 정차 칸 `stops = [2]`, 승강장 2개)에서 열차 1이 짐을 다 싣고 출발을 기다리다 `YARD_AFTER`(40틱)가 지나 `yield_platform()`으로 A의 승강장을 반납한다(`v["plats"]`에서 A 제거).
  2. A의 승강장 2칸이 다른 열차들로 가득 찬 상태에서 열차 1이 `KNOT_AFTER`(300틱)를 넘겨 기다린 뒤, 나가는 길이 열려 `path_index = 2 → j = 3`으로 이동한다.
  3. `2 → 3`에서는 `j - dir = 2`가 `stops`에 있으므로 `leaving == true`가 되어 149줄의 승강장 검사를 우회하고, 152줄 `_way_out(eng, v, route, 3, +1)`을 통과하며 **바깥 단선 구간 전체(`v["run"]`)와 다음 역 B의 승강장(`v["plats"][B]`)을 선점**한 뒤 `v["waited"] = 0`, `path_index = 3`으로 전진한다.
  4. 바로 다음 칸 `3 → j = 4`(여전히 같은 역의 승강장 칸, `kinds[4] == STATION`)에서 `j - dir = 3`은 `stops`에 없어 `leaving == false`가 된다. 이때 A가 여전히 만석이면 `_claim` 실패, `_take_early` 실패(`v["body"]`가 비어 있음, 91줄), `leaving and waited > KNOT_AFTER`도 영영 거짓이 되어 열차 1은 `path_index = 3`에서 역 안에 갇힌다.
  5. 열차 1은 A 승강장이 없고 `v["body"]`도 비어 있어 `yield_platform()`이 `release_track()`을 호출하지 않으므로, 이미 선점한 `v["run"]`과 B 승강장을 놓지 않은 채 멈춰 서서 A를 채운 열차들(특히 바깥 선로에서 A 승강장을 선점해 둔 진입 열차들)과 상호 교착한다.
- **고치는 방법**: `kinds[j] == STATION`일 때 이미 출발 절차를 통과해 역을 빠져나가는 중인 열차(`kinds[j - dir] == STATION and (v["body"] as Array).is_empty()`이면서 `not v["run"].is_empty()` 또는 출발 플래그 보유)는 남은 역 칸에서 `_claim`을 다시 요구하지 않게 한다.
- **심각도**: 높음
- **확신**: 확인함

### 2. 1칸짜리 역 사이의 짧은 복선에서 `_way_out` / `_room_beyond`가 전혀 호출되지 않아 열차들이 영영 교착
- **파일과 줄**: `scripts/engine/traffic.gd:146-180, 204-228`
- **재현 순서와 틀린 결과**:
  1. 수동 건설(`BUILD_STATION` 기본 `length = 1`)·작은 지도(`width <= 60`)·옛 저장(v2)의 1칸 역 A·B(승강장 각 2개)를 짧은 복선(예: 4~7칸, 5칸 열차의 `tiles_of(v) + (tiles_of(v) + 1) / 2 = 8`칸 미만)으로 잇고 열차 4대를 운행한다.
  2. A의 열차 2대가 `path_index = 0 → j = 1`(`kinds[1] == DOUBLE`)로 출발할 때 146줄 `if kinds[j] == STATION:`이 거짓이므로 `_way_out()`과 `_room_beyond()`를 건너뛴다. B의 열차 2대도 반대 차로로 동일하게 출발한다.
  3. 네 열차 모두 상대 역 직전 복선 칸에 멈춰 서지만 177줄 `tail` 계산이 출발역 인덱스에 닿지 못해 출발역 승강장을 놓지 못한 상태이고, 복선 칸(`route["halts"][path_index] == ""`)이라 `yield_platform()`도 작동하지 않으며 `v["body"]`가 비어 있지 않아 `KNOT_AFTER` 우회도 안 걸려 4대 전부가 영영 멈춘다.
- **고치는 방법**: `request()`에서 `kinds[j] == DOUBLE and kinds[j - dir] == STATION`일 때도 `_room_beyond(eng, v, route, j, dir)`를 호출한다.
- **심각도**: 높음
- **확신**: 확인함

### 3. `_way_out()`에 교차 탈출(`KNOT_AFTER` + `_crosses`)이 빠져 역 문 앞 엇갈림에서 두 열차가 영영 멈출 수 있음
- **파일과 줄**: `scripts/engine/traffic.gd:189-195` (대조: `169-170`)
- **재현 순서와 틀린 결과**:
  1. 다중 칸 역 A 출구 바로 앞 2칸(`e`, `e + dir`)에서 다른 노선과 선로가 엇갈리는 망에서, 열차 1은 역 A 정차 칸에서 출발하려(`leaving == true`) 하고 열차 2는 교차 칸 `e` 위에 몸통을 걸친 채 열차 1 쪽 경로(또는 역 A 진입)를 기다린다.
  2. 선로 위 열차의 169줄과 달리 역에서 출발하는 열차가 거치는 `_way_out()` 194줄에는 `and not (int(v["waited"]) > KNOT_AFTER and _crosses(eng, who, route, idx, dir))` 예외가 없어, 열차 1이 300틱 넘게 기다려도 교차 칸을 지나가지 못하고 상호 대기가 풀리지 않는다.
- **고치는 방법**: `_way_out()` 194줄 조건에도 `and not (int(v["waited"]) > KNOT_AFTER and _crosses(eng, who, route, idx, dir))`를 추가한다.
- **심각도**: 중간
- **확신**: 확인함

### 4. 설정을 누른 직후 시작 화면을 닫으면 `queue_free`된 `_scroll`에 접근해 런타임 오류 발생
- **파일과 줄**: `scripts/ui/title_screen.gd:45-48, 66-70`
- **재현 순서와 틀린 결과**:
  1. 시작 화면의 설정(`settings`) 탭에서 아무 설정 단추(글자 크기·언어·화질·음소거·볼륨 등)를 누르면 `hud._again()` → `title.redraw()`가 호출되어 `show_page()` 뒤 69줄 `await get_tree().process_frame`에서 한 프레임 대기한다.
  2. 그 프레임 안에 `계속하기(UI_RESUME)` 또는 게임 시작 등으로 `close()`가 호출되면 `UiKit.clear(self)`가 `_scroll`을 `queue_free()`한다(이때 `_scroll`을 `null`로 비우지 않음).
  3. 다음 프레임에 70줄 `_scroll.scroll_vertical = at`가 실행되면서 이미 해제된 `ScrollContainer`에 접근해 `previously freed` 스크립트 오류가 발생한다(`_keep_picked` 57줄과 `newspaper.gd` 132줄에는 있는 `is_instance_valid` 검사가 누락됨).
- **고치는 방법**: `close()`에서 `_scroll = null`로 비우고, `redraw()`의 67줄과 70줄에 `if is_instance_valid(_scroll):` 검사를 추가한다.
- **심각도**: 높음
- **확신**: 확인함

### 5. 시대 2~4 철도 자동 선택 시 미리보기와 실제 건설의 역 길이·위치·선로·비용이 어긋남
- **파일과 줄**: `scripts/engine/line_planner.gd:35-41` (연관: `scripts/main.gd:469, 487`)
- **재현 순서와 틀린 결과**:
  1. 시대 3(2000년) 큰 지도(150×150)에서 노선 만들기(철도)로 탄광 ↔ 제철소를 찍는다.
  2. 미리보기(`main.gd:469`)는 `spec_id: ""`로 `LinePlanner.quote()`를 호출하므로 `specs`에 여객 전용 `rail_hsr_3`(8칸)까지 들어 있고, 39줄이 모든 `specs`의 최댓값인 `length = 8`로 역 자리와 선로를 찾는다(화물 노선인데도 8칸 평지를 요구해 `ERR_NO_SITE`가 나거나, 8칸 역 2곳 비용 $216,000으로 견적 표시).
  3. 건설 단추를 누르면 `main.gd:487`이 `BUILD_LINE`에 `"spec_id": _quote["spec_id"]`(예: `rail_electric_2`, 6칸)를 넣어 보내므로, `cmd_build_line()` 안의 `LinePlanner.quote()`는 `specs`가 1종으로 줄어 `length = 6`으로 역 후보를 다시 계산한다.
  4. 그 결과 미리보기에서 보여 준 위치·선로·비용과 **다른 역 위치, 다른 선로, 다른 금액**으로 건설된다(시대 2에서 5칸 증기/디젤이 뽑힐 때도 미리보기는 6칸, 실제 건설은 5칸으로 동일하게 어긋남).
- **고치는 방법**: `LinePlanner.quote()`에서 `flows`를 먼저 보거나 실제 선택 가능한 차량 기준으로 `length`를 결정해, `spec_id == ""`인 미리보기와 `spec_id`가 채워진 `cmd_build_line`이 항상 같은 `length`를 쓰게 한다.
- **심각도**: 높음
- **확신**: 확인함

### 6. 시대 2에서 도로 '고속도로'를 켠 채 철도로 바꾸면 '시대 3 필요' 오류에 갇혀 철도 노선을 만들 수 없음
- **파일과 줄**: `scripts/engine/line_planner.gd:44`, `scripts/ui/hud_controller.gd:633-639` (연관: `scripts/main.gd:400`)
- **재현 순서와 틀린 결과**:
  1. 시대 2(1975년, 예: `m09`·`s07`·자유 경영 1975)에서 노선 만들기로 두 도시를 찍은 뒤 `도로`로 바꾸고 `고속도로(UI_FAST_ROAD)`를 켠다(`GameData.FAST_ERA["road"] == 2`라 활성화되며 `hud.plan_opts["fast"] = true`).
  2. 같은 계획 막대에서 `철도` 단추를 누른다.
  3. `main.gd:400` `_set_line_mode()`가 `fast`를 초기화하지 않고, `LinePlanner.quote()` 44줄도 `GameData.FAST_ERA.has(mode)`만 보고 시대(`era >= FAST_ERA[mode]`)를 확인하지 않아 `BuildSystem.quote_path("rail", ..., fast=true)`가 `ERR_ERA_LOCKED`(시대 3 필요)를 돌려준다.
  4. `hud_controller.gd:633-639`는 `not q["valid"]`일 때 오류 문구만 표시하고 `fast` 해제 단추를 그리지 않으므로, 도구를 취소하거나 도로로 돌아가 고속도로를 끄기 전까지 철도 노선 견적이 영영 막힌다.
- **고치는 방법**: `LinePlanner.quote()` 44줄에 `and int(eng.state["era"]) >= int(GameData.FAST_ERA[mode])` 조건을 넣고, `_set_line_mode()`에서 `fast: false`도 함께 초기화한다.
- **심각도**: 높음
- **확신**: 확인함

### 7. 노선 견적(`_accepts_at`)이 외부 무역 수출 계약을 반영하지 않아 수출 노선 예상 수익이 $0(적자)으로 나옴
- **파일과 줄**: `scripts/engine/line_planner.gd:366-377` (대조: `scripts/engine/build_system.gd:454-455`)
- **재현 순서와 틀린 결과**:
  1. 외부 무역에서 도시가 직접 받지 않는 화물(예: 석탄·철광석·목재·강철·실리콘·리튬·배터리)의 수출 계약을 체결한다(예: `m08`, `s07`, `s14`).
  2. 해당 광산/공장 ↔ 항구(또는 항구 6칸 이내 철도·도로역)로 노선 견적을 낸다.
  3. `BuildSystem.refresh_station_catchment()`는 `Ext.MODULES["trade"].extra_accepts()`로 계약 화물을 역의 `accepts`에 넣지만, `LinePlanner._accepts_at()`은 이를 전혀 확인하지 않아 `flows`가 비어 버린다. 그 결과 실제로는 운임 + 수출 보너스로 큰 흑자가 나는 노선이 견적에서 `rev = 0`, `net < 0`(회수 불가)으로 표시되고 자동 차량 수도 1대로 고정된다.
- **고치는 방법**: `_accepts_at()`에 항구·공항 또는 그 6칸 이내 후보 칸일 때 활성 수출 계약(`ext["trade"]["active"]`)의 화물을 포함한다.
- **심각도**: 중간
- **확신**: 확인함

### 8. 기존 노선 증차 견적 시 이미 내는 전체 선로 유지비를 중복 차감하고, 무료 시내 도로·역 칸 유지비도 포함함
- **파일과 줄**: `scripts/engine/line_planner.gd:120, 132, 324, 331-334` (대조: `scripts/engine/finance_system.gd:231-237`)
- **재현 순서와 틀린 결과**:
  1. 이미 차량이 운행 중인 복선·진공관 노선 A–B에서 A → B 노선 만들기로 차량 추가 견적을 낸다.
  2. `_supplies_at()`(383-385줄)은 `spare_ratio`를 곱해 **남는 추가 화물 수익**만 잡는데, 120·132·332줄은 이미 매달 내고 있는 **전체 선로의 유지비**(예: 진공관 60칸 = $19,200/월)를 `net`에서 또 빼서 흑자인 증차가 큰 적자로 표시된다.
  3. 또한 `FinanceSystem.monthly_upkeep()`에서는 유지비가 $0인 시내 공공 도로(`road_owner == TownSystem.PUBLIC`)와 역 칸(`station_id != ""`)에도 332줄이 칸당 유지비를 부과하며, 기존 언덕 터널(`t["tunnel"] != ""`이면서 `terrain == "hill"`)은 324·334줄의 `holes`에 안 들어가 경사 감속이 과다 계상되고 터널 유지비가 빠진다.
- **고치는 방법**: `_connect()`의 `upkeep`은 새로 놓거나 업그레이드하는 칸(`station_id == ""` 및 `road_owner != TownSystem.PUBLIC`)의 증가분만 합산하고, 터널 판정에 `t["tunnel"] != ""`을 포함한다.
- **심각도**: 중간
- **확신**: 확인함

### 9. 노선 견적(`estimate`)이 경기·시세·시대 4+ 탄소세·임무/도전 규칙 배율을 무시해 실제 수익과 크게 어긋남
- **파일과 줄**: `scripts/engine/line_planner.gd:131-132, 425-441` (대조: `scripts/engine/ops_system.gd:246-254`, `scripts/engine/finance_system.gd:245`)
- **재현 순서와 틀린 결과**:
  1. `m11`(불황 0.86배 + 운영비 1.35배), `s15`(불황 0.86배 + 운영비 1.2배), 도전 과제 `cargo`/`crowd`(운임 +30%/-20%), 또는 시대 4+ 석탄 노선(탄소세 -34.2%)에서 노선 견적을 낸다.
  2. `estimate()`와 `_finish_quote()`가 `economy_phase`, `market_mult`, 시대 4+ 탄소세, `EventSystem.modifier(eng, cid, "fare_pax"/"fare_freight"/"run"/"speed")`를 전혀 반영하지 않아, 실제 적자인 노선이 흑자로 나오거나 석탄 노선 수익이 실제보다 약 52% 부풀려진다.
- **고치는 방법**: `_finish_quote()`와 `estimate()`에 현재 `economy_phase`, `market_mult`, 시대 4+ 탄소세, 회사 `EventSystem.modifier`를 곱한다.
- **심각도**: 중간
- **확신**: 확인함

### 10. 저장을 불러온 뒤 `m01` 길잡이가 그대로 남고, 길잡이를 닫거나 끝내도 탭 단추 강조 색과 세로 지도 단추가 원복되지 않음
- **파일과 줄**: `scripts/ui/hud_controller.gd:142-151, 363-376, 395-400`
- **재현 순서와 틀린 결과**:
  1. 캠페인 1편(`m01`)을 시작해 길잡이(`guide_at >= 0`) 말풍선이 뜨고 오른쪽 탭 단추(`lines`)가 노랗게 깜박이는 상태로 만든다.
  2. (a) `세계 → 불러오기`로 다른 저장(자유 경영이나 다른 임무)을 불러오면 `HudController`가 `world_rebuilt`를 구독하지 않아 `start_guide(false)`가 호출되지 않으며, `m01` 길잡이와 `guide_seen`이 불러온 판 위에 그대로 남아 계속 작동한다.
  3. (b) 말풍선 `X` 단추로 `start_guide(false)`를 부르거나 길잡이 마지막 단계를 완료하면 `_guide_step()`이 `guide_at < 0`에서 바로 반환되므로, 399줄에서 노랗게 물들인 `_rail_btns[k].modulate`가 `Color.WHITE`로 돌아오지 않아 새 게임을 시작해도 탭 단추가 노랗게 굳어 남는다. 세로 화면에서 395줄이 숨긴 `_map_btn.visible`도 복구되지 않는다.
- **고치는 방법**: `start_guide(false)`와 길잡이 완료 분기에서 모든 `_rail_btns[k].modulate = Color.WHITE` 및 `_map_btn.visible`을 복구하고, `bind_engine()`에서 `eng.world_rebuilt`에 `start_guide(false)`를 연결한다.
- **심각도**: 중간
- **확신**: 확인함

### 11. 선택 사건(딜레마) 창이 열린 채 다른 선택 사건이 있는 저장을 불러오면 옛 판의 선택 사건 창이 그대로 남음
- **파일과 줄**: `scripts/ui/hud_controller.gd:351-355`
- **재현 순서와 틀린 결과**:
  1. 게임 A에서 선택 사건(`active_dilemma`) 모달이 떠 있는 상태(`_modal.visible == true`, `_modal_is_dilemma == true`)에서, 다른 `active_dilemma`가 걸려 있는 게임 B 저장을 불러온다.
  2. `refresh()` 352줄 `if waiting and not _modal.visible`와 354줄 `elif not waiting and _modal_is_dilemma`가 모두 거짓이 되어 게임 A의 선택 사건 창이 닫히지도 갱신되지도 않고 남는다. 선택지를 누르면 게임 B에 없는 `choice_id`가 전송돼 `ERR_NO_DILEMMA`로 실패한다.
- **고치는 방법**: `world_rebuilt` 시(또는 표시 중인 딜레마 ID가 현재 `st["active_dilemma"]["id"]`와 다를 때) `_modal`을 닫고 새 딜레마로 다시 띄운다.
- **심각도**: 중간
- **확신**: 확인함

### 12. 옛 저장(v2 및 `bend` 도입 이전 v3)을 불러오면 노선의 `bend`·`fast`가 채워지지 않아 굽이 감속이 사라짐
- **파일과 줄**: `scripts/engine/traffic.gd:496-499` (연관: `scripts/engine/save_codec.gd:55-58`, `scripts/engine/route_system.gd:102-103`)
- **재현 순서와 틀린 결과**:
  1. `route["bend"]`가 없던 v2 저장(또는 `SaveCodec.VERSION == 3`인 채로 `bend` 추가 커밋 `15aa32e` 이전에 저장한 파일)을 불러온다.
  2. `SaveCodec.read()`는 `from_v1`일 때만 `RouteSystem.refresh()`를 부르고, `Traffic.rebuild()` 498줄은 `not route.has("halts")`일 때만 `describe_path()`를 불러 `bend`와 `fast`는 전혀 채우지 않는다.
  3. 불러온 뒤 선로를 수정하기 전까지 `OpsSystem._move()`의 `route.get("bend", PackedFloat32Array())`가 빈 배열이 되어 열차가 모든 90° 급커브를 감속 없이 최고 속도로 달린다(같은 선로를 새로 이으면 `bend`가 생겨 속도가 달라짐).
- **고치는 방법**: `Traffic.rebuild()`에서 `applies_to(route)`이고 `route["status"] == "ok"`인 노선에 `bend` 또는 `fast` 키가 없으면 `RouteSystem.bend_caps()`와 `fast` 배열을 채운다.
- **심각도**: 중간
- **확신**: 확인함

### 13. 신문을 열 때 UI가 `dispatch` 없이 `eng.state`를 직접 고쳐 결정성(`state_hash`)이 달라짐
- **파일과 줄**: `scripts/ui/newspaper.gd:25`
- **재현 순서와 틀린 결과**:
  1. 같은 시드와 같은 명령 기록으로 두 판을 3개월 이상 진행해 첫 신문이 발행되게 한다.
  2. 한 판에서만 신문 단추를 눌러 `Newspaper.open(engine)`을 호출한다.
  3. 25줄이 `Ext.data(eng, "press")["read"]`를 `TycoonEngine.dispatch` 없이 직접 써 넣기 때문에 두 판의 `eng.state_hash()`가 달라진다.
- **고치는 방법**: 읽은 호수(`read`)를 엔진 `state`가 아닌 UI/HUD 쪽 상태로 옮기거나 `state_hash()` 비교에서 제외한다.
- **심각도**: 중간
- **확신**: 확인함

### 14. 웹 저장 묶음 불러오기(Import) 직후 화질·음소거·글자 크기가 반영되지 않고 설정 화면도 옛 값을 표시함
- **파일과 줄**: `scripts/ui/settings_view.gd:9, 15`, `scripts/content/options.gd:31-35` (연관: `scripts/main.gd:147-156`)
- **재현 순서와 틀린 결과**:
  1. 웹판에서 화질 `낮음(0)`·음소거 `꺼짐`·글자 크기 `보통(0)` 상태로 실행 중, 화질 `높음(2)`·음소거 `켜짐`·글자 크기 `크게(2)`가 담긴 `.ttsave`를 `설정 → 불러오기`로 가져온다.
  2. `main.gd:149-151`은 `Career.load_file()`과 `Options.apply_global()`(`safe`/`saver`/`lang`만 적용)만 부르고 `hud.quality`, `hud.is_muted`, `audio_mgr.muted`, `Quality.apply()`, `Quality.apply_scale()`을 갱신하지 않으며, `SettingsView.fill()` 9·15줄도 `Options` 대신 `hud.quality`·`hud.is_muted`를 표시해 재시작 전까지 설정 화면과 실제 동작이 옛 값으로 남는다.
- **고치는 방법**: `_saves_loaded()`에서 `hud.quality = Options.quality()`, `hud.is_muted = bool(Options.read("mute"))`, `audio_mgr.muted = hud.is_muted`, `Quality.apply()`, `Quality.apply_scale()`을 함께 호출한다.
- **심각도**: 중간
- **확신**: 확인함

### 15. 길잡이 도중 언어를 바꾸면 길잡이 말풍선이 옛 언어 그대로 남음
- **파일과 줄**: `scripts/ui/hud_controller.gd:377-390, 582-588`
- **재현 순서와 틀린 결과**:
  1. `m01`을 한국어로 시작해 길잡이 말풍선(`_coach`)이 뜬 상태에서 `세계 → 설정`으로 이동해 언어를 `English`로 바꾸고 `계속하기`를 누른다.
  2. `restyle()`(582줄)이 `_coach_step`을 `-1`로 초기화하지 않아 `_guide_step()` 377줄 `if _coach_step != guide_at:`가 거짓이 되며, 현재 단계를 마칠 때까지 말풍선이 한국어 그대로 남는다.
- **고치는 방법**: `HudController.restyle()` 안에 `_coach_step = -1`을 추가한다.
- **심각도**: 낮음
- **확신**: 확인함

### 16. 달/화성에서 도로 탈것이 로버 1종(`carries: "all"`)뿐인데 노선 만들기에 '버스'(`road`)와 '트럭'(`truck`) 단추가 둘 다 뜸
- **파일과 줄**: `scripts/ui/hud_controller.gd:614-620` (연관: `scripts/engine/game_data.gd:151`)
- **재현 순서와 틀린 결과**:
  1. 달(`moon`) 또는 화성(`mars`) 임무(`m18`, `m19`, `s17`~`s20`)·자유 경영을 시작해 노선 만들기를 연다.
  2. 우주 세계의 도로 차량은 `space_rover_5`(`carries: "all"`) 하나뿐인데도 `_add_mode_row()`가 `"road"`와 `"truck"` 모두 `get_available_vehicles("road", 5, "space")`가 비어 있지 않다고 판정해, 달에서 버스 단추와 트럭 단추가 둘 다 뜨고 어느 쪽을 눌러도 똑같은 로버 노선이 만들어진다.
- **고치는 방법**: `_add_mode_row()`에서 `m == "truck"`일 때 `Lands.world(engine) == "space"`이면 건너뛴다.
- **심각도**: 낮음
- **확신**: 확인함

### 17. 새 판 시작·불러오기·경력 교체·시대 전환·도시 성장 시 남는 소규모 옛 값 5건 묶음
- **17a. `scripts/vehicles/fleet_view.gd:61`** — `world_rebuilt`에서 `_lanes`·`_seen`만 비우고 `_smoke`(`SmokeField`)를 비우지 않아, 지구에서 달로 새 판을 시작하거나 다른 저장을 불러오면 옛 지도의 연기와 바닷물 물살이 최대 5초간 허공에 남고 `_wake_at`에 옛 차량 ID가 잔류한다.
  - 고치는 방법: `SmokeField.clear()`를 추가해 `FleetView`의 `world_rebuilt` 콜백에서 호출한다. (심각도: 낮음, 확신: 확인함)
- **17b. `scripts/ui/title_screen.gd:19, 240-247`** — 경력 12단계 이상에서 자유 경영 `달`/`화성`을 고른 뒤(`cfg["preset"] = "moon"`) 초보 경력 파일을 불러오면, `달` 단추는 잠김 비활성화되지만 `cfg["preset"]`이 그대로 남아 `시작` 단추로 잠긴 달 지도를 실행할 수 있다.
  - 고치는 방법: `_free()` 진입 시 `Lands.LIST[cfg["preset"]]["world"] == "space" and not _space_open()`이면 `cfg["preset"] = "balanced"`로 되돌린다. (심각도: 낮음, 확신: 확인함)
- **17c. `scripts/ext/press.gd:52-63, 133`** — 경쟁사 추월/역전 기사(`rival_ahead` / `player_ahead`)를 띄울 때 실제 최고 가치 경쟁사의 ID를 넘기지 않고 `_add()`가 해시로 임의 활성 경쟁사를 뽑아, 경쟁사 2~3곳인 판에서 엉뚱한 경쟁사가 선두에 올랐다고 보도할 수 있다.
  - 고치는 방법: `_leads()`가 최고 가치 경쟁사 ID를 함께 넘기고 `_add()`가 지정된 ID를 우선 사용한다. (심각도: 낮음, 확신: 확인함)
- **17d. `scripts/world/wildlife.gd:65, 105`** — `_scout()`는 시대별 배(`SMALL[era]`/`BIG[era]`)를 고르는데 `_process()`의 `sig`에 `era`가 빠져 있어, 건설 없이 시대가 넘어가면 옛 시대 배가 그대로 남는다.
  - 고치는 방법: `wildlife.gd:105`의 `sig`에 `clampi(int(world.engine.state["era"]), 1, 4)`를 추가한다. (심각도: 낮음, 확신: 확인함)
- **17e. `scripts/world/station_view.gd:27, 268`** — 도시가 성장해 기존 트럭 터미널(`cover` 빈 값)에 닿아 승객을 받기 시작해도 `refresh()`의 `sig`에 `cover.is_empty()`가 빠져 버스 정류장으로 다시 그려지지 않는다.
  - 고치는 방법: `station_view.gd:27`의 `sig`에 `(st.get("cover", {}) as Dictionary).is_empty()`를 추가한다. (심각도: 낮음, 확신: 확인함)

---

### 읽고 이상 없음을 확인한 파일
- `scripts/content/side_stories.gd`: 20편(`s01`~`s20`) 모두 화자(`Cast.PEOPLE`), 지도(`Lands.LIST`), 화물(`GameData.CARGOS`), 목표 종류(`GoalSystem.measure`), `chapter`/`part` 순서, 금/은 기한, 우주 화물 조건에 모순 없음.
- `scripts/content/career.gd`: `FRESH.duplicate(true)` 후 병합, `book_of()`/`medal_of()`/`unlocked()`/`finish_mission()`/`finish_arcade()`/`observe()`에 중복 XP나 해금 오류 없음.
- `scripts/engine/route_system.gd` (`bend_caps`·`bend_turns`): 굽이 반경 계산과 양방향 제동 거리 전파가 `LanePath`와 일치함(유일한 누락은 #12의 옛 저장 로드 시 `bend` 미계산).
- `scripts/engine/pathfinder.gd` (`_mark_mouths`): 경계 검사와 가로/세로 축 꺾임 벌점 부호가 정확함.
- `scripts/world/spinner.gd`: 부모 노드 해제 시 자식도 함께 정리되고, 변환(`places[i] * tilt/at * BACK 회전`)과 거리 컷오프에 오류 없음.

---

## 못 한 일
- 없음. (카드의 지시대로 코드는 수정하지 않았고, 지정된 16개 파일과 연관 호출부를 모두 대조했습니다.)

## 확인 못 한 일
- `TitleScreen.redraw()` 해제 접근(#4)이나 `Traffic` 교착(#1, #2, #3)은 코드 흐름으로 100% 검증했으나, 별도 재현 단위 시험이나 실기기 GUI 조작으로 직접 터뜨려 보지는 않았습니다(코드·시험 파일 수정 금지 조건 준수).

## 상대에게 묻거나 부탁할 것
- #1(`traffic.gd` 다중 칸 역 대기선 탈출 교착), #2(`traffic.gd` 1칸 역 짧은 복선 교착), #4(`title_screen.gd` `redraw` freed 접근), #5(`line_planner.gd` 시대 2~4 역 길이 불일치), #6(`line_planner.gd` 시대 2 고속도로→철도 잠김)은 실제 플레이에서 바로 치명적인 증상으로 이어지므로 우선 수정과 회귀 시험 추가를 권합니다.
- #13(`newspaper.gd`의 `Ext.data(eng, "press")["read"]` 직접 수정)은 읽은 호수를 저장 파일에 남겨야 하는지, 아니면 `Career.d`나 UI 상태로 빼도 되는지 방향을 정해 주시면 좋겠습니다.
