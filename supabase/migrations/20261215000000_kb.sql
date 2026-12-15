-- ShuttleSense: knowledge base for the AI coach (docs/fyp/rag_design.md §6).
-- Only the coach service reads and writes these tables, through its own
-- database connection. The app never queries them.

create extension if not exists vector with schema extensions;

create table public.kb_documents (
  id           uuid primary key default gen_random_uuid(),
  source_id    text not null unique,
  title        text not null,
  url          text not null,
  license      text not null,
  attribution  text not null
);

create table public.kb_chunks (
  chunk_key     text primary key,
  document_id   uuid not null references public.kb_documents (id) on delete cascade,
  heading_path  text not null,
  content       text not null,
  stroke_type   text not null default 'general',
  -- 384 = size of a bge-small-en-v1.5 embedding.
  embedding     extensions.vector(384) not null,
  tsv           tsvector generated always as
                (to_tsvector('english', heading_path || ' ' || content)) stored
);

create index kb_chunks_document_idx  on public.kb_chunks (document_id);
create index kb_chunks_embedding_idx on public.kb_chunks
  using hnsw (embedding extensions.vector_cosine_ops);
create index kb_chunks_tsv_idx       on public.kb_chunks using gin (tsv);

-- RLS on with no policies, and no grants: API roles get nothing.
alter table public.kb_documents enable row level security;
alter table public.kb_chunks    enable row level security;
revoke all on public.kb_documents, public.kb_chunks from anon, authenticated;
