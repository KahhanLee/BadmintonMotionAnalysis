# AI coach (RAG)

Turns a badminton session's measurements into tips that cite research papers.

```
Offline:  21 papers -> sections -> 377 chunks -> embeddings -> index
Online:   session -> search queries -> hybrid search -> prompt -> LLM -> citation check -> tips
```

## Run it

```bash
uv sync
uv run python -m coach.ingest     # download the papers and build the index
uv run python -m coach.demo       # tips for a made-up session
uv run python -m coach.evaluate   # measure the search
uv run pytest
```

The demo works without an API key: it quotes the sources instead of writing tips.
For real tips, copy `.env.example` to `.env` and add a Gemini API key.

The free tier is often overloaded; if a model keeps failing, set another one with
`COACH_GEMINI_MODEL`.

The API (`uv run uvicorn coach.api:app`) needs the Gemini key as well as
`COACH_SUPABASE_URL`, because it only answers signed-in users.

## How it works

| Step | File |
|---|---|
| Download CC BY papers from PubMed Central | `sources.py`, `parsing.py` |
| Split into chunks of up to 300 tokens (words and punctuation marks), tag the stroke | `chunking.py`, `tagging.py` |
| Embed locally with bge-small-en-v1.5 | `embeddings.py` |
| Vector search + keyword search | `store.py` (local, BM25), `pg_store.py` (pgvector, Postgres full-text rank) |
| Merge both rankings with Reciprocal Rank Fusion | `retrieval.py` |
| Session measurements to search queries | `queries.py` |
| Prompt, Gemini call, citation check | `prompt.py`, `llm.py`, `service.py` |
| HTTP API with Supabase sign-in and a rate limit | `api.py`, `auth.py`, `rate_limit.py` |

## Search quality

22 questions a player might ask, each labelled with the helpful chunks among
the top results of all three methods:

| Search | Recall@5 | Hit rate@5 | MRR@10 |
|---|---|---|---|
| Vector only | 0.56 | 0.91 | 0.66 |
| Keyword only (BM25) | 0.44 | 0.77 | 0.52 |
| **Hybrid (RRF)** | **0.60** | **0.95** | **0.71** |

The set is small, so the lead of hybrid over vector search isn't conclusive.
Only chunks that one of these methods found could be labelled, so recall is
optimistic. The numbers are for the local store: Postgres ranks keywords
differently and hasn't been measured.

## Limits

- The question labels were drafted with an AI assistant and still need a human check.
- The quality of the written tips (faithfulness) isn't measured yet. In a few live
  runs Gemini turned a cautious sentence ("athletes may control and limit trunk
  movements") into firm advice.
- The citation check proves that a cited source was given to the model, not that
  the source supports the tip.
- `pg_store.py` and its migration haven't been run against a real database yet,
  and the sign-in check only against test tokens.
- The papers cover smashes, lunges and footwork well, but hardly any net shots,
  lifts or drives.
- The Flutter app doesn't call this service yet.
