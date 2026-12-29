# A14 다시 하기 1차 보고 (Antigravity, Mac 명령줄)

- 브랜치: `ag-A14`
- 고친 파일: `shaders/water_ocean.gdshader`, `scripts/world/world_builder_3d.gd`(`_load_assets()` 내 물 재질 생성 블록만)

## 한 일
`docs/plan/cards/A14-r1.md`의 고칠 점 5가지를 모두 반영했다.

1. **밤 바다 과발광·고채도 파랑 제거**
   - `render_mode`에 `ambient_light_disabled`를 적용해 밤 환경광(`#6f93cf`, energy `0.95`)과 하드코딩된 낮 하늘색이 바다에 섞여 땅보다 밝게 빛나던 원인을 제거했다.
   - `light()`에서 `LIGHT_COLOR`의 R/B 비율로 낮·노을·밤을 판별하고, 밤 물 본체(`night_body_color`)와 밤하늘 반사(`night_horizon_color`, `night_zenith_color`)를 땅보다 어둡고 채도가 낮은 슬레이트 톤으로 낮췄다. 달빛 반짝임(`moon_glint_color`)은 좁은 하이라이트만 남겼다.
2. **노을 바다 우유빛 제거 및 해 방향 긴 빛길 추가**
   - `fragment()`에서 낮 하늘 반사 혼합을 빼고 물 본체 색(`ALBEDO`)을 순수 수심 색으로 분리했다.
   - 노을 시간대 물 본체는 어두운 황혼 남청색(`sunset_body_color`)을 보존해 주황 광원 아래서도 우유빛이나 갈색 진흙으로 흐려지지 않게 하고, 기울어진 파도 뒷면에는 주황 하늘 반사를, 해 방위(`sun_az`)·반사 방향(`refl_l`)에는 황금빛 긴 빛길(`sunset_path_color`)을 더했다.
3. **낮은 각도 가까운 물의 구름 같은 뭉개짐 해소**
   - `world_builder_3d.gd`의 절차적 잔물결 2겹을 512×512 `FRACTAL_RIDGED` 심리스 밉맵 법선(`bump_map_to_normal_map(3.1 / 2.7)`)으로 교체했다.
   - 셰이더에서 바람 방향 이방성 신장(`1.60`, `1.45`)과 물리 프레넬(`F0 = 0.02`, `pow(1 - NdotV, 4.6)`)을 결합해 가까운 잔물결의 어두운 앞면과 하늘이 비치는 뒷면이 또렷이 갈라지도록 했다.
4. **원거리 격자무늬 반복 제거**
   - 직교에 가깝던 파도 쌍을 없애고 비조화 파장·불규칙 각도의 6개 파도(22°, 53°, -19°, 108°, -58°, 141°) + 광역 저주파 좌표 왜곡을 적용했다.
   - 거리에 따른 진폭 감쇠(`far_damp`, `mid_damp`, `near_damp`)를 넣어 멀수록 파도 진폭이 줄어들도록 했다.
5. **수평선 흰 띠 제거(셰이더 내부 안개 혼합)**
   - 안개 설정 파일은 건드리지 않고, `water_ocean.gdshader` 안에서 원거리 외해(185~375m)를 시간대별 수평선 안개 색으로 섞고 외해 최원거리(215~392m)의 `ALPHA`를 실제 하늘로 서서히 페이드시켜 칼같은 수평선 경계를 없앴다.
   - `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY`로 모바일(선형 HDR)과 웹(sRGB) 파이프라인의 밝기 차이를 보정했다.

## 검증 및 자가 채점 (9장 × 2 렌더러 직접 확인)
- `tools/ag/test.sh`: `Tests 85 / Passing 85 / Asserts 581`, 스크립트/파싱 오류 0건.
- `tools/ag/shot.sh a14r1_final 1376x1032 1 "" mobile tests/visual/water_shot.gd`: 셰이더 오류 0건, `draw=244/214/235`(+0%), `tex=174MB`(+2MB, 예산 20MB 이내).
- `tools/ag/shot.sh a14r1_final_web 1376x1032 1 "" gl_compatibility tests/visual/water_shot.gd`: 셰이더 오류 0건, `draw=238/211/232`, `tex=99MB`(+2MB).

| 항목 | 자가 점수 | 근거 |
| --- | --- | --- |
| 1. 밤 바다 (어둡고 낮은 채도, 달빛 좁은 반짝임) | 17 / 20 | 모바일·웹 모두 땅보다 어둡고 낮은 채도의 슬레이트 수면으로 수정됨. 단, `water_shot.gd` 3개 카메라가 모두 북~북동쪽을 보고 달(`-48°, -35°`)이 뒤쪽(남서쪽)에 있어 정면 달빛 반사 기둥은 고정 3구도 안에 크게 들어오지 않음. |
| 2. 노을 바다 (우유빛 제거, 어두운 물색 + 해 쪽 긴 빛길) | 17 / 20 | 우유빛이 사라지고 어두운 남청색 물결 위에 주황 하늘 반사와 오른쪽 해 방향 황금빛 긴 빛길(`sunset_low`, `sunset_mid`)이 뚜렷함. 웹 렌더러(`gl_compatibility`)는 sRGB 특성상 먼 수평선이 모바일보다 약간 밝은 복숭아빛임. |
| 3. 낮은 각도 가까운 물 (구름 흐림 제거, 잔물결 앞뒤 면) | 18 / 20 | `day_low`, `sunset_low`, `night_low` 모두 구름 같은 흐림이 사라지고 잔물결의 어두운 앞면과 하늘빛 뒷면 대비가 또렷함. |
| 4. 원거리 격자무늬 반복 제거 | 17 / 20 | `day_far`, `sunset_far`, `night_far`에서 엇갈린 다이아몬드 격자무늬가 사라지고 먼 바다로 갈수록 파도 진폭이 부드럽게 줄어듦. |
| 5. 수평선 안개 블렌딩 | 17 / 20 | 모바일 9장 모두 칼같은 흰 띠 없이 수평선이 안개·하늘과 자연스럽게 섞임. 웹 렌더러도 절단선 없이 부드러운 안개 띠로 이어짐. |
| **합계** | **86 / 100** | 합격 기준 70점 충족. |

## 못 한 일
- `camera_rig_3d.gd`에 하늘색/안개색 uniform 직접 전달 연결은 고칠 파일 범위 밖이라 수정하지 않았다(대신 `water_ocean.gdshader`에 시간대별 `source_color` uniform을 열어 두고 `LIGHT_COLOR`로 자동 전환되게 구현했다).
- `git push`는 지시에 따라 실행하지 않았다.

## 확인 못 한 일
- 실제 iPad 실기기 및 실제 브라우저(WebGL2)에서의 프레임·발열 실측(Mac GPU `mobile` / `gl_compatibility`로만 확인).
- 밤에 달 정면 방향(남서쪽)을 바라볼 때의 달빛 기둥 구도(`water_shot.gd` 고정 3구도는 모두 북~북동쪽 시선).

## 총괄(Claude)에게 묻거나 부탁할 것
- 현재는 `camera_rig_3d.gd`를 건드리지 않고 셰이더 안에서 `LIGHT_COLOR` R/B 비율로 낮·노을·밤을 판별해 `day_*`/`sunset_*`/`night_*` uniform을 전환합니다. 향후 날씨(흐림·폭풍)나 커스텀 하늘색이 추가될 때 `camera_rig_3d.gd._apply_lighting_preset()`에서 `mat_water`의 `*_horizon_color`, `*_fog_color` uniform을 직접 동기화해 주면 더 정확하게 맞출 수 있습니다.
- 필요하면 `water_shot.gd`의 `night` 구도 중 하나를 달 방향(남서쪽)으로 돌려 달빛 반사 기둥까지 함께 검수해 주시면 감사하겠습니다.
