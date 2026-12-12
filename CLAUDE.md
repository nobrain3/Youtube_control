# YouTube Edu Controller - Claude 작업 가이드

## 🚀 새 세션 시작 가이드

### 1. 즉시 실행할 명령어들
```bash
cd youtube_edu_controller
git status
git log --oneline -5
flutter doctor
```

### 2. 프로젝트 현황 파악 순서
1. `Read CLAUDE.md` (이 파일) - 전체 현황 파악
2. `기능명세서.md` 확인 - 프로젝트 요구사항
3. `README.md` 확인 - 설치 및 보안 가이드
4. 작업할 기능에 따라 해당 파일들만 선택적으로 읽기

## 📋 프로젝트 현재 상태 (2026-12-12 업데이트)

### 🎯 최근 완료된 작업
- **퀴즈를 플레이어 바깥에 표시** ✅ PR #125 (#121)
  - YouTube 오버레이 금지 정책 대응: 학습 안내·퀴즈를 플레이어 아래 재생 컨트롤 자리에 표시
  - 전체화면에서는 해제 후 표시, 끝나면 전체화면 복귀. 퀴즈 패널 닫기(✕) 버튼 제거
  - 시청 차단(gating) 쟁점은 현재 구조 유지로 결정 (2026-12-13), #107 신청서에서 확인받음
- **CI 안드로이드 빌드 복구** ✅ PR #124 (#123): Gradle 9.5.0 / AGP 9.3.1 / Kotlin 2.4.20
  - 임시 우회 `android.r8.proguardAndroidTxt.disallowed=false` (gradle.properties) — 웹뷰 플러그인 정식 수정판이 나오면 제거
- **README를 실제 구현 기준으로 정리** ✅ (main 직접 커밋 e651e98)
- **앱 이름 '큐비엔' → '큐타임(QTime)', 패키지 `kr.qtime.app`** ✅ PR #117 (#116)
- **웹사이트 공개 + qtime.kr 연결** ✅ PR #118 (#103 진행 중)
- **OAuth 앱 심사·할당량 증설 준비** ✅ PR #112 (#103, #107 진행 중)
- **디버그 로그 API 키 노출 수정** ✅ PR #111 (#109)
- **아이별 좋아요·담은 채널 + 홈 추천 개편** ✅ PR #110 (#104, #78)
- **Google 로그인 YouTube 권한 분리 요청** ✅ PR #105 (#103)
- **Firebase 연동, 보호자 인증 + 프로필·설정 동기화** ✅ PR #101 (#99)
- **퀴즈 여러 문제 한번에 출제** ✅ PR #96 (#73)
- **상표 리스크 대응: 브랜딩·UI 차별화·법적 고지** ✅ PR #92, #93, #95, #98 (#81~#85)
- **테스트·CI**: Unit Test 111개, GitHub Actions (analyze + test + Android 디버그 빌드)

### 🔧 현재 기술 스택
- **Frontend**: Flutter (Dart)
- **State Management**: Riverpod
- **UI**: flutter_screenutil, go_router
- **APIs**: YouTube Data API v3, Google OAuth, OpenAI API
- **Player**: youtube_player_flutter (공식 임베드만. 스트림 추출 대체 플레이어는 #107에서 제거)
- **Test/CI**: flutter_test, GitHub Actions (Flutter 버전 미고정, 최신 stable 사용)
- **Android 빌드**: Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20 (#123)
- **Storage**: SharedPreferences (로컬) + Cloud Firestore (보호자 로그인 시 동기화, #99)
- **Auth**: Firebase Auth (보호자: 이메일/비밀번호, Google) + google_sign_in v6 (YouTube 스코프)
- **앱 이름**: 큐타임(QTime), 패키지 `kr.qtime.app` (#116, 구 큐비엔/`com.qbeen.app`)
- **Firebase**: 프로젝트 `qbeen-app` (ID는 변경 불가로 유지, 기존 `youtube-edu-control`은 YouTube API 키 전용), 설정은 `youtube_edu_controller/firebase.json`,
  보안 규칙 `firestore.rules`. Firebase 작업은 Firebase 플러그인 스킬(`firebase:*`) 사용

### 🌳 브랜치 상태
- **기준 브랜치**: `main` (작업 시작 전 `git checkout main && git pull` 필수)
- **열린 PR**: 없음
- **칸반보드**: Done 35 / Pending PR 2 (#103, #107) / In Progress 1 (#106) / Todo 56
- ⚠️ 이 저장소는 `push.default=upstream`이다. 새 브랜치는 `git switch --no-track -c <브랜치> origin/main`으로 만들고
  `git push -u origin HEAD:refs/heads/<브랜치>`로 올린다 (그냥 `-u`로 올리면 main으로 push될 수 있음)

> 브랜치·이슈 현황은 빠르게 바뀌므로 세션 시작 시 `git branch --show-current`,
> `gh pr list`, `gh issue list`로 실제 상태를 확인할 것

## 📁 핵심 파일 구조 및 역할

### 🎯 자주 수정하는 파일들
```
youtube_edu_controller/
├── lib/
│   ├── main.dart                     # 앱 진입점, Google Auth 초기화
│   ├── config/
│   │   ├── app_config.dart          # API 키 및 앱 설정 (환경변수)
│   │   ├── app_routes.dart          # 라우팅 설정
│   │   └── app_theme.dart           # 테마 설정
│   ├── services/
│   │   ├── api/
│   │   │   └── youtube_service.dart # YouTube API 로직 ⭐ 핵심
│   │   ├── auth/
│   │   │   └── google_auth_service.dart # Google 인증 ⭐ 중요
│   │   └── storage/
│   │       └── local_storage_service.dart # 로컬 데이터
│   └── views/screens/
│       ├── home_screen.dart         # 홈화면 ⭐ 자주 수정
│       ├── player_screen.dart       # 동영상 플레이어 ⭐ 최근 대폭 수정
│       ├── question_screen.dart     # 퀴즈 화면
│       └── settings_screen.dart     # 설정 화면
├── .env                             # API 키 (Git 제외) ⚠️ 민감정보
├── .env.example                     # API 키 예시 (Git 포함)
└── README.md                        # 설치 및 보안 가이드
```

### 🔑 중요 설정 파일들
- **pubspec.yaml**: 의존성 관리
- **.gitignore**: `.env` 파일 제외 확인 필수
- **android/app/google-services.json**: Firebase 설정

## 🔐 보안 설정 현황

### API 키 관리
- **YouTube API Key**: `.env` 파일에 저장 (현재 유효한 키로 설정됨)
- **OpenAI API Key**: 코드 연동 완료. `.env`에 실제 키가 있으면 AI 문제 생성 경로로
  동작하고, 플레이스홀더(`YOUR_OPENAI_API_KEY`)면 내장 문제은행으로 폴백
  (`question_generator_service.dart:95`)
- **Git 보안**: `.env` 파일은 .gitignore로 제외됨

### 환경변수 구조
```env
# .env 파일 구조
YOUTUBE_API_KEY=your_actual_youtube_api_key_here  # Google Cloud Console에서 발급
OPENAI_API_KEY=your_openai_api_key_here  # 미설정 시 내장 문제은행으로 폴백
```

## 🐛 알려진 이슈 및 해결 상태

### ✅ 해결된 이슈들
1. **영상 로딩 실패** - API 키 만료 → 새 키로 교체 완료
2. **보안 경고** - GitHub secret scanning → .env 분리 완료
3. **오류 메시지 불명확** → 사용자 친화적 메시지로 개선

### ⚠️ 현재 주의사항
1. **Flutter Hot Reload 제한**: 환경변수 변경 시 앱 재시작 필요
2. **API 할당량**: YouTube API 일일 10,000 units — 사용자별이 아니라 프로젝트 전체 한도 (#107, #108)
3. **토큰 갱신**: Google 토큰 자동 갱신 로직 필요

## 🔄 워크플로우 규칙

### PR 및 이슈 관리
1. **PR 생성**: 작업 완료 후 PR만 생성 (merge는 하지 않음)
2. **이슈 상태**: PR 생성 후 관련 이슈를 **Pending PR**로 이동
3. **Merge**: 사용자가 테스트 후 직접 merge
4. **Done 이동**: 사용자가 명시적으로 요청할 때만 이슈를 **Done**으로 이동

### 브랜치 전략
- feature 브랜치에서 작업
- main 브랜치로 PR 생성
- merge는 사용자가 직접 수행

## 🎯 다음 작업 우선순위

> **런칭까지 남은 작업 전체 현황은 이슈 #120(런칭 체크리스트)을 기준으로 본다.** 아래 목록은 요약이다.

### 0. 최우선 (다른 작업보다 먼저)
- [x] 앱 이름 변경 '큐비엔' → '큐타임', 패키지 `kr.qtime.app` (#116) — 다음: qtime.kr 구매 → 웹사이트 배포 → #103·#107 신청

### 1. 출시 블로커
- [x] 'YouTube'·'Shorts' 상표 제거, UI 차별화, 비공식 앱 고지 (#81~#85)
- [x] 퀴즈를 플레이어 바깥에 표시 (#121) — 시청 차단 쟁점은 현재 구조 유지, #107 신청서에서 확인
- [ ] Google 로그인 YouTube 권한 분리 요청 + OAuth 앱 심사 준비 (#103)
- [ ] YouTube API 할당량 증설 신청 (#107) + 공용 결과 서버 캐시 (#108)
- [ ] 앱 로고·아이콘 교체 (#119) — OAuth 심사 전 확정
- [ ] 앱 안에서 보호자 계정 삭제 (#113)
- [ ] 아이용 콘텐츠 필터 (#115)
- [ ] 기기 시청 기록 보관 기간 정리 (#114)

### 2. 단기 개선
- [ ] 재생 화면 dispose 시 학습 타이머가 정지되지 않음 (#106, 진행 중)
- [ ] 홈 화면 Shorts 필터링 개선 (#77)
- [ ] 더블탭 10초 건너뛰기/되감기 제스처 (#76)
- [ ] 재생 화면 댓글 보기 (#70)
- [x] 추천 영상 동일 채널 연속 노출 방지 (#78), 퀴즈 여러 문제 출제 (#73)

### 3. 고급 작업들 (새로운 기능)
- [x] AI 퀴즈 생성 (OpenAI, 키가 없으면 내장 문제은행으로 폴백)
- [x] 학습 타이머 및 인터럽트 (1~600분 간격)
- [ ] 부모 통제 기능 (보호자 대시보드·시청 시간 제한 등)

## 🚨 트러블슈팅 가이드

### API 키 관련 오류
```bash
# 1. API 키 확인
cat .env | grep YOUTUBE_API_KEY

# 2. API 키 테스트
curl "https://www.googleapis.com/youtube/v3/videos?part=snippet&chart=mostPopular&regionCode=KR&maxResults=1&key=YOUR_API_KEY"

# 3. 앱 재시작 (환경변수 변경 시)
flutter clean && flutter run
```

### Git 관련 작업
```bash
# 현재 상태 확인
git status
git log --oneline -5

# 안전한 커밋
git add .
git commit -m "설명적인 커밋 메시지"
git push origin 브랜치명
```

## 📚 참고 문서
- **기능명세서.md**: 전체 기능 요구사항 및 보안 아키텍처
- **README.md**: 설치 가이드 및 보안 설정 방법
- **Flutter 공식 문서**: https://docs.flutter.dev/
- **YouTube Data API**: https://developers.google.com/youtube/v3

## 💡 Claude 작업 팁

### 효율적인 세션 시작
1. 이 파일부터 읽어서 전체 컨텍스트 파악
2. 특정 기능 작업 시 관련 파일만 선택적으로 읽기
3. 작업 전 `git status`로 현재 상태 확인

### 토큰 절약 방법
- 전체 파일 읽기보다는 특정 함수나 클래스만 검색
- `Grep` 도구 활용해서 필요한 부분만 찾기
- 수정 후 즉시 테스트해서 재작업 최소화

## 🎬 학습 안내·퀴즈 표시 구조 (#121)

### 원칙
- YouTube 정책상 임베드 플레이어 앞에는 오버레이·팝업·어두운 배경을 올리지 않는다
- 학습 안내와 퀴즈는 **플레이어 아래 재생 컨트롤 자리**에 표시하고, 영상은 멈춘 채 보이게 둔다

### 주요 구현 (`player_screen.dart`)
- `_showStudyPopup()`: 전체화면이면 먼저 해제(`_resumeFullScreen` 기록), 세로 고정 후 `_showStudyPrompt` 표시
- `_displayQuestionOverlay()`: 영상·타이머 정지, 퀴즈 패널 표시 (이름은 예전 그대로지만 오버레이가 아님)
- `_postponeStudy()` / `_hideQuestionOverlay()` → `_resumePlayback()`: 전체화면 복귀 또는 세로 고정 해제 후 재생
- 본문 Column: `_showStudyPrompt` → `_buildStudyPrompt()`, `_showQuestionOverlay` → `_buildQuizPanel()`,
  그 외 → 재생 컨트롤 + 영상 정보

### 플레이어 조작
- 컨트롤러는 `hideControls: true`. 일반 화면은 플레이어를 `IgnorePointer`로 감싸 앱 재생 컨트롤로만 조작
- `widgets/fullscreen_controls_player.dart`의 `FullscreenControlsPlayer`(`YoutubePlayer` 상속)가
  전체화면일 때만 패키지 컨트롤을 그린다. 패키지 `Material` 밖이라 투명 `Material`로 감싸야 한다
- 패키지는 전체화면 해제 시 몰입 모드를 그대로 두므로 `onExitFullScreen`에서 `SystemUiMode.edgeToEdge`로 복원

**마지막 업데이트**: 2026-12-12 by Claude Code
