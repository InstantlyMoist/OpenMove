#!/bin/sh
# Build a static llama.cpp server for the tablet (Cortex-A55: dotprod + fp16) and copy it over.
. "$(dirname "$0")/common.sh"
set -e
COMMIT=$(cat "$REPO/rmllm/LLAMA_COMMIT" 2>/dev/null || echo 8e821c7)
in_build "set -e; cd ~ && [ -d llama.cpp ] || git clone https://github.com/ggml-org/llama.cpp.git; cd llama.cpp && git fetch -q && git checkout -q $COMMIT
  cmake -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DGGML_NATIVE=OFF -DGGML_CPU_ARM_ARCH=armv8.2-a+dotprod+fp16 \
        -DLLAMA_OPENSSL=OFF -DLLAMA_CURL=OFF -DCMAKE_EXE_LINKER_FLAGS=-static >/dev/null
  cmake --build build -j --target llama-server llama-bench >/dev/null
  mkdir -p '$REPO/rmllm' && cp build/bin/llama-server build/bin/llama-bench '$REPO/rmllm/' && cp LICENSE '$REPO/rmllm/LICENSE-llama.cpp.txt'"
rm_ssh 'mkdir -p /home/root/rmshell/llm'
for b in llama-server llama-bench; do rm_ssh "cat > /home/root/rmshell/llm/$b && chmod +x /home/root/rmshell/llm/$b" < "$REPO/rmllm/$b"; done
echo "llama.cpp $COMMIT installed. Next: scripts/fetch-models.sh"
