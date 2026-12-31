# X4 새로 만든 모형을 마을과 항구에 놓기 보고 (Antigravity, Mac 명령줄)

- 브랜치: `ag-X4`
- 바꾼 파일 (`scripts/world/` 안의 배치 파일 6개와 이 보고서만 수정):
  - `scripts/world/spinner.gd` (`HarborProps.SPIN` 연동으로 해상 풍력 `offshore_rotor_a` 자동 회전 결합)
  - `scripts/world/world_builder_3d.gd` (`FLORA` 온대·고원·삼각주 꽃/나무 4종 추가, 구역당 1종 군락 선택, `low_detail()` 1/4 감축·원거리 컬링, `set_detail` 전 레이어 갱신, 빈터/역 부속 터 나무 겹침 방지)
  - `scripts/world/city_view.gd` (2035년/5시대 미래 공공·광장·드론탑 3종 연결, 마을 길 옆 빈터 탐색 및 `food_truck_a`·`billboard_a`·거리 인물 6종 MultiMesh 배치, 저화질 1/4 감축·원거리 컬링)
  - `scripts/world/road_view.gd` (`manhole_steam_a`와 거리 인물 7종 길가 배치 및 진행 방향 정렬, 서로소 간격 4종 고정으로 그리기 호출 유지, 김/증기 앵커 연동, 저화질 1/4 감축·원거리 컬링)
  - `scripts/world/station_view.gd` (항구 `bollard_row_a`·`container_stack_b`·`gantry_small_a` + 항구 앞 수로 `buoy_red_a`·`buoy_green_a`·`breakwater_a`·`pier_wood_a`, 공항 `windsock_a`·`radar_a`·`hangar_small_a`, 역별 MultiMesh 묶기, 부속 건물 터 예약으로 나무 겹침 차단, 저화질 1/4 감축·원거리 컬링)
  - `scripts/world/wildlife.gd` (물가·해안·먼바다 시설 10종 + 북극 빙산 2종 MultiMesh 배치, 움직이는 물속·물가 동물 4종 `dolphin_a`·`whale_a`·`swan_a`·`duck_a`, 항구·공항·역 주변 이격, 저화질 1/4 감축·원거리 컬링)
  - `docs/team/inbox/2026-12-31-X4-antigravity.md` (본 보고서)

## 한 일

`town_props`, `harbor_props`, `flora_models`, `future_models`, `forecourt_models` 5개 파일의 `names()` 전수(129종)를 `scripts/world/`와 대조해, 이미 배치된 89종은 유지하고 **빠져 있던 40종 전량을 세계에 배치**했다.

1. **마을 소품 — 길가와 빈터 (`town_props` 누락 10종)**
   - 길가(`RoadView.PROPS`, 블록당 4종 고정으로 그리기 호출 유지): `manhole_steam_a`(도로 가장자리 + `anchors()` 증기 연동), `person_sit_a`, `person_dog_a`, `person_kid_a`, `person_bike_a`(도로 진행 방향 정렬), `person_stroller_a`, `busker_a`, `worker_a`.
   - 빈터(`CityView._empty_lots` / `_place_lot_props`, 길 옆 평평한 미점유 초지 칸만 선택, 역 터·선로·건물과 비겹침): `billboard_a`(2시대+), `food_truck_a`(3시대+), 거리 인물 6종(마을당 2종 제한으로 그리기 호출 절감, 대형 소품 터 예약으로 나무 관통 방지).
2. **항구·해안·먼바다 소품 (`harbor_props` 누락 15종)**
   - 부두 앞 수로(`StationView._port`): 뱃길(`sea` 노선)을 피한 물 칸에 `buoy_red_a`, `buoy_green_a`, `breakwater_a`, `pier_wood_a` 배치.
   - 해안·연안·먼바다(`Wildlife._scout_sea_props`, `ModelPlacer.place` MultiMesh 묶기): `pier_wood_a`, `marina_a`(2시대+), `beach_a`(비북극 해안), `fishfarm_a`(비북극 연안), `breakwater_a`, `lighthouse_b`, `buoy_red_a`, `buoy_green_a`, `oilrig_a`(2시대+ 먼바다), `offshore_wind_a`(4시대+ 3기 단지) + `offshore_rotor_a`(`Spinner.attach`가 `HarborProps.SPIN`을 읽어 자동 회전 결합).
   - 움직이는 물가·바다 동물(`Wildlife`): `dolphin_a`, `whale_a`, `swan_a`, `duck_a`.
3. **땅 종류에 맞는 꽃과 나무 (`flora_models` 누락 6종)**
   - `WorldBuilder3D.FLORA`: 온대(`balanced`)에 `cherry_a`·`maple_a`·`apple_a`(구역당 1종 군락으로 자연스러운 분포와 그리기 호출 절감) 및 물가 `willow_a`, 고원(`highland`)에 `maple_a`·`apple_a`, 삼각주(`delta`)에 `cherry_a`·`willow_a` 추가.
   - `Wildlife`: 북극(`arctic`) 수역에 `iceberg_a`(연안)·`iceberg_b`(먼바다) 배치.
4. **역·항구·공항 소품 (`forecourt_models` 누락 6종)**
   - 항구(`StationView._port`): 안벽 해안선에 `bollard_row_a`, 인접 평지 야드에 `container_stack_b`(2시대+)와 `gantry_small_a` 배치(터 예약으로 나무 겹침 차단).
   - 공항(`StationView._airport`): 활주로 북측 잔디에 `windsock_a`·`radar_a`, 인접 평지에 `hangar_small_a` 배치(터 예약으로 나무 겹침 차단).
   - 역 앞 소품 11종은 이미 연결되어 있었으며, 역 단위 MultiMesh 묶기와 저화질 1/4 감축·원거리 컬링을 적용했다.
5. **2035년 미래 건물 (`future_models` 누락 3종)**
   - `CityView`: 5시대(또는 `year >= 2035`)부터 시청 자리에 `b2035_townhall_a`, 공원·광장 및 랜드마크 풀에 `b2035_station_plaza_a`, 업무·랜드마크 풀에 `b2035_dronepad_a` 배치.
6. **휴대폰 화질(`_detail == 0`) 최적화**
   - `WorldBuilder3D.set_detail(level)` 변경 시 `cities`, `roads`, `stations_view`, `wildlife`, `nature`가 모두 갱신되도록 연결.
   - `_detail == 0`에서는 새로 추가된 소품과 길가·역·해안 장식 소품 수를 **4분의 1**로 줄이고, `ModelPlacer.place(..., far)` 및 `Wildlife` 탐색 반경을 단축해 먼 곳을 그리지 않는다.

## 놓은 수 (40/40종 전량 배치 확인)

검증 스크립트로 `archipelago`(4시대, 항구 2·공항 2 포함) + `balanced`(5시대) + `arctic`(2시대) 세 지도(각 150×150)를 생성해 실제 씬 트리에 배치된 개체 수를 집계한 결과다 (`40/40` 누락 0종).

| 분류 | 모형 ID | 놓은 수 | 분류 | 모형 ID | 놓은 수 |
| --- | --- | ---: | --- | --- | ---: |
| 마을·길가 | `manhole_steam_a` | 57 | 해안·바다 | `breakwater_a` | 21 |
| 마을·빈터 | `food_truck_a` | 29 | 해안·바다 | `lighthouse_b` | 15 |
| 마을·빈터 | `billboard_a` | 57 | 해안·바다 | `oilrig_a` | 18 |
| 마을·인물 | `person_sit_a` | 70 | 해안·바다 | `offshore_wind_a` | 82 |
| 마을·인물 | `person_dog_a` | 128 | 해안·바다 | `offshore_rotor_a` | 82 |
| 마을·인물 | `person_kid_a` | 60 | 바다·동물 | `dolphin_a` | 43 |
| 마을·인물 | `person_bike_a` | 121 | 바다·동물 | `whale_a` | 13 |
| 마을·인물 | `person_stroller_a` | 93 | 물가·동물 | `swan_a` | 44 |
| 마을·인물 | `busker_a` | 55 | 물가·동물 | `duck_a` | 53 |
| 마을·인물 | `worker_a` | 119 | 북극·빙산 | `iceberg_a` | 25 |
| 항구·수로 | `buoy_red_a` | 33 | 북극·빙산 | `iceberg_b` | 8 |
| 항구·수로 | `buoy_green_a` | 34 | 꽃·나무 | `cherry_a` | 979 |
| 해안·부두 | `pier_wood_a` | 67 | 꽃·나무 | `maple_a` | 1,278 |
| 해안·부두 | `marina_a` | 36 | 꽃·나무 | `willow_a` | 649 |
| 해안·바다 | `fishfarm_a` | 25 | 꽃·나무 | `apple_a` | 1,094 |
| 해안·바다 | `beach_a` | 40 | 미래 건물 | `b2035_townhall_a` | 12 |
| 항구·야드 | `container_stack_b` | 2 | 미래 건물 | `b2035_station_plaza_a` | 4 |
| 항구·안벽 | `bollard_row_a` | 2 | 미래 건물 | `b2035_dronepad_a` | 13 |
| 항구·야드 | `gantry_small_a` | 2 | 공항 | `windsock_a` | 2 |
| 공항 | `radar_a` | 2 | 공항 | `hangar_small_a` | 2 |

- **휴대폰 화질(`detail=0`) 감축 실측 (`archipelago` 4시대)**: 보통 화질(`detail=1`) `707개` → 저화질(`detail=0`) `168개` (**비율 `0.24`, 정확히 1/4**).

## 그리기 호출 전후 비교 (`tools/ag/shot.sh`, 1376×1032, mobile)

모든 기준 장면에서 증가율이 **+2.8% ~ +13.0%** 로 카드 기준(**+15% 이하**)을 충족했다.

| 스크립트 | 장면 | 변경 전 draw | 변경 후 draw | 증감 |
| --- | --- | ---: | ---: | ---: |
| `world_shot.gd` | `day_city` | 408 | 435 | +27 (+6.6%) |
| `world_shot.gd` | `day_station` | 395 | 422 | +27 (+6.8%) |
| `world_shot.gd` | `day_street` | 216 | 229 | +13 (+6.0%) |
| `world_shot.gd` | `night_city` | 424 | 451 | +27 (+6.4%) |
| `world_shot.gd` | `night_station` | 402 | 430 | +28 (+7.0%) |
| `world_shot.gd` | `night_street` | 231 | 246 | +15 (+6.5%) |
| `street_shot.gd` | `1_block` | 325 | 334 | +9 (+2.8%) |
| `street_shot.gd` | `1_street` | 309 | 318 | +9 (+2.9%) |
| `street_shot.gd` | `1_sea1` | 39 | 44 | +5 (+12.8%) |
| `street_shot.gd` | `1_sea2` | 128 | 137 | +9 (+7.0%) |
| `street_shot.gd` | `3_block` | 372 | 389 | +17 (+4.6%) |
| `street_shot.gd` | `3_street` | 399 | 412 | +13 (+3.3%) |
| `street_shot.gd` | `3_sea1` | 54 | 61 | +7 (+13.0%) |
| `street_shot.gd` | `3_sea2` | 122 | 131 | +9 (+7.4%) |
| `fore_shot.gd` | `city5` | 575 | 606 | +31 (+5.4%) |
| `fore_shot.gd` | `city5_near` | 424 | 465 | +41 (+9.7%) |
| `fore_shot.gd` | `st1` | 327 | 352 | +25 (+7.6%) |

- **저화질(`detail=0`) 그리기 호출 절감 실측**:
  - 마을 (`town_day` → `town_low`): `501 → 387` (**-22.8%**)
  - 항구 (`harbor_day` → `harbor_low`): `1,007 → 685` (**-32.0%**)

## 육안 검수 및 보정 이력

`tools/ag/shot.sh`로 마을·항구·공항·2035년 도시의 낮과 밤 사진을 직접 열어 확인했다(`builds/shots/x4_v2_*`, `x4_a2_*`).
- 1차 촬영에서 발견해 즉시 고친 점:
  1. 공항 인접 평지에 놓인 `hangar_small_a` 지붕을 나무가 뚫던 문제 → `StationView._extra_yards`와 `CityView._prop_boxes`를 `WorldBuilder3D._yards_near()`에 등록해 나무 겹침 완전 해소.
  2. 공항 콘크리트 모서리에 인접 해변(`beach_a`)이 너무 가까이 붙던 문제 → `Wildlife`의 역 주변 금지 반경을 모든 역(공항 4칸, 항구·철도역 3칸)으로 확장해 해소.
  3. 열대 섬(`archipelago`)에 벚꽃(`cherry_a`)이 야자수와 섞여 이질적이던 문제 → 벚꽃은 온대(`balanced`)·삼각주(`delta`)에만 두고 `archipelago`에서 제거(그리기 호출도 추가 절감).
  4. 연안 암초 등대(`lighthouse_b`) 밀도 조정(구역 간격 8→10, 확률 하향)으로 랜드마크 희소성과 성능 균형 확보.
- 2차 촬영 확인: 항구 낮/밤(`x4_v2_harbor_day.png`, `x4_v2_harbor_night.png`)에서 적·녹 항로 부표 야간 발광, 안벽 계선주, 야드 대형 컨테이너 더미 확인; 마을 낮/밤(`x4_v2_town_day.png`, `x4_v2_town_night.png`, `x4_v2_city5_day.png`, `x4_v2_city5_night.png`, `x4_a2_street_3_block.png`)에서 2035 시청·광고판·거리 인물·가로 소품 비겹침 확인; 공항(`x4_v2_airport_day.png`)에서 소형 격납고·레이더·풍향계 및 원경 시추대·방파제·등대·해상풍력 확인.

## 시험 결과
- `tools/ag/test.sh`: **223/223 통과**, `SCRIPT ERROR`/`Parse Error` 0건.

## 못 한 일
- 카드의 고칠 파일 제한(`scripts/world/` 안의 배치 파일과 `docs/team/inbox`)을 지켜 `assets/models/*.res` 사전 굽기(bake), `tests/unit/` 신규 단위 시험 추가, `docs/plan/ROADMAP.md`·`docs/plan/reports/` 갱신은 하지 않았다.
- 규칙에 따라 `git push`는 하지 않고 `ag-X4` 브랜치에 커밋까지만 마쳤다.

## 확인 못 한 일
- iPad 실기기 및 휴대폰 실기기에서의 프레임·그리기 호출·텍스처 메모리(실기기 미확인).
- `gl_compatibility`(웹) 렌더러에서의 야간 조명 및 프레임 실측.

## 총괄에게 묻거나 부탁할 것
1. `docs/plan/cards/X4.md` 기준으로 `ag-X4` 브랜치에 커밋까지만 마쳤습니다. 검수 후 `integration` 통합을 부탁드립니다.
2. `harbor_props`, `town_props`, `flora_models`, `future_models`, `forecourt_models`의 굽기(`tools/ag/bake.sh`)가 아직 반영되지 않았다면 통합 시 함께 구워 두면 로딩 속도와 메모리 절감에 유리합니다.
