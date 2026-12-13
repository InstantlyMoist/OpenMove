#!/usr/bin/env python3
"""Reduces the kaikki.org French dictionary (Wiktionnaire) to one short clue per word, for the French crossword.

    python3 scripts/extract-wiktionary-clues.py kaikki.org-dictionary-French.jsonl fr-clues.tsv

Input:  the FRENCH Wiktionary extract, whose definitions are written in French: open https://kaikki.org/frwiktionary/
        and download the JSONL file of the language "Français" (one JSON entry per line). Not the English Wiktionary
        file kaikki.org/dictionary/French/..., whose definitions are in English.
Output: fr-clues.tsv, lines of "word<TAB>clue": the word without accents (é -> e), a clue of 12 to 90 characters.
Only the Python standard library is needed. Takes a minute or two and writes a few MB.
Clues come from the French Wiktionary (CC BY-SA 4.0).
"""
import json, re, sys, unicodedata

ALLOWED_POS = {"noun", "verb", "adj", "adv", "nom", "verbe", "adjectif", "adverbe"}
# Senses that only point to another word, or that are not everyday meanings.
SKIP_TAGS = {"form-of", "alt-of", "misspelling", "obsolete", "archaic", "dated", "vulgar", "slang", "rare",
             "regional", "dialectal", "pejorative", "offensive", "abbreviation", "initialism", "acronym",
             "familiar", "colloquial", "argot", "verlan", "literary", "historical", "neologism",
             "familier", "populaire", "vulgaire", "vieilli", "désuet", "archaïsme", "littéraire", "péjoratif",
             "régionalisme", "québécisme", "belgicisme", "helvétisme", "néologisme", "abréviation", "sigle",
             "historique", "injurieux", "rare", "très familier", "dialectal"}
SKIP_START = re.compile(r"^(forme |pluriel |féminin |masculin |participe |première |deuxième |troisième |"
                        r"variante |abréviation |sigle |synonyme |archaïsme |ancienne |orthographe |"
                        r"graphie |diminutif |nom |verbe |adjectif |conjugaison |ellipse |"
                        r"(\w+ )?(de|du|d')\s)", re.I)


def plain(w):
    w = w.lower().replace("œ", "oe").replace("æ", "ae")
    w = unicodedata.normalize("NFD", w)
    return "".join(c for c in w if unicodedata.category(c) != "Mn")


def clean(gloss, word):
    g = re.sub(r"\s+", " ", gloss).strip()
    g = re.sub(r"^(\([^)]{1,40}\)\s*)+", "", g)           # leading "(Anatomie)" style labels
    g = re.sub(r"\[[^\]]*\]", "", g).strip()
    g = re.split(r"[;]|\. ", g)[0].strip().rstrip(".:,")  # first part only
    if len(g) < 12 or len(g) > 90 or SKIP_START.match(g):
        return None
    pw = plain(word)
    stem = pw[:5] if len(pw) >= 6 else pw
    if stem in plain(g).replace(" ", "") or pw in plain(g):   # never give the answer away
        return None
    if re.search(r"[<>{}|\\]", g) or g.count("(") != g.count(")"):
        return None
    if re.search(r"\b(the|of|to|a|an|with|which)\b", g.lower()) and not re.search(r"\b(le|la|les|un|une|de|des|du)\b", g.lower()):
        return None                                        # an English gloss slipped in
    return g[0].upper() + g[1:]


def main(src, dst):
    best, n = {}, 0
    with open(src, encoding="utf-8") as f:
        for line in f:
            n += 1
            if '"lang_code": "fr"' not in line and '"lang_code":"fr"' not in line:
                continue
            try:
                e = json.loads(line)
            except ValueError:
                continue
            word = e.get("word", "")
            if e.get("pos") not in ALLOWED_POS or not re.fullmatch(r"[a-zà-öø-ÿœæ]+", word):
                continue                                   # no names, no phrases, no hyphens
            p = plain(word)
            if not 3 <= len(p) <= 13 or p in best:
                continue
            for s in e.get("senses", []):
                if SKIP_TAGS & set(s.get("tags", [])):
                    continue
                for g in s.get("glosses", [])[-1:]:
                    c = clean(g, word)
                    if c:
                        best[p] = c
                        break
                if p in best:
                    break
    with open(dst, "w", encoding="utf-8") as out:
        for p in sorted(best):
            out.write(p + "\t" + best[p] + "\n")
    print(n, "entries read,", len(best), "clues written to", dst)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
