# N1 터널 입구를 선로의 각도에 맞춘다 보고 (Antigravity)

브랜치: `ag-N1` (push 안 함)  
커밋: `b3118f2` (1번 철도 입구 정렬 선행 커밋), `f32ce72` (2·3·4번 회전 땅 구멍·짧은 터널·도로 터널)

---

## 한 일

### 1. 수정 전 실패 재현 (`tests/ag/test_n1_tunnel.gd`)
- 수정 전 `tools/ag/test.sh` 선실행 결과: **234/237 통과, 3건 실패** (25,082/25,089 asserts).
  - 곧은 3칸 단선·복선·경사 터널은 통과했으나,
  - 비스듬한 계단 3칸 단선(`좌우 벗어남+차반폭 2.994 / 3.001 >= 0.700`, `fwd = (0, -0.066, -0.998) / (0.998, -0.065, 0)`),
  - 비스듬한 계단 3칸 복선(`3.391 / 3.397 >= 1.300`),
  - 굽은 길 3칸 단선(`5.229 >= 0.700`)이 모두 벽 충돌로 실패함을 확인함.
  - 참고: 헤드리스(Dummy RenderingServer)에서는 `MultiMesh.get_instance_transform()`이 항등행렬을 돌려주므로, 수정 전에는 `WayView._mouths()` 출력(`lots`), 수정 후에는 `WayView.get_portals()`의 실제 배치 `Transform3D`를 읽도록 구성함.

### 2. 항목별 구현

1. **철도 터널 입구의 `LanePath` 정렬 및 굽이 회피 (`b3118f2`)**
   - `scripts/world/track_view.gd`: 외부 뷰가 `TrackView`와 동일한 노선·임시 선로 목록을 읽을 수 있도록 읽기 전용 `all_paths()` 추가(+4줄).
   - `scripts/world/way_view.gd`:
     - `_rail_tunnels()`가 `world.tracks.all_paths()`와 `world.tracks.lane_of(r)`를 직접 써서 실제 선로가 터널 칸 묶음에 드나드는 지점(`_crossing_s()`)과 진행 방향·높이·기울기(`lp.at()`, `lp.ahead()`)로 입구를 배치.
     - `_fit_rail_portal()`이 입구 모형 점유 구간(`z ∈ [-2.60, +1.60]`, 옹벽 끝~굴 뒷벽) 안에서 단선/복선 레일(`tracks.side_at()`)의 최대 좌우 벗어남 + 열차 반폭(`0.36`)이 입구 안쪽 반폭(`half_inner - 0.04`)보다 작은지 검사하고, 벽에 닿으면 곧은 쪽(안쪽·바깥쪽)으로 입구를 단계 이동. 긴 연속 굽이에서만 현(chord) 방향·중심 보정을 보조로 적용.
     - 여러 노선이 같은 터널을 공유할 때 입구가 겹치지 않도록 위치(`2.2` 미만)·방향(`dot > 0.5`) 기준 중복 제거.
     - `WayView.refresh()`의 `_sig`에 `eng.infra_version`, `world.shape_version`, 노선 수를 포함해 주변 선로가 휘거나 바뀌면 입구도 갱신되도록 함.
     - `LanePath` 대상 밖인 초고속관 등 미포함 칸만 기존 `_mouths()` 폴백 유지.

2. **회전 땅 구멍(`TerrainView.set_cuts`) 및 검은 틈 차단 (`f32ce72`)**
   - `scripts/world/terrain_view.gd`:
     - `CUT_RES`를 `8 → 16`(픽셀당 0.25 월드 단위 = 1m)으로 높여 대각선 구멍 계단 오차를 절반으로 줄임(150×150 지도 기준 L8 2400×2400 = 약 5.76MB, 입구 AABB만 스캔).
     - `_stamp_rotated_cut()`이 입구 원점과 진행 방향(`in_dir`) 기준의 회전 네모로 `cut_map`을 찍되, 픽셀 네 모서리의 최대 투영 반경(`ext_x`, `ext_z`)이 모두 입구의 외벽·바닥(`half_inner + 0.20` 옹벽, `half_inner + 0.25` 굴)과 앞뒤 범위(`[-2.55, +1.48]`) 안에 완전히 들 때만 뚫어 검은 틈이 입구 밖으로 새지 않게 함.
     - 앞벽(`z = -0.60`) 안쪽 구간(`lz > -0.45`)에서 지형 높이(`sample(wx, wz)`)가 입구 지붕 높이(`portal_y + 1.85`)보다 이미 높은 산비탈 픽셀은 뚫지 않아, `tunnel-0101.png`처럼 뒷벽 너머로 산에 검은 구멍이 생기는 현상을 제거함.

3. **짧은 터널(입구 모형 두 개보다 짧은 구간) 처리 결정 (`f32ce72`)**
   - **기준**: 입구 모형 덮개 두 개 합 `MIN_TWO_PORTAL_LEN = 4.40`(개당 `2.20`, 즉 1칸 직선 `4.00`·1칸 대각선 약 `2.83`은 미만, 2칸 대각선 약 `5.66` 이상은 충족).
   - **선택**: **입구 없는 깎은 길(open cutting)** — 입구 0개 + `cut_map` 미사용 + `TerrainView._apply_open_cuts()`로 해당 터널 칸의 `terrain.node`를 `road_y`까지 낮추고 `calm = 1.0`으로 설정(`terrain.base`와 엔진 규칙·저장 데이터는 불변).
   - **까닭**:
     - `WayModels._tunnel()`은 뒤쪽(`z = +6.2m`)이 검은 차광벽(`DARKNESS`)과 뒷돌담으로 완전히 막혀 있고 옹벽도 앞쪽(`-Z`)에만 있어, 같은 모형을 한 번만 놓으면 반대편에서 열차가 막힌 뒷벽을 뚫고 나오는 부자연스러운 모습이 됨(모형 파일 `way_models.gd`는 이번 카드 범위 밖).
     - 반면 `terrain.node`를 선로 높이로 낮춘 깎은 길은 양옆 언덕·산 칸이 그대로 높아 절개지 바위 경사가 자연스럽게 형성되고, `cut_map` 구멍도 쓰지 않아 검은 틈·벽 충돌·맞붙은 상자 문제가 모두 사라짐.

4. **도로 터널 점검 및 보정 (`f32ce72`)**
   - 점검 결과: `FleetView.lane()`의 도로 `LanePath`는 `rmax = 0.46`(<= 1.0)이라 `_ease()`를 타지 않고 모서리 회전이 칸 안쪽에서 끝나므로, 곧은 도로 터널 입구는 칸 경계 직교 방향(`SmartPathfinder.DIRS`)과 차량 경로가 어긋나지 않음.
   - 다만 ① 1칸 도로 터널도 입구 둘이 맞붙는 상자 문제가 같아 깎은 길(`open_cuts`)로 전환했고, ② 입구 바로 바깥 칸이 90도 꺾이는 경우에는 옹벽(`2.60`)이 커브 차선을 가리므로 굴 안쪽이 2칸 이상 곧을 때 최대 `2.0`만큼 안쪽으로 들여 차량 경로가 벽에 닿지 않게 보정함(`_road_mouths()`).

### 3. 검증 결과
- `tools/ag/test.sh` 전체 통과: **240/240 Tests, 25,140 Asserts, 새 경고·오류 0건**.
  - `tests/ag/test_n1_tunnel.gd` 8개 시험: 곧은 3칸 단선, 비스듬한 계단 3칸 단선, 굽은 길 3칸 단선, 곧은·비스듬한 3칸 복선, 경사 입구 높이·기울기 일치, 1칸 직선·대각선 깎은 길(및 `rebuild_infra` 재실행 유지), 회전 `cut_map` 픽셀 전수 검사(외곽 누수 0건·지붕 위 산비탈 미절개), 도로 터널(곧은 3칸·굽은 진입 3칸·1칸 깎은 길).
- Mac GPU 실렌더 확인: `tools/ag/shot.sh n1_after 960x720 1 "" mobile tests/visual/ways_shot.gd` 실행(오류 0건).
  - `builds/shots/n1_after_tunnel_rail_2.png` (draw 631): 복선 고속선로 터널 입구와 전차선·선로 정렬 양호, 뒷벽 너머 검은 틈 0건.
  - `builds/shots/n1_after_tunnel_highway.png` (draw 714): 4차로 고속도로 터널 입구 정렬 및 지형 밀착 양호, 검은 틈 0건.

---

## 못 한 일
- `docs/archive/shots/feedback/`에 전후 비교 이미지를 직접 추가하지 않았습니다.
  - 까닭: 작업 지시에서 카드의 '고칠 파일'과 `docs/team/inbox` 밖을 바꾸지 말라고 제한했고, 허용 명령 목록(`tools/ag/settings.json`)에 파일 복사(`cp`/`mv`)가 없어 `builds/shots/n1_after_tunnel_rail_2.png`, `builds/shots/n1_after_tunnel_highway.png`로만 생성·육안 확인했습니다. (수정 전 상태는 기존 `docs/archive/shots/feedback/tunnel-0101.png`가 기록 중입니다.)

---

## 확인 못 한 일
- `tunnel-0101.png`와 완전히 동일한 시드·좌표의 비스듬한 1칸 단선 터널 장면(실제 게임 중 촬영본)을 동일 구도로 재촬영해 대조하지는 못했습니다(대신 GUT 단위 시험 8건으로 비스듬한 계단·굽이·1칸·회전 구멍을 수치 검증했고, `ways_shot.gd` 고원 지형으로 실렌더를 확인했습니다).
- iPad 실기기 및 `gl_compatibility` 렌더러에서의 프레임·표시 확인은 수행하지 않았습니다(실기기 미확인).
- Godot `--import` 시 자동 생성된 미추적 `.uid` 파일 6개(`scripts/models/people_models.gd.uid`, `tests/ag/*.gd.uid`)는 범위 밖이라 스테이징·커밋하지 않았습니다.

---

## 상대에게 묻거나 부탁할 것
- `ag-N1` 브랜치의 커밋(`b3118f2`, `f32ce72` 및 이 보고서 커밋)을 검토·통합 부탁드립니다.
- `builds/shots/n1_after_tunnel_rail_2.png`와 `builds/shots/n1_after_tunnel_highway.png`를 보관하시려면 `docs/archive/shots/feedback/`로 옮겨 주세요.
- 추후 1칸 짧은 터널에도 양쪽이 뚫린 전용 짧은 터널 모형(뒷벽 없는 아치)을 넣고 싶다면 `WayModels`에 관통형 모형을 추가하는 별도 카드로 진행하면 깔끔하겠습니다.
