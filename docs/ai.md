# The offline AI

OpenMove can run a small language model on the tablet itself. No account, no API key,
no internet once it's installed. It uses [llama.cpp](https://github.com/ggml-org/llama.cpp)
and Qwen 2.5 Instruct.

## What uses it

| App | What the AI does |
|---|---|
| Chat (AI) | a normal chat with an on-screen keyboard, saved between sessions |
| News reader | *AI summary* button: 2–3 sentence summary of the article, in the article's language |
| Ask Wiki | fetches a Wikipedia article and explains it simply ("like I'm 10") |
| Story Time | writes a bedtime story page by page, and you pick what happens next |
| Adventure | a text adventure where the game logic is code and the AI narrates |

## Models and speed

The Move has two Cortex-A55 cores at 1.7 GHz and 2 GB of RAM. That's not much, so the
models are small and 4-bit:

| Setting | Model | File | Generation speed |
|---|---|---|---|
| Fast | Qwen 2.5 0.5B Instruct Q4_0 | ~400 MB | ~11 tokens/s |
| Smart | Qwen 2.5 1.5B Instruct Q4_0 | ~1 GB | ~3 tokens/s |
| Best (optional) | Gemma 4 E2B QAT Q4_0 | ~3.3 GB | ~2 tokens/s |

Best is the most accurate model that still runs at a usable speed: about 3 of 16 more right answers than Smart in my
test set (facts, reasoning, summaries, Dutch), and far fewer made-up answers. Its file is big, but most of it is a lookup
table that's read a few rows at a time, so its working set fits next to the launcher. It takes ~30 s to load. Install it with
`scripts/fetch-models.sh --best` (Gemma terms of use apply).

I also tried the 3–4B models (Qwen 3.5 4B, Gemma 4 E4B, Ministral 3 3B). They answer better still, but don't fit in RAM:
the tablet re-reads them from flash for every word, which gives 0.06–0.1 tokens/s.

Pick one in Settings › Offline AI or in the Chat app. The same page sets answer length,
creativity, style (plain, friendly, very concise) and language. Speeds measured with `llama-bench`,
2 threads:

| Model / quant | Prompt t/s | Generation t/s |
|---|---|---|
| Qwen2.5 0.5B Q4_0 | 45 | 11.4 |
| Qwen2.5 0.5B Q4_K_M | 9 | 5.9 |
| Qwen2.5 1.5B Q4_0 | 13.4 | 3.3 |
| Qwen2.5 1.5B IQ4_NL | 9.2 | 3.0 |
| Qwen2.5 1.5B Q3_K_S | 2.3 | 1.6 |
| Qwen3.5 0.8B Q4_0 | 19 | 4.3 |
| Qwen3.5 2B Q4_0 | 9.9 | 2.1 |

What I learned trying to make it faster:

- Q4_0 wins by a lot. llama.cpp has ARM dot-product kernels for it. The "better"
  K-quants and the smaller Q3/Q2 are actually slower on this CPU.
- Speculative decoding doesn't help on 2 cores (draft and main model fight for the same cores).
- Anything much past 1.5B doesn't fit in 2 GB of RAM next to the launcher.
- I tried "uncensored" (abliterated) fine-tunes. At this size they produced garbage. The stock
  Qwen models already answer normal questions ("how do I light a fire") without fuss.

It's a 0.5–1.5B model, so it's wrong a lot. Don't trust it with anything that matters.

## How it runs

The launcher starts `llama-server` on `127.0.0.1:8089` the first time an app asks something,
and stops it after 5 idle minutes to free the RAM. Answers are streamed token by token
(the e-paper screen refreshes as they come in). Code: `rmshell/llm.cpp`.

Files on the tablet:

```
/home/root/rmshell/llm/llama-server
/home/root/rmshell/llm/model.gguf     # Fast
/home/root/rmshell/llm/smart.gguf     # Smart (optional)
/home/root/rmshell/llm/best.gguf      # Best (optional)
/home/root/rmshell/llm/choice         # "fast" or "smart"
```

Install: `scripts/build-llama.sh` then `scripts/fetch-models.sh`. Any GGUF chat model works:
drop it in as `model.gguf`. Stick to Q4_0 for speed.

## Stockfish

Not an LLM, but also running locally: Chess has four Stockfish 17.1 levels (Club 1400,
Strong 1900, Master 2400, full strength). At full strength it searches about 18 plies deep in
3 seconds on the tablet. Install with `scripts/build-stockfish.sh`.
