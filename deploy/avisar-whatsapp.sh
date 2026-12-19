#!/usr/bin/env bash
# Envia um aviso no WhatsApp pelo WAHA (https://waha.devlike.pro).
# Uso: avisar-whatsapp.sh [--dry-run] "texto"
# Variáveis: WAHA_URL, WAHA_API_KEY, WAHA_SESSION (padrão: default) e WAHA_TO: número com DDI
# ou o chatId pronto (ex.: 5511999999999@c.us), que alguns números brasileiros exigem.
# Antes de enviar, resolve o chatId real via check-exists: número brasileiro com 9 dígitos
# pode ser aceito pelo WAHA (201) e nunca entregar; o chatId retornado é o que entrega.
# Sai sempre com 0: o aviso nunca derruba quem chamou.
set -uo pipefail
give_up() { printf '::warning::Aviso no WhatsApp não enviado: %s\n' "$*"; exit 0; }
dry=0
if [ "${1:-}" = --dry-run ]; then dry=1; shift; fi
message="${1:-}"
[ -n "$message" ] || give_up "faltou o texto."
if [ "$dry" = 1 ]; then printf 'DRY-RUN, nada enviado:\n%s\n' "$message"; exit 0; fi
[ -n "${WAHA_URL:-}" ] && [ -n "${WAHA_API_KEY:-}" ] && [ -n "${WAHA_TO:-}" ] \
  || give_up "faltam WAHA_URL, WAHA_API_KEY ou WAHA_TO."
session="${WAHA_SESSION:-default}"
phone="${WAHA_TO%@*}"; phone="${phone//[^0-9]/}"
# Sem DDI (DDD + 8/9 dígitos): prepende o 55, senão o chatId não entrega.
if [[ "$phone" =~ ^[0-9]{10,11}$ ]]; then phone="55${phone}"; fi
echo "Número configurado: ${#phone} dígitos (com DDI)."
# BR com nono dígito (55 + DDD + 9 + 8 dígitos): a forma que entrega costuma ser sem o 9.
sem_nove=""
if [[ "$phone" =~ ^55[0-9]{2}9[0-9]{8}$ ]]; then sem_nove="${phone:0:4}${phone:5}"; fi
check_exists() {
  curl -sS --max-time 15 -H @<(printf 'X-Api-Key: %s' "$WAHA_API_KEY") \
      "${WAHA_URL%/}/api/${session}/contacts/check-exists?phone=$1" 2> /dev/null \
    | jq -r 'select(.numberExists == true) | .chatId // empty' 2> /dev/null
}
# Resolve o chatId que realmente entrega. Falha aqui não bloqueia o envio.
chat="$(check_exists "$phone")" || chat=""
if [ -z "$chat" ] && [ -n "$sem_nove" ]; then chat="$(check_exists "$sem_nove")" || chat=""; fi
if [ -n "$chat" ]; then
  [ "$chat" = "${phone}@c.us" ] || echo "chatId resolvido via check-exists difere do número configurado (nono dígito BR); usando o resolvido."
elif [ -n "$sem_nove" ]; then
  echo "::warning::check-exists não confirmou; removendo o nono dígito e tentando assim."
  chat="${sem_nove}@c.us"
else
  echo "::warning::check-exists não confirmou o número; tentando o chatId direto."
  chat="${phone}@c.us"
fi
body="$(jq -n --arg s "$session" --arg c "$chat" --arg t "$message" \
    '{session: $s, chatId: $c, text: $t}' \
  | curl -sS --max-time 15 -w '\n%{http_code}' \
    -H 'Content-Type: application/json' \
    -H @<(printf 'X-Api-Key: %s' "$WAHA_API_KEY") \
    --data-binary @- "${WAHA_URL%/}/api/sendText" 2> /dev/null)" \
  || give_up "a chamada falhou (o WAHA está acessível deste runner?)."
code="${body##*$'\n'}"
[[ "$code" == 2?? ]] || give_up "o WAHA respondeu HTTP $code."
ack="$(printf '%s' "${body%$'\n'*}" | jq -r '.ack // .status // empty' 2> /dev/null)"
echo "Aviso aceito pelo WAHA (ack inicial: ${ack:-desconhecido})."
