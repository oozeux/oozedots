#!/usr/bin/env bash
set -u
export PATH="$PATH:$HOME/.nix-profile/bin:/etc/profiles/per-user/$(id -un)/bin:/run/current-system/sw/bin:$HOME/.local/bin:$HOME/.npm-global/bin"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE="${1:-}"

fail() { jq -cn --arg e "$1" '{ok:false,error:$e}'; exit 0; }
done_ok() { jq -cn --arg t "$1" '{ok:true,text:$t}'; exit 0; }

if [ "$MODE" = detect ]; then
  for c in claude gemini codex ollama; do
    command -v "$c" >/dev/null 2>&1 && echo "$c"
  done
  exit 0
fi

[ "$MODE" = ask ] || exit 2
command -v jq >/dev/null 2>&1 || fail "Falta jq"

AGENT="${2:-}"
MODEL="${3:-}"
PAYLOAD="${OOZE_AGENT_PAYLOAD:-}"
unset OOZE_AGENT_PAYLOAD
printf %s "$PAYLOAD" | jq -e '.messages | length > 0' >/dev/null 2>&1 || fail "Mensaje vacío"
printf %s "$MODEL" | grep -Eq '^[A-Za-z0-9._:/-]{1,100}$' || [ -z "$MODEL" ] || fail "Modelo inválido"

IMGDIR="${XDG_RUNTIME_DIR:-/tmp}/oozeshell-agent"
WORK=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/oozeshell-agent-work.XXXXXX") || fail "No se pudo crear carpeta temporal"
trap 'rm -rf "$WORK"' EXIT
PAYLOAD_FILE="$WORK/payload.json"
printf %s "$PAYLOAD" > "$PAYLOAD_FILE"
IMG_PATHS=()

valid_img() {
  local real base
  real=$(realpath -e -- "$1" 2>/dev/null) || return 1
  base=$(realpath -e -- "$IMGDIR" 2>/dev/null) || return 1
  case "$real" in
    "$base"/*.png|"$base"/*.jpg) return 0 ;;
    *) return 1 ;;
  esac
}

collect_images() {
  local n i p
  n=$(jq '.messages | length' "$PAYLOAD_FILE")
  for ((i = 0; i < n; i++)); do
    while IFS= read -r p; do
      [ -n "$p" ] && valid_img "$p" && IMG_PATHS+=("$p")
    done < <(jq -r --argjson i "$i" '.messages[$i].images // [] | .[]' "$PAYLOAD_FILE")
  done
}

shrink_image() {
  local src="$1" out="$2"
  if command -v ffmpeg >/dev/null 2>&1 && ffmpeg -y -loglevel error -i "$src" -vf "scale='min(1568,iw)':-2" -frames:v 1 -q:v 4 "$out.jpg" 2>/dev/null; then
    echo "$out.jpg image/jpeg"
  else
    cp -- "$src" "$out.${src##*.}"
    case "$src" in
      *.jpg) echo "$out.jpg image/jpeg" ;;
      *)     echo "$out.png image/png" ;;
    esac
  fi
}

embed_images() {
  local n i k=0 p file mime
  n=$(jq '.messages | length' "$PAYLOAD_FILE")
  for ((i = 0; i < n; i++)); do
    while IFS= read -r p; do
      [ -n "$p" ] && valid_img "$p" || continue
      k=$((k + 1))
      read -r file mime < <(shrink_image "$p" "$WORK/img$k")
      base64 -w0 "$file" > "$WORK/img$k.b64"
      jq --argjson i "$i" --arg m "$mime" --rawfile d "$WORK/img$k.b64" \
        '.messages[$i].imgs += [{mime:$m,data:$d}]' "$PAYLOAD_FILE" > "$WORK/next.json" \
        && mv -f "$WORK/next.json" "$PAYLOAD_FILE"
    done < <(jq -r --argjson i "$i" '.messages[$i].images // [] | .[]' "$PAYLOAD_FILE")
  done
}

PROMPT=$(jq -r '
  if (.messages | length) == 1 then
    (if (.system // "") != "" then .system + "\n\n" else "" end) + .messages[0].content
  else
    [(if (.system // "") != "" then .system else empty end),
     (.messages[] | (if .role == "assistant" then "Asistente: " else "Usuario: " end) + .content)] | join("\n\n")
  end' "$PAYLOAD_FILE")

need_key() {
  command -v curl >/dev/null 2>&1 || fail "Falta curl"
  KEY=$(bash "$HERE/agent-secrets.sh" get "$1") || fail "No hay API key guardada para este agente"
}

post() {
  local url="$1" hdr="$2"
  shift 2
  printf %s "$BODY" | curl -sS -m 120 --config <(printf 'header = "%s: %s"\n' "$hdr" "$KEY") \
    -H 'content-type: application/json' "$@" --data-binary @- "$url" 2>&1
}

finish() {
  local resp="$1" textq="$2" errq="$3"
  printf %s "$resp" | jq -e . >/dev/null 2>&1 || fail "Respuesta inválida: ${resp:0:200}"
  local err text
  err=$(printf %s "$resp" | jq -r "$errq // empty")
  if [ -n "$err" ]; then
    local nimg
    nimg=$(jq '[.messages[].imgs // [] | length] | add // 0' "$PAYLOAD_FILE" 2>/dev/null || echo 0)
    if [ "${nimg:-0}" -gt 0 ] && printf %s "$err" | grep -Eiq 'must be a string|image|vision|multimodal|modalit'; then
      fail "Este modelo no admite imágenes. Elige uno con visión en Ajustes avanzados → Agentes de IA → Modelo. ($err)"
    fi
    fail "$err"
  fi
  text=$(printf %s "$resp" | jq -r "$textq // empty")
  [ -n "$text" ] || fail "Respuesta vacía"
  done_ok "$text"
}

run_cli() {
  local bin="$1"
  command -v "$bin" >/dev/null 2>&1 || fail "No está instalado: $bin"
  local out rc p
  collect_images
  local cli_prompt="$PROMPT" codex_imgs=()
  if [ "${#IMG_PATHS[@]}" -gt 0 ]; then
    case "$bin" in
      claude) cli_prompt+=$'\n\nImágenes adjuntas (ábrelas con la herramienta Read):'
              for p in "${IMG_PATHS[@]}"; do cli_prompt+=$'\n'"$p"; done ;;
      gemini) cli_prompt+=$'\n\nImágenes adjuntas:'
              for p in "${IMG_PATHS[@]}"; do cli_prompt+=$'\n'"@$p"; done ;;
      codex)  for p in "${IMG_PATHS[@]}"; do codex_imgs+=(-i "$p"); done ;;
    esac
  fi
  case "$bin" in
    claude) out=$(printf %s "$cli_prompt" | timeout 180 claude -p --allowedTools Read --add-dir "$IMGDIR" 2>&1); rc=$? ;;
    gemini) out=$(timeout 180 gemini --include-directories "$IMGDIR" -p "$cli_prompt" 2>/dev/null); rc=$? ;;
    codex)  out=$(timeout 180 codex exec --skip-git-repo-check "${codex_imgs[@]+"${codex_imgs[@]}"}" -- "$cli_prompt" 2>/dev/null); rc=$? ;;
  esac
  [ "$rc" -eq 124 ] && fail "Tiempo agotado"
  [ "$rc" -ne 0 ] && fail "${out:-El agente terminó con error. ¿Iniciaste sesión?}"
  [ -n "$out" ] || fail "Respuesta vacía"
  done_ok "$out"
}

case "$AGENT" in
  anthropic)
    need_key anthropic
    embed_images
    BODY=$(jq -c --arg m "$MODEL" '{model:$m,max_tokens:2048,messages:(.messages | map(if (.imgs // []) | length > 0 then {role,content:([.imgs[] | {type:"image",source:{type:"base64",media_type:.mime,data:.data}}] + [{type:"text",text:.content}])} else {role,content} end))} + (if (.system // "") != "" then {system:.system} else {} end)' "$PAYLOAD_FILE")
    RESP=$(post https://api.anthropic.com/v1/messages x-api-key -H 'anthropic-version: 2023-06-01')
    finish "$RESP" '[.content[]? | select(.type == "text") | .text] | join("")' '.error.message'
    ;;
  openai|openrouter|groq)
    need_key "$AGENT"
    embed_images
    BODY=$(jq -c --arg m "$MODEL" '{model:$m,messages:((if (.system // "") != "" then [{role:"system",content:.system}] else [] end) + (.messages | map(if (.imgs // []) | length > 0 then {role,content:([{type:"text",text:.content}] + [.imgs[] | {type:"image_url",image_url:{url:("data:" + .mime + ";base64," + .data)}}])} else {role,content} end)))}' "$PAYLOAD_FILE")
    case "$AGENT" in
      openrouter) URL=https://openrouter.ai/api/v1/chat/completions ;;
      groq)       URL=https://api.groq.com/openai/v1/chat/completions ;;
      *)          URL=https://api.openai.com/v1/chat/completions ;;
    esac
    KEYHDR="Bearer $KEY"
    KEY="$KEYHDR"
    RESP=$(post "$URL" Authorization)
    finish "$RESP" '.choices[0].message.content' '.error.message'
    ;;
  gemini)
    need_key gemini
    embed_images
    BODY=$(jq -c '{contents:[.messages[] | {role:(if .role == "assistant" then "model" else "user" end),parts:([.imgs[]? | {inline_data:{mime_type:.mime,data:.data}}] + [{text:.content}])}]} + (if (.system // "") != "" then {systemInstruction:{parts:[{text:.system}]}} else {} end)' "$PAYLOAD_FILE")
    RESP=$(post "https://generativelanguage.googleapis.com/v1beta/models/$MODEL:generateContent" x-goog-api-key)
    finish "$RESP" '[.candidates[0].content.parts[]?.text] | join("")' '.error.message'
    ;;
  ollama)
    command -v curl >/dev/null 2>&1 || fail "Falta curl"
    embed_images
    BODY=$(jq -c --arg m "$MODEL" '{model:$m,stream:false,messages:((if (.system // "") != "" then [{role:"system",content:.system}] else [] end) + (.messages | map({role,content} + (if (.imgs // []) | length > 0 then {images:[.imgs[].data]} else {} end))))}' "$PAYLOAD_FILE")
    RESP=$(printf %s "$BODY" | curl -sS -m 300 -H 'content-type: application/json' --data-binary @- http://127.0.0.1:11434/api/chat 2>&1) || fail "Ollama no responde en 127.0.0.1:11434"
    finish "$RESP" '.message.content' '.error'
    ;;
  claude-cli) run_cli claude ;;
  gemini-cli) run_cli gemini ;;
  codex-cli)  run_cli codex ;;
  *) fail "Agente desconocido" ;;
esac
