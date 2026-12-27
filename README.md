# TRANSIT APEX — Global Transport Tycoon (Godot 4.3+ Native Mac & iPhone 17 Pro)

**TRANSIT APEX**는 클래식 **트랜스포트 타이쿤(Transport Tycoon)**의 핵심 게임성을 완벽히 계승하면서, **Godot 4.3+ Native Metal (Forward+ / Mobile)** 포토리얼 3D 그래픽, **글로벌 5개 시대(1950–2055+)**, **18종 현대화 화물**, **실제 공급망 투입 생산(2.4x 부스트) & 수직계열화 시너지**, **회사채·배당·유상증자·IPO·적대적 M&A 기업 경영**, **공장 지분 투자·확장·신규 설립·시대 리트로핏**, **곡선 스플라인 이중 강철 선로 & 전철 가선**, **실시간 인터랙티브 미니맵 & 컨텍스트 인스펙터**, **프로시저럴 사운드 신시사이저**, **세이브/로드**, 그리고 **확장 가능한 1인칭 3D 운전석 직접 운전 서브게임**까지 모두 통합한 네이티브 프로젝트입니다.

---

## ✨ 핵심 구현 기능

### 1. 포토리얼리스틱 3D 네이티브 그래픽 (Mac Forward+ Metal / iPhone 17 Pro Mobile Metal)
- **28종 1024px PBR 텍스처 스위트** (`assets/textures/`): 야생화 알프스 초원, 돌로미티 석회암 절벽, 유럽풍 패치워크 농지 계곡, 석조/유리 고층 빌딩(야간 창문 발광 맵 포함), 화강암 자갈 도상 철로, **거친 참나무 수피(Bark)**, **유럽 아스팔트 도로(Asphalt)** — Albedo + Tangent-Space Normal + Roughness + Night Emissive + Alpha-Cutout RGBA.
- **Triplanar 돌로미티 절벽·고산 지형 셰이더** (`shaders/terrain_triplanar.gdshader`): 지질층리 석회암 절벽, 이끼 틈새, 야생화 초원, 패치워크 계곡, 습윤 해안 자갈, 고산 만년설.
- **Gerstner 파도 & Beer-Lambert 굴절 해양 셰이더** (`shaders/water_ocean.gdshader`): `DEPTH_TEXTURE`/`SCREEN_TEXTURE` 기반 투명 에메랄드 해안, 4방향 비직교 파도, 해안선 포말.
- **GPU MultiMesh 자연 생태계 + 선로 자동 벌목**: 14,000+ 바람에 흔들리는 3D 야생초·야생화 터프트 & 거친 참나무 수피 활엽수림(`shaders/foliage_sway.gdshader`) — 철로·도로 부설 시 주변 5.6m 안전 회랑을 자동 벌목해 시야 간섭 제로.
- **글로벌 대도시 & 16종 애니메이션 산업체**: New York, Tokyo, London, Zurich, Singapore, Rotterdam, Dubai 등 글로벌 도시(박공 테라코타 지붕 + `EMISSION_OP_MULTIPLY` 야간 개별 창문 발광!) + 회전 풍력 터빈, 용광로 미스트 연기, 공항 회전 ATC 레이더.
- **동적 3D 날씨 & 시네마틱 라이팅**: `PhysicalSkyMaterial`, `ACES Filmic`, `VolumetricFog`, `SSAO`, `SSR`, 4096px 소프트 섀도우, Day/Sunset/Night 전환, 3D 빗줄기·눈보라 파티클.

### 2. 트랜스포트 타이쿤 심화 게임 시스템 (100% 글로벌 설정)
- **실제 공급망 투입 & 수직계열화 보너스**: 2차 산업(제철소·소비재·반도체 팹·기가팩토리·EV 공장)에 원자재를 납품하면 `input_buffer`가 채워져 생산량이 **최대 2.4배** 폭증하며, 해당 공장 지분을 보유 시 **+15%~+35% 수직계열화 마진 보너스** 및 **분기별 공장 배당금** 지급!
- **심화 기업 금융 & M&A**: 은행 대출, 동적 신용등급(`AAA`–`B`), **5년 만기 회사채 발행**, **IPO 상장(35% 공모)**, **유상증자(Secondary Offering)**, 자사주 매입, **분기 배당률 정책(0%~30%)**, 글로벌 AI 경쟁사(`Continental Rail Group`, `SkyBridge Global`, `Meridian Capital Freight`, 4단계 난이도) 주식 매집 및 **50% 이상 적대적 M&A 인수**.
- **공장 직접 투자·확장·신규 설립·리트로핏**: 지분 25% 단위 매입, Lv.1→3 확장, **100% 자사 소유 신규 공장 설립(`FUND_INDUSTRY`)**, 구시대 탄광/정유소를 리튬·그린수소 플랜트로 현대화.
- **의외성 & 동적 세계**: 거시경제 사이클(`Boom`/`Stable`/`Tightening`/`Recession`), 실시간 화물 시세 변동, 기간 한정 **1.85배 정부 보조금 계약(Subsidy)**, 폭풍 선로 파손 및 1-탭 긴급 보수(`$12K`), 글로벌 전략 딜레마 이벤트.
- **세이브/로드 & 프로시저럴 사운드**: `user://transit_apex_save.json` 영구 저장/불러오기 + 외부 오디오 파일 없이 16-bit PCM으로 실시간 합성하는 **AudioManager** (선로 체결음, 역 준공음, 수익 차임, 3화음 기관차 에어혼, 시대 전환 팡파르).

### 3. Smooth Curve3D 스플라인 선로, 다관절 조형 차량 & 1인칭 3D 운전석
- **실제 곡선 3D 스플라인 선로 (`WorldBuilder3D`)**: 활성 철도 노선마다 `Curve3D`를 따라 경사진 화강암 자갈 노반, **반짝이는 이중 강철 레일**, 수직 전철 가선 기둥, 3D 포물선 강철 트러스 아치 교량을 매끄럽게 압출 생성.
- **맞춤형 3D 다관절 차량 (`VehicleManager3D`)**: 원통 보일러·굴뚝·황동 돔·석탄차·증기 미스트를 갖춘 **Pacific 4-6-2 증기기관차**, 유선형 노즈·발광 객실창·팬터그래프·적색 미등을 갖춘 **Shinkansen N700 / TGV 고속열차**, 트랙터+트레일러 대형 트럭, 컬러 ISO 컨테이너선, 제트 엔진·항법등 여객기.
- **확장 가능한 1인칭 3D 운전석 서브게임 (`DrivingSubGameBase` → `CabDriving3D`)**: 브러시드 메탈 계기판, 원형 아날로그 속도계 베젤 & 발광 주황 바늘, 백라이트 MFD 화면, 실시간 움직이는 3D 스로틀/공기브레이크 레버, 우천 와이퍼, 3화음 에어혼까지 구현.
- **UX & 테스트**: 클릭 즉시 카메라가 이동하는 **실시간 전술 미니맵**, 도시/역/공장/파손 선로 1-탭 액션 **컨텍스트 인스펙터**, **16개 Godot 4.3 헤드리스 자동화 테스트 (`tests/run_engine_tests.gd`) 100% 통과**.

---

## 🍎 Mac에서 바로 실행하기 (1분)

1. **[Godot Engine 4.3 이상 (Standard)](https://godotengine.org/download/macos/)** 설치 (Apple Silicon 네이티브).
2. 저장소 클론:
   ```bash
   git clone https://github.com/khrias86-oss/transit-apex-godot.git
   ```
3. Godot 4 실행 → **Import** → `transit-apex-godot/project.godot` 선택 → **Import & Edit**.
4. 에디터 상단 우측 **▶ Run (`⌘B`)** 클릭 → Mac Apple Silicon Metal 풀 3D 실행!

### 헤드리스 자동화 엔진 테스트 실행 (선택)
```bash
godot4 --headless --path . --script res://tests/run_engine_tests.gd
```

---

## 📱 iPhone 17 Pro에 직접 빌드·설치하기 (Xcode Metal)

`export_presets.cfg`에 **iOS (iPhone 17 Pro Metal Xcode)** 프리셋(`arm64`, `performance_gaming_tier`, `Metal Mobile` 렌더러, 120Hz 대응)이 구성되어 있습니다.

1. Mac에 **Xcode** 설치 및 Apple ID 로그인.
2. Godot 4 → **Editor → Manage Export Templates → Download and Install**.
3. **Project → Export...** → `iOS (iPhone 17 Pro Metal Xcode)` 선택 → `App Store Team ID` 입력 → **Export Project**.
4. 생성된 `builds/ios/TransitApex.xcodeproj`를 Xcode로 열고 USB-C로 연결한 **iPhone 17 Pro**에서 **▶ Run (`⌘R`)**!
