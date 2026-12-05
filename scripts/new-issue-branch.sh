#!/usr/bin/env bash
# Cria a branch issue-NN ligada à issue (seção "Development") e faz checkout dela.
# Uso: new-issue-branch.sh NN [base]     base: alpha (padrão) ou issue-MM
set -euo pipefail
die() { echo "Erro: $*" >&2; exit 1; }
n="${1:-}" base="${2:-alpha}"
[[ "$n" =~ ^[1-9][0-9]*$ ]] || die "uso: $0 NN [alpha|issue-MM]"
[[ "$base" == alpha || "$base" =~ ^issue-[1-9][0-9]*$ ]] || die "a base deve ser alpha ou issue-MM."
branch="issue-$n"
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
