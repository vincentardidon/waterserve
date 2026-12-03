-- Apply to an existing Supabase project to sort incident history newest first.
-- New incident reports are ordered by created_at in the application API.

drop index if exists public.incident_history_incident_id_idx;
create index incident_history_incident_id_idx
  on public.incident_history(incident_id, created_at desc, id desc);

create index if not exists incidents_created_at_idx
  on public.incidents(created_at desc, id desc);

create or replace function public.public_track_report(p_code text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare i public.incidents; viewer public.profiles;
begin
  select * into viewer from public.profiles where id = (select auth.uid());
  if viewer.id is null then raise exception 'Sign in to track reports.' using errcode = '42501'; end if;
  select * into i from public.incidents where tracking_code = upper(trim(p_code));
  if not found then raise exception 'No report found. Check your tracking code.' using errcode = 'P0002'; end if;
  if viewer.role = 'customer' and i.customer_id is distinct from viewer.id then
    raise exception 'No report found. Check your tracking code.' using errcode = 'P0002';
  elsif viewer.role = 'maintenance' and i.assigned_to is distinct from viewer.id then
    raise exception 'No report found. Check your tracking code.' using errcode = 'P0002';
  end if;
  return jsonb_build_object(
    'report', jsonb_build_object('code', i.tracking_code, 'type', i.issue_type, 'description', i.description,
      'barangay', i.barangay, 'status', i.status, 'created', i.created_at, 'updated', i.updated_at),
    'history', coalesce((select jsonb_agg(jsonb_build_object('id', h.id, 'status', h.status,
      'note', h.note, 'time', h.created_at) order by h.created_at desc, h.id desc)
      from public.incident_history h where h.incident_id = i.id and h.is_public), '[]'::jsonb)
  );
end;
$$;
revoke all on function public.public_track_report(text) from public, anon, authenticated;
grant execute on function public.public_track_report(text) to authenticated;
