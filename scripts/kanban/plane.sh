#!/usr/bin/env bash
# Backend Plane do kanban-mover.sh: chame pelo kanban-mover.sh.
# Precisa de PLANE_API_KEY e de alcançar plane_url (se o Plane só existe na rede de casa ou
# na tailnet, rode no runner self-hosted: variável KANBAN_RUNNER do repositório).
# <card> é o identificador do Plane: LIMP-12.
set -euo pipefail
# shellcheck source=scripts/comboio.sh
source "$(dirname "$0")/../comboio.sh"
URL="$(comboio_cfg plane_url)"
WS="$(comboio_cfg plane_workspace)"
PROJ="$(comboio_cfg plane_projeto)"
[ -n "${PLANE_API_KEY:-}" ] || { echo "::error::Falta PLANE_API_KEY (secret do repositório)." >&2; exit 1; }
API="${URL%/}/api/v1/workspaces/$WS"

plane() {  # plane MÉTODO CAMINHO [JSON]
  local args=(-sS --fail-with-body -m 20 -X "$1" -H "X-API-Key: $PLANE_API_KEY" -H "Content-Type: application/json")
  [ $# -lt 3 ] || args+=(-d "$3")
  curl "${args[@]}" "$API$2"
}

card() {  # JSON do card, ou vazio se não existir
  local c="${1^^}"
  [[ "$c" =~ ^${PROJ^^}-[0-9]+$ ]] || { echo "Card inválido: $1 (esperado ${PROJ^^}-NN)" >&2; exit 2; }
  plane GET "/work-items/$c/?expand=state" 2>/dev/null || true
}

dry=0 op=mover
if [ "${1:-}" = --dry-run ]; then dry=1; shift; fi
case "${1:-}" in --status | --titulo | --link | --comentar | --fechar) op="${1#--}"; shift ;; esac
[ $# -ge 1 ] || { echo "Uso: kanban-mover.sh [--dry-run] <card> <coluna> [\"Colunas|permitidas\"]" >&2; exit 2; }
c="${1^^}"
data=$(card "$c")
if [ -z "$data" ] || [ "$(jq -r '.id // empty' <<<"$data")" = "" ]; then
  if [ "$op" = status ]; then echo "fora do quadro"; else echo "::warning::Card $c não existe no Plane."; fi
  exit 0
fi
pid=$(jq -r .project <<<"$data")
iid=$(jq -r .id <<<"$data")
current=$(jq -r 'if (.state|type) == "object" then .state.name else "" end' <<<"$data")

case "$op" in
  status) echo "${current:-sem status}"; exit 0 ;;
  titulo) printf '%s\n%s\n' "$(jq -r .name <<<"$data")" "${URL%/}/$WS/browse/$c/"; exit 0 ;;
  fechar) exit 0 ;;  # Finalizado é do grupo "completed": o card já está fechado
  link)
    [ $# -ge 3 ] || { echo "Uso: --link <card> <url> <título>" >&2; exit 2; }
    if plane GET "/projects/$pid/work-items/$iid/links/" | jq -e --arg u "$2" '(.results // .)[] | select(.url == $u)' >/dev/null; then
      exit 0
    fi
    plane POST "/projects/$pid/work-items/$iid/links/" "$(jq -nc --arg u "$2" --arg t "$3" '{url: $u, title: $t}')" >/dev/null
    echo "Card $c: link $2."
    exit 0 ;;
  comentar)
    [ $# -ge 2 ] || { echo "Uso: --comentar <card> <texto>" >&2; exit 2; }
    html=$(jq -rn --arg t "$2" '$t | @html | gsub("\n"; "<br>")')
    plane POST "/projects/$pid/work-items/$iid/comments/" "$(jq -nc --arg h "<p>$html</p>" '{comment_html: $h}')" >/dev/null
    exit 0 ;;
esac

[ $# -ge 2 ] || { echo "Uso: kanban-mover.sh [--dry-run] <card> <coluna> [\"Colunas|permitidas\"]" >&2; exit 2; }
target="$2" allowed="${3:-}"
if [ -n "$allowed" ] && [ -n "$current" ] && [[ "|$allowed|" != *"|$current|"* ]]; then
  echo "Card $c está em $current: não movo para $target."
  exit 0
fi
state=$(plane GET "/projects/$pid/states/" | jq -r --arg t "$target" '(.results // .)[] | select(.name == $t) | .id')
[ -n "$state" ] || { echo "Coluna inexistente: $target" >&2; exit 2; }
if [ "$dry" = 1 ]; then echo "DRY-RUN: card $c iria de ${current:-sem status} para $target."; exit 0; fi
plane PATCH "/projects/$pid/work-items/$iid/" "$(jq -nc --arg s "$state" '{state: $s}')" >/dev/null
echo "Card $c: ${current:-sem status} → $target."
