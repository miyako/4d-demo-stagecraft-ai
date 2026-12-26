# Shared by the scripts. Set FOURD to use another copy of 4D.
FOURD="${FOURD:-/Applications/4D 21.3 LTS (100719)/4D.app/Contents/MacOS/4D}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
PROJECT="$ROOT/Project/Stagecraft.4DProject"
