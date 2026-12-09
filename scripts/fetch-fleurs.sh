#!/usr/bin/env bash
# Downloads FLEURS dev clips with reference transcripts for `talkey-spike compare`.
# Picks the first N distinct sentences per language and writes NN.wav + NN.txt pairs.
#
#   scripts/fetch-fleurs.sh                     Hindi and Tamil, 40 clips each
#   scripts/fetch-fleurs.sh -n 20 bn_in mr_in   Bengali and Marathi, 20 clips each
#
# Output goes to recordings/fleurs/<lang>/ (gitignored). Each language's dev audio
# is a 130-240 MB download from huggingface.co/datasets/google/fleurs (CC BY 4.0),
# kept in recordings/fleurs/.cache so re-runs skip it.
# Language codes are FLEURS config names: hi_in, ta_in, bn_in, mr_in, te_in, gu_in,
# ur_pk, kn_in, or_in, ml_in, pa_in, as_in.
set -euo pipefail

count=40
while getopts "n:" opt; do
  case $opt in
    n) count=$OPTARG ;;
    *) echo "usage: $0 [-n count] [lang ...]" >&2; exit 2 ;;
  esac
done
shift $((OPTIND - 1))
langs=("$@")
[[ $# -eq 0 ]] && langs=(hi_in ta_in)

root="$(cd "$(dirname "$0")/.." && pwd)/recordings/fleurs"
base="https://huggingface.co/datasets/google/fleurs/resolve/main/data"

for lang in "${langs[@]}"; do
  cache="$root/.cache/$lang"
  out="$root/$lang"
  mkdir -p "$cache" "$out"

  [[ -s "$cache/dev.tsv" ]] || curl -fsSL -o "$cache/dev.tsv" "$base/$lang/dev.tsv"
  if [[ ! -s "$cache/dev.tar.gz" ]]; then
    echo "Downloading $lang dev audio..."
    curl -fL --progress-bar -o "$cache/dev.tar.gz" "$base/$lang/audio/dev.tar.gz"
  fi

  # Pick the first $count distinct sentence ids; write references and a name map.
  python3 -I - "$cache/dev.tsv" "$out" "$count" > "$cache/picks.txt" <<'EOF'
import csv, sys
tsv, out, count = sys.argv[1], sys.argv[2], int(sys.argv[3])
seen = set()
for row in csv.reader(open(tsv, encoding="utf-8"), delimiter="\t", quoting=csv.QUOTE_NONE):
    sentence_id, file_name, raw_transcription = row[0], row[1], row[2]
    if sentence_id in seen:
        continue
    n = len(seen)
    seen.add(sentence_id)
    with open(f"{out}/{n:02d}.txt", "w", encoding="utf-8") as f:
        f.write(raw_transcription)
    print(f"{n:02d} dev/{file_name}")
    if len(seen) == count:
        break
EOF

  tmp="$(mktemp -d)"
  cut -d' ' -f2 "$cache/picks.txt" > "$tmp/files.txt"
  tar -xzf "$cache/dev.tar.gz" -C "$tmp" -T "$tmp/files.txt"
  while read -r n path; do mv "$tmp/$path" "$out/$n.wav"; done < "$cache/picks.txt"
  rm -rf "$tmp"
  echo "$lang: $(ls "$out"/*.wav | wc -l | tr -d ' ') clips in $out"
done
