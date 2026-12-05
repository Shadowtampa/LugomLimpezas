#!/usr/bin/env bash
# Confere que ALPHA_URL/version.json serve a versão e o commit deste checkout.
# Com REPO definido, um commit mais novo que contém este também conta como publicado.
# Uso: conferir-versao.sh <url> <commit>     TRIES / WAIT ajustam as tentativas.
set -euo pipefail
url="${1:-}" commit="${2:-}"
[ -n "$url" ] || { echo "::error::Falta a variável ALPHA_URL no repositório."; exit 1; }
expected=$(jq -r .version package.json)
for _ in $(seq 1 "${TRIES:-12}"); do
  body=$(curl -fsS --max-time 15 -H 'Cache-Control: no-cache' "${url%/}/version.json?t=$(date +%s)" 2>/dev/null) || body=""
  served=$(jq -r '.version // empty' <<<"$body" 2>/dev/null) || served=""
  served_commit=$(jq -r '.commit // empty' <<<"$body" 2>/dev/null) || served_commit=""
  if [ "$served" = "$expected" ] && { [ -z "$served_commit" ] || [ "$served_commit" = "$commit" ]; }; then
    [ -n "$served_commit" ] || echo "::warning::version.json sem commit: conferi só a versão."
    echo "No ar: versão $served."
    exit 0
  fi
  if [ -n "${REPO:-}" ] && [ -n "$served_commit" ] && [ "$served_commit" != "$commit" ]; then
    relation=$(gh api "repos/$REPO/compare/$commit...$served_commit" -q .status 2>/dev/null) || relation=""
    if [ "$relation" = ahead ]; then
      echo "No ar: um commit mais novo, que contém este (versão $served)."
      exit 0
    fi
  fi
  sleep "${WAIT:-10}"
done
echo "::error::O site não serve a versão $expected do commit $commit (veio: '${served:-nada}')."
exit 1
