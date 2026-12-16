#!/usr/bin/env python3
"""Builds the content packs and the asset manifest (PDF p25–26, CONTENT-01).

Inputs: tool/content_src/{fatha,fixture}.json (pack bodies without hashes).
Outputs:
  assets/content/asset_manifest.json      every bundled asset: assetId, type,
                                          locale, path, sha256, durationMs,
                                          approvalStatus (PDF p26)
  assets/content/<contentVersion>.json    each pack, with the sha256 of each
                                          listed asset, the manifest reference
                                          and the pack checksum
  lib/data/content_pack/pack_sources.dart the packs as Dart strings

The pack checksum is the sha256 of the canonical JSON (sorted keys, no
spaces, UTF-8, checksum field removed), the same rule as `canonicalJson`
in content_pack.dart. Run from the repo root: python3 tool/gen_content_packs.py
"""
import hashlib, json, math, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

# Bundled directories (pubspec.yaml flutter.assets), minus the content packs
# themselves and the developer spike.
BUNDLE = [
    "assets/packs/fatha_1_0_0/audio", "assets/packs/fatha_1_0_0/audio/extra",
    "assets/packs/fatha_1_0_0/art/thaloob", "assets/fonts", "assets/ui",
    "assets/ui/path_cards", "assets/ui/path_cards/home", "assets/games", "assets/games/join", "assets/games/trail",
    "assets/audio/ui", "assets/audio/ma_sfx", "assets/audio/paint_sfx",
    "assets/audio/join_sfx", "assets/audio/trail_sfx", "assets/audio/thaloub_sfx", "assets/AdventureScreen",
    "assets/GamePlay1", "assets/GamePlay2", "assets/GamePlay3", "assets/GamePlay4",
    "assets/GamePlay5", "assets/GamePlay6", "assets/GamePlay7",
]
SKIP_EXT = {".html", ".md"}

# Ownership: every audio file in the project belongs to the project owner
# (confirmed 2026-12-14), so audio is "owned" — not a licensing question.
# These recordings stay "pending_review" because an educational / listening
# decision is still open (docs/mvp_completion_checklist.md, H-1 … H-6).
OPEN_AUDIO_REVIEW = {
    "assets/GamePlay4/MaIntro08_SayIt.m4a",      # H-1: must not say «مَوْزَة»
    "assets/GamePlay4/MaFactory18_Goodbye.m4a",  # H-2: same check
    "assets/GamePlay5/Paint03_Explain.m4a",      # H-3: «نَرْسُمُ …» (D-VOCAB-06)
    "assets/GamePlay2/LetterSA.m4a",             # H-6: سَ sounds wrong in steps 7–8
}


def status(path):
    name = os.path.basename(path).lower()
    if "placeholder" in name:
        return "placeholder"
    if os.path.splitext(path)[1].lower() in AUDIO:
        return "pending_review" if path in OPEN_AUDIO_REVIEW else "owned"
    # Art and fonts: approval not yet recorded.
    return "pending_review"
AUDIO = {".m4a", ".mp3", ".wav", ".ogg"}
IMAGE = {".png", ".jpg", ".jpeg", ".webp", ".svg"}
PHONEMES = {"assets/GamePlay1/LetterRA.m4a", "assets/GamePlay2/LetterSA.m4a", "assets/GamePlay4/MaIntro04_Ma_1.m4a"}


def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def duration_ms(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                         capture_output=True, text=True, check=True).stdout.strip()
    return int(math.ceil(float(out) * 1000))


def markers(path):
    """Voice onset/offset (ms) at -35 dB, 50 ms min silence (PDF p27 timing
    markers). Onset = end of leading silence; offset = start of trailing
    silence."""
    out = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af", "silencedetect=noise=-35dB:d=0.05", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    starts = [float(x.split("silence_start: ")[1].split()[0]) for x in out.splitlines() if "silence_start: " in x]
    ends = [float(x.split("silence_end: ")[1].split()[0]) for x in out.splitlines() if "silence_end: " in x]
    total = duration_ms(path) / 1000
    onset = ends[0] if starts and starts[0] <= 0.001 and ends else 0.0
    offset = total
    if starts and (len(ends) < len(starts) or abs(ends[-1] - total) < 0.02) and starts[-1] > onset:
        offset = starts[-1]
    if offset - onset < 0.02:
        # No voiced span above the threshold (e.g. a short, quiet placeholder):
        # the whole file.
        onset, offset = 0.0, total
    return int(round(onset * 1000)), int(round(offset * 1000))


def kind(path):
    ext = os.path.splitext(path)[1].lower()
    name = os.path.basename(path).lower()
    if path in PHONEMES:
        return "phoneme"
    if ext in AUDIO:
        if "placeholder" in name:
            return "sfx"
        if "music" in name:
            return "music"
        if "_sfx" in path or name.startswith(("sfx", "footsteps")):
            return "sfx"
        return "voice"
    if ext in IMAGE:
        return "art"
    if ext in {".ttf", ".otf"}:
        return "font"
    if ext == ".txt":
        return "licence"
    if ext in {".riv", ".json"}:
        return "animation"
    return "other"


def manifest():
    rows = []
    for d in BUNDLE:
        for f in sorted(os.listdir(d)):
            p = f"{d}/{f}"
            if not os.path.isfile(p) or f.startswith(".") or os.path.splitext(f)[1].lower() in SKIP_EXT:
                continue
            k = kind(p)
            row = {
                "assetId": os.path.splitext(p[len("assets/"):])[0].replace("/", ".").replace(" ", "_"),
                "type": k,
                "locale": "ar" if k in ("voice", "phoneme") else "und",
                "path": p,
                "sha256": sha(p),
                "durationMs": duration_ms(p) if os.path.splitext(p)[1].lower() in AUDIO else None,
                # PDF p26. Audio is owner-owned; see status().
                "approvalStatus": status(p),
            }
            if k in ("voice", "phoneme") or "placeholder" in f.lower():
                row["voiceOnsetMs"], row["voiceOffsetMs"] = markers(p)
            rows.append(row)
    return {"format": 1, "assets": rows}


def canonical(v):
    return json.dumps(v, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def main():
    m = manifest()
    mpath = "assets/content/asset_manifest.json"
    with open(mpath, "w", encoding="utf-8") as f:
        f.write(json.dumps(m, ensure_ascii=False, indent=2) + "\n")
    msha = sha(mpath)
    known = {r["path"] for r in m["assets"]}
    sources = []
    for name in ("fatha", "fixture"):
        with open(f"tool/content_src/{name}.json", encoding="utf-8") as f:
            body = json.load(f)
        by_path = {r["path"]: r for r in m["assets"]}
        for l in body["letters"]:
            r = by_path[l["audio"]]
            l["onsetMs"], l["offsetMs"] = r["voiceOnsetMs"], r["voiceOffsetMs"]
            l["audioMs"] = r["durationMs"]  # measured, never hand-entered
        for a in body["assets"]:
            if a["path"] not in known:
                sys.exit(f"{name}: {a['path']} is not in the asset manifest")
            a["sha256"] = sha(a["path"])
        body["assetManifest"] = {"path": mpath, "sha256": msha}
        body["checksum"] = hashlib.sha256(canonical(body).encode("utf-8")).hexdigest()
        text = json.dumps(body, ensure_ascii=False, indent=2)
        out = f"assets/content/{body['contentVersion']}.json"
        with open(out, "w", encoding="utf-8") as f:
            f.write(text)
        sources.append((name, text, out))
        print(f"{out}: {body['checksum']}")
    with open("lib/data/content_pack/pack_sources.dart", "w", encoding="utf-8") as f:
        f.write("// Generated by tool/gen_content_packs.py from tool/content_src. Do not edit.\n")
        f.write("// The test requires these strings to match the files in assets/content.\n")
        for name, text, out in sources:
            f.write(f"\n/// {out}\nconst String {name}PackSource = r'''{text}''';\n")
    print(f"{mpath}: {len(m['assets'])} assets, sha256 {msha}")


main()
