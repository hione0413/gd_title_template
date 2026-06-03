# Title Scene Template (Godot 4.6)

Godot 4.6 + GDScript 기반 **재사용 가능한 타이틀 화면 / 옵션 / 세이브-로드 시스템** 템플릿. 클론한 뒤 `env.cfg` 손보고 `game/` 폴더에 게임 코드 채워 넣으면 됨.

## 기능

- **오프닝 / 인트로** — 게임 타이틀 페이드 인/아웃 후 타이틀 진입. 아무 키 누르면 스킵. (env.cfg로 커스텀 가능)
- **타이틀 화면** — Continue / New Game / Load / Options / Credits / Quit. 세이브 유무 + cfg에 따라 메뉴 항목 자동 조정. 우측 하단 게임 버전.
- **일시정지 메뉴** — 게임 중 ESC → Resume / Save / Options / Title. 옵션은 게임 위에 모달로 열림 (씬 전환 없음).
- **로딩 화면** — `SceneLoader.load_scene(path)` 호출 시 진행률 바 표시 (`ResourceLoader.load_threaded_*` 사용).
- **크레딧 화면** — `game/credits.txt` 로드 → BBCode + 미니 Markdown 변환 → 스크롤 텍스트.
- **옵션 화면** — 4탭 (디스플레이 / 오디오 / 입력 / 언어). 고정 폭 커스텀 탭 바, 가운데 정렬 행 레이아웃.
  - Apply 버튼 없음 — 변경 즉시 적용 + 디스크 저장
  - 디스플레이 위험 변경(해상도/창모드)은 10초 카운트다운 확인 팝업, 미확정 시 자동 복원
  - 언어 변경 시 옵션 화면 자체도 즉시 재번역
- **세이브 / 로드** — 슬롯 N개 (env.cfg 조절). 빠른 저장(F5) + 슬롯 선택 UI(F9). 메타데이터(시간/씬/버전) 자동 첨부.
- **BGM 관리** — `MusicManager` 자동로드. 씬 전환에도 음악 유지. **크로스페이드** 지원 (`fade_to`, `fade_to_file`, `fade_out`). 절차적 사인파/화음/클릭 생성기 내장 → 외부 오디오 파일 없이 시연 가능.
- **게임패드** — 입력 리바인딩이 키보드/마우스/게임패드 버튼/스틱 모두 지원. 텍스트 글리프 매핑 (`[E]`, `(A)`, `L Stick ←` 등).
- **다국어** — CSV 기반 런타임 로드. 템플릿 키 / 게임 키 별도 CSV. 한 / 영 / 일 기본 포함.
- **설정 영구화** — `user://settings.cfg` 자동 저장 / 복원. 입력 액션 리바인딩 포함.

## 폴더 구조

```
/
├── env.cfg                            # 게임별 설정 (가장 먼저 만지는 파일)
├── project.godot
├── template/                          # 템플릿 영역 — 시각 커스텀 외엔 손대지 말 것
│   ├── autoload/                      # 4개 자동로드 (EnvConfig/Settings/Locale/Save)
│   ├── scenes/title/, options/        # 타이틀 / 옵션 / 세이브선택 UI
│   └── translations/template.csv      # 템플릿 UI 문자열
└── game/                              # 게임 영역 — 자유롭게
	├── autoload/game_state.gd         # 세이브/로드 훅 (게임 데이터 정의)
	├── scenes/main.tscn               # 게임 진입 씬 (placeholder, 교체 / 확장 / 재지정)
	└── translations/game.csv          # 게임 문자열
```

## 빠른 시작

1. **클론** — 이 폴더 통째로 새 게임 프로젝트로 복사.
2. **`env.cfg` 편집** — 게임 제목, 버전, 메인 씬 경로, 입력 액션 등.
3. **`game/autoload/game_state.gd` 편집** — 저장할 변수 추가 + `serialize/deserialize/reset` 채우기.
4. **`game/scenes/main.tscn` 교체** — placeholder를 진짜 게임 씬으로. 또는 `env.cfg`의 `main` 경로를 다른 씬으로 지정.
5. **(선택) `template/scenes/title/*` 직접 편집** — 타이틀 아트 / 폰트 / 메뉴 항목 등 시각 커스텀.

## 게임 커스터마이징 3단계

### 1. `env.cfg` 만 만지면 끝 (가장 흔한 케이스)

```ini
[meta]
game_title="My Game"
version="0.1.0"

[scenes]
main="res://game/scenes/main.tscn"

[save]
slot_count=3

[audio]
buses=["Master", "BGM", "SFX", "Voice", "Ambient"]

[locale]
csvs=["res://template/translations/template.csv", "res://game/translations/game.csv"]
display_names={"en": "English", "ko": "한국어", "ja": "日本語"}
default="ko"

[input]
actions={
"attack": [{"type": "key", "key": "J"}],
"dodge": [{"type": "key", "key": "K"}],
"interact": [{"type": "key", "key": "E"}]
}
remappable=["attack", "dodge", "interact"]
```

→ 옵션 화면의 오디오 슬라이더 / 입력 리바인딩 / 언어 드롭다운 / 세이브 슬롯 UI 전부 위 설정에 맞춰 자동 구성.

### 2. `game/autoload/game_state.gd` — 게임 세이브 데이터 정의

```gdscript
extends Node

var hp: int = 100
var level: int = 1
var inventory: Array = []

func _ready() -> void:
	SaveManager.payload_provider = serialize
	SaveManager.payload_applier = deserialize
	SaveManager.new_game_requested.connect(reset)

func serialize() -> Dictionary:
	return {"hp": hp, "level": level, "inventory": inventory}

func deserialize(payload: Dictionary) -> void:
	hp = int(payload.get("hp", 100))
	level = int(payload.get("level", 1))
	inventory = payload.get("inventory", [])

func reset() -> void:
	hp = 100
	level = 1
	inventory = []
```

이렇게만 해두면:
- F5 빠른저장 / F9 세이브메뉴 → `serialize()` 호출해 자동 저장
- 타이틀의 Continue / Load → `deserialize(payload)` 호출 후 메인 씬 진입 → 씬 `_ready`에서 `GameState` 바로 사용
- 타이틀의 New Game → `reset()` 호출

세이브 파일 경로 / 포맷 / 슬롯 인덱싱 / 씬 전환 전부 템플릿이 처리. 게임 코드는 `GameState`만 알면 됨.

### 3. `template/` 직접 편집 (시각 커스텀)

타이틀 배경, 폰트, 메뉴 위치, 옵션 화면 스타일 등은 `env.cfg`로 표현 불가 — `template/scenes/title/title_screen.tscn` 등을 에디터로 열어서 직접 수정. 가급적 최소 편집 유지 (템플릿 업데이트 시 diff 용이).

## 실행

Steam 설치 Godot 4.6 기준:

```powershell
# 일반 실행 (별도 창)
& "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe" --path "C:\workspace_game\make\title_scene"

# 헤드리스 파스 체크 (문법 오류 검사)
godot.windows.opt.tools.64.exe --headless --path "..." --check-only --quit

# 헤드리스 스모크 (자동로드 부팅만)
godot.windows.opt.tools.64.exe --headless --path "..." --quit-after 60
```

## 게임 안 키 단축키 (placeholder 기준)

| 키 | 동작 |
|---|---|
| `F5` | 슬롯 1번에 빠른 저장 |
| `F9` | 세이브 메뉴 (슬롯 선택 화면) |
| `ESC` | 일시정지 메뉴 열기 |

`game/scenes/main.gd` 의 `_unhandled_input`에서 수정 가능.

## CI/CD

`.github/workflows/godot-build.yml` 샘플 워크플로 — `v*` 태그 푸시 시 Windows/Linux/Web 빌드. `scripts/butler_publish.sh` — itch.io 업로드 샘플 (export_presets.cfg + butler 설치 필요).

## 주의

- **`pending_load`** — `payload_applier` 등록 안 한 게임이 `Continue` 누르면 SaveManager가 `pending_load = {meta, payload}` 채워둠. 진입 씬 `_ready()`에서 읽고 **반드시 `SaveManager.pending_load = {}` 로 비울 것** (안 비우면 다음 씬 전환 시 stale 상태 재적용). `payload_applier` 등록한 경우엔 자동 처리.

- **오디오 버스 라우팅** — `env.cfg`의 `audio_buses`에 정의한 버스 이름으로 게임의 `AudioStreamPlayer` 노드 `bus` 속성 설정해야 슬라이더가 실제로 볼륨 조절함. 기본값(Master/BGM/SFX) 외 추가하면 슬라이더가 자동 추가됨.

- **번역 키 추가** — `game/translations/game.csv`에 `key,en,ko,ja` 형식으로 행 추가. 다음 실행 때 반영. CSV는 런타임 로드 (Godot CSV import 파이프라인 미사용).

- **에디터의 "Embed Game On Play"** — 켜져있으면 해상도/창모드 변경이 막힘. `Editor Settings → Game Embed Mode → Disabled` 후 **에디터 재시작**. 또는 CLI로 실행.

- **3D 게임이면** — `game/scenes/main.tscn` 열어서 루트 노드 타입을 `Node2D` → `Node3D` 로 교체. 세이브/로드 배선은 차원 무관.

## 라이선스

(필요 시 추가)
