# iPhone 빌드와 실행

엔진은 **Godot 4.7.2 안정판**으로 고정한다. 4.8은 CI에서 미리 돌려 보기만 한다(실패해도 막지 않음).

## 한 번만 하는 준비 (사용자)
- [ ] 터미널에서 `sudo xcodebuild -license accept` 실행 (Xcode 약관 동의. 관리자 암호 필요)
- [ ] Xcode → Settings → Accounts 에 Apple ID 추가
- [ ] iPhone: 설정 → 개인정보 보호 및 보안 → 개발자 모드 켜기, Mac에 케이블로 연결 후 신뢰
- [ ] Apple 팀 ID 확인 (Xcode → Settings → Accounts → 팀 선택). 저장소에는 넣지 않는다

## 빌드
```bash
TEAM_ID=팀ID tools/build_ios.sh          # Xcode 프로젝트 생성 후 서명 빌드
TEAM_ID=팀ID tools/build_ios.sh install   # 연결된 iPhone에 설치까지
```
`tools/build_ios.sh`는 Godot와 내보내기 템플릿이 없으면 `~/.transit-apex`에 받는다. 팀 ID는 임시 사본에만 쓰고 저장소 파일은 건드리지 않는다.

## 실기기 측정 (사용자)
앱을 켠 뒤 `월드 → 설정 → 성능 표시`를 켜고 아래 값을 적는다.

| 항목 | 목표 | 실측 |
| --- | --- | --- |
| 첫 화면까지 시간 | 5초 이하 | |
| 기본 장면 프레임 | 60fps, 하한 30fps | |
| draw call | 800 이하 | |
| 10분 뒤 프레임 | 하한 유지 | |
| 30분 뒤 프레임·발열 | 하한 유지 | |

## App Store 제출 전 (사용자)
- [ ] App Store Connect에서 앱 레코드 생성, 번들 ID `com.transitapex.global` 등록
- [ ] Xcode → Product → Archive → Distribute App → TestFlight
- [ ] 연령 등급, 개인정보 답변(이 앱은 데이터를 수집하지 않는다), 스크린샷 등록
