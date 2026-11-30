-- Apply once to an existing Supabase project to enable live staff updates.
do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    execute 'create publication supabase_realtime';
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'incidents') then
    execute 'alter publication supabase_realtime add table public.incidents';
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'incident_history') then
    execute 'alter publication supabase_realtime add table public.incident_history';
  end if;
end;
$$;
