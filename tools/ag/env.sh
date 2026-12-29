# 공통 환경. Xcode 약관과 무관하게 명령줄 도구의 git을 쓴다.
[ -d /Library/Developer/CommandLineTools ] && export DEVELOPER_DIR="${DEVELOPER_DIR:-/Library/Developer/CommandLineTools}"
export PATH="$HOME/.local/bin:$HOME/local_bin:$PATH"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
[ -x "$GODOT" ] || GODOT="$HOME/.local/bin/godot"  # 웹 클라우드(리눅스)
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
