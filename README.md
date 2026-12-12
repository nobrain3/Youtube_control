# 큐타임 (QTime)

아이가 영상을 보는 중간중간 학년에 맞는 퀴즈를 풀도록 하는 Flutter 앱입니다.
보호자가 정한 재생 시간마다 영상이 멈추고 퀴즈가 나오며, 퀴즈를 마치면 영상으로 돌아갑니다.

> **비공식 앱 안내**: 큐타임은 YouTube API Services를 사용하는 **비공식 앱**이며 Google LLC 또는 YouTube와
> 제휴하거나 후원받지 않았습니다. YouTube 및 관련 상표는 Google LLC의 자산입니다.

- **상태**: 개발 중, 아직 스토어에 출시하지 않았습니다. 출시 전 남은 작업은 [런칭 체크리스트(#120)](https://github.com/nobrain3/Youtube_control/issues/120)에서 관리합니다.
- **패키지**: `kr.qtime.app` (구 이름: 큐비엔 / `com.qbeen.app`)
- **웹사이트**: [qtime.kr](https://qtime.kr) (소개, [개인정보처리방침](https://qtime.kr/privacy), [이용약관](https://qtime.kr/terms))

## 구현된 기능

이 섹션은 현재 `main` 브랜치 코드에 있는 기능만 적습니다. 계획은 [로드맵](#로드맵-계획)에 따로 적습니다.

### 학습 타이머와 퀴즈
- 영상이 **재생 중일 때만** 시간이 흐르는 학습 타이머 (일시정지하면 멈춤)
- 간격은 보호자가 설정: 기본 15분, 1~600분 직접 입력 또는 5·10·15·20·30·45·60분 프리셋
- 시간이 되면 영상을 일시정지하고 "문제 풀기 / 나중에" 안내를 표시
- 한 번에 출제할 문제 수 설정 (1·3·5·10개)
- 문제마다 4지선다로 한 번 답하고 정답 여부와 해설을 표시. 정답이면 1.5초 뒤 다음 문제로, 마지막 문제면 영상으로 복귀
- 학년(초1~고3)에 맞춘 문제 출제

> 현재 퀴즈는 재생 화면 위 오버레이로 표시됩니다. YouTube API 정책(임베드 플레이어 위 오버레이 금지)에 맞춰
> 퀴즈를 플레이어 바깥에 표시하도록 바꾸는 작업이 진행 중입니다 ([#121](https://github.com/nobrain3/Youtube_control/issues/121)).

### 영상 탐색과 재생
- YouTube 공식 임베드 플레이어(`youtube_player_flutter`)로 앱 안에서 재생. 스트림을 직접 추출하는 방식은 쓰지 않습니다.
- 하단 탭: **탐색**(추천 피드) · **클립**(짧은 영상) · **내 학습**(기기에 저장된 시청 기록) · **설정**
- 영상 검색 (YouTube `safeSearch=strict` 적용)
- 아이 취향 추천 피드
  - 아이가 담은 채널과 좋아요한 영상의 채널에서 최신 영상을 가져오고, 약 30%는 발견용 영상(같은 분야 인기 영상 등)을 섞습니다.
  - 싫어요한 영상은 빼고, 같은 채널 영상이 연달아 나오지 않게 배치합니다 (`lib/services/recommendation/feed_mixer.dart`).
  - 아이 채널이 없으면 인기 영상을 보여줍니다.
- 좋아요·싫어요, 채널 담기. 아이의 기록은 보호자 YouTube 계정에 남기지 않고 앱 안에만 저장합니다.
- YouTube API 할당량 절감: 피드는 `search.list`(100 units) 대신 `channels`·`playlistItems`·`videos` 목록 API(1 unit)로 구성하고, `search.list`는 사용자 검색에만 씁니다. 사용량 추정은 [docs/youtube-api-quota.md](docs/youtube-api-quota.md)에 있습니다.

### 보호자 계정과 동기화
- Firebase Authentication으로 **보호자만** 가입 (이메일/비밀번호, Google 로그인). 아이는 계정이 없습니다.
- 가입 시 아이 정보는 이름(별명)과 학년만 입력합니다.
- 학습 설정(간격·문제 수), 아이의 좋아요·싫어요, 담은 채널을 Cloud Firestore에 동기화
  - 기기에 먼저 저장하고, 로그인 상태면 Firestore에도 반영합니다. 로그인할 때 로컬과 클라우드 값을 병합합니다.
- 보호자의 YouTube 구독 목록에서 채널을 골라 아이 채널에 넣기 (`youtube.readonly`). 이 권한은 보호자가 이 기능을 실행할 때만 요청합니다.
- 설정 화면에 비공식 앱 안내, 개인정보처리방침·이용약관 링크

## AI 문제 생성

구현: [`lib/services/ai/question_generator_service.dart`](youtube_edu_controller/lib/services/ai/question_generator_service.dart)

- OpenAI Chat Completions API(`gpt-4o-mini`)를 `dio`로 직접 호출합니다. OpenAI SDK는 쓰지 않습니다.
- `response_format: {"type": "json_object"}`로 JSON 응답을 받습니다.
- system/user 프롬프트에 과목, 학년(초·중·고와 학년), 난이도별 가이드를 넣습니다.
- 응답에서 `question`, `options`, `correctAnswer` 필드가 없으면 실패로 처리합니다.
- 한 문제당 최대 10번 시도합니다. 실패했거나 이번 세션에 이미 나온 문제면 다시 생성합니다.
- **폴백: OpenAI → 앱에 내장된 문제 은행**
  - `OPENAI_API_KEY`가 플레이스홀더 값 `YOUR_OPENAI_API_KEY`이면 OpenAI를 호출하지 않고 내장 문제 은행을 씁니다.
  - OpenAI 호출이 10번 모두 실패해도 내장 문제 은행으로 대체합니다.
  - 내장 문제 은행은 개발·폴백용 소규모 예시 문제입니다.

## 기술 스택

`lib/`에서 실제로 import하는 패키지만 적습니다.

| 영역 | 사용 기술 |
|---|---|
| 앱 | Flutter, Dart (SDK `^3.9.2`) |
| 상태 관리 | Riverpod (`flutter_riverpod`) |
| 라우팅 | `go_router` |
| UI | `flutter_screenutil` |
| HTTP | `dio` (YouTube Data API, OpenAI API 호출) |
| 영상 재생 | `youtube_player_flutter` (YouTube 공식 IFrame 임베드) |
| 인증 | Firebase Authentication (보호자 로그인), `google_sign_in` v6 (YouTube 권한 요청) |
| 클라우드 저장 | Cloud Firestore (보호자 소유 데이터 동기화) |
| 로컬 저장 | `shared_preferences` |
| 설정 | `flutter_dotenv` (`.env`에서 API 키 로드) |
| 기타 | `url_launcher` |
| 외부 API | YouTube Data API v3, OpenAI API |
| 웹사이트 | Firebase Hosting (`youtube_edu_controller/hosting/`) |
| 테스트·CI | `flutter_test`, `fake_cloud_firestore`, `mocktail`, GitHub Actions |

> `pubspec.yaml`에는 지금 코드에서 쓰지 않는 패키지가 남아 있습니다
> (`google_generative_ai`, `openai_dart`, `provider`, `hive`, `sqflite`, `auto_route` 등). 정리할 예정입니다.

## 지원 플랫폼

- **Android**: 개발과 검증을 하는 플랫폼입니다 (에뮬레이터·실기기).
- **iOS**: Xcode 프로젝트(번들 ID `kr.qtime.app`, 최소 iOS 13.0)는 있지만 Firebase iOS 설정을 아직 하지 않았고 검증하지 않았습니다.
- 웹·데스크톱 폴더는 Flutter 템플릿으로 생성된 것이며 지원 대상이 아닙니다.

## 데이터와 개인정보

코드에 구현된 내용입니다.

- **아이 정보 최소 수집**: 계정은 보호자만 만들고, 아이 정보는 이름(별명)과 학년만 받습니다. 아이의 이메일·생년월일·연락처는 받지 않습니다.
- **Firestore 보안 규칙** ([`firestore.rules`](youtube_edu_controller/firestore.rules)): 모든 문서는 소유 보호자 본인만 읽고 쓸 수 있습니다. 필드 타입과 값 범위를 검증하고, 정의하지 않은 경로는 기본으로 차단합니다.
- **YouTube 데이터**: 서버에는 영상·채널 ID와 좋아요·싫어요만 저장합니다. 제목·썸네일은 저장하지 않습니다.
- **기기에만 저장**: 시청 기록, 앱 설정은 `shared_preferences`에 저장합니다. 암호화는 하지 않습니다.
- **API 키**: `.env` 파일로 분리하고 `.gitignore`로 저장소에서 제외합니다. 다만 `.env`가 앱 에셋으로 함께 빌드되므로 APK에서 추출할 수 있습니다. 출시 전 서버 쪽으로 옮겨 보호할 계획입니다.

COPPA 등 아동 개인정보 관련 규정 준수, 로컬 데이터 암호화는 **아직 구현하지 않았습니다**.
아동 정보 최소 수집을 지향하며, 관련 작업은 [로드맵](#로드맵-계획)에 있습니다.

## 프로젝트 구조

```
youtube_edu_controller/
├── lib/
│   ├── main.dart                     # 진입점: .env 로드, Firebase 초기화
│   ├── config/                       # 앱 설정(app_config), 라우팅(go_router), 테마
│   ├── models/                       # 문제, 사용자, 아이 프로필, 아이 기록 모델
│   ├── services/
│   │   ├── ai/                       # AI 문제 생성 (OpenAI + 내장 문제 은행 폴백)
│   │   ├── api/                      # YouTube Data API
│   │   ├── auth/                     # Firebase Auth, Google 로그인·YouTube 권한
│   │   ├── firestore/                # 보호자·아이 데이터 저장소, 계정 동기화
│   │   ├── library/                  # 아이 좋아요·싫어요, 담은 채널
│   │   ├── recommendation/           # 추천 피드 섞기 규칙
│   │   ├── storage/                  # shared_preferences 래퍼
│   │   └── timer/                    # 학습 타이머 (Riverpod StateNotifier)
│   ├── utils/                        # 로거
│   └── views/                        # 화면(screens), 공용 위젯(widgets)
├── test/                             # 단위 테스트 (models, services)
├── hosting/                          # qtime.kr 웹사이트
├── firestore.rules                   # Firestore 보안 규칙
└── .env.example                      # API 키 템플릿
```

## 테스트와 CI

- `flutter_test` 단위 테스트: 모델, 학습 타이머, 추천 피드 섞기, 문제 생성, Firestore 저장소(`fake_cloud_firestore`) 등
- GitHub Actions ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)): PR과 push마다 `flutter analyze`, `flutter test`, Android debug APK 빌드

```bash
cd youtube_edu_controller
flutter analyze --no-fatal-infos
flutter test
```

## 실행 방법

### 준비물
- Flutter SDK (stable, Dart `^3.9.2`)
- Android Studio와 Android 에뮬레이터 또는 기기
- YouTube Data API v3 키
- Firebase 프로젝트 (Authentication, Cloud Firestore 사용)
- OpenAI API 키 (선택. 없으면 내장 문제 은행으로 동작)

### 설치

1. 저장소 클론
   ```bash
   git clone https://github.com/nobrain3/Youtube_control.git
   cd Youtube_control/youtube_edu_controller
   ```
2. 환경 변수 설정: `.env.example`을 `.env`로 복사하고 키를 넣습니다.
   ```bash
   cp .env.example .env
   ```
   ```env
   YOUTUBE_API_KEY=발급받은_YouTube_API_키
   OPENAI_API_KEY=발급받은_OpenAI_키   # 없으면 YOUR_OPENAI_API_KEY 로 두면 내장 문제 은행 사용
   ```
3. Firebase 설정: 본인 Firebase 프로젝트에 Android 앱(`kr.qtime.app`)을 등록하고
   `google-services.json`을 `android/app/`에 넣습니다. Google 로그인을 쓰려면 디버그 키의 SHA-1도 등록합니다.
   이 파일은 `.gitignore` 대상이라 저장소에 없습니다.
4. 의존성 설치와 실행
   ```bash
   flutter pub get
   flutter run
   ```

`.env`를 바꾼 뒤에는 Hot Reload로 반영되지 않으므로 앱을 다시 시작합니다.

## 개발 현황

### ✅ 구현됨
- [x] YouTube 공식 임베드 플레이어 재생, 검색, 탐색·클립·내 학습 탭
- [x] 재생 시간 기반 학습 타이머 (1~600분 설정)
- [x] OpenAI 문제 생성 + 내장 문제 은행 폴백, 여러 문제 연속 출제, 정답 시 자동 복귀
- [x] 학년 설정, 문제 수 설정
- [x] 보호자 계정 (Firebase Auth: 이메일, Google)과 Firestore 동기화
- [x] 아이별 좋아요·싫어요, 채널 담기, 보호자 YouTube 구독에서 채널 가져오기
- [x] 아이 취향 추천 피드 (같은 채널 연속 노출 방지, 싫어요 제외)
- [x] 앱 이름 변경(큐타임), 비공식 앱 고지, 'YouTube'·'Shorts' 상표 용어 정리
- [x] 웹사이트와 개인정보처리방침·이용약관 (qtime.kr)
- [x] 단위 테스트와 GitHub Actions CI

### 🔄 진행 중
- [ ] 퀴즈를 플레이어 바깥에 표시 (YouTube 오버레이 금지 정책 대응, [#121](https://github.com/nobrain3/Youtube_control/issues/121))
- [ ] 재생 화면을 나갈 때 학습 타이머가 정지되지 않는 문제 수정 ([#106](https://github.com/nobrain3/Youtube_control/issues/106))
- [ ] Google OAuth 앱 심사 준비 ([#103](https://github.com/nobrain3/Youtube_control/issues/103)), YouTube API 할당량 증설 신청 ([#107](https://github.com/nobrain3/Youtube_control/issues/107))

## 로드맵 (계획)

아래 항목은 **아직 구현하지 않은 계획**입니다.

**출시 전**
- 앱 안에서 보호자 계정 삭제 ([#113](https://github.com/nobrain3/Youtube_control/issues/113))
- 아이용 콘텐츠 필터 ([#115](https://github.com/nobrain3/Youtube_control/issues/115))
- YouTube API 결과 서버 캐시 ([#108](https://github.com/nobrain3/Youtube_control/issues/108))
- 앱 로고·아이콘 교체 ([#119](https://github.com/nobrain3/Youtube_control/issues/119))
- API 키를 앱 밖(서버)으로 옮기기
- 아동 개인정보 관련 규정 대응 ([#18](https://github.com/nobrain3/Youtube_control/issues/18)), 로컬 데이터 암호화 ([#17](https://github.com/nobrain3/Youtube_control/issues/17), [#19](https://github.com/nobrain3/Youtube_control/issues/19))
- iOS Firebase 설정과 검증

**이후**
- 학습·퀴즈 기록 클라우드 동기화 ([#100](https://github.com/nobrain3/Youtube_control/issues/100))
- 보호자 대시보드 ([#25](https://github.com/nobrain3/Youtube_control/issues/25)), 적응형 난이도 ([#23](https://github.com/nobrain3/Youtube_control/issues/23)), 반복 학습 ([#24](https://github.com/nobrain3/Youtube_control/issues/24))
- 미사용 의존성 정리

## 문서

- [기능명세서.md](기능명세서.md): 기능 요구사항, 플랫폼 전략(ADR-001)
- [기능명세서_구현.md](기능명세서_구현.md): 구현 내역
- [docs/youtube-api-quota.md](docs/youtube-api-quota.md): YouTube API 할당량 사용량 추정
- [docs/oauth-verification.md](docs/oauth-verification.md): Google OAuth 심사 준비

## 라이선스

현재 저장소에 라이선스 파일이 없습니다.
