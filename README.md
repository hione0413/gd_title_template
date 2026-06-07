# Title Scene Template (Godot 4.6)

재사용 가능한 **타이틀 / 옵션 / 세이브-로드** 시스템. 클론 → `env.cfg` 편집 → `game/`에 게임 코드.

## 기능

**화면**

| 화면 | 내용 |
|---|---|
| 오프닝 | 타이틀 페이드 인/아웃 · 키 입력 시 스킵 |
| 타이틀 | Continue · New · Load · Options · Credits · Quit |
| 일시정지 | ESC 호출 · 옵션은 모달 · 씬 전환 없음 |
| 옵션 | 4탭 · 즉시 적용+저장 · 위험 변경 10초 복원 팝업 |
| 로딩 | 비동기 로드 · 진행률 바 |
| 크레딧 | BBCode + Markdown 변환 렌더링 |

**시스템**

| 시스템 | 내용 |
|---|---|
| 세이브 | 슬롯 N개 · F5 빠른저장 · F9 메뉴 · 메타데이터 자동 |
| BGM | 씬 전환 유지 · 크로스페이드 · 절차 오디오 내장 |
| 입력 | 키보드 · 마우스 · 게임패드 리바인딩 · 텍스트 글리프 |
| 다국어 | CSV 런타임 로드 · 한 · 영 · 일 기본 |

## 폴더 구조

```
/
├── env.cfg                       # 게임별 설정 (가장 먼저 만지는 파일)
├── template/title/               # 템플릿 영역 (시각 외엔 손대지 말 것)
│   ├── autoload/                 # EnvConfig / Settings / Locale / Save / Music / SceneLoader
│   ├── scenes/                   # 타이틀 / 옵션 / 세이브 / 일시정지 / 크레딧 / 로딩
│   └── translations/title_template.csv
└── game/                         # 게임 영역 (자유)
    ├── autoload/game_state.gd    # 세이브/로드 훅
    ├── scenes/main.tscn          # 게임 진입 씬
    └── translations/game.csv
```

## 빠른 시작

1. 폴더 통째로 새 프로젝트로 복사
2. `env.cfg` 편집 — 제목 / 버전 / 메인 씬 / 입력 액션
3. `game/autoload/game_state.gd` — `serialize` / `deserialize` / `reset` 채우기
4. `game/scenes/main.tscn` — placeholder 교체
5. (선택) `template/title/scenes/title/*` 직접 편집 — 아트 / 폰트 / 레이아웃

## 커스터마이징 3단계

### 1. `env.cfg` — 가장 흔한 케이스

```ini
[meta]
game_title="My Game"
version="0.1.0"

[scenes]
main="res://game/scenes/main.tscn"

[save]
slot_count=3

[audio]
buses=["Master", "BGM", "SFX"]

[locale]
csvs=["res://template/title/translations/title_template.csv", "res://game/translations/game.csv"]
display_names={"en": "English", "ko": "한국어", "ja": "日本語"}
default="ko"

[input]
actions={"attack": [{"type": "key", "key": "J"}]}
remappable=["attack"]
```

옵션 화면 / 세이브 UI / 입력 리바인딩 전부 자동 구성.

### 2. `game_state.gd` — 세이브 데이터

```gdscript
extends Node

var hp: int = 100

func _ready() -> void:
    SaveManager.payload_provider = serialize
    SaveManager.payload_applier = deserialize
    SaveManager.new_game_requested.connect(reset)

func serialize() -> Dictionary: return {"hp": hp}
func deserialize(p: Dictionary) -> void: hp = int(p.get("hp", 100))
func reset() -> void: hp = 100
```

F5 / F9 / Continue / New Game 전부 자동 배선.

### 3. `template/title/` 직접 편집 — 시각 커스텀

배경 / 폰트 / 메뉴 위치 등은 에디터로 직접. 최소 편집 유지 (업데이트 diff 용이).

## 실행

```powershell
& "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe" --path "C:\workspace_game\make\title_scene"
```

헤드리스 파스 체크: `--headless --check-only --quit`

## 단축키 (placeholder)

| 키 | 동작 |
|---|---|
| `F5` | 슬롯 1 빠른 저장 |
| `F9` | 세이브 메뉴 |
| `ESC` | 일시정지 |

## 주의

- **`pending_load`** — `payload_applier` 미등록 시 진입 씬 `_ready`에서 읽고 `SaveManager.pending_load = {}`로 비울 것.
- **오디오 버스** — `AudioStreamPlayer.bus`를 `env.cfg`의 버스 이름과 일치시켜야 슬라이더 작동.
- **에디터 Embed Game On Play** — 켜져있으면 해상도/창모드 변경 차단. `Editor Settings → Game Embed Mode → Disabled` 후 재시작, 또는 CLI 실행.
- **3D 게임** — `game/scenes/main.tscn` 루트를 `Node3D`로 교체. 세이브 배선은 차원 무관.

## CI/CD

`.github/workflows/godot-build.yml` — `v*` 태그 푸시 시 Windows/Linux/Web 빌드.
