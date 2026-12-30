-- Expose only security-invoker routines through the Data API. A second layer
-- of owner checks applies to every row even if a query omits its owner filter.
begin;
grant usage on schema slate_private to authenticated;
grant select, insert, update on slate_private.films to authenticated;
create policy slate_owner_read on slate_private.films for select to authenticated
using (owner = (select auth.uid()));
create policy slate_owner_create on slate_private.films for insert to authenticated
with check (owner = (select auth.uid()));
create policy slate_owner_update on slate_private.films for update to authenticated
using (owner = (select auth.uid())) with check (owner = (select auth.uid()));

alter function public.slate_head() security invoker;
alter function public.slate_read(bigint) security invoker;
alter function public.slate_publish(bigint,uuid,text,text,text) security invoker;
commit;
