#!/usr/bin/env bash
# Opera o card no quadro configurado no .comboio.yml (plane ou github-projects).
# Uso:
#   kanban-mover.sh [--dry-run] <card> <coluna destino> ["Colunas|permitidas"]
#   kanban-mover.sh --status <card>                 coluna atual
#   kanban-mover.sh --titulo <card>                 título e endereço, uma linha cada
#   kanban-mover.sh --link <card> <url> <título>    liga um endereço ao card (PR, deploy)
#   kanban-mover.sh --comentar <card> <texto>
#   kanban-mover.sh --fechar <card>                 github-projects fecha a issue; no Plane, Finalizado já fecha
# <card>: github-projects = número da issue (12); plane = identificador (LIMP-12).
# Com colunas permitidas, o card só se move se estiver numa delas: automação nunca regride card.
set -euo pipefail
dir="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=scripts/comboio.sh
source "$dir/comboio.sh"
kanban=$(comboio_kanban)
exec "$dir/kanban/$kanban.sh" "$@"
