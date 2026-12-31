# X3 화면에 옛 값이 남는 문제 수정 보고 (Antigravity)

- 브랜치: `ag-X3` (기준 커밋 `08cc94f`, push 안 함)
- 고친 파일: `scripts/ui/title_screen.gd`, `scripts/ui/hud_controller.gd`, `scripts/ui/newspaper.gd`, `scripts/ui/settings_view.gd`, `scripts/content/options.gd`, `scripts/main.gd`, `scripts/engine/line_planner.gd`
- 추가한 시험: `tests/ag/test_x3_ui.gd` (GUT, 9개 테스트 — 기존 시험 미수정)
- 최종 시험 결과: `tools/ag/test.sh` 전체 통과 (**232/232 Tests, 24,833 Asserts, 오류·경고 0건**)

---

## 번호별 결과 요약

| 번호 | 판정 | 커밋 | 요약 |
| --- | --- | --- | --- |
| #4 | **고침** | `d2b260d` | `TitleScreen.close()`에서 `_scroll`/`_root`를 `null`로 비우고, `redraw()`의 `await` 전후에 `is_instance_valid` 및 화면 상태 검사를 추가해 `previously freed` 오류 방지 |
| #6 | **고침** | `1918379` | `LinePlanner.quote()` 40줄(구 44줄)의 `fast` 판정에 `era >= FAST_ERA[mode]` 및 우주 제외 조건을 추가하고, `MainController._set_line_mode()`에서 `plan_opts["fast"] = false` 초기화 |
| #10 | **고침** | `415c162` | `HudController.bind_engine()`에서 `world_rebuilt`를 구독해 새 판·불러오기 시 옛 길잡이를 종료하고, `start_guide()`와 길잡이 완료 분기에서 `_rail_btns[k].modulate` 및 세로 지도 단추(`_map_btn.visible`) 복구 |
| #11 | **고침** | `395f786` | `HudController`에 표시 중인 선택 사건 서명(`_modal_dilemma_sig`)을 두고, `world_rebuilt` 또는 `active_dilemma` 변경 시 옛 선택 사건 창을 닫고 새 선택 사건으로 교체 |
| #13 | **고침** | `220ec59` | `Newspaper`의 읽은 호수 기록을 엔진 `Ext.data(eng, "press")` 밖 UI 정적 테이블(`_read`)로 옮겨 `open()` 뒤에도 `state_hash()` 결정성 유지, `world_rebuilt` 연결로 새 판·불러오기 시 초기화 |
| #14 | **고침** | `c84d2c8` | `Options.apply_global()`에 오디오 버스 음소거 반영, `SettingsView.fill()`이 `Options.quality()`/`Options.read("mute")`를 직접 읽도록 변경, `HudController.restyle()`과 `MainController._apply_loaded_options()`(`reload_saves`·`_saves_loaded`)에서 화질·음소거·화면 배율 즉시 동기화 |
| #15 | **고침** | `4626a2c` | `HudController.restyle()`에 `_coach_step = -1`을 추가해 언어 변경 직후 길잡이 말풍선이 새 언어로 다시 그려지도록 수정 |
| #16 | **고침** | `8edb049` | `HudController._add_mode_row()`에서 우주(`Lands.world(engine) == "space"`)일 때 중복되는 `truck` 단추를 건너뛰고, `MainController`의 `link_requested`도 우주에서는 `road`를 고르도록 맞춤 |
| #17b | **고침** | `0ab7960` | `TitleScreen._free()` 진입 시 우주가 잠긴 경력이면 `cfg["preset"]`을 `"balanced"`로 되돌려 잠긴 달·화성 지도가 실행되지 않게 수정 |
| #17a | **못 함** | - | 코드 대조로 실제 버그 확인(`scripts/vehicles/fleet_view.gd:61`, `scripts/vehicles/smoke_field.gd`). 카드의 '고칠 파일' 범위 밖(`scripts/vehicles/`는 총괄 폴더)이라 미수정 |
| #17c | **못 함** | - | 코드 대조로 실제 버그 확인(`scripts/ext/press.gd:52-63, 133`). 카드의 '고칠 파일' 범위 밖이라 미수정 |
| #17d | **못 함** | - | 코드 대조로 실제 버그 확인(`scripts/world/wildlife.gd:65, 105`). 카드의 '고칠 파일' 범위 밖이라 미수정 |
| #17e | **못 함** | - | 코드 대조로 실제 버그 확인(`scripts/world/station_view.gd:27, 268`). 카드의 '고칠 파일' 범위 밖이라 미수정 |

---

## 한 일

### 1. 수정 전 재현 검증 (`tests/ag/test_x3_ui.gd` 선작성 후 `tools/ag/test.sh` 실행)
- 수정 전 결과: **223/232 통과, 9건 실패** (기존 시험 223건 전부 통과, 신규 시험 9건 전부 실패 확인).
  - `#4`: `SCRIPT ERROR: Invalid assignment of property or key 'scroll_vertical' with value of type 'int' on a base object of type 'previously freed'.` 및 `_scroll` 잔류 재현.
  - `#6`: 시대 2 철도 견적이 `fast=true` 때문에 `ERR_ERA_LOCKED`로 실패하고, `_set_line_mode("rail")` 뒤에도 `plan_opts["fast"]`가 `true`로 남음.
  - `#10`: `start_guide(false)`·완료 시 `_rail_btns[k].modulate`가 노란색(`COLOR(1.6445, 1.4143, 0.8159, 1.0)`)으로 굳고 `_map_btn.visible`이 `false`로 남으며, `new_game()` 뒤에도 `guide_at == 0`·`_coach.visible == true` 잔류.
  - `#11`: `GRANT` 창이 열린 상태에서 `STRIKE` 저장을 불러와도 `GRANT` 창이 남고 선택지 클릭 시 `STRIKE`가 처리되지 않음.
  - `#13`: `Newspaper.open(eng_a)` 뒤 `eng_a.state_hash()`가 `eng_b.state_hash()`와 불일치.
  - `#14`: 설정 불러오기 뒤 `AudioServer.is_bus_mute(0)`, `hud.quality`, `hud.is_muted`, `SettingsView`의 화질·음소거 표시 모두 옛 값 유지.
  - `#15`: `ko` → `en` 전환 뒤에도 길잡이 말풍선이 한국어 그대로 남음.
  - `#16`: 달 지도 노선 만들기에서 `Mode_road`와 `Mode_truck`이 둘 다 생성됨.
  - `#17b`: 초보 경력으로 바뀐 뒤에도 `title.cfg["preset"]`이 `"moon"`으로 남아 시작 단추로 잠긴 달 지도가 실행됨.

### 2. 번호별 수정 및 개별 커밋
- `#4` (`d2b260d`), `#6` (`1918379`), `#10` (`415c162`), `#11` (`395f786`), `#13` (`220ec59`), `#14` (`c84d2c8`), `#15` (`4626a2c`), `#16` (`8edb049`), `#17b` (`0ab7960`)를 각각 단독 커밋으로 분리해 기록함.
- `#13`에서는 `Newspaper._read` 정적 딕셔너리에 엔진 `instance_id`별로 읽은 최고 호수를 저장하되, `eng.world_rebuilt`에 `CONNECT_ONE_SHOT`으로 `_forget_id.bind(id)`(정수 ID만 캡처해 순환 참조 없음)를 연결해 새 판·불러오기 시 자동 초기화되게 했고, 옛 저장에 이미 남아 있을 수 있는 `d.get("read", 0)`도 읽기 전용으로 존중함.

### 3. 최종 검증
- 모든 커밋을 마친 뒤 `tools/ag/test.sh` 실행: **232/232 Tests, 24,833 Asserts, SCRIPT ERROR·Parse Error·경고 0건**.
- 수정한 파일은 모두 `X3.md`의 '고칠 파일' 목록, 신규 시험 `tests/ag/test_x3_ui.gd`, 그리고 이 inbox 보고서로 제한함.

## 못 한 일
- **#17a** (`scripts/vehicles/fleet_view.gd`, `scripts/vehicles/smoke_field.gd`), **#17c** (`scripts/ext/press.gd`), **#17d** (`scripts/world/wildlife.gd`), **#17e** (`scripts/world/station_view.gd`)는 모두 코드 대조 결과 실제 버그임을 확인했으나, 카드 `X3.md`의 '고칠 파일' 범위 밖(`scripts/ui/`, `scripts/content/options.gd`, `scripts/main.gd`, `scripts/engine/line_planner.gd` 44줄 둘레 외 수정 금지)이므로 건드리지 않았습니다.

## 확인 못 한 일
- 실제 Mac GPU 창 / 웹 브라우저 `.ttsave` 파일 가져오기 대화상자 / iPad 실기기에서의 화면 배치·배율(`Quality.apply_scale`)·3D 화질(`Quality.apply`) 육안 확인은 헤드리스 GUT 시험 범위 밖이라 수행하지 못했습니다.
- Godot `--import` 실행 시 자동 생성된 `tests/ag/*.gd.uid` 미추적 파일은 카드 범위 밖이라 스테이징·커밋하지 않았습니다.

## 상대에게 묻거나 부탁할 것
- 이번 카드에서 고칠 파일 제한으로 남긴 `#17a`, `#17c`, `#17d`, `#17e` 4건은 총괄에서 직접 반영하거나 별도 카드로 배정해 주시면 바로 처리할 수 있습니다(`#17d`, `#17e`는 `scripts/world/` 작업 카드인 `X4`와 파일이 겹칠 수 있으니 통합 순서 확인이 필요합니다).
- `#13`에서 신문 읽음 상태를 엔진 `state` 밖 UI 세션 상태로 옮겼으므로 저장 파일을 다시 열면 최신 호가 다시 안 읽음으로 뜰 수 있습니다(결정성 우선 선택). 저장 간에도 읽음 여부를 유지하려면 별도 `Career` 키나 `state_hash()` 제외 필드로 설계할지 의견 부탁드립니다.
- `ag-X3` 브랜치의 커밋 10건(번호별 9건 + 이 보고서 1건)을 검토·통합 부탁드립니다(push하지 않음).
