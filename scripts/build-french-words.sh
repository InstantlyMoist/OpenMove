#!/bin/sh
# Builds the French word lists used by the word games (Five Letters, Ghost, Word Hive, Tessera, Word Grid, Word Ladder,
# Word Chain, Typing Trainer). Run from the repo root:   sh scripts/build-french-words.sh
#
# Sources (both MIT licence, see docs/CREDITS.md):
#   - words/an-array-of-french-words: every inflected French word (plurals, feminine forms, conjugations).
#   - hermitdave/FrequencyWords (2018, fr_50k): how often words occur in film subtitles, used to pick everyday words.
#   - Taknok/French-Wordlist: ordinary French dictionary words, used to keep English and slang out of the answers.
#
# Output:
#   rmshell/qml/words/fr.txt         all valid words, no accents (é -> e, ç -> c, œ -> oe), 2 to 12 letters, one per line
#   rmshell/qml/words/fr-common.txt  everyday words, 3 to 8 letters, most common first (Typing Trainer, Word Chain hints)
#   rmshell/qml/FiveLettersFr.js     the answers of Five Letters: everyday 5-letter words
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d "${TMPDIR:-/tmp}/frwords.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
curl -sSL --max-time 120 -o "$WORK/words.json" https://raw.githubusercontent.com/words/an-array-of-french-words/master/index.json
curl -sSL --max-time 120 -o "$WORK/freq.txt" https://raw.githubusercontent.com/hermitdave/FrequencyWords/master/content/2018/fr/fr_50k.txt
curl -sSL --max-time 120 -o "$WORK/lemmas.txt" https://raw.githubusercontent.com/Taknok/French-Wordlist/master/francais.txt

python3 -I - "$WORK" "$ROOT/rmshell/qml" <<'PY'
import json, re, sys, unicodedata

work, qml = sys.argv[1], sys.argv[2]
MAXLEN = 12

def plain(w):
    w = w.lower().replace("œ", "oe").replace("æ", "ae")
    w = unicodedata.normalize("NFD", w)
    return "".join(c for c in w if unicodedata.category(c) != "Mn")

valid = set()
for w in json.load(open(work + "/words.json", encoding="utf-8")):
    p = plain(w)
    if re.fullmatch(r"[a-z]{2,%d}" % MAXLEN, p):
        valid.add(p)

# Rude words stay out of the everyday lists (they remain valid in the game dictionary).
BLOCK = set("""merde putain pute salope salaud connard connasse con cons conne bite couille couilles cul enculer encule
nique niquer pd pede pedes foutre bordel chier chiotte baiser baise sexe sexy porno nazi viol violer""".split())

# Everyday words in order of frequency (subtitles): keep what is a valid word, once.
common, seen = [], set()
for line in open(work + "/freq.txt", encoding="utf-8"):
    parts = line.split()
    if len(parts) != 2:
        continue
    raw = parts[0]
    if not re.fullmatch(r"[a-zà-öø-ÿœæ]+", raw):
        continue
    p = plain(raw)
    if p in seen or p not in valid or p in BLOCK:
        continue
    seen.add(p)
    common.append(p)

with open(qml + "/words/fr.txt", "w", encoding="utf-8") as f:
    f.write("\n".join(sorted(valid)) + "\n")

pool = [w for w in common if 3 <= len(w) <= 8][:12000]
with open(qml + "/words/fr-common.txt", "w", encoding="utf-8") as f:
    f.write("\n".join(pool) + "\n")

# Five Letters answers: everyday 5-letter words that are in an ordinary dictionary (not English or slang), without
# 2nd person plural verb forms and plurals, so answers are words you would actually think of.
lemmas = set()
for line in open(work + "/lemmas.txt", encoding="utf-8"):
    line = line.strip()
    if line and line[0].islower() and re.fullmatch(r"[a-zà-öø-ÿœæ]+", line):
        lemmas.add(plain(line))
five = [w for w in common if len(w) == 5 and w in lemmas]
def derived(w):
    if w.endswith("s") and w[:-1] in valid:
        return True                       # plural / 2nd person: amis -> ami
    if w.endswith("ez") or w.endswith("ons"):
        return True                       # vous / nous forms
    return False
answers = [w for w in five if not derived(w) and w not in ("about",)][:1200]
answers.sort()
out = [".pragma library",
       "// Five Letters answers in French: everyday 5-letter words, no accents. Built by scripts/build-french-words.sh",
       "// from the film-subtitle frequency list (hermitdave/FrequencyWords, MIT) checked against the word list",
       "// words/an-array-of-french-words (MIT). See docs/CREDITS.md.",
       "var answers = (" + json.dumps(" ".join(answers)) + ").split(\" \")",
       "if (typeof module !== \"undefined\") module.exports = { answers: answers }"]
open(qml + "/FiveLettersFr.js", "w", encoding="utf-8").write("\n".join(out) + "\n")
print("fr.txt:", len(valid), "words; fr-common.txt:", len(pool), "words; five-letter answers:", len(answers), file=sys.stderr)
PY
