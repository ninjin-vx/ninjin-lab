-- Public comment pagination including deleted placeholders; the old RPC stays compatible.
create or replace function ninjin_private.nl_comments_v2(p_id uuid, p_offset integer default 0)
returns table(id uuid, parent_id uuid, parent_name text, nickname text, body text, created_at timestamptz, own boolean, deleted boolean, parent_deleted boolean)
language sql stable security definer set search_path='' as $$
 select c.id,c.parent_id,
   case when c.deleted or pc.deleted then null else pp.nickname end,
   case when c.deleted then null else coalesce(p.nickname,'User') end,
   case when c.deleted then null else c.body end,
   c.created_at, (not c.deleted and coalesce(c.user_id=auth.uid(),false)),
   c.deleted, coalesce(pc.deleted,false)
 from ninjin_private.comments c
 join ninjin_private.tasks t on t.id=c.task_id and t.active
 left join ninjin_private.profiles p on p.user_id=c.user_id
 left join ninjin_private.comments pc on pc.id=c.parent_id and pc.task_id=c.task_id
 left join ninjin_private.profiles pp on pp.user_id=pc.user_id
 where c.task_id=p_id and p_offset between 0 and 100000
 order by c.created_at,c.id offset greatest(p_offset,0) limit 30;
$$;
create or replace function public.nl_comments_v2(p_id uuid, p_offset integer default 0)
returns table(id uuid, parent_id uuid, parent_name text, nickname text, body text, created_at timestamptz, own boolean, deleted boolean, parent_deleted boolean)
language sql stable security invoker set search_path='' as $$
 select * from ninjin_private.nl_comments_v2(p_id,p_offset);
$$;
revoke all on function ninjin_private.nl_comments_v2(uuid,integer) from public,anon,authenticated;
revoke all on function public.nl_comments_v2(uuid,integer) from public,anon,authenticated;
grant execute on function ninjin_private.nl_comments_v2(uuid,integer) to anon,authenticated;
grant execute on function public.nl_comments_v2(uuid,integer) to anon,authenticated;
