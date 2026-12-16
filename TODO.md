# TODO

## 1. 패키지 구조
- [x] `pubspec.yaml` 작성 (패키지 이름 flutter_binaural_beats, flutter_soloud 의존성)
- [x] `lib/` 공개 API 파일 + `lib/src/` 내부 구조 잡기
- [x] 공개 API 초안: `BinauralBeats.init / play / stop / dispose`
- [x] init 옵션 초안: 오디오 모드(함께 재생 / 다른 소리 줄이기 / 단독), 끼어들기 동작(멈춤 / 계속)

## 2. 톤 생성
- [x] SoLoud 초기화·해제 처리
- [x] `loadWaveform`(사인파)로 톤 2개 만들기
- [x] 두 톤 동시 시작·동시 정지 (위상 어긋남 없이)

## 3. 좌우 분리
- [x] 톤 A는 왼쪽, 톤 B는 오른쪽으로 `setPanAbsolute`
- [ ] 이어폰으로 좌우가 완전히 갈리는지 확인

## 4. 주파수·볼륨 제어
- [x] 기본 주파수(carrier)·비트 주파수(beat) 입력 → 좌 = carrier, 우 = carrier + beat
- [x] 재생 중 주파수 변경 (`setWaveformFreq`)
- [ ] 주파수 바꿀 때 딸깍 소리 나는지 테스트
- [ ] 딸깍 소리 나면: 버퍼 스트림 + 위상 이어지는 자체 사인파 생성기로 교체
- [x] 볼륨 조절 + 페이드 인/아웃
- [x] 입력 범위 제한 (carrier 20~1500Hz, beat 0.5~40Hz 등)

## 5. 타이머
- [x] 타이머 (설정 시간 후 페이드 아웃 정지)

## 6. 백그라운드 재생
- [x] audio_service 연결 (재생·정지 알림)
- [x] Android: `setAudioDeviceIdleTimeout(null)`로 잠자기 중 끊김 막기
- [x] iOS: 백그라운드 오디오 설정 안내 정리
- [x] audio_session으로 오디오 모드 적용 (iOS 오디오 세션, Android 오디오 포커스)
- [x] 전화 등 끼어들 때 옵션대로 멈춤/계속, 끝나면 자동 재개
- [ ] 같은 앱 안 다른 플레이어(just_audio 등)와 동시 재생 확인
- [x] Windows: audio_session·audio_service 없이 동작하게 처리 (Windows에선 건너뜀)

## 7. 예제
- [x] `example/` 앱: 프리셋 선택 + 주파수 슬라이더 + 재생 버튼
- [x] 예제 프리셋 하드코딩 (carrier 200Hz): 델타 2Hz · 세타 6Hz · 알파 10Hz · 베타 18Hz · 감마 40Hz
- [ ] 예제에서 백그라운드 재생 확인
- [ ] 예제 Windows에서 실행 확인 (창 최소화해도 계속 재생)

## 8. 테스트·문서
- [x] 주파수 계산·타이머 단위 테스트
- [ ] 실기기 테스트: Android, iOS, Windows
- [x] README에 사용법·플랫폼 설정 추가
- [ ] CHANGELOG 시작, 0.1.0 태그
