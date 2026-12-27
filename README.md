# TRANSIT APEX — Global Transport Tycoon (Godot 4.3+ Native Mac & iPhone 17 Pro)

**TRANSIT APEX**는 클래식 **트랜스포트 타이쿤(Transport Tycoon)**의 핵심 게임성을 완벽히 계승하면서, **Godot 4.3+ Native Metal (Forward+ / Mobile)** 3D 포토리얼 그래픽, **글로벌 5개 시대(1950–2055+)**, **18종 현대화 화물**, **IPO·주식·적대적 M&A 기업 경영**, **공장 직접 지분 투자·확장·시대 전환 리트로핏**, **스마트 A\* 자동 부설(자동 교량·터널)**, **Curve3D 다관절 열차 물리**, 그리고 **확장 가능한 1인칭 3D 운전석 직접 운전 서브게임**까지 통합 구현한 네이티브 앱 프로젝트입니다.

---

## ✨ 핵심 구현 기능

### 1. 포토리얼리스틱 3D 네이티브 그래픽 (Mac Metal & iPhone 17 Pro Metal)
- **22종 1024px PBR 텍스처 스위트** (`assets/textures/`): Albedo + Tangent-Space Normal + Roughness + Night Emissive + Alpha-Cutout RGBA.
- **Triplanar 절벽·고산 지형 셰이더** (`shaders/terrain_triplanar.gdshader`): 경사면 텍스처 늘어짐 없는 석회암 절벽, 유럽풍 패치워크 농지 계곡, 야생화 알프스 초원, 만년설 봉우리.
- **Gerstner 파도 & Beer-Lambert 굴절 해양 셰이더** (`shaders/water_ocean.gdshader`): `DEPTH_TEXTURE`/`SCREEN_TEXTURE` 기반 투명 에메랄드 해안, 4방향 비직교 파도, 해안선 포말.
- **GPU MultiMesh 자연 생태계**: 바람에 흔들리는 14,000+ 3D 야생초·야생화 터프트 & 다중 카드 역광(`BACKLIGHT`) 활엽수림(`shaders/foliage_sway.gdshader`).
- **글로벌 대도시 & 16종 애니메이션 산업 시설**: New York, Tokyo, London, Zurich, Singapore, Rotterdam 등 글로벌 도시(주간/석양/야간 창문 발광 전환) + 회전 풍력 터빈, 제철소 용광로 연기 파티클, 공항 회전 ATC 레이더.
- **시네마틱 라이팅**: `PhysicalSkyMaterial`, `ACES Filmic` 톤매핑, `VolumetricFog`, `SSAO`, `SSR`, 4096px 소프트 섀도우, Day/Sunset/Night 즉시 전환.

### 2. 트랜스포트 타이쿤 핵심 게임성 + 현대화·심화 경영 (100% 글로벌 설정)
- **5개 시대 & 18종 화물**: 증기/강철(1950) → 원유/컨테이너/제트기(1975) → 반도체/바이오 콜드체인/이커머스(2000) → 리튬/배터리 기가팩토리/EV(2020) → 그린수소/하이퍼루프(2035+).
- **스마트 건설 UX**: A* 자동 경로 탐색(드래그 또는 2-탭), 강 위 3D 강철 아치 교량 자동 생성, 산악 터널 자동 관통, 3D 고스트 미리보기, 실행 취소(Undo).
- **기업 경영 & M&A**: 은행 대출, 신용등급, **IPO 상장(35% 공모)**, 자사주 매입, 글로벌 AI 경쟁사(`Continental Rail Group`, `SkyBridge Global`, `Meridian Capital Freight`, 4단계 난이도) 주식 매집 및 **50% 이상 적대적 M&A 인수**.
- **공장 직접 투자 & 리트로핏**: 모든 산업체 지분 25% 단위 매입(최대 100%), 설비 확장(Lv.1→3), 구시대 탄광·정유소를 차세대 리튬·그린수소 플랜트로 리트로핏.
- **멀티플레이어 확장성**: 결정론적 시드 PRNG + 중앙 커맨드 버스 `TycoonEngine.dispatch(cmd)` 아키텍처.

### 3. Curve3D 다관절 주행 & 확장 가능한 1인칭 3D 운전석 서브게임
- **다관절 곡선 주행 (`VehicleManager3D`)**: 기관차 + 객차/화차(또는 트랙터+트레일러)가 `Curve3D` 스플라인 호 길이(arc-length)를 따라 개별적으로 꺾이고 오르막/내리막 경사를 타며 주행, 증기기관차 실시간 연기 파티클, 항공기 이륙·순항·착륙 글라이드슬로프 구현.
- **1인칭 3D 운전석 직접 운전 (`DrivingSubGameBase` → `CabDriving3D`)**:
  - 카메라에 실제 3D 운전석 내부(윈드실드 기둥, 대시보드, 실시간 움직이는 3D 스로틀/브레이크 레버, 속도계 바늘)를 장착하고 실제 3D 계곡·도시 노선을 직접 운전!
  - 향후 철도·트럭·선박·항공기별 초정밀 전용 시뮬레이터를 플러그인처럼 교체/추가할 수 있도록 [`DrivingSubGameBase`](scripts/subgame/driving_subgame_base.gd) 추상 베이스 클래스를 분리 설계.

---

## 🍎 Mac에서 바로 실행하기 (1분)

1. **[Godot Engine 4.3 이상 (Standard)](https://godotengine.org/download/macos/)** 설치 (Apple Silicon 네이티브 지원).
2. 이 저장소를 클론합니다:
   ```bash
   git clone https://github.com/khrias86-oss/transit-apex-godot.git
   ```
3. Godot 4 실행 → **Import** → `transit-apex-godot/project.godot` 선택 → **Import & Edit**.
4. 에디터 상단 우측 **▶ Run (⌘B)** 클릭 → 즉시 Mac Apple Silicon Metal 풀 3D 실행!

### Mac 조작법
- **이동(Pan)**: 좌클릭 드래그 또는 `WASD` / 화살표 키
- **360° 회전 & 틸트**: 우클릭 드래그 (또는 `Shift + 좌클릭 드래그`), `Q`/`E` 회전
- **줌 인/아웃**: 마우스 휠 / 트랙패드 핀치
- **운전석 직접 운전**: 하단 `🚆 Fleet & Drive` 탭 → 노선 개설 후 `🎮 Drive 3D Cab` 클릭 (`W`/`S` 스로틀·브레이크, `Space` 경적)

---

## 📱 iPhone 17 Pro에 직접 빌드·설치하기 (Xcode Metal)

`export_presets.cfg`에 **iOS (iPhone 17 Pro Metal Xcode)** 프리셋(`arm64`, `performance_gaming_tier`, `Metal Mobile` 렌더러, 120Hz 대응)이 이미 포함되어 있습니다.

1. Mac에 **Xcode** 설치 후 Apple ID 로그인.
2. Godot 4 상단 메뉴 **Editor → Manage Export Templates → Download and Install**로 Godot 4.3+ Export Template 설치.
3. 상단 메뉴 **Project → Export...** → `iOS (iPhone 17 Pro Metal Xcode)` 선택.
4. `Application → App Store Team ID`에 본인 Apple Developer 팀 ID 입력 (무료 개인 Apple ID로도 테스트 빌드 가능) → **Export Project** 클릭 (`builds/ios/TransitApex.xcodeproj` 생성).
5. 생성된 `TransitApex.xcodeproj`를 Xcode로 열고 **Signing & Capabilities**에서 본인 팀 선택.
6. USB-C로 **iPhone 17 Pro** 연결 후 상단 타겟을 iPhone 17 Pro로 지정하고 **▶ Run (⌘R)** 클릭!

### iPhone 17 Pro 터치 조작법
- **1손가락 드래그**: 지도 이동 (우측 `🛠` 토글 활성화 시 드래그로 철도/도로 스마트 부설)
- **2손가락 핀치 / 트위스트**: 부드러운 줌 인/아웃 + 360° 3D 회전
- **우측 툴바**: `+`/`−` 줌, `⟳` 회전, `⤢` 시점 각도 전환, `☀/🌇/🌙` 주간·석양·야간, `↩` 실행 취소

---

## 📂 프로젝트 구조
```text
transit-apex-godot/
├── project.godot                      # Godot 4.3+ Forward+/Mobile Metal 설정
├── export_presets.cfg                 # macOS Apple Silicon & iOS Xcode 프리셋
├── assets/textures/                   # 22종 1024px PBR 텍스처 (Albedo/Normal/Rough/Emissive/Alpha)
├── shaders/
│   ├── terrain_triplanar.gdshader     # Triplanar 절벽 + 야생화 초원 + 패치워크 계곡
│   ├── water_ocean.gdshader           # Gerstner 파도 + Beer-Lambert 굴절 + 해안 포말
│   └── foliage_sway.gdshader          # GPU 바람 흔들림 + BACKLIGHT 잎 투과광
├── scenes/
│   └── main.tscn                      # PhysicalSky, ACES, VolumetricFog, SSAO, SSR, 4K Shadows
└── scripts/
    ├── main.gd                        # 메인 오케스트레이터
    ├── engine/
    │   ├── game_data.gd               # 글로벌 도시, AI 기업, 5시대, 18화물, 16산업, 16차량
    │   ├── pathfinder.gd              # A* 스마트 건설 & 운영 경로 탐색기
    │   └── tycoon_engine.gd           # 중앙 커맨드 버스, 경제/IPO/M&A/공장투자/AI 시뮬레이터
    ├── world/
    │   ├── world_builder_3d.gd        # 3D 지형, 14K+ MultiMesh 자연, 도시, 산업, 역, 선로/교량
    │   └── camera_rig_3d.gd           # Mac + iPhone 멀티터치 3D 카메라 & 주/야/석양 제어
    ├── vehicles/
    │   └── vehicle_manager_3d.gd      # Curve3D 다관절 열차/트럭/선박/항공기 & 증기 파티클
    ├── subgame/
    │   ├── driving_subgame_base.gd    # 장기 운전 서브게임 확장 플러그인 인터페이스
    │   └── cab_driving_3d.gd          # 1인칭 3D 운전석(움직이는 레버/계기판) 직접 운전
    └── ui/
        └── hud_controller.gd          # Mac + iPhone 반응형 다크글래스 HUD & 5탭 드로어
```
