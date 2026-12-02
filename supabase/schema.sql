-- Base vectorial del asistente (Supabase + pgvector).
-- Embeddings de OpenAI text-embedding-3-small: 1536 dimensiones.

create extension if not exists vector with schema extensions;

create table public.documents (
  id bigserial primary key,
  content text,                          -- el fragmento de texto
  metadata jsonb,                        -- documento, para_socios, para_no_socios
  embedding extensions.vector(1536)
);

alter table public.documents enable row level security;

-- Búsqueda por similitud con filtro por metadata.
-- El asistente la llama con filter = {"para_socios": "true"} o {"para_no_socios": "true"}
-- según el perfil, así la información exclusiva de socios nunca llega a quien no lo es.
create or replace function public.match_documents (
  query_embedding extensions.vector(1536),
  match_count int default null,
  filter jsonb default '{}'
)
returns table (id bigint, content text, metadata jsonb, similarity float)
language plpgsql
set search_path = public, extensions
as $$
begin
  return query
  select documents.id, documents.content, documents.metadata,
         1 - (documents.embedding <=> query_embedding) as similarity
  from documents
  where documents.metadata @> filter
  order by documents.embedding <=> query_embedding
  limit match_count;
end;
$$;
