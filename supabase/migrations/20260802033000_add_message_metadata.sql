alter table public.messages
  add column if not exists metadata jsonb not null default '{}'::jsonb;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'messages_metadata_is_object'
      and conrelid = 'public.messages'::regclass
  ) then
    alter table public.messages
      add constraint messages_metadata_is_object
      check (jsonb_typeof(metadata) = 'object');
  end if;
end
$$;
