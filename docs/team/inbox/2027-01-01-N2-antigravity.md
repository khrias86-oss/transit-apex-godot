# N2 이어 가는 임무에 강한 경쟁사, 터널 목표 낮추기 보고 (Antigravity)

브랜치: `ag-N2` (기준 `53d0ce3`, 커밋 7건 + 이 보고 1건, push 미실행)

## 한 일

번호별 커밋으로 카드 N2의 1~6번과 GUT 시험을 구현하고 `tools/ag/test.sh` 전체 통과(239개 시험, 25,172개 단언, 실패·경고 0건)를 확인했습니다. 기존 시험 파일은 하나도 수정하지 않았습니다.

1. **N2-1 (`b4db8ed`) — 이어 갈 때 모자란 경쟁사 보충**
   - `scripts/engine/tycoon_engine.gd`: `_make_company`를 공개 메서드 `make_company`로 열어 외부(`Carry`)에서도 같은 형식으로 경쟁사를 생성할 수 있게 했습니다.
   - `scripts/engine/carry.gd`: `cmd_next()`에서 시대 전환·투자금 보너스 적용 뒤 `_sync_rivals()`를 호출해 살아 있는 경쟁사(`active && acquired_by == ""`)가 다음 편의 `rivals`보다 적으면 모자란 만큼 보충합니다. 살아 있는 경쟁사는 최대 3곳(`MAX_RIVALS`)을 넘지 않고, 이미 많거나 `rivals == 0`이면 그대로 둡니다. 또한 `raised()` 전에 경쟁사를 보충해 `takeover` 과제가 새로 들어온 경쟁사까지 정확히 반영하도록 순서를 정리했습니다.
2. **N2-2 (`055f473`, 보강 `8680d50`) — 새 경쟁사 초기 힘(장별 비율 자금 + 2~3개 노선)**
   - `scripts/engine/carry.gd`: 장별 초기 가치 비율 `RIVAL_RATIO`([1장 50%, 2장 60%, 3장 70%, 4장 80%, 5장 90%])를 두고 `make_company`의 기본 대출($200K)을 감안해 초기 기업가치가 플레이어 가치의 장별 비율이 되도록 시작 돈을 계산합니다(플레이어 가치가 작을 때도 새 판 AI 기본 자금 `680,000 + (era - 1) * 200,000` 미만으로는 내려가지 않게 하한을 두었습니다).
   - `_seed_rival_lines()`에서 `AiSystem._open_line`을 호출해 1~2장 2노선, 3~5장 3노선을 즉시 개설합니다. 초기 설립 시에만 정상 대출 한도(`lend: true`)와 실패 시 후보 폭 확장(`pool >= 8`)을 적용해 150×150 지도에서 `passive`/`cutthroat` 경쟁사도 공짜 돈 없이 2~3노선을 안정적으로 열 수 있게 했습니다. 지을 곳이 없으면 노선 없이 돈만 갖고 진입하며, 플레이어의 역·선로·돈은 건드리지 않습니다.
3. **N2-3 (`4e6387e`) — 장별 난이도 표 정비 및 상향 전용 적용**
   - `scripts/content/campaign.gd`: `difficulty_of(chapter)`(1장 `passive`, 2장 `balanced`, 3장 `aggressive`, 4장 `aggressive`, 5장 `cutthroat`)와 `max_difficulty(current, target)`를 추가하고 `config_of()`가 이를 쓰도록 바꿨습니다.
   - `scripts/engine/carry.gd`: 이어 갈 때 기존 살아 있는 경쟁사의 난이도를 다음 장 난이도와 비교해 더 높은 쪽으로만 갱신합니다(절대 낮아지지 않음).
4. **N2-4 (`7ba8520`) — 번호(`ai_n`)·이름 비중복과 가상 프리셋 추가**
   - `scripts/engine/game_data.gd`: `AI_PRESETS`에 실제 상표와 무관한 가상 회사 6곳(`Ironvale Transit Co.`, `Windcrest Air & Sea`, `Cinderhill Haulage`, `Redpine Railworks`, `Saltwind Carriers`, `Copperline Logistics`)을 기존 3개 페르소나에 맞춰 추가했습니다.
   - `scripts/engine/carry.gd`: `_next_ai_id()`와 `_pick_preset()`이 파산·인수로 사라진 회사까지 포함한 `state["companies"]` 전체를 검사해 번호와 이름이 절대 겹치지 않게 합니다(프리셋 9곳이 모두 소진돼도 `#n` 접미사로 비중복 보장).
5. **N2-5 (`b6d631e`) — 새 경쟁사 진입 소식(한국어·영어)**
   - `assets/i18n/engine.csv`: `NEWS_RIVAL_ENTERED`(한국어: `새 경쟁사 %s이(가) 들어왔습니다`, 영어: `New rival %s has entered the market`)와 새 가상 경쟁사 6곳의 한국어·영어 이름을 추가했습니다.
   - `scripts/engine/carry.gd`: 새 경쟁사가 들어올 때마다 `eng._push_news("NEWS_RIVAL_ENTERED", ["@" + String(rival["name"])], "corporate")`를 띄웁니다.
6. **N2-6 (`7ad3549`) — 터널 목표 하향 및 이어 가기 상한·다리 대체**
   - `scripts/content/campaign.gd`: `m05`의 `tunnels` 목표를 `6 → 3`으로 낮췄습니다.
   - `scripts/content/trials.gd`: `GOALS["tunnels"]`를 `[6, 8, 10, 12, 12] → [3, 4, 5, 6, 6]`으로 낮췄습니다.
   - `scripts/engine/carry.gd`: `diggable_tunnels()`(물이 아니고 높이 2 이상이며 도시·공장·역·선로·도로가 없는 칸 수)를 추가해 `raised()`에서 터널 목표가 `이미 판 수 + floor(가용 칸 * 0.4)`를 넘지 않도록 `_round()` 뒤에도 상한을 적용했고, 더 팔 곳이 3칸 미만이면 `bridges` 과제로 대체합니다.
7. **GUT 시험 (`8680d50`) — `tests/ag/test_n2_rivals.gd`**
   - 7개 시험 추가: 0 경쟁사→`m03`→`m06`→`m11` 이어 가기 및 플레이어 자산 불변·소식 한/영 번역, `rivals == 0` 및 과다 경쟁사 유지, 장별 난이도 표 및 단조 증가, 지을 곳 없는 지도에서 2~5장 비율(60/70/80/90%) 자금 진입, 파산·인수 반복 후에도 ID·이름 비중복(프리셋 초과 포함), 저장·불러오기 상태 해시 일치, `m05`/`trials` 터널 목표 하향·40% 상한·평지 다리 대체.

### 변경 파일
- `scripts/engine/tycoon_engine.gd`
- `scripts/engine/carry.gd`
- `scripts/engine/game_data.gd`
- `scripts/content/campaign.gd`
- `scripts/content/trials.gd`
- `assets/i18n/engine.csv`
- `tests/ag/test_n2_rivals.gd`

### 검사 결과
- `tools/ag/test.sh`: **239/239 통과** (25,172 asserts, SCRIPT ERROR / Parse Error / Failed 0건)

## 못 한 일
- 없음. 카드의 모든 항목(1~6번, GUT 시험, 번호별 커밋, `tools/ag/test.sh` 통과)을 완료했습니다. (지시에 따라 `git push`는 하지 않았습니다.)

## 확인 못 한 일
- GUI 화면에서의 실제 플레이 연출(소식 티커 줄바꿈·회사 색상 가독성, 20편 연속 이어 가기 장기 밸런스 시뮬레이션)은 헤드리스 단위 시험 범위 밖이라 직접 눈으로 확인하지 못했습니다.
- `tools/ag/test.sh`의 `--import` 실행 과정에서 추적되지 않은 `.uid` 파일 6개(`scripts/models/people_models.gd.uid`, `tests/ag/*.gd.uid`)가 작업 트리에 생성되었으며, 카드 범위 밖 파일이므로 커밋에 포함하지 않고 그대로 두었습니다.

## 상대에게 묻거나 부탁할 것
- `ag-N2` 브랜치를 검증·반영하실 때 `1장(m03, m04)` 이어 가기의 경쟁사 초기 가치 비율(50%, 최소 새 판 AI 자금 680K 하한)과 초기 노선 설립 시 정상 대출 한도 활용(`lend: true`) 정책이 의도와 맞는지 확인 부탁드립니다.
- 또한 `tests/sim/mission_sim.gd` 같은 장기 모의 경기에서 3~5장 신규 경쟁사의 압박 강도가 적절한지 총괄 측에서 한 번 돌려봐 주시면 좋겠습니다.
