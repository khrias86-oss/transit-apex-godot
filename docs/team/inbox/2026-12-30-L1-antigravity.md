# L1 영어 글 다듬기 보고 (Antigravity)

## 한 일
- `assets/i18n/engine.csv`, `assets/i18n/ui.csv`, `scripts/content/cast.gd`를 읽고, 두 CSV의 **영어 칸만** 다듬었습니다.
- `key` 칸, 한국어(`ko`) 칸, 줄 순서, 자리 표시자(`%s`, `%d`, `%.1f`, `%+d`, `%%`)의 개수와 차례, CSV 큰따옴표·쉼표 규칙을 모두 그대로 지켰습니다.
- **고친 줄 수**: 총 **162줄** (`assets/i18n/engine.csv` 109줄, `assets/i18n/ui.csv` 53줄)
- 영국식·미국식 혼용 철자(`licence`, `realised`, `ploughs`, `signalling`, `travellers`, `cheque`, `rumour`, `fibre`, `ageing`, `neighbours`, `grey`, `aluminium`, `motorway`, `carriage`)를 미국식 영어로 통일했습니다.
- 단추 문구는 1~3낱말·첫 글자만 대문자 원칙에 맞추고, 한국어보다 1.6배 넘게 길던 단추 글(`UI_NEW_PLANT`, `UI_WAIT_FULL_ON/OFF`, `UI_BIZ_TRADE`, `UI_CHOOSE`, `UI_KEEP_PLAYING`, `UI_RND_AUTO_ON/OFF`, `UI_LAB_AUTO_ON/OFF`, `UI_STAFF_AUTO_ON/OFF`, `UI_STAFF_HIRE/SWAP`, `UI_AR_SEND`, `UI_MORE_TRIALS`, `UI_PRESS_OPEN`, `DIL_SCHOOL_SKIP`, `DIL_NIGHT_REST`, `DIL_ANNIV_FREE` 등)을 간결하게 줄였습니다.
- `tools/ag/test.sh`를 실행해 가져오기(import)와 단위 시험 전체 통과(Tests 136, Passing 136, Asserts 10,582, 오류·경고 0건)를 확인했습니다.

### 1. 낱말 통일표
| 한국어 | 통일 영어 | 비고 |
| --- | --- | --- |
| 노선 | line | `route`는 물리 경로(`ERR_NO_CORRIDOR`)에만 사용 |
| 승강장 | platform | |
| 단선 / 복선 | single track / double track | `Single rail`/`Double rail` → `Single track`/`Double track` |
| 교행선 / 교행 구간 | passing loop | `UI_WAIT_HINT`에 누락되어 있던 표현 복원 |
| 화물 / 화물 운임 | freight / freight rates | `Freight fares` → `Freight rates` 통일 |
| 유지비 / 시설 유지비 | upkeep | |
| 운행비 / 운영비 | running cost | `Running`/`Running costs` → `Running cost` 통일 |
| 경쟁사 | rival (rivals) | `Another company` → `rival` 통일 |
| 도시 | city (cities) | 게임 내 도시 객체는 `city`, 시골 마을 문맥만 `town` 유지 |
| 공장 | plant | `industry` 혼용을 `plant`로 통일 |
| 화물 터미널 / 항구 / 하이퍼루프 역 | Truck Depot / Port / Hyperloop Station | `Depot`, `Harbor`, `HyperHub` 통일 |
| 지분 | stake | `share` 혼용 정리 (주식 매매 단위는 `shares`) |
| 상장 / 상장 회사 | Go public / public companies | `listed` 혼용 정리 |
| 시대 | Era %d | 대문자 `Era` 통일 |
| 끊어진 선로 | broken | `cut` 혼용 정리 |
| 고속도로 | Highway | 영국식 `Motorway` 통일 |
| 미국식 철자 | license, realized, snowplow, signaling, traveler, check, rumor, fiber, aging, neighbor, gray, aluminum, car | 영국식 혼용 일괄 통일 |

### 2. 뜻이 한국어와 달라 바로잡은 곳 목록
1. `UI_WAIT_HINT` (`ui.csv`): 한국어는 "복선이나 교행 구간(3칸 이상)을 놓으세요."인데 영어에 교행 구간이 빠져 있었음 → `Add double track or a passing loop (3+ tiles).`
2. `UI_FREE_ERA` (`ui.csv`): 한국어는 "시작 시대"인데 영어가 `Starting year`였음 → `Starting era`
3. `UI_TRIALS_B` (`ui.csv`): 한국어의 "친구와 겨룰 수 있습니다."가 영어에서 누락됨 → `..., so you can compete with friends.`
4. `ERR_VEHICLE_STRANDED` (`engine.csv`): 한국어는 "선로가 끊겨 운전할 수 없습니다"인데 영어가 `cannot move`였음 → `Track is broken. Cannot drive this train`
5. `GOAL_NET_15K`, `GOAL_NET_60K`, `GOAL_NET_200K` (`engine.csv`): 한국어는 "한 달 순이익"인데 영어에 순이익(`net`)이 빠져 있었음 → `Earn $15K monthly net` 등
6. `DIL_GRANT_B` (`engine.csv`): 한국어는 "철도 보조금 방식"인데 영어가 `two kinds of support`로 모호했음 → `two rail grant options.`
7. `DIL_GRANT_OPEX` (`engine.csv`): 한국어는 "운영비 지원받기"인데 영어가 `Cut running costs`였음 → `Operating subsidy`
8. `DIL_CANAL_B` (`engine.csv`): 한국어의 "뱃길이 막혀"가 영어에서 누락됨 → `"Waterways are blocked, pushing freight inland."`
9. `DIL_DISPATCH_T` (`engine.csv`): 한국어는 "자동 배차 시스템"인데 영어가 `Smart dispatch`였음 → `Automated dispatch`
10. `DIL_BRIDGEPAINT_B` (`engine.csv`): 한국어에 없는 "바닷바람(Salt air)"이 영어에 들어가 있었고 "큰 철교"가 빠져 있었음 → `The great river bridge is rusting. Repaint now or overhaul?`
11. `DIL_HEATWAVE_SLOW` (`engine.csv`): 한국어는 "낮 시간 서행"인데 영어가 `Slow afternoon`(느린 오후)이었음 → `Slow midday runs`
12. `DIL_SILENTCAR_QUIET` (`engine.csv`): 한국어는 "조용한 칸 지정"인데 영어가 목적어 빠진 `Designate quiet`였음 → `Add quiet car`
13. `Predictive Maintenance · about` (`engine.csv`): 한국어의 "고장 나기 전에 고쳐"가 영어에서 누락됨 → `Fix issues early so old vehicles cost less to run`
14. `MSG_RND_AUTO_ON` (`engine.csv`): 한국어의 "전문 경영인에게"가 영어에서 누락됨 → `Research delegated to executives`

### 3. 대표 10줄 앞뒤 비교
| 키 | 한국어 | 고치기 전 (en) | 고친 뒤 (en) |
| --- | --- | --- | --- |
| `UI_WAIT_HINT` | 열차가 서로 기다립니다. 복선이나 교행 구간(3칸 이상)을 놓으세요. | `Trains are blocking each other. Add double track (3+ tiles).` | `Trains are blocking each other. Add double track or a passing loop (3+ tiles).` |
| `UI_NEW_PLANT` | 공장 세우기 | `Fund an industry` | `Build plant` |
| `UI_FREE_ERA` | 시작 시대 | `Starting year` | `Starting era` |
| `TRAIT_BUILDER` | 현장 체질 | `Site person` | `Field builder` |
| `UI_TRIALS_B` | 번호마다 땅과 시대와 조건이 다릅니다. 같은 번호는 누구에게나 같은 문제라서 친구와 겨룰 수 있습니다. | `Every number has its own land and era and rules. The same number is the same puzzle for everyone.` | `"Each number sets its own map, era, and rules. Everyone gets the same puzzle, so you can compete with friends."` |
| `NEWS_WELCOME` | 회사를 세웠습니다. 첫 노선을 열어 보세요 | `Your company is open. Start your first line` | `Company founded. Open your first line` |
| `DIL_CANAL_B` | 뱃길이 막혀 화물이 육지로 몰립니다. | `Cargo moves inland.` | `"Waterways are blocked, pushing freight inland."` |
| `DIL_BRIDGEPAINT_B` | 강을 건너는 큰 철교에 녹이 슬었습니다. 지금 칠할지, 통째로 보강할지 골라야 합니다. | `Salt air rusted the river bridge. Repaint now or overhaul?` | `The great river bridge is rusting. Repaint now or overhaul?` |
| `DIL_HEATWAVE_SLOW` | 낮 시간 서행 | `Slow afternoon` | `Slow midday runs` |
| `ERR_VEHICLE_STRANDED` | 선로가 끊겨 운전할 수 없습니다 | `The track is cut. This train cannot move` | `Track is broken. Cannot drive this train` |

## 못 한 일
- 없음. (카드의 '고칠 파일' 범위 밖인 `scripts/content/cast.gd`나 코드 내 하드코딩 문자열은 건드리지 않았습니다.)

## 확인 못 한 일
- 실제 iPad/PC 실행 화면에서 영어 로케일로 전환해 단추 줄바꿈이나 넘침이 없는지 육안 스크린샷 확인은 하지 않았습니다(문자 길이 기준으로만 점검).

## 상대에게 묻거나 부탁할 것
- `UI_GAME_NAME`은 현재 한국어가 `트랜스포트 타이쿤`, 영어가 `Transport Tycoon`으로 되어 있습니다. 한국어 칸을 건드리지 않는 카드 규칙 때문에 그대로 두었으니, 향후 `TRANSIT APEX`로 바꿀 때 양쪽 언어를 함께 정리해 주시면 좋겠습니다.
- `NAME_STATION_ROAD`(`%s Truck Depot`), `NAME_STATION_PORT`(`%s Port`), `NAME_STATION_HYPERLOOP`(`%s Hyperloop Station`)으로 용어를 통일했습니다. 혹시 기존 UI 레이아웃에서 긴 도시 이름과 합쳐질 때 폭 확인이 필요하면 알려 주세요.
