#!/bin/sh
# Offline AI: download Qwen 2.5 Instruct (Apache-2.0) GGUF models and copy them to the tablet.
# The llama.cpp runtime itself comes with scripts/deploy.sh (in the release bundle, or built by scripts/build-llama.sh).
#   fast  = 0.5B Q4_0 (~400 MB, ~11 words/s)   smart = 1.5B Q4_0 (~1 GB, ~3 words/s)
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
echo "models installed. Open Chat (AI) on the tablet."
