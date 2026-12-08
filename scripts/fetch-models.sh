#!/bin/sh
# Offline AI: download Qwen 2.5 Instruct (Apache-2.0) GGUF models and copy them to the tablet.
# The llama.cpp runtime itself comes with scripts/deploy.sh (in the release bundle, or built by scripts/build-llama.sh).
#   fast  = 0.5B Q4_0 (~400 MB, ~11 words/s)   smart = 1.5B Q4_0 (~1 GB, ~3 words/s)
#   scripts/fetch-models.sh --best  also adds best = Gemma 4 E2B QAT Q4_0 (~3.3 GB, ~2 words/s, the most accurate that
#   fits in the Move's RAM; Gemma terms of use apply: https://ai.google.dev/gemma/terms)
. "$(dirname "$0")/common.sh"
set -e
D="$REPO/rmllm"; mkdir -p "$D"; cd "$D"
get() { [ -s "$2" ] || { curl -L --fail --retry 3 -o "$2.part" "https://huggingface.co/Qwen/$1/resolve/main/$2" && mv "$2.part" "$2"; }; }
get Qwen2.5-0.5B-Instruct-GGUF qwen2.5-0.5b-instruct-q4_0.gguf
get Qwen2.5-1.5B-Instruct-GGUF qwen2.5-1.5b-instruct-q4_0.gguf
rm_ssh 'mkdir -p /home/root/rmshell/llm'
# stage on /home, never /tmp (a small RAM disk on the tablet)
rm_ssh 'cat > /home/root/rmshell/llm/model.gguf' < qwen2.5-0.5b-instruct-q4_0.gguf
rm_ssh 'cat > /home/root/rmshell/llm/smart.gguf' < qwen2.5-1.5b-instruct-q4_0.gguf
if [ "$1" = --best ]; then
  [ -s gemma-4-E2B_q4_0-it.gguf ] || { curl -L --fail --retry 3 -o gemma-4-E2B_q4_0-it.gguf.part "https://huggingface.co/google/gemma-4-E2B-it-qat-q4_0-gguf/resolve/main/gemma-4-E2B_q4_0-it.gguf" && mv gemma-4-E2B_q4_0-it.gguf.part gemma-4-E2B_q4_0-it.gguf; }
  rm_ssh 'cat > /home/root/rmshell/llm/best.gguf' < gemma-4-E2B_q4_0-it.gguf
fi
echo "models installed. Restart the launcher, then open Chat (AI) on the tablet."
