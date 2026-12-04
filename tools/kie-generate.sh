#!/bin/zsh
# One image sheet with kie.ai (GPT Image 2, text to image), same API as fisherman.rs/tools/kie-gpt.mjs.
# Usage: tools/kie-generate.sh <prompt-file> <out.png> [aspect: 3:2 | 1:1 | 2:3] [resolution: 1K | 2K | 4K]
# Cost (Kie, Nov 2026): 1K 6 credits (~$0.03), 2K 10, 4K 16. Key: KIE_API_KEY in SwapApp/.env, never printed.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ -f .env ]] && source .env
: "${KIE_API_KEY:?Put KIE_API_KEY=... in SwapApp/.env}"

PROMPT_FILE="$1"; OUT="$2"; ASPECT="${3:-3:2}"; RES="${4:-2K}"
BODY=$(python3 -I -c 'import json,sys; print(json.dumps({"model":"gpt-image-2-text-to-image","input":{"prompt":open(sys.argv[1]).read().strip(),"aspect_ratio":sys.argv[2],"resolution":sys.argv[3]}}))' "$PROMPT_FILE" "$ASPECT" "$RES")

RESP=$(curl -sS -X POST https://api.kie.ai/api/v1/jobs/createTask \
  -H "Authorization: Bearer $KIE_API_KEY" -H "Content-Type: application/json" -d "$BODY")
TASK=$(python3 -I -c 'import json,sys; d=json.loads(sys.argv[1]); print(d["data"]["taskId"])' "$RESP" 2>/dev/null) || { echo "create failed: $RESP"; exit 1; }
echo "task $TASK"

for i in {1..120}; do
  sleep 5
  INFO=$(curl -sS "https://api.kie.ai/api/v1/jobs/recordInfo?taskId=$TASK" -H "Authorization: Bearer $KIE_API_KEY")
  RES_LINE=$(python3 -I -c '
import json,sys
d=json.loads(sys.argv[1]).get("data") or {}
s=d.get("state")
if s=="success": print("OK", json.loads(d["resultJson"])["resultUrls"][0], d.get("creditsConsumed",""))
elif s=="fail": print("FAIL", d.get("failCode",""), d.get("failMsg",""))
' "$INFO")
  case "$RES_LINE" in
    OK*)
      URL=$(echo "$RES_LINE" | awk '{print $2}'); CRED=$(echo "$RES_LINE" | awk '{print $3}')
      mkdir -p "$(dirname "$OUT")"
      curl -sS -L "$URL" -o "$OUT"
      echo "saved $OUT (credits: ${CRED:-?})"; exit 0 ;;
    FAIL*) echo "$RES_LINE"; exit 1 ;;
  esac
done
echo "timed out"; exit 1
