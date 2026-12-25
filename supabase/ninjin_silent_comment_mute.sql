-- Silent comment moderation; no account status exposed to the muted author.
alter table ninjin_private.profiles add column if not exists muted boolean not null default false;
CREATE OR REPLACE FUNCTION ninjin_private.nl_comments(p_id uuid, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, parent_id uuid, parent_name text, nickname text, body text, created_at timestamp with time zone, own boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select c.id,case when (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then c.parent_id else null end,case when pc.deleted or not (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then null else pp.nickname end,coalesce(p.nickname,'User'),c.body,c.created_at,coalesce(c.user_id=auth.uid(),false)
 from ninjin_private.comments c
 join ninjin_private.tasks t on t.id=c.task_id and t.active
 left join ninjin_private.profiles p on p.user_id=c.user_id
 left join ninjin_private.comments pc on pc.id=c.parent_id
 left join ninjin_private.profiles pp on pp.user_id=pc.user_id
 where c.task_id=p_id and (not coalesce(p.muted,false) or c.user_id=auth.uid() or (select ninjin_private.is_admin())) and not c.deleted and p_offset between 0 and 100000
 order by c.created_at,c.id offset greatest(p_offset,0) limit 30;
$function$;
CREATE OR REPLACE FUNCTION ninjin_private.nl_comments_v2(p_id uuid, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, parent_id uuid, parent_name text, nickname text, body text, created_at timestamp with time zone, own boolean, deleted boolean, parent_deleted boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select c.id,case when (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then c.parent_id else null end,
   case when c.deleted or pc.deleted or not (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then null else pp.nickname end,
   case when c.deleted then null else coalesce(p.nickname,'User') end,
   case when c.deleted then null else c.body end,
   c.created_at, (not c.deleted and coalesce(c.user_id=auth.uid(),false)),
   c.deleted, case when (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then coalesce(pc.deleted,false) else false end
 from ninjin_private.comments c
 join ninjin_private.tasks t on t.id=c.task_id and t.active
 left join ninjin_private.profiles p on p.user_id=c.user_id
 left join ninjin_private.comments pc on pc.id=c.parent_id and pc.task_id=c.task_id
 left join ninjin_private.profiles pp on pp.user_id=pc.user_id
 where c.task_id=p_id and (not coalesce(p.muted,false) or c.user_id=auth.uid() or (select ninjin_private.is_admin())) and p_offset between 0 and 100000
 order by c.created_at,c.id offset greatest(p_offset,0) limit 30;
$function$;
CREATE OR REPLACE FUNCTION ninjin_private.nl_comments_v3(p_id uuid, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, parent_id uuid, parent_name text, nickname text, body text, created_at timestamp with time zone, own boolean, deleted boolean, parent_deleted boolean, avatar_path text, avatar_version bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select c.id,case when (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then c.parent_id else null end,case when c.deleted or pc.deleted or not (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then null else pp.nickname end,
 case when c.deleted then null else coalesce(p.nickname,'User') end,
 case when c.deleted then null else c.body end,c.created_at,
 (not c.deleted and coalesce(c.user_id=auth.uid(),false)),c.deleted,case when (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then coalesce(pc.deleted,false) else false end,
 case when c.deleted then null else a.name end,case when c.deleted then null else (extract(epoch from a.updated_at)*1000)::bigint end
 from ninjin_private.comments c
 join ninjin_private.tasks t on t.id=c.task_id and t.active
 left join ninjin_private.profiles p on p.user_id=c.user_id
 left join ninjin_private.comments pc on pc.id=c.parent_id and pc.task_id=c.task_id
 left join ninjin_private.profiles pp on pp.user_id=pc.user_id
 left join storage.objects a on not c.deleted and a.bucket_id='ninjin-avatars' and a.name=p.avatar_key::text||'.webp' and a.archived_at is null and not coalesce(a.is_delete_marker,false)
 where c.task_id=p_id and (not coalesce(p.muted,false) or c.user_id=auth.uid() or (select ninjin_private.is_admin())) and p_offset between 0 and 100000
 order by c.created_at,c.id offset greatest(p_offset,0) limit 30;
$function$;
CREATE OR REPLACE FUNCTION ninjin_private.nl_comments_v4(p_id uuid, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, parent_id uuid, parent_name text, nickname text, body text, created_at timestamp with time zone, own boolean, deleted boolean, parent_deleted boolean, avatar_path text, avatar_version bigint, author_muted boolean, can_mute boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select c.id,case when (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then c.parent_id else null end,case when c.deleted or pc.deleted or not (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then null else pp.nickname end,
 case when c.deleted then null else coalesce(p.nickname,'User') end,
 case when c.deleted then null else c.body end,c.created_at,
 (not c.deleted and coalesce(c.user_id=auth.uid(),false)),c.deleted,case when (not coalesce(pp.muted,false) or pc.user_id=auth.uid() or (select ninjin_private.is_admin())) then coalesce(pc.deleted,false) else false end,
 case when c.deleted then null else a.name end,case when c.deleted then null else (extract(epoch from a.updated_at)*1000)::bigint end,
 case when (select ninjin_private.is_admin()) then coalesce(p.muted,false) else false end,
 (select ninjin_private.is_admin()) and not c.deleted and c.user_id<>auth.uid() and not exists(select 1 from ninjin_private.admins ad where ad.user_id=c.user_id)
 from ninjin_private.comments c
 join ninjin_private.tasks t on t.id=c.task_id and t.active
 left join ninjin_private.profiles p on p.user_id=c.user_id
 left join ninjin_private.comments pc on pc.id=c.parent_id and pc.task_id=c.task_id
 left join ninjin_private.profiles pp on pp.user_id=pc.user_id
 left join storage.objects a on not c.deleted and a.bucket_id='ninjin-avatars' and a.name=p.avatar_key::text||'.webp' and a.archived_at is null and not coalesce(a.is_delete_marker,false)
 where c.task_id=p_id and (not coalesce(p.muted,false) or c.user_id=auth.uid() or (select ninjin_private.is_admin())) and p_offset between 0 and 100000
 order by c.created_at,c.id offset greatest(p_offset,0) limit 30;
$function$;
CREATE OR REPLACE FUNCTION ninjin_private.nl_summary(p_ids uuid[])
 RETURNS TABLE(id uuid, active boolean, likes bigint, comments bigint, liked boolean, priority smallint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select t.id,t.active,
 (select count(*) from ninjin_private.likes l where l.task_id=t.id),
 (select count(*) from ninjin_private.comments c left join ninjin_private.profiles p on p.user_id=c.user_id where c.task_id=t.id and not c.deleted and (not coalesce(p.muted,false) or c.user_id=auth.uid() or (select ninjin_private.is_admin()))),
 exists(select 1 from ninjin_private.likes l where l.task_id=t.id and l.user_id=auth.uid()),
 t.priority
 from ninjin_private.tasks t where cardinality(p_ids)<=1000 and t.id=any(p_ids) and t.active;
$function$;
CREATE OR REPLACE FUNCTION ninjin_private.nl_post_comment(p_id uuid, p_body text, p_parent uuid DEFAULT NULL::uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=ninjin_private.ensure_user(); v uuid;
begin
 if not exists(select 1 from ninjin_private.tasks where id=p_id and active) then raise exception 'Unknown task'; end if;
 if p_body is null or char_length(btrim(p_body)) not between 1 and 1000 then raise exception 'Invalid comment'; end if;
 if p_parent is not null and not exists(select 1 from ninjin_private.comments c left join ninjin_private.profiles p on p.user_id=c.user_id where c.id=p_parent and c.task_id=p_id and not c.deleted and (not coalesce(p.muted,false) or c.user_id=auth.uid() or (select ninjin_private.is_admin()))) then raise exception 'Invalid reply'; end if;
 -- Serialize writes by each user; soft deleted rows still count toward the rate limit.
 perform pg_advisory_xact_lock(hashtextextended(u::text,1));
 if (select count(*) from ninjin_private.comments where user_id=u and created_at>now()-interval '1 minute')>=5
 or (select count(*) from ninjin_private.comments where user_id=u and created_at>now()-interval '1 day')>=30 then raise exception 'Rate limited'; end if;
 insert into ninjin_private.comments(task_id,user_id,parent_id,body) values(p_id,u,p_parent,btrim(p_body)) returning id into v;
 return v;
end; $function$;
create or replace function public.nl_comments_v4(p_id uuid,p_offset integer default 0)
returns table(id uuid,parent_id uuid,parent_name text,nickname text,body text,created_at timestamptz,own boolean,deleted boolean,parent_deleted boolean,avatar_path text,avatar_version bigint,author_muted boolean,can_mute boolean)
language sql stable set search_path='' as $$select * from ninjin_private.nl_comments_v4(p_id,p_offset)$$;
create or replace function ninjin_private.nl_set_muted_user(p_user uuid,p_muted boolean)
returns void language plpgsql security definer set search_path='' as $$
begin
 if not ninjin_private.is_admin() or p_muted is null or p_user is null or exists(select 1 from ninjin_private.admins where user_id=p_user) then raise exception 'Not permitted'; end if;
 update ninjin_private.profiles set muted=p_muted where user_id=p_user;
 if not found then raise exception 'Not permitted'; end if;
end; $$;
create or replace function public.nl_set_muted_user(p_user uuid,p_muted boolean)
returns void language sql set search_path='' as $$select ninjin_private.nl_set_muted_user(p_user,p_muted)$$;
create or replace function ninjin_private.nl_set_muted_commenter(p_comment uuid,p_muted boolean)
returns void language plpgsql security definer set search_path='' as $$
declare target uuid;
begin
 if not ninjin_private.is_admin() then raise exception 'Not permitted'; end if;
 select user_id into target from ninjin_private.comments where id=p_comment;
 perform ninjin_private.nl_set_muted_user(target,p_muted);
end; $$;
create or replace function public.nl_set_muted_commenter(p_comment uuid,p_muted boolean)
returns void language sql set search_path='' as $$select ninjin_private.nl_set_muted_commenter(p_comment,p_muted)$$;
create or replace function ninjin_private.nl_muted_users()
returns table(user_id uuid,nickname text) language plpgsql stable security definer set search_path='' as $$
begin
 if not ninjin_private.is_admin() then raise exception 'Not permitted'; end if;
 return query select p.user_id,p.nickname from ninjin_private.profiles p where p.muted order by p.nickname,p.user_id;
end; $$;
create or replace function public.nl_muted_users()
returns table(user_id uuid,nickname text) language sql stable set search_path='' as $$select * from ninjin_private.nl_muted_users()$$;
revoke all on function public.nl_comments_v4(uuid,integer) from public,anon,authenticated,service_role;
grant execute on function public.nl_comments_v4(uuid,integer) to anon,authenticated;
revoke all on function public.nl_set_muted_user(uuid,boolean) from public,anon,authenticated,service_role;
grant execute on function public.nl_set_muted_user(uuid,boolean) to authenticated;
revoke all on function public.nl_set_muted_commenter(uuid,boolean) from public,anon,authenticated,service_role;
grant execute on function public.nl_set_muted_commenter(uuid,boolean) to authenticated;
revoke all on function public.nl_muted_users() from public,anon,authenticated,service_role;
grant execute on function public.nl_muted_users() to authenticated;
revoke all on function ninjin_private.nl_comments_v4(uuid,integer) from public,anon,authenticated,service_role;
grant execute on function ninjin_private.nl_comments_v4(uuid,integer) to anon,authenticated;
revoke all on function ninjin_private.nl_set_muted_user(uuid,boolean) from public,anon,authenticated,service_role;
grant execute on function ninjin_private.nl_set_muted_user(uuid,boolean) to authenticated;
revoke all on function ninjin_private.nl_set_muted_commenter(uuid,boolean) from public,anon,authenticated,service_role;
grant execute on function ninjin_private.nl_set_muted_commenter(uuid,boolean) to authenticated;
revoke all on function ninjin_private.nl_muted_users() from public,anon,authenticated,service_role;
grant execute on function ninjin_private.nl_muted_users() to authenticated;
notify pgrst, 'reload schema';
