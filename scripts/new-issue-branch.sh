#!/usr/bin/env bash
# Cria a branch do card e faz checkout dela.
# github-projects: branch issue-NN ligada à issue (seção "Development").
# plane: branch limp-NN (identificador do card em minúsculas), publicada no remoto.
# Uso: new-issue-branch.sh CARD [base]     CARD: NN ou LIMP-NN; base: alpha (padrão) ou outra branch de card
set -euo pipefail
dir="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=scripts/comboio.sh
source "$dir/comboio.sh"
die() { echo "Erro: $*" >&2; exit 1; }
n="${1:-}" base="${2:-alpha}"
[ -n "$n" ] || die "uso: $0 CARD [alpha|branch-de-card]"
kanban=$(comboio_kanban) || exit 1
branch=$(branch_do_card "$n")
[ -n "$(card_da_branch "$branch")" ] || die "card inválido: $n."
[[ "$base" == alpha || -n "$(card_da_branch "$base")" ]] || die "a base deve ser alpha ou a branch de outro card."
[ "$base" != "$branch" ] || die "a base não pode ser a própria branch."
[ -z "$(git status --porcelain)" ] || die "há alterações pendentes."
git fetch --quiet --prune origin
local_only=$(git log --oneline HEAD --not --remotes=origin)
[ -z "$local_only" ] || die "há commits locais não publicados."
if git show-ref --verify --quiet "refs/heads/$branch" \
  || git show-ref --verify --quiet "refs/remotes/origin/$branch"; then
  die "a branch $branch já existe."
fi
oid=$(git rev-parse --verify --quiet "refs/remotes/origin/$base") || die "base $base não existe no remoto."
if [ "$kanban" = plane ]; then
  coluna=$("$dir/kanban-mover.sh" --status "$n")
  case "$coluna" in
    "fora do quadro") die "card $n não existe no Plane." ;;
    Finalizado | Descartado) die "o card $n está em $coluna." ;;
  esac
  git switch --quiet --create "$branch" "$oid"
  git push --quiet -u origin "$branch"
  echo "Branch $branch criada a partir de $base para o card ${n^^}."
  exit 0
fi
issue=$(gh issue view "$n" --json id,state) || die "issue #$n não encontrada."
[ "$(jq -r .state <<<"$issue")" = OPEN ] || die "a issue #$n está fechada."
repo_id=$(gh repo view --json id -q .id)
# shellcheck disable=SC2016
gh api graphql \
  -f query='mutation($issue: ID!, $repo: ID!, $oid: GitObjectID!, $name: String!) {
    createLinkedBranch(input: {issueId: $issue, repositoryId: $repo, oid: $oid, name: $name}) {
      linkedBranch { id }
    }
  }' \
  -f issue="$(jq -r .id <<<"$issue")" -f repo="$repo_id" -f oid="$oid" -f name="$branch" \
  --jq '.data.createLinkedBranch.linkedBranch.id // empty' | grep . >/dev/null \
  || die "o GitHub não criou a branch."
git fetch --quiet origin "$branch"
git switch --quiet --create "$branch" --track "origin/$branch"
echo "Branch $branch criada a partir de $base e ligada à issue #$n."
