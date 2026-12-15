"""Chunk store on Supabase Postgres: pgvector plus full-text search.

Needs the `20261215000000_kb.sql` migration. The connection string belongs to
a database role that only this service uses, never to the app.
"""

from collections.abc import Sequence
from typing import LiteralString

import psycopg
from pgvector.psycopg import register_vector
from psycopg.rows import DictRow, dict_row

from coach.embeddings import Vector
from coach.models import Chunk, StrokeType

_SELECT = """
select c.chunk_key, d.source_id, d.title, d.url, d.license, d.attribution,
       c.heading_path, c.content, c.stroke_type
from kb_chunks c join kb_documents d on d.id = c.document_id
"""
VECTOR_SQL = (
    _SELECT
    + """
where (%(stroke)s = 'general' or c.stroke_type in (%(stroke)s, 'general'))
order by c.embedding <=> %(query)s
limit %(limit)s
"""
)
# "or" between words, like BM25: a chunk needn't contain every query word.
KEYWORD_SQL = (
    _SELECT
    + """
cross join lateral (
  select replace(plainto_tsquery('english', %(query)s)::text, '&', '|')::tsquery
) as q (query)
where (%(stroke)s = 'general' or c.stroke_type in (%(stroke)s, 'general'))
  and c.tsv @@ q.query
order by ts_rank(c.tsv, q.query, 1) desc
limit %(limit)s
"""
)
_UPSERT_DOCUMENT = """
insert into kb_documents (source_id, title, url, license, attribution)
values (%(source_id)s, %(title)s, %(url)s, %(license)s, %(attribution)s)
on conflict (source_id) do update set
  title = excluded.title, url = excluded.url, license = excluded.license,
  attribution = excluded.attribution
returning id
"""
_UPSERT_CHUNK = """
insert into kb_chunks (chunk_key, document_id, heading_path, content,
                       stroke_type, embedding)
values (%(chunk_key)s, %(document_id)s, %(heading_path)s, %(content)s,
        %(stroke_type)s, %(embedding)s)
on conflict (chunk_key) do update set
  document_id = excluded.document_id, heading_path = excluded.heading_path,
  content = excluded.content, stroke_type = excluded.stroke_type,
  embedding = excluded.embedding
"""


class PgStore:
    def __init__(self, database_url: str) -> None:
        self._database_url = database_url

    def _connect(self) -> psycopg.Connection[DictRow]:
        connection = psycopg.connect(
            self._database_url, row_factory=dict_row, connect_timeout=10
        )
        register_vector(connection)
        return connection

    def vector_search(
        self, query: Vector, stroke: StrokeType, limit: int
    ) -> list[Chunk]:
        return self._search(VECTOR_SQL, query, stroke, limit)

    def keyword_search(self, query: str, stroke: StrokeType, limit: int) -> list[Chunk]:
        return self._search(KEYWORD_SQL, query, stroke, limit)

    def _search(
        self, sql: LiteralString, query: object, stroke: StrokeType, limit: int
    ) -> list[Chunk]:
        parameters = {"query": query, "stroke": stroke, "limit": limit}
        with self._connect() as connection:
            rows = connection.execute(sql, parameters).fetchall()
        return [Chunk(**row) for row in rows]

    def replace_all(self, chunks: Sequence[Chunk], vectors: Vector) -> None:
        """Makes the tables match `chunks`, in one transaction."""
        with self._connect() as connection:
            ids: dict[str, object] = {}
            for chunk, vector in zip(chunks, vectors, strict=True):
                values = chunk.model_dump()
                if chunk.source_id not in ids:
                    row = connection.execute(_UPSERT_DOCUMENT, values).fetchone()
                    if row is None:
                        raise RuntimeError("document upsert returned no id")
                    ids[chunk.source_id] = row["id"]
                connection.execute(
                    _UPSERT_CHUNK,
                    {
                        **values,
                        "document_id": ids[chunk.source_id],
                        "embedding": vector,
                    },
                )
            connection.execute(
                "delete from kb_chunks where chunk_key <> all(%s)",
                ([chunk.chunk_key for chunk in chunks],),
            )
            connection.execute(
                "delete from kb_documents where source_id <> all(%s)", (list(ids),)
            )
