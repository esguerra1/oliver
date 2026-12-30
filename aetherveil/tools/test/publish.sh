#!/bin/bash
# Publica lo que ya está en un commit: sube la rama, avanza main sin reescribir nada y espera a que la web sirva estos mismos archivos.
. "$(dirname "$0")/env.sh"; cd "$ROOT/.." || exit 1
[ -z "$(git status --porcelain)" ] || { echo "Hay cambios sin commit"; exit 1; }
git push -q -u origin "$(git branch --show-current)" && git fetch -q origin main && git merge-base --is-ancestor origin/main HEAD && git push -q origin HEAD:main || { echo "No se pudo avanzar main"; exit 1; }
for i in $(seq 1 14); do
	ok=1; for f in index.html index.pck index.js index.wasm index.service.worker.js; do curl -s "https://esguerra1.github.io/oliver/velo/$f?x=$RANDOM" | cmp -s - "velo/$f" || ok=0; done
	[ $ok = 1 ] && { echo "publicado: $(git log --oneline -1)"; exit 0; }; sleep 6
done
echo "main está al día, pero la web aún sirve la versión anterior"; exit 1
