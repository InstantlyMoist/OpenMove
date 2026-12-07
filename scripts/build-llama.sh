#!/bin/sh
# Build a static llama.cpp server for the tablet (Cortex-A55: dotprod + fp16) into rmllm/.
# Only builds: scripts/deploy.sh copies it to the tablet. BUILD_VM=none builds on this machine
# (needs cmake, g++, git). Source is checked out in ${LLAMA_SRC:-~/llama.cpp}.
. "$(dirname "$0")/common.sh"
set -e
COMMIT=${LLAMA_COMMIT:-8e821c7292c94a291e9b8e8ae4b4bf0debcb0e5b}
in_build "set -e; S=\${LLAMA_SRC:-\$HOME/llama.cpp}
  if [ ! -d \"\$S/.git\" ]; then mkdir -p \"\$S\" && git -C \"\$S\" init -q && git -C \"\$S\" remote add origin https://github.com/ggml-org/llama.cpp.git; fi
  cd \"\$S\"
  git cat-file -e $COMMIT^{commit} 2>/dev/null || git fetch -q --depth 1 origin $COMMIT
  git -c advice.detachedHead=false checkout -q --force $COMMIT
  cmake -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DGGML_NATIVE=OFF -DGGML_CPU_ARM_ARCH=armv8.2-a+dotprod+fp16 \
        -DGGML_OPENMP=OFF -DLLAMA_OPENSSL=OFF -DLLAMA_CURL=OFF -DCMAKE_EXE_LINKER_FLAGS=-static >/dev/null
  cmake --build build -j\$(nproc) --target llama-server llama-bench >/dev/null
  mkdir -p '$REPO/rmllm' && cp build/bin/llama-server build/bin/llama-bench '$REPO/rmllm/' && cp LICENSE '$REPO/rmllm/LICENSE-llama.cpp.txt'
  echo \"llama.cpp $COMMIT -> $REPO/rmllm\""
echo "Next: scripts/deploy.sh (installs it), then scripts/fetch-models.sh"
