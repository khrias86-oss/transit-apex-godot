# R3 합친 뒤 다시 훑기 보고 (Antigravity, Mac 명령줄)

- 브랜치: `ag-R3` (기준 커밋 `2e783d5`, push 안 함)
- 검토 대상: 이 가지에 합쳐진 `X1`(`944260b`), `X2`(`08cc94f`), `X3`(`2a0b9d8`), `X4`(`9b3f10f`)의 `git log`/`git diff` 및 `U3`/`U5` 반영 뒤 현재 `HEAD` 코드(`scripts/engine/traffic.gd`, `scripts/engine/line_planner.gd`, `scripts/content/options.gd`, `scripts/main.gd`, `scripts/ui/title_screen.gd`, `scripts/ui/hud_controller.gd`, `scripts/ui/newspaper.gd`, `scripts/ui/settings_view.gd`, `scripts/world/spinner.gd`, `scripts/world/world_builder_3d.gd`, `scripts/world/city_view.gd`, `scripts/world/road_view.gd`, `scripts/world/station_view.gd`, `scripts/world/wildlife.gd`)
- 코드 수정 없음(카드의 제한 준수). 이 보고서 파일 하나만 추가함.
- 앞 보고서(R1, R2, X1~X4)에 이미 적힌 사항(예: X2의 `ForeignTrade` 진공관·`AiSystem.rank_pairs` 7인자, X3의 `#17a/c/e`, X4의 모델 굽기·실기기 미측정)과 취향 사항은 제외함.

---

## 발견한 문제 목록 (심각한 차례, 총 9건)

### 1. [X4 · 성능] 도로·선로 1칸만 짓거나 철거해도 `Wildlife._scout()`가 한 프레임에 지도 전체(19,600칸)를 다시 훑어 바다 소품과 해상풍력 회전체 전체를 재생성함
- **파일과 줄**: `scripts/world/wildlife.gd:262-265`, `122-235` (호출 대상: `scripts/world/world_builder_3d.gd:1019-1044`, `1145`)
- **재현 순서와 틀린 결과**:
  1. 150×150 `archipelago` 4시대 지도를 연다.
  2. 플레이어나 AI 경쟁사가 육지 도로·선로·역을 단 1칸만 짓거나 철거한다(`infra_version`·`shape_version` 증가).
  3. 다음 프레임 `Wildlife._process()` 262줄에서 `sig != _sig`가 되어 `_scout()` → `_scout_sea_props()`가 동기 실행된다.
  4. `_scout_sea_props()`는 `14×14` 구역 × `10×10` 칸 = **19,600칸**을 순회하며, 아직 후보가 안 잡힌 물 칸마다 `_open_sea(p, used, 1)`(9칸)과 `_open_sea(p, used, 3)`(**49칸** 검사)을 반복 호출하고, 해안 인접 칸마다 `world._country_at()`(높이 5회 샘플 + `_is_blocked_by_infra` + 시대/지형 가방 생성)까지 호출한다.
  5. 이어서 기존 `_pasture`를 `queue_free()`하고 모든 바다 소품 MultiMesh와 `Spinner.attach`의 개별 `offshore_rotor_a` `MeshInstance3D` 수십 개(X4 실측 82개)를 **한 프레임 안에서 통째로 재생성**한다. 건설 순간 끊김 예산(33ms)을 위협하고, 중·후반 AI 건설 때마다 주기적인 프레임 끊김을 유발한다.
  6. (부수 결함) `_scout_sea_props()`가 부르는 `world._country_at()` 내부의 `_is_blocked_by_infra()`는 `world._yards`를 검사하는데, `_plant_chunk()` 1145줄이 끝날 때 `_yards = []`로 비우므로 `Wildlife`에서 부를 때는 역 터 검사가 항상 빈 배열로 동작한다.
- **고치는 방법**:
  - 육지 건설만으로 바다 소품 전체를 다시 짓지 않도록 `Wildlife`의 해안·바다 소품 갱신 서명(`sea_sig`: 시드·프리셋·시대·`_detail`·항구/공항 좌표·`sea` 노선 경로)을 일반 `infra_version`/`shape_version`과 분리한다.
  - 더 나아가 해안·연안·먼바다 후보 칸 목록은 지도 생성 시 1회만 계산해 캐시하고, 항구·뱃길이 겹친 항목만 걸러낸다.
- **심각도**: 높음
- **확신**: 동기 전수 스캔·재생성 경로와 `_yards` 빈 배열 문제는 **확인함** / 실제 Mac·iPad 프레임 ms 초과 폭은 미실측으로 **추정**

---

### 2. [X2 · 성능] `LinePlanner.quote()`가 시대 2~5 큰 지도에서 편성 길이마다 `_find_layout()`(최대 16회 A*)을 최대 4번 반복함 — 기존 역 재사용과 화물 노선에서도 불필요한 A* 수행
- **파일과 줄**: `scripts/engine/line_planner.gd:48-65` (연관: `69-88`, `268-291`, `scripts/engine/pathfinder.gd:125-150`)
- **재현 순서와 틀린 결과**:
  1. 150×150 시대 4~5 지구 지도에서 철도 노선 만들기를 열고 (a) 이미 플레이어 역이 있는 두 도시를 잇거나, (b) 탄광 ↔ 제철소를 찍고 경유지를 드래그한다(또는 AI가 `AiSystem._open_line`을 실행한다).
  2. 지구 철도 차량의 기본 편성 길이(`GameData.consist(spec, 0)["tiles"]`)는 `rail_steam_1`·`rail_diesel_1` 5칸, `rail_electric_2` 6칸, `rail_ev_4` 7칸, `rail_hsr_3`(여객 전용) 8칸으로 총 **4종류**다.
  3. `LinePlanner.quote()` 48~55줄이 `length`별로 `_find_layout()`을 캐시하면서, 시대 4~5 철도 견적 1회가 최대 `4 × 16 = 64`회의 150×150 A*(`SmartPathfinder._find_segment`: 22,500칸 배열 3개 할당 + `_flanks` 22,500칸 순회)를 실행해 기존(최대 16회) 대비 최대 **4배** 느려진다.
  4. 특히 (a) 양쪽 끝점이 이미 기존 역이면 `_sites()` 268~290줄이 `length`를 전혀 쓰지 않고 똑같은 `[_own_site(st)]`를 돌려주는데도 `layouts` 키가 `5, 6, 7, 8`로 달라 **완전히 동일한 A* 경로 탐색을 4번 중복 실행**한다. (b) 순수 화물 노선에서도 여객 전용 `rail_hsr_3`(`length = 8`)을 먼저 거르지 않고 8칸 역 후보·선로 A*를 전부 돌린 뒤에야 57줄 `usable`이 빈 배열임을 확인한다.
- **고치는 방법**:
  - `_sites()`가 기존 역을 재사용하는 끝점은 캐시 키에서 해당 쪽 길이를 기존 역 길이로 정규화해, 양쪽 다 기존 역이면 `_find_layout()`을 1회만 실행한다.
  - 먼저 한 레이아웃의 `flows`를 구하거나 출발·도착 반경 내 승객·우편 유무를 먼저 확인해, 실을 수 있는 화물이 전혀 없는 `spec`(예: 화물 노선의 `rail_hsr_3`)은 새 `length`의 `_find_layout()`을 호출하지 않고 건너뛴다.
- **심각도**: 높음
- **확신**: **확인함**

---

### 3. [X4 · 틀린 결과] `StationView.refresh()` 서명(`sig`)에 주변 칸 점유와 바닷길 노선이 빠져, 항구·공항 건설 뒤 선로·도로·뱃길·건물이 들어서도 격납고·기중기·방파제·부표가 관통한 채 남음
- **파일과 줄**: `scripts/world/station_view.gd:31`, `173-201`, `413-445`, `469-478`
- **재현 순서와 틀린 결과**:
  1. **뱃길 관통**: 항구를 짓고(또는 `BUILD_LINE(mode="sea")`에서 `place_station` 직후 `structures_changed`가 먼저 처리될 때) 항구 앞 수로에 `_port()`가 `buoy_red_a`·`buoy_green_a`·`breakwater_a`·`pier_wood_a`를 배치한다(아직 해상 노선이 없어 `_sea_lane_tiles()`가 비어 있음). 이어서 그 항구를 잇는 해상 노선을 만들면 `routes_changed` → `rebuild_infra()` → `stations_view.refresh()`가 호출되지만, 31줄의 `sig`에 해상 노선 정보가 없어 항구가 다시 그려지지 않고 **선박이 방파제와 나무 부두를 그대로 뚫고 지나간다**.
  2. **선로·도로·건물 관통**: 항구(1칸) 바깥 인접 땅에 `container_stack_b`·`gantry_small_a`가, 공항(5×4) 바깥 빈 땅(`±3`칸 등)에 `hangar_small_a`가 놓인 뒤, 플레이어가 그 빈 땅 위로 철도·도로를 깔거나 도시가 성장해 주택이 들어서도 `sig`가 변하지 않아 **격납고·기중기·컨테이너 더미가 선로·도로·건물 위에 그대로 겹쳐 남는다**.
- **고치는 방법**:
  - `StationView.refresh()`의 `sig`에 항구·공항(및 역 앞 소품이 놓이는 철도역) 주변 칸의 `world._occupied()` 상태와(항구의 경우) 앞 수로 영역의 `_sea_lane_tiles()` 점유 비트를 포함시켜, 인접 건설·노선 개설 시 자동으로 빈 자리로 옮기거나 숨기게 한다.
- **심각도**: 높음
- **확신**: **확인함**

---

### 4. [X4 · 틀린 결과 및 성능] `Spinner.attach()`가 `ModelPlacer.place()`의 `far` 거리를 무시해 저화질에서 풍차·풍력 기둥이 사라진 뒤에도 날개만 허공에 떠서 돌고, 4시대+ 해상풍력 날개 수십 개가 개별 `MeshInstance3D`로 생성됨
- **파일과 줄**: `scripts/world/spinner.gd:14-39`, `scripts/world/model_placer.gd:14`, `scripts/world/wildlife.gd:215-236`, `scripts/world/world_builder_3d.gd:1146-1148`
- **재현 순서와 틀린 결과**:
  1. X4에서 저화질(`detail == 0`) 원거리 컬링을 추가하면서 `wildlife.gd:235`는 `offshore_wind_a`에 `far = 120.0`, `world_builder_3d.gd:1147`은 `windmill_a`·`windturbine_a`에 `far = 80.0`을 넘긴다.
  2. 그러나 `ModelPlacer.place()` 14줄이 호출하는 `Spinner.attach(root, id, at)`(`spinner.gd:25`)는 `far`를 전달받지 않고 항상 `node.visibility_range_end = REACH`(`220.0`)로 고정한다.
  3. 저화질(`detail == 0`)에서 카메라를 풍차·육지 풍력에서 **80~220m**, 또는 해상풍력에서 **120~220m** 거리로 빼면 **본체 기둥은 사라졌는데 회전 날개(`windmill_rotor_a`, `windturbine_rotor_a`, `offshore_rotor_a`)만 허공에 떠서 계속 회전한다**.
  4. 또한 `Spinner.attach()`는 MultiMesh가 아니라 발전기마다 개별 `MeshInstance3D`(그림자 투사 ON 기본값)를 만들고 매 프레임 `_process()`에서 전부 순회한다. X4가 4시대+ 해상풍력을 3기 단지 단위로 추가(`archipelago` 4시대 실측 **82기**)하면서, 4시대+ 바다 화면에서는 220m 안의 날개 수만큼 개별 draw call과 그림자 패스가 크게 늘어난다(X4 보고서의 `street_shot.gd` 바다 측정은 1·3시대만 찍어 `era >= 4` 해상풍력이 0기인 상태였음).
- **고치는 방법**:
  - `Spinner.attach(root, id, at, far = 0.0)`로 `far`를 받아 `var end: float = minf(REACH, far) if far > 0.0 else REACH`를 `node.visibility_range_end`와 `_process()` 거리 판정에 모두 적용한다.
  - `offshore_rotor_a`는 그림자 투사를 끄고(`SHADOW_CASTING_SETTING_OFF`), 4시대 `archipelago` 바다 구도에서 draw call 증가율이 15% 이하인지 실측해 필요 시 단지 밀도나 가시 거리를 조정한다.
- **심각도**: 높음
- **확신**: 저화질 날개 허공 부유와 개별 `MeshInstance3D` 생성은 **확인함** / 4시대 바다 구도의 실제 draw call +15% 초과 여부는 미촬영으로 **추정**

---

### 5. [X4 · 틀린 결과] `Wildlife._scout_sea_props()`가 해상풍력 3기 단지 배치 시 `port_near`를 검사하지 않고, 모든 바다 대형 시설에서 공항 비행 경로(`_under_flight`) 검사를 누락함
- **파일과 줄**: `scripts/world/wildlife.gd:61-66`, `140-143`, `215-225`
- **재현 순서와 틀린 결과**:
  1. 4시대 `archipelago` 지도에서 해안선에 항구나 공항(활주로가 바다를 향하도록)을 짓는다.
  2. `wildlife.gd:217-218`에서 `offshore_wind_a` 3기 단지는 기준 칸 `deep_water`에서 `Vector2i(k * 3 - 3, (k % 2) * 2)`(최대 ±3칸) 떨어진 `wp2`를 놓으면서 `_open_sea(wp2, used, 1) and not taken.has(wp2)`만 검사하고 `port_near.has(wp2)`를 확인하지 않는다. 이에 따라 양옆 발전기가 항구 보호 구역 안의 방파제·부표와 겹칠 수 있다.
  3. `_scout_sea_props()` 전체가 `world._under_flight(p.x, p.y)`를 전혀 확인하지 않아, 해안 공항 활주로 연장선(9칸 저공 비행 구간) 위 물 칸에 높이 64m `offshore_wind_a`, `oilrig_a`, `lighthouse_b`가 배치될 수 있다.
  4. 또한 62~66줄의 `station_near`가 `BuildSystem.cells_of(st)`가 아니라 중심 `(st["x"], st["y"])` 기준 정사각형(`pad = 3` 또는 `4`)만 막아, 7~8칸 철도역 끝자락이나 5×4 공항 옆 격납고(`hangar_small_a`) 바깥쪽 해안 보호가 누락된다.
- **고치는 방법**:
  - `station_near`를 `BuildSystem.cells_of(st)` 각 칸 기준으로 확장한다.
  - `wildlife.gd:218`에 `and not port_near.has(wp2)`를 추가하고, `_scout_sea_props()`의 대형 해상 구조물(`offshore_wind_a`, `oilrig_a`, `lighthouse_b`, `pier_wood_a`, `marina_a`) 배치 전 `not world._under_flight(...)`를 검사한다.
- **심각도**: 중간
- **확신**: **확인함**

---

### 6. [X4 · 틀린 결과] `rebuild_structures()`가 `_mark_nature()`를 누락하고, `rebuild_structures()`·`set_detail()` 모두 `cities.refresh()`를 `stations_view.refresh()`보다 먼저 실행해 나무·빈터 소품·역 부속 건물이 겹침
- **파일과 줄**: `scripts/world/world_builder_3d.gd:821-830`, `1209-1215`, `scripts/world/city_view.gd:106-135`, `295-330`, `344-366` (연관: `scripts/engine/calendar_system.gd:46`, `scripts/engine/supply_system.gd:131`)
- **재현 순서와 틀린 결과**:
  1. **시대 전환·도시 성장 시 나무 관통**: 도시 성장(`supply_system.gd:131`)과 시대 전환(`calendar_system.gd:46`)은 `infra_changed` 없이 `structures_changed`만 보낸다. `WorldBuilder3D.rebuild_structures()`(1209~1215줄)가 `cities.refresh()`(새 `billboard_a`·`food_truck_a`를 `_prop_boxes`에 등록)와 `stations_view.refresh()`(2시대 항구 `container_stack_b`를 `_extra_yards`에 등록)를 부르지만 **`_mark_nature()`를 부르지 않아**, 이미 자라 있던 나무가 새로 생긴 광고판·푸드트럭·컨테이너 더미를 뚫고 남는다.
  2. **실행 순서 역전**: `rebuild_structures()`(1213~1214줄)와 `set_detail()`(827~829줄) 모두 `cities.refresh()`(내부 `refresh_props()`가 `stations_view.yards()`를 읽음)를 `stations_view.refresh()`보다 먼저 실행한다. 화질을 낮음(0)→보통(1)으로 올리거나 시대 전환으로 `_extra_yards`가 늘어날 때, `cities.refresh_props()`가 갱신 전 옛 `yards()`로 빈터 소품을 놓아 `hangar_small_a`·`gantry_small_a`·`container_stack_b`와 겹칠 수 있다.
  3. **빈터 인물 소품 겹침**: `city_view.gd:351-365`는 `food_truck_a`·`billboard_a`만 `_prop_boxes`에 등록하고 거리 인물 6종(`LOT_PEOPLE`)은 등록하지 않으며, `_empty_lots()`도 `world._country_at(q.x, q.y, t)`를 거르지 않는다. 길 중심에서 `4.0 - 0.65 = 3.35`단위 떨어진 인물 위치는 나무 금지 반경(2.6)과 시골 건물 금지 반경(3.2) 바깥이라 나무·농가와 겹칠 수 있다.
- **고치는 방법**:
  - `set_detail()`과 `rebuild_structures()`에서 `stations_view.refresh()`를 `cities.refresh()`보다 먼저 호출하고, `rebuild_structures()` 끝에서 `_mark_nature()`를 호출한다(`_nature_sig`가 바뀐 구역만 다시 심음).
  - `_empty_lots()`에서 `world._country_at(q.x, q.y, t) != ""`인 칸을 제외하고, 빈터 인물 소품도 작은 `_prop_boxes`(예: 1.2×1.2)로 등록한다.
- **심각도**: 중간
- **확신**: **확인함**

---

### 7. [X4 · 틀린 결과] `RoadView._build()`가 맨홀·푸드카트 증기를 `add_smoke(..., 0.35)`로 넣지만 `WorldBuilder3D._process()`가 크기 인자를 무시하고 공장 굴뚝 크기(0.42, 5초)로 내뿜으며 굴뚝 추첨 빈도를 희석함
- **파일과 줄**: `scripts/world/road_view.gd:207-210`, `scripts/world/world_builder_3d.gd:1228`, `1297-1306`
- **재현 순서와 틀린 결과**:
  1. 보통 이상 화질(`detail >= 1`)에서 `manhole_steam_a` 또는 `food_cart_a`가 배치된 도시 도로 블록을 본다.
  2. `road_view.gd:209`는 `size = 0.35`로 `world.add_smoke()`를 호출하지만, `world_builder_3d.gd:1305`는 `c[2]`에 저장된 `size`를 전혀 쓰지 않고 고정값 `fleet_smoke.emit(c[1], Vector3(0.2, 1.1, 0.1), 0.42, Color(0.62, 0.61, 0.60, 0.34), 5.0)`을 방출한다.
  3. 그 결과 길바닥 맨홀·푸드카트에서 제철소 굴뚝과 같은 크기·수명의 짙은 연기가 올라오며, 0.12초마다 전역 `_chimneys`에서 무작위 1곳만 뽑는 풀에 수십 개 도로 블록이 추가되어 산업 공장 굴뚝의 연기 방출 빈도가 그만큼 줄어든다.
- **고치는 방법**:
  - `world_builder_3d.gd:1305`에서 `var sz: float = float(c[2])`를 반영해 크기·상승 속도·수명을 비례 축소하고(예: `0.42 * sz`, `Vector3(0.2, 1.1 * sz, 0.1)`, `5.0 * clampf(sz, 0.35, 1.0)`), `rebuild_all()`에서 `_chimneys.clear()`를 호출한다.
- **심각도**: 낮음
- **확신**: **확인함**

---

### 8. [X3 · 틀린 결과] 달·화성에서 추천 노선(`LineIdeas`)의 로버 노선을 누르면 숨겨진 `"truck"` 모드로 열려 수단 단추가 아무것도 선택되지 않음
- **파일과 줄**: `scripts/main.gd:153-163`, `489-495`, `scripts/engine/line_ideas.gd:44-46`, `scripts/ui/hud_controller.gd:1049-1051`
- **재현 순서와 틀린 결과**:
  1. 달(`moon`) 또는 화성(`mars`) 지도에서 보유 노선이 3개 미만일 때 노선 패널의 추천 노선 중 도로(로버) 추천을 누른다.
  2. `LineIdeas._find()`(`line_ideas.gd:44-46`)는 `space_rover_5`의 `carries == "all"`(`!= "pax"`) 때문에 `mode = "truck"`을 반환하고, `idea_picked`(`main.gd:156`)가 `_set_line_mode("truck")`을 부른다.
  3. X3 #16은 `link_requested`(`main.gd:162`)에서만 우주 `"truck"` → `"road"` 치환을 넣고 `_set_line_mode()`에는 넣지 않았다. `hud.line_mode`가 `"truck"`이 되지만 `_available_line_modes()`(`hud_controller.gd:1050`)가 우주에서 `"truck"` 단추를 숨기므로, 하단 수단 단추 중 아무것도 `TabOn` 강조가 안 되고 `Mode_road`를 누르면 `_via`를 비우고 같은 로버 노선을 불필요하게 다시 견적 낸다.
- **고치는 방법**:
  - `MainController._set_line_mode()` 맨 앞에서 `if mode == "truck" and Lands.world(engine) == "space": mode = "road"`로 정규화하고, `LineIdeas._find()` 46줄도 `Lands.world(eng) != "space"`일 때만 `"truck"`을 쓰도록 고친다.
- **심각도**: 낮음
- **확신**: **확인함**

---

### 9. [X2 · 틀린 결과] 고속선로의 시내 도로 건널목 칸이 `fast_share`에서 누락되고, 기존 내 선로 위 1칸 신설 역의 선로 유지비 감소가 `_tile_upkeep_delta()`에 반영되지 않음
- **파일과 줄**: `scripts/engine/line_planner.gd:401`, `436-437` (대조: `scripts/engine/build_system.gd:171-174`, `scripts/engine/finance_system.gd:249`)
- **재현 순서와 틀린 결과**:
  1. 시대 3+ 지도에서 시내 공공 도로(`TownSystem.PUBLIC`)를 가로지르는 고속선로(`mode = "rail"`, `fast = true`) 노선 견적을 낸다. `BuildSystem.lay_tiles()`(`build_system.gd:171-174`)는 철도에서 `TownSystem.PUBLIC` 여부와 무관하게 `fast_rail = true`를 설정하지만, `line_planner.gd:401`이 `mode == "road"` 제한 없이 `and t["road_owner"] != TownSystem.PUBLIC`을 걸어 건널목 칸이 `fast_share`에서 빠지고 예상 속도·매출이 실제보다 낮아진다.
  2. 작은 지도(또는 1칸 빈 땅 지정)에서 이미 내가 소유한 선로(`t["rail_owner"] == cid`, `t["station_id"] == ""`) 위에 새 철도역을 포함하는 노선 견적을 낸다. `place_station()`이 `station_id`를 채우면 `FinanceSystem.monthly_upkeep()`은 그 칸의 선로 유지비(단선 $60 / 복선 $105 / 고속 +$90)를 더 이상 청구하지 않지만, `line_planner.gd:436-437`(`if is_station: return 0`)이 감소분을 빼지 않아 견적 유지비가 실제보다 높게 나온다.
- **고치는 방법**:
  - `line_planner.gd:401`을 `if t.get("fast_" + mode, false) or (fast and not is_station and (mode != "road" or t["road_owner"] != TownSystem.PUBLIC)):`로 고친다.
  - `line_planner.gd:436`에서 `is_station`이고 `t["station_id"] == ""`이며 `t["rail_owner"] == cid`일 때 `-before_rail`을 반환한다.
- **심각도**: 낮음
- **확신**: **확인함**

---

## 이상 없음을 확인한 영역
- **X1 (`scripts/engine/traffic.gd`)**: `#1`(`_past_stop` 기반 `exiting` 판정), `#2`(1칸 역·무정차 통과 역에서 복선 진입 시 `_room_beyond` 호출), `#3`(교차 예외 미추가 판정), `#12`(`Traffic.rebuild`의 옛 저장 `bend`·`fast` 복원) 모두 단선·복선·다칸 역·회차 중간역·v1/v2 저장 경로에서 새 교착이나 결정성 훼손을 일으키지 않음을 확인함.
- **X3 나머지 수정(`#4`, `#6`, `#10`, `#11`, `#13`, `#14`, `#15`, `#17b`)**: 이후 `U3`·`U5`가 같은 UI 파일들을 크게 고친 현재 `HEAD`(`2e783d5`)에서도 모두 보존되어 정상 동작함을 코드 대조 및 시험으로 확인함.

---

## 한 일
- `git log`와 `git diff`로 `X1`(`944260b`), `X2`(`08cc94f`), `X3`(`2a0b9d8`), `X4`(`9b3f10f`)가 바꾼 14개 소스 파일·3개 시험 파일과 이후 `U3`·`U5`가 겹쳐 바꾼 현재 `HEAD` 코드를 대조해 틀린 결과·성능 저하 **9건**을 정리함.
- 카드는 코드 미수정 조건이므로 코드는 일절 고치지 않았고 이 보고서만 작성함.
- `tools/ag/test.sh`를 실행해 현재 브랜치 단위 시험 전체 통과(**232/232 Tests, 25,023 Asserts, 오류·경고 0건**)를 확인한 뒤 보고서만 커밋함(push 안 함).

## 못 한 일
- 없음(카드 지시대로 코드 수정 없이 검토·보고서 작성·시험 확인·커밋까지 완료).

## 확인 못 한 일
- `Wildlife._scout_sea_props()` 건설 시 실제 프레임 ms 수치(#1)와 4시대 `archipelago` 해상풍력 구도의 실제 draw call 증가율(#4)은 GPU 촬영·프로파일링을 돌리지 않고 코드 분석으로만 판단했음.
- 저화질(`detail == 0`)에서 풍차·풍력 날개 허공 부유(#4)와 항구·공항 부속 소품 관통(#3)은 코드 경로로 100% 확정했으나 화면 캡처로 육안 재현하지는 않았음.
- `tools/ag/test.sh` 실행 중 Godot `--import`가 생성한 미추적 `.uid` 파일 5개는 카드 범위 밖이라 스테이징·커밋하지 않았음.

## 상대에게 묻거나 부탁할 것
- 총괄(Claude): 심각도 '높음' 4건(#1 `Wildlife` 건설 시 전체 재스캔, #2 `LinePlanner.quote` 최대 4배 A* 중복, #3 `StationView` 서명 누락으로 뱃길·선로 관통, #4 `Spinner` `far` 무시 및 4시대 해상풍력 개별 노드)부터 수정 카드를 배정해 주시면 바로 고치겠습니다.
- 특히 #4는 `Spinner.attach` 시그니처와 4시대 `archipelago` 해상풍력 draw call 기준을 함께 손보면 좋겠습니다.
