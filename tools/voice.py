"""Narration for every idea with ElevenLabs (direct API, like fisherman.rs / Fishing viceos).

python3 -I tools/voice.py            record ideas that have no audio yet
python3 -I tools/voice.py a1 d2      record only these again

Key: ELEVENLABS_API_KEY from ~/Desktop/Claude/projects/Fishing viceos/.env (read in place, never copied or printed).
Voice: an English premade voice (the .env voice is Serbian). Output per idea:
  App/Resources/audio/<id>.mp3   narration
  App/Resources/audio/<id>.json  {"duration": s, "words": [[word, start_s], ...]} for word-by-word captions
"""
import base64, json, os, sys, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENV = os.path.expanduser("~/Desktop/Claude/projects/Fishing viceos/.env")
KEY = next((l.split("=", 1)[1].strip().strip('"') for l in open(ENV) if l.startswith("ELEVENLABS_API_KEY=")), None)
if not KEY:
    sys.exit("ELEVENLABS_API_KEY missing")

VOICE = "JBFqnCBsd6RMkjVDRZzb"   # George: warm, calm British narrator (ElevenLabs premade)
MODEL = "eleven_multilingual_v2"
OUT = os.path.join(ROOT, "App", "Resources", "audio")
os.makedirs(OUT, exist_ok=True)

texts = json.load(open(os.path.join(ROOT, "App", "Resources", "ideas-text.json")))
only = sys.argv[1:]

def words_from_alignment(al):
    chars, starts = al["characters"], al["character_start_times_seconds"]
    ends = al["character_end_times_seconds"]
    words, cur, t0 = [], "", None
    for c, s in zip(chars, starts):
        if c.isspace():
            if cur:
                words.append([cur, round(t0, 3)])
            cur, t0 = "", None
        else:
            if not cur:
                t0 = s
            cur += c
    if cur:
        words.append([cur, round(t0, 3)])
    return words, round(ends[-1], 3) if ends else 0

total_chars = 0
for iid, t in texts.items():
    mp3 = os.path.join(OUT, iid + ".mp3")
    if only and iid not in only:
        continue
    if not only and os.path.exists(mp3):
        continue
    text = t["script"]
    body = json.dumps({"text": text, "model_id": MODEL, "language_code": "en",
                       "voice_settings": {"stability": 0.5, "similarity_boost": 0.8, "style": 0.15, "speed": 1.0}}).encode()
    req = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/text-to-speech/{VOICE}/with-timestamps?output_format=mp3_44100_128",
        data=body, method="POST",
        headers={"xi-api-key": KEY, "Content-Type": "application/json", "Accept": "application/json"})
    try:
        d = json.loads(urllib.request.urlopen(req, timeout=180).read())
    except urllib.error.HTTPError as e:
        sys.exit(f"{iid}: ElevenLabs {e.code}: {e.read()[:300]!r}")
    open(mp3, "wb").write(base64.b64decode(d["audio_base64"]))
    words, dur = words_from_alignment(d["alignment"])
    json.dump({"duration": dur, "words": words}, open(os.path.join(OUT, iid + ".json"), "w"))
    total_chars += len(text)
    print(f"{iid}: {dur:.1f}s, {len(words)} words", flush=True)

print(f"done, {total_chars} characters used")
