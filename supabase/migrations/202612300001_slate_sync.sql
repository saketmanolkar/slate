-- A dedicated, private project. The authenticated user is the only source of owner IDs.
begin;
create schema if not exists slate_private;
revoke all on schema slate_private from public, anon, authenticated;

create table slate_private.films (
    owner uuid primary key references auth.users(id) on delete cascade,
    revision bigint not null check (revision > 0),
    snapshot uuid not null,
    device text not null check (device in ('Mac','iPhone')),
    modified timestamptz not null default now(),
    checksum text not null check (checksum ~ '^[a-f0-9]{64}$'),
    payload text not null
);
alter table slate_private.films enable row level security;
revoke all on slate_private.films from public, anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit)
values ('slate-files', 'slate-files', false, 50000000);

create policy slate_read_files on storage.objects for select to authenticated
using (bucket_id = 'slate-files' and name like (select auth.uid())::text || '/%');
create policy slate_add_files on storage.objects for insert to authenticated
with check (bucket_id = 'slate-files'
    and name ~ ('^' || (select auth.uid())::text || '/[a-f0-9]{64}$'));

-- The private table has no client grants. Each exposed routine binds the owner
-- to auth.uid(), uses qualified names and runs with a fixed search path.
create function public.slate_head() returns jsonb
language sql security definer set search_path = '' as $$
    select coalesce((
        select jsonb_build_object('revision', revision, 'snapshot', snapshot,
            'device', device, 'modified', modified, 'checksum', checksum)
        from slate_private.films where owner = auth.uid()
    ), '{}'::jsonb)
$$;

create function public.slate_read(p_revision bigint) returns jsonb
language sql security definer set search_path = '' as $$
    select coalesce((
        select jsonb_build_object('payload', payload, 'snapshot', snapshot)
        from slate_private.films where owner = auth.uid() and revision = p_revision
    ), '{}'::jsonb)
$$;

create function public.slate_publish(p_base bigint, p_snapshot uuid, p_device text,
                                     p_checksum text, p_payload text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
    subject uuid := auth.uid();
    body jsonb;
    accepted bigint;
begin
    if subject is null or p_base is null or p_base < 0 or p_snapshot is null then
        raise exception 'invalid request';
    end if;
    if p_checksum is distinct from encode(sha256(convert_to(p_payload,'UTF8')), 'hex')
       or p_payload is null then raise exception 'checksum mismatch'; end if;
    body := p_payload::jsonb;
    if (body->>'version') is distinct from '1'
       or jsonb_typeof(body#>'{film,files}') is distinct from 'array'
       or jsonb_typeof(body#>'{film,scenes}') is distinct from 'array'
    then raise exception 'invalid film'; end if;

    if exists (
        select from jsonb_array_elements(body#>'{film,files}') f
        where not exists (
            select from storage.objects o
            where o.bucket_id = 'slate-files' and o.name = subject::text || '/' || (f->>'sha256')
              and (o.metadata->>'size')::bigint = (f->>'size')::bigint
        )
    ) then raise exception 'missing attachment'; end if;

    if p_base = 0 then
        insert into slate_private.films(owner,revision,snapshot,device,checksum,payload)
            values (subject,1,p_snapshot,p_device,p_checksum,p_payload)
        on conflict (owner) do nothing returning revision into accepted;
    else
        update slate_private.films set revision = revision + 1, snapshot = p_snapshot,
            modified = clock_timestamp(), device = p_device, checksum = p_checksum, payload = p_payload
        where owner = subject and revision = p_base and snapshot <> p_snapshot
        returning revision into accepted;
    end if;
    if accepted is null and not exists (
        select from slate_private.films where owner = subject and revision = p_base + 1
        and snapshot = p_snapshot and checksum = p_checksum
    ) then return '{"conflict":true}'::jsonb; end if;
    return public.slate_head();
end
$$;

revoke execute on function public.slate_head(), public.slate_read(bigint),
    public.slate_publish(bigint,uuid,text,text,text) from public, anon;
grant execute on function public.slate_head(), public.slate_read(bigint),
    public.slate_publish(bigint,uuid,text,text,text) to authenticated;
commit;
