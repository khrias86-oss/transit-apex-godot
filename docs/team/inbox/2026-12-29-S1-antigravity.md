# S1 보고 (Antigravity, Mac 명령줄)

- 브랜치: `ag-S1`
- 바꾼 파일:
  - `scripts/world/sky_rig.gd` (새로, `class_name SkyRig extends Node3D`)
  - `shaders/sky_atmosphere.gdshader` (새로, `shader_type sky`)
  - `tests/visual/sky_shot.gd` (새로, 7개 시간·날씨 촬영 스크립트)
  - 기존 `camera_rig_3d.gd`, `main.tscn` 등 카드 범위 밖 파일은 수정하지 않았다.

## 한 일
- **`shaders/sky_atmosphere.gdshader` 구현 (`shader_type sky`, 텍스처 0개)**:
  - 3단 광학 깊이 대기 산란(천정·중층·수평선) + Henyey-Greenstein 미(Mie) 산란 + 새벽/노을 비너스 띠(anti-solar) + 지평선 하단(-0.045)까지 이어지는 수평선 안개 통합 블렌딩으로 기존 회색 띠·수평선 이음매를 제거했다.
  - 해 원반(주변부 감광)과 달 원반(표면 바다 무늬 + 가산 상한 합성)을 구현했다.
  - 텍스처 없이 순수 수학 잡음으로 흐르는 2겹 구름(상층 새털구름 + 중하층 적운/층적운, 자체 음영·은빛 가장자리 포함)을 구현했다.
  - 극점 왜곡이 없는 3D 셀 기반 2겹 별자리(색온도·깜빡임)와 중앙 암흑 성운(Great Rift)이 포함된 은하수 띠를 구현했다.
  - `AT_CUBEMAP_PASS` 분기로 반사·주변광 큐브맵 갱신 시 구름 FBM·별·은하수를 생략하는 경량 경로를 분리했다.
- **`scripts/world/sky_rig.gd` 구현 (`class_name SkyRig extends Node3D`)**:
  - 내부에 `WorldEnvironment`, `SunLight`(`DirectionalLight3D`), `MoonLight`(`DirectionalLight3D`)를 스스로 생성한다(`_ready()` 전 setter 호출에도 안전하게 지연 초기화).
  - `set_time(hour: float)`: 0~24시 연속 S-커브 키프레임 보간으로 해/달 궤도, 색, 세기, 하늘, 주변광, 안개, ACES 노출·번짐을 매끄럽게 전환한다. 해와 달 중 주광 하나만 그림자를 켜 모바일/웹 부담을 줄인다.
  - `set_weather(kind: String)`: `clear`, `rain`, `snow`, `storm` 4종이 어느 시간대 위에도 조합되어 구름 양·밀도·풍속·햇빛·안개 농도·색조가 바뀐다.
  - `set_quality(level: int)`: `0`(웹/가벼움), `1`(iPad), `2`(PC). `forward_plus` + `level == 2`에서만 볼류메트릭 안개·SSR·SDFGI·SSAO를 켜고, iPad(`mobile`)와 웹(`gl_compatibility`)은 지수 안개와 경량 큐브맵으로 대체한다.
  - `night_changed(f: float)` 시그널을 보내고 전역 셰이더 변수 `night_factor`를 함께 갱신한다.
- **`tests/visual/sky_shot.gd` 작성 및 4차에 걸친 실사 확인·보정**:
  - 기존 `WorldEnvironment`, `SunLight`, `WorldReflectionProbe`를 끄고 `SkyRig`를 붙여 `06_dawn`, `09_morning`, `13_noon`, `18_sunset`, `1930_twilight`, `23_night`, `storm`(14시) 7장을 촬영한다. `main.use_autosave = false`로 저장 파일을 건드리지 않는다.
  - `mobile`(1376×1032), `gl_compatibility`(1376×1032), 추가 확인으로 `forward_plus`(1920×1080)까지 직접 열어 보며 4차 보정을 마쳤다:
    - 1차→2차: sRGB→선형 변환으로 밤하늘이 순수 검은색으로 죽던 문제, 초기 눈 입자 잔류, 수평선 아래 어두운 띠, 폭풍 과다 암전 수정.
    - 2차→3차: 구름 고리 현상 제거(속이 찬 적운 FBM), 달 과다 블룸 억제, 은하수 절제, 황혼 지형 가시성 개선.
    - 3차→4차: 밤 달빛 고도와 색온도·큐브맵 반사 비율을 조정해 **세 렌더러 모두에서 밤 바다 < 땅 밝기 관계**(`mobile`: land `0.079` > water `0.025`, `gl_compatibility`: land `0.092` > water `0.008`, `forward_plus`: land `0.078` > water `0.027`)와 폭풍 `sky > land > water` 관계를 달성했다.

## 검사 결과
- `tools/ag/test.sh`: 87/87 통과, 602 asserts, `SCRIPT ERROR`/`Parse Error` 0.
- 렌더러별 촬영(`builds/shots/s1_final_*`, 오류 0):
  - `mobile` (1376×1032, quality=1): draw calls 229~237 (예산 1,500 이하)
  - `gl_compatibility` (1376×1032, quality=0): draw calls 174~227, 텍스처 메모리 96MB (예산 600MB 이하)
  - `forward_plus` (1920×1080, quality=2): draw calls 322~410, 볼류메트릭 안개·SSR·SDFGI 정상 동작

## 못 한 일
- `main.tscn`과 `camera_rig_3d.gd`에 `SkyRig`를 직접 연결하는 작업은 카드 지시에 따라 총괄 몫으로 남겨 두었다.
- `rain`과 `snow` 날씨는 `SkyRig.set_weather()`에 구현했으나, `sky_shot.gd` 기본 7컷 목록(6시·9시·13시·18시·19시 반·23시·폭풍) 외 별도 스냅샷은 남기지 않았다.

## 확인 못 한 일
- iPad 실기기에서의 프레임 시간(60fps 목표), 발열, 실기기 Metal 셰이더 동작(실기기 미확인).
- `mobile`·`forward_plus`에서 Godot의 `RENDERING_INFO_TEXTURE_MEM_USED`가 음수(-867MB / -823MB)로 보고되는 기존 엔진 리포트 현상 때문에 해당 렌더러의 정확한 VRAM 수치는 실기기/Xcode Instruments로 확인해야 한다(`gl_compatibility`에서는 96MB로 정상 보고).

## 총괄에게 부탁/참고
- 연결 시 `main.gd` 또는 `camera_rig_3d.gd`에서 `sky_rig.night_changed.connect(world_builder.set_night_factor)`를 연결하고, `engine.weather_changed`를 `sky_rig.set_weather`에 연결하면 시간·날씨·건물 야간 조명이 자동으로 동기화됩니다.
- `Quality.apply`에서 `sky_rig.set_quality(level)`을 호출하면 웹(0)·iPad(1)·PC(2) 환경 설정이 함께 적용됩니다.
- 최종 비교 스크린샷은 `builds/shots/s1_final_mob_*.png`, `s1_final_gl_*.png`, `s1_final_pc_*.png`에 남아 있습니다.
