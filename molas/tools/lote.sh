#!/bin/bash
# Constrói vários modelos pela skill (make_model.py) e mostra validação + se houve decimação.
cd "$(dirname "$0")/.." && source tools/env.sh
for n in "$@"; do
  linha=$(python3 $SK/scripts/make_model.py $n 2>&1 | grep -E "^\[(OK|AVISO|FALHOU)|ERRO|Error|Traceback|line [0-9]+" | head -4 | tr '\n' ' ')
  dec=$(python3 -c "import json;d=json.load(open('assets_build/models/raw/$n.kit.json'));print('DECIMOU '+str(d['tris_antes']) if d['decimou'] else 'ok', d['faces_desviradas'])" 2>/dev/null)
  echo "$n | $dec | $linha"
done
