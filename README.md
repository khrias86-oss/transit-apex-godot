# TRANSIT APEX — Global Transport Tycoon (Godot 4.3+ Native Mac & iPhone 17 Pro)

[![Godot Headless Engine Tests](https://github.com/khrias86-oss/transit-apex-godot/actions/workflows/godot-tests.yml/badge.svg)](https://github.com/khrias86-oss/transit-apex-godot/actions/workflows/godot-tests.yml)

**TRANSIT APEX**는 클래식 **트랜스포트 타이쿤(Transport Tycoon)**의 핵심 게임성을 완벽히 계승하면서, **Godot 4.3+ Native Metal (Forward+ / Mobile)** 극한 정밀 3D 그래픽, **차세대 이동수단 외관·실내·거울 반사·볼류메트릭 조명**, **모바일 엄지 최적화 `A → 경유지(WP) → B` 정밀 경로 플래너**, **글로벌 5개 시대(1950–2055+)**, **18종 현대화 화물**, **실제 공급망 투입 생산(2.4x 부스트) & 수직계열화 시너지**, **회사채·배당·유상증자·IPO·적대적 M&A 기업 경영**, **공장 지분 투자·확장·신규 설립·시대 리트로핏**, **프로시저럴 사운드 신시사이저**, **세이브/로드**, 그리고 **확장 가능한 1인칭 3D 기관실 직접 운전 서브게임**까지 모두 통합한 네이티브 프로젝트입니다.

---

## 🤖 외부 AI & 기술 평가 허브 (GitHub Pages)

- **라이브 평가 허브 (영상·12컷 시트·원클릭 평가 프롬프트·코드 번들)**: `https://khrias86-oss.github.io/transit-apex-godot/`
- **AI 전용 요약 브리프 (단일 Fetch 무절단, ~14KB)**: [`EVALUATION_BRIEF.md`](EVALUATION_BRIEF.md) (`https://khrias86-oss.github.io/transit-apex-godot/EVALUATION_BRIEF.md`)
- **12컷 고해상도 시각 감사 시트 (전경 6컷 + 1:1 확대 6컷)**: [`media/ai_review_contact_sheet.jpg`](media/ai_review_contact_sheet.jpg)
- **AI 탐색 인덱스**: [`llms.txt`](llms.txt)

## 🎬 공식 HD 플레이 영상 & 스크린샷

- **HD 플레이 영상 (1280×720 30fps H.264 + AAC 오디오)**: [`media/transit_apex_gameplay_hd.mp4`](media/transit_apex_gameplay_hd.mp4)
- **핵심 5개 씬 캡처**:
  - 주간 돌로미테 알프스 & 글로벌 대도시: [`media/showcase_01_day_valley.png`](media/showcase_01_day_valley.png)
  - 모바일 정밀 `A → WP → B` 경로 플래너: [`media/showcase_02_mobile_planner.png`](media/showcase_02_mobile_planner.png)
  - 석양 클리어코트 고속열차 & 전조등: [`media/showcase_03_sunset_express.png`](media/showcase_03_sunset_express.png)
  - 월광 야간 스카이라인 & 워런 트러스 교량: [`media/showcase_04_night_skyline.png`](media/showcase_04_night_skyline.png)
  - 1인칭 타공 가죽 3D 기관실 & 광학 사이드미러: [`media/showcase_05_3d_cab.png`](media/showcase_05_3d_cab.png)

---

## ✨ 핵심 구현 기능

### 1. 극한 정밀 포토리얼 3D 네이티브 그래픽 (Mac Forward+ Metal / iPhone 17 Pro Mobile Metal)
- **48장 1024px/512px 스튜디오 PBR 텍스처 스위트** (`assets/textures/`): 야생화 초원, 돌로미테 석회암 절벽, 패치워크 계곡, 석조/유리 마천루(실제 층별 오피스 점등 야간 발광 맵), 화강암 자갈 도상, 거친 참나무 수피, 유럽 아스팔트, 골강판 공장 외장, 노출 콘크리트 거푸집, 유럽 점토 기와지붕, **알프스 가문비 침엽수**, **부드러운 fBm 연기 빌보드**, **항공/철도 브러시드 금속 패널**, **단조 리벳 주철**, **타공 스티치 고급 가죽**, **조명 점등 객실 내부**, **100% 원형 알파 컷아웃 유리 계기판** & **ETCS Level-2 MFD**.
- **56,448 폴리곤 돌로미테 절벽 지형 & 36,000+ GPU MultiMesh 생태계** (`scripts/world/world_builder_3d.gd`, `shaders/terrain_triplanar.gdshader`): `FRACTAL_RIDGED` 절벽 크래그, 각진 다면체 돌로미테 암괴, 이중 수종(볼류메트릭 참나무 + 알프스 침엽수), 36,000+ 벨벳 야생초 카펫, 6옥타브 Gerstner + Beer-Lambert 굴절 해수면(`shaders/water_ocean.gdshader`).
- **최신 PBR 라이팅 파이프라인** (`scenes/main.tscn`): `PhysicalSkyMaterial`, `ACES Filmic`, `VolumetricFog`, `SSAO`, **SSIL(간접광)**, **64스텝 SSR(스크린 공간 반사)**, **월드 `ReflectionProbe` 큐브맵 반사**, 16x 이방성 필터링, Day/Sunset/Night 동적 동기화, 3D 빗줄기·눈보라.
- **아치형 유럽 철도역 & 정밀 철도 인프라**: 곡면 유리·철골 아치 트러스 역사(노란 안전선·조명), `Curve3D` 스플라인 이중 강철 레일, **GPU MultiMesh 3D 콘크리트 침목**, **연속 가공전차선(구리 접촉선) + 애자 드로퍼**, 대각 X-브레이싱 워런 트러스 강철 교량(야간 램프) 및 깊은 자갈 노반.

### 2. 차세대 이동수단 외관·실내·거울 반사·작동 조명 (`VehicleManager3D` & `CabDriving3D`)
- **2중 클리어코트(`clearcoat=1.0`) + 이방성 크롬(`anisotropy=0.78`) + 광학 거울(`roughness=0.012, metallic=1.0`)**: 고속열차·트럭·여객기·하이퍼루프 차체, 외부 좌/우 사이드미러 및 실내 룸미러에 실시간 반사 적용.
- **입체 실내 가시화**: 반투명 미러 글래스 앞유리 너머로 **3D 발광 조종석 콘솔과 기관사 좌석**이 보이며, 모든 객차 창문은 프레임·점등 벨벳 좌석 내부(`veh_coach_interior_tex.png`)·외부 반사 유리의 3중 구조로 구현.
- **실시간 작동 조명 & 구동부 애니메이션**: 진행 방향에 연동되는 **볼류메트릭 `SpotLight3D` 전조등 빔**, 루비 LED 테일라이트, 증기기관차 **화실 `OmniLight3D` 불꽃 깜빡임 + 왕복 크롬 피스톤 로드**, 팬터그래프 25kV 집전 스파크, 회전 차축(단조 강철 타이어+크롬 허브), 제트엔진 회전 터보팬, 선박 회전 레이더 및 항공기 항법등/스트로브.
- **1인칭 3D 기관실 서브게임 (`DrivingSubGameBase` → `CabDriving3D`)**: 타공 스티치 가죽 눈부심 방지막, 브러시드 티타늄 데스크(SSR LED 반사), 100% 원형 크롬 베젤 속도계(`0..320 km/h`)·압력계, 저반사 ETCS Level-2 MFD, 좌/우 광학 사이드미러·룸미러, 전방 듀얼 하이빔 `SpotLight3D`, 스로틀/브레이크/경적/과속 반응형 4구 LED, 우천 와이퍼, 3화음 에어혼.

### 3. 모바일 엄지 최적화 UX & 정밀 `A → 경유지(WP) → B` 경로 플래너 (`HudController` & `SmartPathfinder`)
- **자동 편의성과 정교한 수동 플레이의 완벽한 균형**:
  - 지도 직접 탭 + **`[🟢 A]` / `[🔵 B]` 원탭 역·도시·공장 퀵 피커** + 3D 발광 비콘(`A · START`, `WP 1..N`, `B · END`).
  - **`+WP` 무제한 중간 경유지 삽입 / 취소(`↶`) / 출발·도착 스왑(`⇄`)**.
  - **4종 정밀 라우팅 전략 실시간 전환**: `⚡ Auto`(균형 최적) · `📏 Direct`(고속 직선/교량) · `⛰ Flat`(평지 우회/비용 절감) · `🎯 Manual`(수동 직교 정밀 부설).
  - **다중 경유 운영 노선(2~4+역)** 순서 지정 빌더 + 도시/역/공장 탭 시 **`🛤 여기서 바로 부설(A)`** / **`🚆 여기서 새 노선`** 1-탭 컨텍스트 액션.
  - **카메라 패닝 비충돌 터치 설계** + 접이식 미니맵 + 우측 하단 엄지 아크 카메라 버튼 + **중앙 계기판을 전혀 가리지 않는 양손 엄지 3D 기관실 HUD**.

### 4. 트랜스포트 타이쿤 심화 경영 & 자동화 테스트 (100% 글로벌 설정)
- 실제 공급망 투입(`input_buffer` **2.4x 생산 부스트**) & 수직계열화(**+15~35% 마진 보너스** & 분기 공장 배당), 공장 지분 매입/확장/신규 설립/시대 리트로핏, 은행 대출·신용등급(`AAA`–`B`)·5년 회사채·IPO·유상증자·배당 정책·자사주 매입·글로벌 AI 경쟁사 주식 매집 및 **50% 적대적 M&A**, 1.85x 정부 보조금, 폭풍 선로 파손 보수, 세이브/로드, 프로시저럴 16-bit PCM 오디오.
- **20개 독립 GUT v9.4.0 헤드리스 자동화 엔진 테스트 (`tests/unit/`) & GitHub Actions CI 자동 검증**.

---

## 🍎 Mac에서 바로 실행하기 (1분)

1. **[Godot Engine 4.3 이상 (Standard)](https://godotengine.org/download/macos/)** 설치 (Apple Silicon 네이티브).
2. 저장소 클론:
   ```bash
   git clone https://github.com/khrias86-oss/transit-apex-godot.git
   ```
3. Godot 4 실행 → **Import** → `transit-apex-godot/project.godot` 선택 → **Import & Edit**.
4. 에디터 상단 우측 **▶ Run (`⌘B`)** 클릭 → Mac Apple Silicon Metal 풀 3D 실행!

### 헤드리스 자동화 엔진 테스트 실행 (GUT v9.4.0, 20개 독립 테스트)
```bash
godot4 --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit
```
> 최초 클론 직후에는 `.godot/` 클래스 캐시 생성을 위해 `godot4 --headless --path . --import --quit`를 1회 실행합니다. 실패 테스트가 하나라도 있으면 나머지 테스트를 모두 끝까지 실행해 실패 목록을 출력한 뒤 `0`이 아닌 종료 코드를 반환합니다.

---

## 📱 iPhone 17 Pro에 직접 빌드·설치하기 (Xcode Metal)

`export_presets.cfg`에 **iOS (iPhone 17 Pro Metal Xcode)** 프리셋(`arm64`, `performance_gaming_tier`, `Metal Mobile` 렌더러, 120Hz 대응)이 구성되어 있습니다.

1. Mac에 **Xcode** 설치 및 Apple ID 로그인.
2. Godot 4 → **Editor → Manage Export Templates → Download and Install**.
3. **Project → Export...** → `iOS (iPhone 17 Pro Metal Xcode)` 선택 → `App Store Team ID` 입력 → **Export Project**.
4. 생성된 `builds/ios/TransitApex.xcodeproj`를 Xcode로 열고 USB-C로 연결한 **iPhone 17 Pro**에서 **▶ Run (`⌘R`)**!
