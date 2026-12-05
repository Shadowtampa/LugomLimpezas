#!/usr/bin/env bash
# Move o card de uma issue no quadro.
# Uso: kanban-mover.sh [--dry-run] <issue> <coluna destino> [colunas atuais permitidas, "A|B|C"]
# Com o terceiro argumento, o card só se move se estiver numa dessas colunas,
# para que automações nunca façam um card voltar. Status vazio sempre é permitido.
# Precisa de GH_TOKEN (ou gh logado) com o escopo "project".
set -euo pipefail
OWNER="${PROJECT_OWNER:-Shadowtampa}"
PROJECT="${PROJECT_NUMBER:-__PROJECT_NUMBER__}"
REPO="${REPO:-Shadowtampa/LugomLimpezas}"
dry=0
if [ "${1:-}" = --dry-run ]; then dry=1; shift; fi
[ $# -ge 2 ] || { echo "Uso: $0 [--dry-run] <issue> <coluna> [\"Colunas|permitidas\"]" >&2; exit 2; }
n="$1" target="$2" allowed="${3:-}"
[[ "$n" =~ ^[0-9]+$ ]] || { echo "Número de issue inválido: $n" >&2; exit 2; }
# "gh project" esconde falhas da API atrás de "unknown owner type"; por isso a consulta direta.
# shellcheck disable=SC2016
data=$(gh api graphql \
  -f query='query($owner: String!, $name: String!, $login: String!, $project: Int!, $n: Int!) {
    user(login: $login) {
      projectV2(number: $project) {
        id
        field(name: "Status") { ... on ProjectV2SingleSelectField { id options { id name } } }
      }
    }
    repository(owner: $owner, name: $name) {
      issue(number: $n) {
        projectItems(first: 20) {
          nodes {
            id
            project { id }
            fieldValueByName(name: "Status") { ... on ProjectV2ItemFieldSingleSelectValue { name } }
          }
        }
      }
    }
  }' \
  -f owner="${REPO%/*}" -f name="${REPO#*/}" -f login="$OWNER" \
  -F project="$PROJECT" -F n="$n")
project_id=$(jq -r '.data.user.projectV2.id // empty' <<<"$data")
[ -n "$project_id" ] || { echo "::error::Quadro $PROJECT de $OWNER não encontrado (o token tem o escopo project?)."; exit 1; }
item=$(jq -c --arg p "$project_id" \
  'first(.data.repository.issue.projectItems.nodes[] | select(.project.id == $p)) // empty' <<<"$data")
[ -n "$item" ] || { echo "::warning::Issue #$n fora do quadro."; exit 0; }
current=$(jq -r '.fieldValueByName.name // ""' <<<"$item")
if [ -n "$allowed" ] && [ -n "$current" ] && [[ "|$allowed|" != *"|$current|"* ]]; then
  echo "Issue #$n está em $current: não movo para $target."
  exit 0
fi
field_id=$(jq -r '.data.user.projectV2.field.id' <<<"$data")
option_id=$(jq -r --arg t "$target" \
  '.data.user.projectV2.field.options[] | select(.name == $t) | .id' <<<"$data")
[ -n "$option_id" ] || { echo "Coluna inexistente: $target" >&2; exit 2; }
if [ "$dry" = 1 ]; then echo "DRY-RUN: issue #$n iria de ${current:-sem status} para $target."; exit 0; fi
# shellcheck disable=SC2016
gh api graphql \
  -f query='mutation($project: ID!, $item: ID!, $field: ID!, $option: String!) {
    updateProjectV2ItemFieldValue(input: {projectId: $project, itemId: $item, fieldId: $field,
      value: {singleSelectOptionId: $option}}) { projectV2Item { id } }
  }' \
  -f project="$project_id" -f item="$(jq -r .id <<<"$item")" \
  -f field="$field_id" -f option="$option_id" >/dev/null
echo "Issue #$n: ${current:-sem status} → $target."
