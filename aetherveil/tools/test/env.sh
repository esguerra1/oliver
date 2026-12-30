# Lo cargan los demás guiones: carpeta de trabajo (fuera del repo), Godot y la raíz del juego.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
export ROOT VELO_TMP=${VELO_TMP:-${TMPDIR:-/tmp}/velo}
export GODOT=${GODOT:-$VELO_TMP/godot/godot}
mkdir -p "$VELO_TMP/shots" "$VELO_TMP/log"
cd "$ROOT" || exit 1
NOISE='^$|Godot Engine|leaked|_free_rids|still in use|ObjectDB|at: c|RID alloc'
