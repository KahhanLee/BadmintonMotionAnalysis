"""ShuttleSense AI coach: badminton tips grounded in cited papers (RAG).

Offline, once (`ingest.py`):
    sources -> parsing -> chunking + tagging -> embeddings -> store

Online, per request (`service.py`, called by `api.py` and `demo.py`):
    queries -> retrieval -> prompt -> llm -> citation check
"""
