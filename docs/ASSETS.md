# 에셋 출처와 사용권 목록 (R02)

작성: Antigravity(웹 클라우드), 기준 브랜치 `c-T02-track` 9e0f9c5. 근거 없는 것은 '확인 필요'로 적었다.

## 요약

- 대상: assets와 addons의 파일(.import, .uid 제외) **237개** (assets 91개 = 질감 55, 아이콘 31, 글꼴·사용권 3, 번역 2 / addons/gut 146개)
- 판정: 사용 가능 130, 교체 필요 0, 확인 필요 107
- 오디오 파일은 저장소에 없다(소리는 코드로 합성한다고 문서에 적혀 있으나 이번에 코드를 확인하지 않았다). 외부 코드는 GUT 하나만 addons에 들어 있다.

## 가장 중요한 확인 필요 사항

1. **질감 55개 전부 확인 필요.** 이전 대화 기록상 14개 세트의 원본은 이미지 생성 도구로 만들었다. 저장소에는 그 사실도, 생성 도구의 사용권 조건도 적혀 있지 않다. 나머지 질감(차량·계기판·연기·잔디 뭉치 등)은 만든 방법을 알 수 없다. `.agents/rules/quality-and-performance.md`는 생성형 AI 에셋을 사용자가 고르게 하므로 **Jude님의 결정이 필요하다**.
2. **아이콘 31개 출처 표기 없음.** 직접 그린 것인지 외부 아이콘 모음에서 가져온 것인지 근거가 없다. 외부 모음이면 사용권(예: MIT, ISC)과 저작권 표기가 필요할 수 있다.
3. **글꼴 TransitSans는 Pretendard를 이름만 바꾼 것으로 보인다.** OFL은 이름 변경을 요구하므로 이름 쪽은 맞다. 내려받은 곳과 버전, 수정 여부는 기록이 없다. 출시 때 OFL 원문과 저작권 표기를 앱 안 '사용권' 화면에 넣어야 한다.
4. GUT의 Courier Prime·Lobster Two 글꼴과 GUT 그림은 개별 사용권 표기가 없다. 시험 전용이고 내보내기에서 빠지므로 출시물에는 영향이 없다.

## 전체 표

| 경로 | 종류 | 출처 | 사용권 | 근거 | 판정 |
| --- | --- | --- | --- | --- | --- |
| addons/gut/GutScene.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/GutScene.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/LICENSE.md | 사용권 문서 | GUT 9.7.1 | MIT | 파일 내용 'The MIT License (MIT)' | 사용 가능 |
| addons/gut/UserFileViewer.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/UserFileViewer.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/autofree.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/awaiter.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/cli/change_project_warnings.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/cli/gut_cli.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/cli/optparse.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/collected_script.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/collected_test.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/comparator.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/compare_result.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/diff_formatter.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/diff_tool.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/double_templates/double_data_template.txt | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/double_templates/function_template.txt | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/double_templates/init_template.txt | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/double_templates/script_template.txt | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/double_templates/singleton_template.txt | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/double_tools.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/doubler.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/dynamic_gdscript.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/editor_caret_context_notifier.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/error_tracker.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/fonts/AnonymousPro-Bold.ttf | 글꼴 | GUT 9.7.1 배포본, Anonymous Pro | SIL OFL 1.1 | 같은 폴더 OFL.txt가 Anonymous Pro 표기 | 사용 가능 |
| addons/gut/fonts/AnonymousPro-BoldItalic.ttf | 글꼴 | GUT 9.7.1 배포본, Anonymous Pro | SIL OFL 1.1 | 같은 폴더 OFL.txt가 Anonymous Pro 표기 | 사용 가능 |
| addons/gut/fonts/AnonymousPro-Italic.ttf | 글꼴 | GUT 9.7.1 배포본, Anonymous Pro | SIL OFL 1.1 | 같은 폴더 OFL.txt가 Anonymous Pro 표기 | 사용 가능 |
| addons/gut/fonts/AnonymousPro-Regular.ttf | 글꼴 | GUT 9.7.1 배포본, Anonymous Pro | SIL OFL 1.1 | 같은 폴더 OFL.txt가 Anonymous Pro 표기 | 사용 가능 |
| addons/gut/fonts/CourierPrime-Bold.ttf | 글꼴 | GUT 9.7.1 배포본, Courier Prime | 사용권 문서 없음(OFL로 알려져 있으나 저장소 안에 근거 없음) | 같은 폴더 OFL.txt는 Anonymous Pro만 다룸. 시험 도구 전용이며 export_presets.cfg의 exclude_filter가 addons/gut/*를 내보내기에서 뺌 | 확인 필요 |
| addons/gut/fonts/CourierPrime-BoldItalic.ttf | 글꼴 | GUT 9.7.1 배포본, Courier Prime | 사용권 문서 없음(OFL로 알려져 있으나 저장소 안에 근거 없음) | 같은 폴더 OFL.txt는 Anonymous Pro만 다룸. 시험 도구 전용이며 export_presets.cfg의 exclude_filter가 addons/gut/*를 내보내기에서 뺌 | 확인 필요 |
| addons/gut/fonts/CourierPrime-Italic.ttf | 글꼴 | GUT 9.7.1 배포본, Courier Prime | 사용권 문서 없음(OFL로 알려져 있으나 저장소 안에 근거 없음) | 같은 폴더 OFL.txt는 Anonymous Pro만 다룸. 시험 도구 전용이며 export_presets.cfg의 exclude_filter가 addons/gut/*를 내보내기에서 뺌 | 확인 필요 |
| addons/gut/fonts/CourierPrime-Regular.ttf | 글꼴 | GUT 9.7.1 배포본, Courier Prime | 사용권 문서 없음(OFL로 알려져 있으나 저장소 안에 근거 없음) | 같은 폴더 OFL.txt는 Anonymous Pro만 다룸. 시험 도구 전용이며 export_presets.cfg의 exclude_filter가 addons/gut/*를 내보내기에서 뺌 | 확인 필요 |
| addons/gut/fonts/LobsterTwo-Bold.ttf | 글꼴 | GUT 9.7.1 배포본, Lobster Two | 사용권 문서 없음(OFL로 알려져 있으나 저장소 안에 근거 없음) | 같은 폴더 OFL.txt는 Anonymous Pro만 다룸. 시험 도구 전용이며 export_presets.cfg의 exclude_filter가 addons/gut/*를 내보내기에서 뺌 | 확인 필요 |
| addons/gut/fonts/LobsterTwo-BoldItalic.ttf | 글꼴 | GUT 9.7.1 배포본, Lobster Two | 사용권 문서 없음(OFL로 알려져 있으나 저장소 안에 근거 없음) | 같은 폴더 OFL.txt는 Anonymous Pro만 다룸. 시험 도구 전용이며 export_presets.cfg의 exclude_filter가 addons/gut/*를 내보내기에서 뺌 | 확인 필요 |
| addons/gut/fonts/LobsterTwo-Italic.ttf | 글꼴 | GUT 9.7.1 배포본, Lobster Two | 사용권 문서 없음(OFL로 알려져 있으나 저장소 안에 근거 없음) | 같은 폴더 OFL.txt는 Anonymous Pro만 다룸. 시험 도구 전용이며 export_presets.cfg의 exclude_filter가 addons/gut/*를 내보내기에서 뺌 | 확인 필요 |
| addons/gut/fonts/LobsterTwo-Regular.ttf | 글꼴 | GUT 9.7.1 배포본, Lobster Two | 사용권 문서 없음(OFL로 알려져 있으나 저장소 안에 근거 없음) | 같은 폴더 OFL.txt는 Anonymous Pro만 다룸. 시험 도구 전용이며 export_presets.cfg의 exclude_filter가 addons/gut/*를 내보내기에서 뺌 | 확인 필요 |
| addons/gut/fonts/OFL.txt | 사용권 문서 | Anonymous Pro 사용권 원문(Mark Simonson) | SIL OFL 1.1 | 파일 첫 줄 표기 | 사용 가능 |
| addons/gut/get_editor_interface.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/godot_singletons.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/EditorRadioButton.tres | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/GutBottomPanel.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/GutBottomPanel.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/GutControl.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/GutControl.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/GutLogo.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/GutRunner.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/GutRunner.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/GutSceneTheme.tres | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/MinGui.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/NormalGui.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/OutputText.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/OutputText.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ResizeHandle.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ResizeHandle.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ResultsTree.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ResultsTree.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/RunAtCursor.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/RunAtCursor.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/RunExternally.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/RunExternally.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/RunResults.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/RunResults.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/Settings.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ShellOutOptions.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ShellOutOptions.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ShortcutButton.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ShortcutButton.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ShortcutDialog.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/ShortcutDialog.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/about.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/about.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/arrow.png | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/gui/check_for_update.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/check_for_update.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/editor_globals.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/gut_config_gui.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/gut_dock.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/gut_gui.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/gut_logo.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/gut_user_preferences.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/option_maker.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/panel_controls.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/play.png | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/gui/run_from_editor.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/run_from_editor.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/update_required.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gui/update_required.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_cmdln.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_config.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_constants.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_fonts.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_loader.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_loader_the_scene.tscn | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_menu.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_plugin.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_to_move.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_tracked_error.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/gut_vscode_debugger.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/hook_script.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/icon.png | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/Folder.svg | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/GutIconV2_base.png | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/GutIconV2_no_shine.png | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/HSplitContainer.svg | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/Script.svg | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/VSplitContainer.svg | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/eyey.png | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/green.png | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/red.png | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/images/yellow.png | 그림 | GUT 9.7.1 배포본에 들어 있는 그림 | MIT(패키지) 적용 여부 개별 표기 없음 | addons/gut/LICENSE.md는 패키지 전체 표기. 그림별 표기 없음. 내보내기에서 제외됨 | 확인 필요 |
| addons/gut/inner_class_registry.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/input_factory.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/input_sender.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/junit_xml_export.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/lazy_loader.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/logger.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/method_maker.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/one_to_many.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/orphan_counter.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/parameter_factory.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/parameter_handler.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/plugin.cfg | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/printers.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/result_exporter.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/script_parser.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/signal_watcher.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/singleton_parser.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/source_code_pro.fnt | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/spy.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/strutils.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/stub_params.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/stubber.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/stubs.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/summary.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/test.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/test_collector.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/thing_counter.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/update_detector.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/utils.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/version_conversion.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/version_numbers.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/versions.json | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| addons/gut/warnings_manager.gd | 코드·설정 | GUT 9.7.1 (bitwes/Gut) | MIT | addons/gut/plugin.cfg version=9.7.1, LICENSE.md가 MIT. 내보내기에서 제외됨 | 사용 가능 |
| assets/fonts/OFL.txt | 사용권 문서 | Pretendard 사용권 원문(Kil Hyung-jin) | SIL OFL 1.1 | 파일 첫 줄에 저작권·사용권 표기. 추가 커밋 e9602f6 Claude 2026-12-29 | 사용 가능 |
| assets/fonts/TransitSans-Bold.otf | 글꼴 | Pretendard에서 이름을 TransitSans로 바꾼 글꼴(원본 내려받은 곳은 기록 없음) | SIL OFL 1.1 (예약 글꼴 이름 Pretendard를 쓰지 않도록 이름 변경됨) | 파일 내부 이름표에 'Copyright 2023 Kil Hyung-jin', 'Pretendard-Bold' 원래 이름이 남아 있음. OFL.txt는 2021 표기라 연도 차이 있음. 추가 커밋 e9602f6 Claude 2026-12-29 | 사용 가능 |
| assets/fonts/TransitSans-Medium.otf | 글꼴 | Pretendard에서 이름을 TransitSans로 바꾼 글꼴(원본 내려받은 곳은 기록 없음) | SIL OFL 1.1 (예약 글꼴 이름 Pretendard를 쓰지 않도록 이름 변경됨) | 파일 내부 이름표에 'Copyright 2023 Kil Hyung-jin', 'Pretendard-Bold' 원래 이름이 남아 있음. OFL.txt는 2021 표기라 연도 차이 있음. 추가 커밋 e9602f6 Claude 2026-12-29 | 사용 가능 |
| assets/i18n/engine.csv | 번역 문구(CSV) | 이 저장소에서 작성한 게임 문구 | 저장소 자체(사용권 파일 없음) | 추가 커밋 8ddf89c Claude 2026-12-29. 외부 번역 자료를 썼는지는 기록 없음 | 사용 가능 |
| assets/i18n/ui.csv | 번역 문구(CSV) | 이 저장소에서 작성한 게임 문구 | 저장소 자체(사용권 파일 없음) | 추가 커밋 e9602f6 Claude 2026-12-29. 외부 번역 자료를 썼는지는 기록 없음 | 사용 가능 |
| assets/icons/alert.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/back.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/build.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/bulldoze.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/check.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/close.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/company.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/drive.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/goal.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/horn.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/line.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/map.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/minus.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/pause.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/plane.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/plant.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/play.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/plus.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/save.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/ship.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/signal.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/sound.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/station.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/sun.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/track.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/train.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/truck.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/tube.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/undo.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/world.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/icons/wrench.svg | 아이콘(SVG) | 출처 표기 없음. 24×24 선 아이콘이며 파일에 작성자·사용권 문구 없음 | 알 수 없음 | 외부 아이콘 모음과 같은지 대조하지 못함. 추가 커밋 e9602f6 Claude 2026-12-29 | 확인 필요 |
| assets/textures/asphalt_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_asphalt_road`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 33e0e70 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/asphalt_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_asphalt_road`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 33e0e70 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/asphalt_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_asphalt_road`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 33e0e70 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/bark_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_tree_bark`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 33e0e70 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/bark_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_tree_bark`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 33e0e70 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/bark_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_tree_bark`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 33e0e70 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/cab_metal_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_cab_metal`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/cab_metal_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_cab_metal`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/cab_metal_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_cab_metal`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/cab_mfd_screen.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/cab_pressure_dial.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/cab_speedo_dial.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/cliff_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_cliff_limestone`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/cliff_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_cliff_limestone`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/cliff_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_cliff_limestone`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/concrete_arch_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_concrete_arch`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/concrete_arch_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_concrete_arch`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/concrete_arch_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_concrete_arch`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/conifer_bough_rgba.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_conifer_bough`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/facade_glass_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_skyscraper_glass`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/facade_glass_emissive.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_skyscraper_glass`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/facade_glass_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_skyscraper_glass`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/facade_glass_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_skyscraper_glass`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/facade_stone_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_city_facade`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/facade_stone_emissive.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_city_facade`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/facade_stone_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_city_facade`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/facade_stone_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_city_facade`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/foliage_leaves_rgba.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_foliage_leaves`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/grass_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_grass_wildflower`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/grass_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_grass_wildflower`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/grass_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_grass_wildflower`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/grass_tuft_rgba.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/industrial_metal_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_industrial_steel`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/industrial_metal_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_industrial_steel`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/industrial_metal_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_industrial_steel`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/rail_track_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_rail_ballast`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/rail_track_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_rail_ballast`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/rail_track_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_rail_ballast`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/roof_terracotta_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_terracotta_roof`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/roof_terracotta_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_terracotta_roof`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/roof_terracotta_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_terracotta_roof`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/smoke_puff_rgba.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/valley_albedo.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_valley_farmland`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/valley_normal.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_valley_farmland`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/valley_roughness.png | 질감(PNG) | 이미지 생성 도구로 만든 원본 `pbr_valley_farmland`(이전 대화 산출물)에서 만든 세트 | 생성 도구 약관에 따름(약관 미확인) | 원본 산출물 이름만 근거. 이 파일을 만든 변환 방법·스크립트는 저장소에 없음. 추가 커밋 6e31d63 khrias86-oss 2026-12-27 | 확인 필요 |
| assets/textures/veh_coach_interior_tex.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/veh_interior_leather_albedo.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/veh_interior_leather_normal.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/veh_interior_leather_roughness.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/veh_metal_albedo.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/veh_metal_normal.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/veh_metal_roughness.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/veh_rivet_iron_albedo.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/veh_rivet_iron_normal.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |
| assets/textures/veh_rivet_iron_roughness.png | 질감(PNG) | 출처 기록 없음(생성 도구인지 코드로 그린 것인지 확인 못함) | 알 수 없음 | git 기록은 추가 커밋뿐: 29e3994 khrias86-oss 2026-12-28 | 확인 필요 |

| assets/audio/jazz_*.ogg (10곡) | 음악 | tools/audio/make_jazz.py가 지음. 악기 소리는 VCSL, VSCO 2 CE (github.com/sgossner) | 곡: 직접 만듦, 악기 녹음: CC0 1.0 | 두 저장소의 LICENSE가 CC0 1.0 | 사용 가능 |
| assets/intro/*.jpg | 첫 화면 그림 | 게임 모형을 tools/art/export_models.gd로 꺼내 tools/art/scene_*.py(블렌더 Cycles)로 그림. 지구는 tools/art/sky.py | 직접 만듦 | 저장소 안의 코드로 다시 만들 수 있음 | 사용 가능 |
| assets/intro/logo.png | 로고 | 글자꼴 Cinzel (google/fonts, The Cinzel Project Authors), 꾸밈은 직접 | SIL OFL 1.1 | fonts.google.com/specimen/Cinzel, ofl/cinzel/OFL.txt | 사용 가능 |
