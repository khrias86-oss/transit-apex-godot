# K2 영어 문구 다듬기 보고 (Antigravity)

## 한 일
- `assets/i18n/ui.csv`의 **영어(`en`) 열만** 다듬었습니다. 열쇠(`keys`)와 한국어(`ko`) 열, 자리 표시자(`%s`, `%d`, `%.1f`, `%+d`, `%%`)의 개수와 차례는 모두 그대로 유지했습니다.
- **바꾼 줄 수**: **102줄** (`assets/i18n/ui.csv`, +102/-102)
- **단추 18자 제한 준수**: `scripts/ui/` 및 `scripts/platform/cloud.gd`에서 단추로 쓰이는 키를 전수 점검해 18자를 넘거나 치환 후 넘칠 수 있던 문구를 간결하게 줄였습니다(`UI_DOUBLE_LINE`, `UI_LEVEL_NEED`, `UI_TRADE_LINK`, `UI_S_TIPS`, `UI_S_FOLDER`, `UI_LINE_HOME`, `UI_RENEW_ALL`, `UI_RENEW_BACK`, `UI_MIXED_FIX`, `UI_ADD_LOOP`, `UI_CARRY`, `UI_STAFF_SWAP`, `UI_PL_INVEST`, `UI_PL_STAKE`, `CL_ERASE`, `CL_TAKE`, `CL_KEEP` 등).
- **문장형(첫 글자만 대문자)·느낌표 제거·전문 용어 순화**:
  - `UI_AR_CRASH`: `Crash!` → `Crash` (느낌표 제거; 영어 열 느낌표 0건 확인)
  - `SEAT_OPS`/`TECH`/`SALES`/`MONEY`: `Head of Operations` 등 → `Head of operations` 등 문장형 통일
  - 전문 용어·영국식 철자 순화: `Catchment` → `Service area`, `Berths in use`/`Stands in use` → `Docks in use`/`Gates in use`, `City goodwill` → `City reputation`, `Realized profit` → `Profit taken`, `Investable cash` → `Cash to invest`, `Colour-safe signals` → `Color-safe mode`, `Value chain` → `Supply chain`
- **용어 통일**:
  - 역 = `station` (`UI_B_STOPS`, `UI_TRAIN_HOME`, `UI_LINE_HOME`, `UI_LINE_HOME_B`, `UI_RENEW_NOTE`의 `stop`을 `station`으로 통일; `UI_ST_RAIL`도 `UI_KIND_RAIL`과 맞춰 `Train station`으로 통일)
  - 과제 = `mission` (`UI_CARRY_B`, `UI_CARRY_GOALS`의 `goals` → `missions`)
  - 도시 = `city` (`UI_S_TAG_TOWN`, `UI_INFO_TOWNS`, `UI_CHAIN_PICK`, `UI_CHAIN_TOWN`, `UI_FIRM_TOWNS`, `UI_TOWN_SUM`, `UI_TOWN_MINE`, `UI_TOWN_TAKES`, `UI_LORE_INTRO`, `UI_WHO_MAYA`의 `town`을 `city`로 통일)
  - 공장 = `plant` (`UI_S_TAG_PLANT`: `Industries` → `Plants`), 시대 = `era` (`UI_LORE_ERAS`: `Five ages` → `Five eras`), 운행비 = `Running cost` (`UI_FIRM_RUN`: 단수 통일)
- **직역 투 개선**: `Time of day flows` → `Day-night cycle`, `fastest vehicle on sale` → `fastest available vehicle`, `to save heat and battery` → `to reduce heat and save battery`, `Saves go up` → `Saves upload`, `Plan a line to the gate` → `Plan export line` 등 어색한 표현을 자연스러운 영어로 고쳤습니다.
- **시험 통과**: `tools/ag/test.sh` 실행 결과 전체 통과 (`Tests: 207`, `Passing Tests: 207`, `Asserts: 23516`, 오류·경고 0건).

### 대표 10가지 전후 비교
| 열쇠 | 한국어 | 고치기 전 (`en`) | 고친 뒤 (`en`) | 바꾼 이유 |
| --- | --- | --- | --- | --- |
| `UI_TRADE_LINK` | 항구·공항까지 노선 그리기 | `Plan a line to the gate` | `Plan export line` | 단추 23자 → 16자, 직역(`gate`) 개선 |
| `UI_ADD_LOOP` | 교행지 한 곳 놓기 (%s) | `Add a passing loop (%s)` | `Add loop (%s)` | 단추 23자 → 13자 |
| `UI_RENEW_ALL` | 다니는 %d대 모두 이 차로 바꾸기 (%s) | `Swap all %d for this one (%s)` | `Swap all %d (%s)` | 단추 29자 → 16자 |
| `UI_MIXED_FIX` | 한 종류로 맞추기 | `Make them all the same` | `Use one model` | 단추 22자 → 13자 |
| `UI_LINE_HOME` | 차량 모두 역으로 되돌리기 | `Return all to stops` | `Send to stations` | 단추 19자 → 16자, `역=station` 통일 |
| `CL_ERASE` | 아이디와 서버 저장 지우기 | `Delete ID and online saves` | `Delete ID & saves` | 단추 26자 → 17자 |
| `UI_ST_AREA` | 이 역이 모으는 곳 | `Catchment` | `Service area` | 전문 용어 순화 |
| `UI_S_SAFE` | 색 구분 돕기 | `Colour-safe signals` | `Color-safe mode` | 미국식 철자 통일·간결화 |
| `UI_AR_CRASH` | 충돌! | `Crash!` | `Crash` | 느낌표 제거 |
| `UI_FARE_RULE` | %d개를 %d칸 옮길 때, 지금 살 수 있는 가장 빠른 차량 기준입니다. | `For %d units over %d tiles with the fastest vehicle on sale.` | `For %d units over %d tiles with the fastest available vehicle.` | 오역(`on sale`=할인 중) 바로잡기 |

## 못 한 일
- 없음. (카드의 '고칠 파일' 범위인 `assets/i18n/ui.csv`의 `en` 열과 `docs/team/inbox/` 밖은 수정하지 않았습니다.)

## 확인 못 한 일
- 실제 iPad(2752×2064) 및 PC(1920×1080) 실행 화면에서 영어 로케일로 전환해 단추 줄바꿈이나 잘림이 없는지 육안 스크린샷 확인은 하지 않았습니다(코드의 단추 사용처 전수 조사와 18자 길이 기준으로 점검).

## 상대에게 묻거나 부탁할 것
- `UI_GAME_NAME`은 현재 한국어·영어 모두 `Trans Empire`로 되어 있습니다. 카드 범위상 그대로 두었으니, 향후 게임 제목을 `TRANSIT APEX`로 통일할 때 양쪽 열을 함께 정리해 주시면 좋겠습니다.
- 통합 시 기존 `ag-L1` 등 다른 번역 브랜치와 `assets/i18n/ui.csv` 충돌이 날 수 있으니 병합 시 참고 부탁드립니다.
