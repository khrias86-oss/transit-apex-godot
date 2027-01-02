# L1 영어 글 다듬기 2차 보고 (Antigravity)

## 한 일
- 최신 `c-T02-track` (`3195f9c`) 기준으로 새로 추가된 문자열(`engine.csv` 744줄, `ui.csv` 940줄)과 [cast.gd](file:///Users/judelee/claude/ag-work/L1/scripts/content/cast.gd)를 다시 점검하고, 두 CSV의 **영어 칸만** 다듬었습니다.
- `key` 칸, 한국어(`ko`) 칸, 줄 순서, 자리 표시자(`%s`, `%d`, `%.1f`, `%+d`, `%%`)의 개수와 차례, CSV 큰따옴표·쉼표 처리를 모두 그대로 지켰습니다.
- **고친 줄 수**: 총 **94줄** (`assets/i18n/engine.csv` 24줄, `assets/i18n/ui.csv` 70줄)
- 새로 추가된 문자열에서 `(s)`, `(ies)` 같은 기계적인 복수형 표기(`subsidy(ies)`, `line(s)`, `station(s)`, `plant(s)`, `contract(s)`, `action(s)`, `event(s)`), 영국식/불일치 표현(`stand-off`, `Brackets`, `Safe policy`, `Mon. %d`), 어색한 직역(`Build ways`, `Credit room`, `Room %s`, `Biggest drain`, `Doubled %d tiles`)을 자연스러운 영어로 바로잡았습니다.
- 한국어보다 1.6배 넘게 긴 단추 글(`UI_FIRST_BEGIN`, `UI_S_EXPORT`, `UI_S_IMPORT`, `UI_S_FOLDER`, `UI_TRAIN_HOME`, `UI_RIVAL_COMPARE`, `UI_CO_TAP_LINE`, `UI_MUSIC_UNMUTE`, `UI_MFG_FIND_PLANT`, `CL_TAKE`, `CL_KEEP` 등)을 1~3낱말·첫 글자만 대문자 원칙에 맞게 줄였습니다.
- `tools/ag/test.sh`를 실행해 가져오기(import)와 단위 시험 전체 통과(Tests 270, Passing 270, Asserts 25,901, 오류·경고 0건)를 확인했습니다.

### 1. 낱말 통일표
| 한국어 | 통일 영어 | 비고 |
| --- | --- | --- |
| 노선 | line | `sea route`, `air route` → `sea line`, `air line` 통일 |
| 승강장 | platform | |
| 단선 / 복선 | single track / double track | `MSG_LINE_DOUBLED`에 `double track` 명시 |
| 교행선 / 교행지 | passing loop | `ERR_NO_LOOP`의 `loop` → `passing loop` 통일 |
| 화물 / 화물 운임 | freight / freight rates | `cargo` 혼용을 `freight`로 통일 (운임 시세 전체는 `Fare rates`) |
| 유지비 / 시설 유지비 | upkeep | |
| 운행비 / 운영비 | running cost | |
| 경쟁사 | rival (rivals) | `them %s` → `Rival %s` 통일 |
| 역 | station | `stop` 혼용(`ERR_AT_STOP`, `MSG_BACKING`, `MSG_HOMED`, `MSG_LINE_HOMED`) → `station` 통일 |
| 뒤로 물리기 | Reverse / reversing | `Back up` / `backing up` → 철도 표준 `Reverse` / `reversing` |
| 공장 | plant | `Fund` 혼용 정리(`Build a new plant`, `Plants you build`) |
| 지분 | stake | `100% ownership` → `a 100% stake` 통일 |
| 매장량 / 묻힌 양 | reserves | `deposit` → `reserves` (`UI_PL_LEFT`와 통일) |
| 최고 단계 | max level | `at the top` → `at max level` 통일 |
| 대출 태도 (안전하게) | Cautious | `UI_BANK_WARN_HINT`의 `Safe policy` → `BANK_SAFE`(`Cautious`)와 일치 |
| 실현 이익 / 투자 한도 | Realized profit / Investable cash / Limit | `Profit taken`, `Room` 정리 |
| 곱셈·배수 기호 | × | `x%.1f`, `x%d` → `×%.1f`, `×%d` 통일 |
| 미국식 철자·구두점 | standoff, parentheses, 옥스퍼드 쉼표 | `stand-off`, `Brackets` 등 통일 |

### 2. 뜻이 한국어와 달라 바로잡은 곳 목록
1. `UI_BANK_WARN_HINT` (`ui.csv`): 한국어는 "안전한 대출 태도로 낮춰 보세요."인데 영어가 `Safe policy`로 되어 있어 실제 UI 옵션명(`BANK_SAFE` = `Cautious`)과 불일치 → `Bad loans are rising. Switch to Cautious policy.`
2. `UI_MONTH_N` (`ui.csv`): 한국어는 `%d월`인데 영어가 `Mon. %d`로 되어 있어 월요일(Monday)로 오해됨 → `Month %d`
3. `UI_INFO_FARE` (`ui.csv`): 한국어는 `운임 시세`(여객+화물 전체)인데 영어가 `Freight rates`(화물만)로 되어 있었음 → `Fare rates`
4. `UI_CO_STAFF_PAY` (`ui.csv`): 한국어는 `임원 월급 (부속 사업 포함)`인데 영어가 `(in other)`로 의미가 달라짐 → `Executive pay (in side biz)`
5. `MSG_BACKING` (`engine.csv`): 한국어는 `%d호가 뒤 역으로 물러납니다`인데 영어가 `last stop`(종점/마지막 정류장으로 오해 가능)이었음 → `No. %d is reversing to the previous station`
6. `MSG_LINE_DOUBLED` (`engine.csv`): 한국어는 `%d칸을 복선으로 바꿨습니다 (%s)`인데 영어가 `Doubled %d tiles`(칸 수를 2배로 늘림으로 오해 가능)였음 → `Upgraded %d tiles to double track (%s)`
7. `UI_CHAIN_NOTE` (`ui.csv`): 한국어는 `괄호`(`()`)인데 영어가 대괄호(`Brackets`)로 되어 있었음 → `Parentheses`

### 3. 대표 10줄 앞뒤 비교
| 키 | 한국어 | 고치기 전 (en) | 고친 뒤 (en) |
| --- | --- | --- | --- |
| `UI_BANK_WARN_HINT` | 부실 대출이 늘었습니다. 안전한 대출 태도로 낮춰 보세요. | `Bad loans are rising. Consider switching to Safe policy.` | `Bad loans are rising. Switch to Cautious policy.` |
| `UI_MONTH_N` | %d월 | `Mon. %d` | `Month %d` |
| `UI_INFO_FARE` | 운임 시세 | `Freight rates` | `Fare rates` |
| `UI_CO_STAFF_PAY` | 임원 월급 (부속 사업 포함) | `Executive pay (in other)` | `Executive pay (in side biz)` |
| `MSG_LINE_DOUBLED` | %d칸을 복선으로 바꿨습니다 (%s) | `Doubled %d tiles (%s)` | `Upgraded %d tiles to double track (%s)` |
| `MSG_BACKING` | %d호가 뒤 역으로 물러납니다 | `No. %d is backing up to the last stop` | `No. %d is reversing to the previous station` |
| `NEWS_RIVAL_CONTEST` | "%s이(가) 우리 %s 노선에 뛰어들었습니다. 더 자주, 더 빠르게 다녀 손님을 지키세요." | `"%s has entered our %s line. Run faster and more often to keep your customers."` | `"%s entered our %s line. Run faster and more often to keep riders."` |
| `UI_BUILD_WAY_HEAD` | 길 놓기 · %d시대 | `Build ways · Era %d` | `Build routes · Era %d` |
| `UI_FIRST_BEGIN` | 첫 임무 시작하기 | `Start first mission` | `Start mission` |
| `UI_INFO_STATUS_ALERT` | 지난달 손실을 낸 노선이 %d개 있습니다. | `%d line(s) lost money last month.` | `Lines losing money last month: %d.` |

## 못 한 일
- 없음. (카드의 '고칠 파일' 범위 밖인 `scripts/content/cast.gd`와 코드 내 하드코딩 문자열은 건드리지 않았습니다.)

## 확인 못 한 일
- 실제 iPad/PC 실행 화면에서 영어 로케일로 전환해 단추 줄바꿈이나 넘침이 없는지 육안 스크린샷 확인은 하지 않았습니다(문자 길이 기준으로만 점검).

## 상대에게 묻거나 부탁할 것
- `ag-L1`이 최신 `c-T02-track` (`3195f9c`)에서 다시 분기되어 새로 추가된 `engine.csv`·`ui.csv` 항목까지 2차로 정리했습니다. 이전 보고(`2026-12-30-L1-antigravity.md`)의 1차 수정은 이미 `3195f9c`에 반영되어 있으므로, 이번 커밋은 그 이후 추가·잔여분 94줄에 대한 정리입니다.
