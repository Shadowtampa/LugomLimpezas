#!/usr/bin/env bash
# Funções comuns do Comboio: leitura do .comboio.yml e relação branch <-> card.
# Uso: source "$(dirname "$0")/comboio.sh"
#   comboio_cfg CHAVE          valor da chave no .comboio.yml (vazio se não houver)
#   card_da_branch BRANCH      card da branch (github-projects: issue-12 -> 12; plane: limp-12 -> LIMP-12)
#   branch_do_card CARD        caminho inverso
COMBOIO_YML="${COMBOIO_YML:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)/.comboio.yml}"

comboio_cfg() {
  [ -f "$COMBOIO_YML" ] || { echo "::error::Falta $COMBOIO_YML." >&2; return 1; }
  sed -nE "s/^$1:[[:space:]]*([^#]*[^#[:space:]])?[[:space:]]*(#.*)?$/\1/p" "$COMBOIO_YML" | head -n1
}

comboio_kanban() {
  local k
  k=$(comboio_cfg kanban) || return 1
  case "$k" in
    plane | github-projects) echo "$k" ;;
    zenvia | aha | outro) echo "::error::O Comboio ainda não tem adaptador para o quadro '$k'." >&2; return 1 ;;
    *) echo "::error::kanban inválido no .comboio.yml: '$k'." >&2; return 1 ;;
  esac
}

card_da_branch() {
  local b="$1" id
  case "$(comboio_kanban)" in
    github-projects) [[ "$b" =~ ^issue-([0-9]+)$ ]] && echo "${BASH_REMATCH[1]}" ;;
    plane)
      id=$(comboio_cfg plane_projeto | tr '[:upper:]' '[:lower:]')
      [[ "$b" =~ ^${id}-([0-9]+)$ ]] && echo "${id^^}-${BASH_REMATCH[1]}"
      ;;
  esac
  return 0
}

branch_do_card() {
  case "$(comboio_kanban)" in
    github-projects) echo "issue-$1" ;;
    plane) echo "${1,,}" ;;
  esac
}
