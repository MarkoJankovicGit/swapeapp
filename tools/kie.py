"""Small kie.ai client (jobs API). Key comes from SwapApp/.env and is never printed.

python3 tools/kie.py raw <taskId>                 print the raw record for debugging
python3 tools/kie.py tts <text-file> <out.mp3> [voice_id]   ElevenLabs narration + <out>.json word timings
python3 tools/kie.py music <prompt-file> <out.mp3>          instrumental background loop (Suno)
"""
import json, os, sys, time, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY = None
for line in open(os.path.join(ROOT, ".env")):
    if line.startswith("KIE_API_KEY="):
        KEY = line.split("=", 1)[1].strip().strip('"')
if not KEY:
    sys.exit("KIE_API_KEY missing in SwapApp/.env")

def call(path, body=None):
    req = urllib.request.Request("https://api.kie.ai" + path,
                                 data=json.dumps(body).encode() if body is not None else None,
                                 method="POST" if body is not None else "GET",
                                 headers={"Authorization": "Bearer " + KEY, "Content-Type": "application/json"})
    try:
        raw = urllib.request.urlopen(req, timeout=60).read().decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
    try:
        return json.loads(raw, strict=False)
    except json.JSONDecodeError:
        return {"raw": raw}

def create(model, inp):
    r = call("/api/v1/jobs/createTask", {"model": model, "input": inp})
    if r.get("code") != 200:
        sys.exit(f"create failed: {r}")
    return r["data"]["taskId"]

def wait(task, every=5, tries=120):
    for _ in range(tries):
        time.sleep(every)
        r = call("/api/v1/jobs/recordInfo?taskId=" + task)
        d = r.get("data") or {}
        if d.get("state") in ("success", "fail"):
            return d
    sys.exit("timed out")

def download(url, out):
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with urllib.request.urlopen(url, timeout=120) as f, open(out, "wb") as o:
        o.write(f.read())

if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "raw":
        print(json.dumps(call("/api/v1/jobs/recordInfo?taskId=" + sys.argv[2]), indent=1)[:4000])
    elif cmd == "tts":
        text = open(sys.argv[2]).read().strip()
        out = sys.argv[3]
        voice = sys.argv[4] if len(sys.argv) > 4 else "JBFqnCBsd6RMkjVDRZzb"
        t = create("elevenlabs/text-to-speech-multilingual-v2",
                   {"text": text, "voice": voice, "timestamps": True, "stability": 0.5, "similarity_boost": 0.75, "style": 0.2, "speed": 1.0})
        d = wait(t, every=4)
        if d.get("state") != "success":
            sys.exit(f"tts failed: {d.get('failMsg')}")
        res = json.loads(d["resultJson"], strict=False)
        download(res["resultUrls"][0], out)
        meta = {k: v for k, v in res.items() if k != "resultUrls"}
        json.dump(meta, open(out.rsplit(".", 1)[0] + ".json", "w"))
        print(f"saved {out} credits={d.get('creditsConsumed')} keys={list(meta.keys())}")
    else:
        sys.exit(__doc__)
