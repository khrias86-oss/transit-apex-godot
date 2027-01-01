# X2 노선 견적 불일치 수정 보고 (Antigravity)

- 브랜치: `ag-X2` (기준 커밋 `c2540d1`)
- 고친 파일: `scripts/engine/line_planner.gd`
- 추가한 시험: `tests/ag/test_x2_quote.gd` (GUT, 총 11개 테스트)
- 최종 시험 결과: `tools/ag/test.sh` 전체 통과 (`219/219 Tests`, `23,594 Asserts`, 오류·경고 0건)

---

## 번호별 결과

| 번호 | 판정 | 커밋 | 요약 |
| --- | --- | --- | --- |
| 5 | **고침** | `17c26b7` | 후보 차량별 편성 길이에 맞춰 역 자리·선로를 캐시해 구하도록 `_find_layout()` 분리. 미리보기(`spec_id=""`)와 실제 건설(`BUILD_LINE`의 `spec_id` 지정)의 역 길이·위치·선로·비용이 일치함. |
| 7 | **틀린 지적** | `17c26b7`(확인 시험) | `scripts/engine/line_planner.gd:375-377`(현 489-491줄)에 이미 `if cid == "player": for c in Ext.MODULES["trade"].wanted_at(eng, cells): out[c] = true`가 구현되어 있었고, 기존 `tests/unit/test_side_business.gd:99-114`와 신규 `test_07_trade_contract_is_already_reflected_in_quote` 모두 통과함. 코드는 수정하지 않음. |
| 8 | **고침** | `ea38783` | `_tile_upkeep_delta()`로 칸별 월 유지비 증가분만 합산(기존 보유 선로 중복 차감 제거, `TownSystem.PUBLIC` 도로 및 철도·진공관 역 칸 제외, `Perks.mult(eng, cid, "upkeep")` 및 `_add_extras`의 추가 승강장·교행지 유지비 반영). 기존 터널(`t["tunnel"] != ""`)과 다리(`t["bridge"] != ""`)를 평지 판정에 포함해 기존 언덕 터널의 과다 경사 감속과 신규 철도 터널 유지비 누락을 수정. |
| 9 | **고침** | `f3acf91` | `_fare_mult()`를 추가해 `OpsSystem._settle_fare()`와 동일하게 `economy_phase`, `market_mult`, 시대 4+ 탄소세(및 플레이어 `mfg.carbon_mult`), `EventSystem.modifier(eng, cid, "fare_pax"/"fare_freight")`를 `estimate()`에 반영. `_finish_quote()`에도 `EventSystem.modifier(eng, cid, "speed")`(굽이 제한 전 적용)와 `FinanceSystem.vehicle_run_cost()` 기준의 `cost_discount`·`EventSystem.modifier(eng, cid, "run")`를 반영. 기존 7인자 호출부(`ai_system.gd:170`) 호환을 위해 `estimate()` 끝부분에 기본값 인자(`eng = null, cid = ""`)로 추가. |

---

## 한 일
- **#7 재현 검증(틀린 지적 확인)**: `LinePlanner._accepts_at()`이 `Ext.MODULES["trade"].wanted_at(eng, cells)`를 이미 호출하고 있음을 코드와 단위 시험(`test_07_trade_contract_is_already_reflected_in_quote`)으로 확인해 수정하지 않음.
- **#5 재현 → 수정 → 검증(`17c26b7`)**:
  - 수정 전: 큰 지도(90×90) 시대 3 화물 노선 미리보기가 8칸(`$216,000` 역비, 총 `$563,300`)으로 나오지만 실제 건설 시 5칸(`$162,000` 역비, 실제 차감 `$528,800`)으로 어긋나고, 시대 2에서도 6칸 vs 5칸 불일치가 발생해 3개 테스트 모두 실패 확인.
  - 수정 후: `LinePlanner.quote()`가 후보 차량의 `consist(spec, cars)["tiles"]`별로 `_find_layout()`을 캐시해 평가하고 `worth`에 `total_cost`를 반영하도록 수정. 3개 테스트 및 전체 212개 테스트 통과.
- **#8 재현 → 수정 → 검증(`ea38783`)**:
  - 수정 전: 기존 진공관 증차 유지비 `$4,160`(실제 증가 `$0`), 단선→복선 업그레이드 `$1,365`(실제 `$495`), 신규 철도 역 칸 중복 `$3,570`(실제 `$3,210`), 시내 공공 도로 `$605`(실제 `$0`), 기존 언덕 터널 경사 감속(`8.71일` vs `6.64일`) 및 터널 유지비(`$900` vs `$1,440`) 불일치 4개 테스트 모두 실패 확인.
  - 수정 후: `_tile_upkeep_delta()`와 기존 `t["tunnel"] != ""`/`t["bridge"] != ""` 판정, `Perks.mult(eng, cid, "upkeep")`, `_add_extras()` 추가 유지비 반영으로 4개 테스트 및 전체 216개 테스트 통과.
- **#9 재현 → 수정 → 검증(`f3acf91`)**:
  - 수정 전: 불황(`0.86`)·호황(`1.15`)·시세(`1.35`)·시대 4+ 석탄 탄소세(`0.658`)·친환경 R&D(`0.9316`)·`fare_pax`(`1.3`)·`fare_freight`(`0.8`)·`run`(`1.35`)·`speed`(`0.85`)가 견적에 전혀 반영되지 않아 3개 테스트(11개 단언) 모두 실패 확인.
  - 수정 후: `_fare_mult()`와 `_finish_quote()` 속도/운영비 배율 반영으로 3개 테스트 및 전체 219개 테스트 통과.
- **규칙 준수 확인**: 실제 운임(`Fare`, `OpsSystem._settle_fare`)과 유지비(`FinanceSystem.monthly_upkeep`, `vehicle_run_cost`) 규칙은 건드리지 않았고, 기존 시험(`tests/unit/`)도 변경하지 않음.

## 못 한 일
- 없음. (맡은 5, 7, 8, 9번 모두 코드 대조·재현 시험·수정/판정·번호별 커밋·전체 시험 통과까지 완료)

## 확인 못 한 일
- Mac GUI/iPad 화면에서 노선 만들기 미리보기 UI 표기를 눈으로 확인하거나 전후 스크린샷을 찍지는 않았음(엔진 견적 로직 카드라 헤드리스 GUT 시험만 수행).
- `tests/sim/balance_sim.gd`, `tests/sim/mission_sim.gd` 같은 장기 모의 경기는 `tools/ag/test.sh` 범위에 포함되지 않아 별도 실행하지 않았음.

## 상대에게 묻거나 부탁할 것
- #7 확인 과정에서 사소한 차이를 하나 발견했습니다: `ForeignTrade.extra_accepts()`(`scripts/ext/foreign_trade.gd:79`)는 `["port", "airport", "rail", "road"]`만 허용해 `hyperloop` 역에는 계약 화물을 넣지 않지만, `LinePlanner._accepts_at()`은 역 종류(`kind`) 없이 `wanted_at()`을 호출해 진공관 노선 견적에도 계약 화물이 포함될 수 있습니다. 실제 플레이 영향이 작고 #7 지적 범위 밖이라 건드리지 않았는데, 맞춰야 하면 알려 주세요.
- `AiSystem.rank_pairs()`(`scripts/engine/ai_system.gd:170`)는 이번 카드 범위 밖이라 수정하지 않아 `LinePlanner.estimate()`를 기존 7인자(`eng = null`)로 호출합니다. AI 후보 순위에도 경기·시세·탄소세를 반영할지 총괄에서 결정해 주시면 됩니다.
- `ag-X2` 브랜치에 커밋만 완료했고 push하지 않았습니다. 검토 후 통합 부탁드립니다.
