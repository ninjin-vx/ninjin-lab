-- Public, compact avatar images; one opaque object path per confirmed account.
alter table ninjin_private.profiles add column avatar_key uuid not null default gen_random_uuid() unique;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('ninjin-avatars','ninjin-avatars',true,32768,array['image/webp']);

create or replace function ninjin_private.avatar_access(p_path text,p_write boolean)
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from ninjin_private.profiles p join auth.users u on u.id=p.user_id
 where p.user_id=auth.uid() and u.email_confirmed_at is not null and not coalesce(u.is_anonymous,false)
 and p.nickname_set and p_path=p.avatar_key::text||'.webp' and (not p_write or not p.blocked));
$$;
revoke all on function ninjin_private.avatar_access(text,boolean) from public,anon,authenticated;
grant execute on function ninjin_private.avatar_access(text,boolean) to authenticated;

create policy ninjin_avatar_select on storage.objects for select to authenticated
using(bucket_id='ninjin-avatars' and ninjin_private.avatar_access(name,false));
create policy ninjin_avatar_insert on storage.objects for insert to authenticated
with check(bucket_id='ninjin-avatars' and ninjin_private.avatar_access(name,true));
create policy ninjin_avatar_update on storage.objects for update to authenticated
using(bucket_id='ninjin-avatars' and ninjin_private.avatar_access(name,true))
with check(bucket_id='ninjin-avatars' and ninjin_private.avatar_access(name,true));
create policy ninjin_avatar_delete on storage.objects for delete to authenticated
using(bucket_id='ninjin-avatars' and ninjin_private.avatar_access(name,false));

create or replace function ninjin_private.nl_me()
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); p ninjin_private.profiles%rowtype; a record;
begin
 if u is null or not exists(select 1 from auth.users au where au.id=u and not coalesce(au.is_anonymous,false) and au.email_confirmed_at is not null) then raise exception 'Authentication required'; end if;
 insert into ninjin_private.profiles(user_id,nickname) values(u,'User-'||left(u::text,8)) on conflict do nothing;
 select * into p from ninjin_private.profiles where user_id=u;
 select o.name, (extract(epoch from o.updated_at)*1000)::bigint as rev into a from storage.objects o
 where o.bucket_id='ninjin-avatars' and o.name=p.avatar_key::text||'.webp' and o.archived_at is null and not coalesce(o.is_delete_marker,false);
 return jsonb_build_object('nickname',p.nickname,'nickname_set',p.nickname_set,'blocked',p.blocked,'admin',ninjin_private.is_admin(),'avatar_key',p.avatar_key,'avatar_path',a.name,'avatar_version',a.rev);
end; $$;

create or replace function ninjin_private.nl_comments_v3(p_id uuid,p_offset integer default 0)
returns table(id uuid,parent_id uuid,parent_name text,nickname text,body text,created_at timestamptz,own boolean,deleted boolean,parent_deleted boolean,avatar_path text,avatar_version bigint)
language sql stable security definer set search_path='' as $$
 select c.id,c.parent_id,case when c.deleted or pc.deleted then null else pp.nickname end,
 case when c.deleted then null else coalesce(p.nickname,'User') end,
 case when c.deleted then null else c.body end,c.created_at,
 (not c.deleted and coalesce(c.user_id=auth.uid(),false)),c.deleted,coalesce(pc.deleted,false),
 case when c.deleted then null else a.name end,case when c.deleted then null else (extract(epoch from a.updated_at)*1000)::bigint end
 from ninjin_private.comments c
 join ninjin_private.tasks t on t.id=c.task_id and t.active
 left join ninjin_private.profiles p on p.user_id=c.user_id
 left join ninjin_private.comments pc on pc.id=c.parent_id and pc.task_id=c.task_id
 left join ninjin_private.profiles pp on pp.user_id=pc.user_id
 left join storage.objects a on not c.deleted and a.bucket_id='ninjin-avatars' and a.name=p.avatar_key::text||'.webp' and a.archived_at is null and not coalesce(a.is_delete_marker,false)
 where c.task_id=p_id and p_offset between 0 and 100000
 order by c.created_at,c.id offset greatest(p_offset,0) limit 30;
$$;
create or replace function public.nl_comments_v3(p_id uuid,p_offset integer default 0)
returns table(id uuid,parent_id uuid,parent_name text,nickname text,body text,created_at timestamptz,own boolean,deleted boolean,parent_deleted boolean,avatar_path text,avatar_version bigint)
language sql stable security invoker set search_path='' as $$
 select * from ninjin_private.nl_comments_v3(p_id,p_offset);
$$;
revoke all on function ninjin_private.nl_comments_v3(uuid,integer) from public,anon,authenticated;
revoke all on function public.nl_comments_v3(uuid,integer) from public,anon,authenticated;
grant execute on function ninjin_private.nl_comments_v3(uuid,integer) to anon,authenticated;
grant execute on function public.nl_comments_v3(uuid,integer) to anon,authenticated;