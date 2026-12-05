#!/usr/bin/env bash
# Uso: avisar-whatsapp.sh [--dry-run] "texto"
# Variáveis: ZENVIA_API_TOKEN, ZENVIA_FROM, ZENVIA_TO
# Sai sempre com 0: o aviso nunca derruba quem chamou.
set -uo pipefail
give_up() { printf '::warning::Aviso no WhatsApp não enviado: %s\n' "$*"; exit 0; }
dry=0
if [ "${1:-}" = --dry-run ]; then dry=1; shift; fi
message="${1:-}"
[ -n "$message" ] || give_up "faltou o texto."
if [ "$dry" = 1 ]; then printf 'DRY-RUN, nada enviado:\n%s\n' "$message"; exit 0; fi
[ -n "${ZENVIA_API_TOKEN:-}" ] && [ -n "${ZENVIA_FROM:-}" ] && [ -n "${ZENVIA_TO:-}" ] \
  || give_up "faltam secrets."
to="${ZENVIA_TO//[^0-9]/}"
code="$(jq -n --arg from "$ZENVIA_FROM" --arg to "$to" --arg text "$message" \
    '{from: $from, to: $to, contents: [{type: "text", text: $text}]}' \
  | curl -sS --max-time 15 -o /dev/null -w '%{http_code}' \
    -H 'Content-Type: application/json' \
    -H @<(printf 'X-API-TOKEN: %s\n' "$ZENVIA_API_TOKEN") \
    --data-binary @- https://api.zenvia.com/v2/channels/whatsapp/messages 2> /dev/null)" \
  || give_up "a chamada falhou."
[[ "$code" == 2?? ]] || give_up "o provedor respondeu HTTP $code."
echo "Aviso aceito pelo provedor."
