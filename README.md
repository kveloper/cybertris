# Cybertris

A single-player falling-block arcade game by Sanghyeok Jeong. Music by DavidKBD.

**[웹에서 플레이](https://kveloper.github.io/cybertris/)** · [조작법](#controls)

처음 실행하면 한국어로 표시된다. 타이틀 오른쪽 위의 **ENGLISH / 한국어** 버튼으로 언어를 전환한다. 키보드에서는 게임 시작이 선택된 상태에서 ↑를 누른 뒤 Enter를 누른다. 선택한 언어는 점수와 조작 설정과 함께 저장된다.

Select **ENGLISH** at the top right of the title screen, or press ↑ then Enter from the first menu item. The game remembers your choice.

## 포털 등록 정보

| 게임 | GitHub 저장소 | 실행 URL |
| --- | --- | --- |
| Cybertris | `kveloper/cybertris` | https://kveloper.github.io/cybertris/ |

포털은 별도로 관리한다. 게임을 삽입할 때는 URL 끝의 `/`를 포함하고, 전체 화면을 쓸 수 있도록 iframe 권한을 지정한다.

```html
<iframe title="Cybertris" src="https://kveloper.github.io/cybertris/"
        allow="autoplay; fullscreen" style="width:100%;aspect-ratio:16/9;border:0"></iframe>
```

WebGL 2와 WebAssembly를 지원하는 브라우저가 필요하다. 게임 화면을 클릭하거나 터치하면 키보드 입력과 오디오가 활성화된다. 터치 기기는 가로 모드에서 화면 버튼을 사용한다. 점수와 설정은 브라우저에 저장되며, 외부 사이트의 iframe에서는 브라우저의 저장소 정책에 따라 별도로 저장되거나 제한될 수 있다.

## 개발과 실행

[Godot 4.7.2 stable](https://godotengine.org/download/archive/4.7.2-stable/) 일반판으로 저장소 루트의 `project.godot`을 열고 **F5**를 누른다. GDScript와 GL Compatibility 렌더러를 사용한다. 아래 명령은 저장소 루트에서 실행하며 `godot`은 같은 버전의 실행 파일을 가리킨다.

```sh
godot --headless --import
godot --headless --script tests/run.gd
godot --path .
```

- `main.tscn`, `*.gd`, `*.gd.uid`에 시작 장면과 게임 코드가 있다.
- `assets/`에는 이미지, 글꼴, 음악, 효과음과 Godot 가져오기 설정이 있다. `.sound-source/`에는 효과음 제작 원본이 있다.
- `export_presets.cfg`에는 Web과 Windows Desktop 설정이 있다. `tools/`에는 웹 빌드와 미리보기 도구, `tests/`에는 테스트와 엔진 고지문 생성 스크립트가 있다.
- `.godot/`과 `build/`는 로컬 캐시와 산출물이다. Git에 추가하지 않는다.

## 웹 빌드와 미리보기

1. Godot의 **Editor → Manage Export Templates**에서 엔진과 같은 버전의 내보내기 템플릿을 설치한다.
2. Python 3.11 환경에서 다음 명령을 실행한다. 가상 환경을 쓴다면 먼저 활성화한다.

```sh
python -m pip install -r tools/requirements.txt
python tools/build_web.py
python tools/preview_web.py
```

Godot이 PATH에 없으면 `python tools/build_web.py --godot "C:/경로/Godot_v4.7.2-stable_win64_console.exe"`처럼 지정한다. 단일 스레드 웹 릴리스 템플릿만 따로 준비한 경우에는 `--template "경로/web_nothreads_release.zip"`을 추가한다.

빌드 도구는 임시 프로젝트에서만 음악 6곡을 웹용으로 변환한 뒤 Web 릴리스를 내보낸다. 필수 파일을 검사한 뒤 `build/web/`을 교체한다. 이 폴더의 `index.html`이 배포 진입점이다. 단일 스레드 설정으로 COOP·COEP 헤더 없이 실행하며 JS, WASM, PCK와 아이콘은 모두 페이지 기준 상대 경로로 읽는다. 스타일은 HTML에 포함되며 게임 이미지와 오디오는 PCK에 들어간다.

미리보기 서버를 켠 상태에서 [단독 페이지](http://127.0.0.1:8000/cybertris/)와 [iframe 미리보기](http://127.0.0.1:8000/)를 연다. 파일을 직접 더블클릭하면 브라우저에서 리소스를 읽을 수 없다. 서버는 Ctrl+C로 종료한다.

## GitHub Pages 자동 배포

1. 첫 배포 전에 [저장소의 Pages 설정](https://github.com/kveloper/cybertris/settings/pages)에서 **Settings → Pages → Build and deployment → Source → GitHub Actions**를 선택한다.
2. Actions가 비활성화된 경우 **Settings → Actions → General → Actions permissions**에서 이 저장소의 워크플로와 GitHub가 제공하는 `actions/*` 사용을 허용한다.
3. 소스와 [배포 워크플로](.github/workflows/deploy.yml)를 함께 커밋해 `main`에 push하면 자동으로 실행된다. 수동 배포는 **Actions → Deploy Cybertris to Pages → Run workflow**에서 **Branch**를 `main`으로 선택한 뒤 **Run workflow**를 누른다.

GitHub 호스팅 Ubuntu 러너가 Python, 오디오 라이브러리, Godot 4.7.2와 웹 템플릿을 설치한다. 게임 테스트와 웹 빌드 검사가 통과하면 `actions/upload-pages-artifact`가 `build/web/`만 업로드한다. 다음 작업이 `actions/deploy-pages`로 `github-pages` 환경에 배포한다. 실행 중인 배포는 중단하지 않으며 빌드 실패 시 기존 사이트가 유지된다.

저장소에 별도 PAT, 배포용 브랜치 또는 빌드 파일을 추가할 필요가 없다. **Actions**에서 실행 로그를 확인하고 성공 후 [배포 URL](https://kveloper.github.io/cybertris/)을 연다. [GitHub Pages 워크플로 공식 문서](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages)

## Controls

| Action | Default key |
| --- | --- |
| Move | Left / Right |
| Rotate clockwise | Up |
| Rotate counterclockwise | Z |
| Soft drop | Down |
| Hard drop | Space |
| Hold or swap | C |
| Pause or resume | Esc |

Use the mouse or the arrow keys and Enter in menus. Esc goes back. Under Settings, select Controls and press Enter to change a binding. Esc cancels capture. Display lets you toggle fullscreen and the landing outline, or adjust screen shake.

## Sound

Open Settings → Sound from the title or pause menu. Use Left and Right to adjust BGM volume and SFX volume independently in 5% steps. Set either to 0% to silence it. Changing SFX volume plays a sample. The BGM switch mutes only music. Both volumes are saved automatically.

Auto cycles through the five gameplay tracks. The title always plays Cosmic Journey. The sound effects for movement, rotation, hard drops, line clears and game over were created with Sound.

## Play

Press C, click the HOLD panel or tap the HOLD button to store the active piece. The first hold brings in NEXT. Later holds swap the stored piece and the active one without changing NEXT. The incoming piece starts at its initial position and orientation. HOLD unlocks after the current piece locks and the next one appears.

Complete horizontal lines before the stack reaches the top. The board is 10 cells wide and 20 cells high. One upcoming piece is shown. A rotation can shift the piece just inside a wall or lift it one cell for floor clearance. The stack can still block rotation.

After a normal or soft landing you can slide or rotate for 0.5 seconds through level 19. Each successful adjustment restarts the timer. The 15th adjustment locks the piece if supported. Falling below the previous lowest contact restores the adjustment allowance. Hard drop always locks immediately.

Cybertris keeps its original gravity curve and uses the [Tetris.com lock timing table](https://tetris.wiki/Tetris_%28tetris.com%29) at higher levels. The delay drops from 450 ms at level 20 to 200 ms at level 25, then to 150 ms at level 30 and beyond. Times round up to the next 60 Hz simulation step. The adjustment limit follows [Extended Placement, section 5.7](https://studylib.net/doc/28100586/2009-tetris-design-guideline).

Every ten lines increase the level. Hit, Dual, Triple and Cybertris award 40, 100, 300 and 1,200 base points respectively, multiplied by the resulting level plus one. Hard drops give two points per cell. A final uninterrupted soft drop gives one point per cell. Scores and preferences are saved under `user://cybertris.cfg`.

## Windows and previews

Install the matching Windows export templates and create the build directory. Run `godot --headless --export-release "Windows Desktop" build/Cybertris.exe` and `godot --headless --script tests/notices.gd`. Keep the engine notices with distributed copies. Open `build/Cybertris.exe` on 64-bit Windows.

Run `godot --audio-driver Dummy --script tests/preview.gd` to render example screens into `.godot/` without changing the player's save.
