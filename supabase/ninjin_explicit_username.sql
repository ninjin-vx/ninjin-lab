-- Require an explicitly chosen public username. Preserve existing custom nicknames.
alter table ninjin_private.profiles add column if not exists nickname_set boolean not null default false;
update ninjin_private.profiles set nickname_set=true
where not nickname_set and nickname <> 'User-'||left(user_id::text,8);

create or replace function ninjin_private.nl_me()
returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); p ninjin_private.profiles%rowtype;
begin
 if u is null or not exists(select 1 from auth.users au where au.id=u and not coalesce(au.is_anonymous,false) and au.email_confirmed_at is not null) then raise exception 'Authentication required'; end if;
 insert into ninjin_private.profiles(user_id,nickname) values(u,'User-'||left(u::text,8)) on conflict do nothing;
 select * into p from ninjin_private.profiles where user_id=u;
 return jsonb_build_object('nickname',p.nickname,'nickname_set',p.nickname_set,'blocked',p.blocked,'admin',ninjin_private.is_admin());
end; $$;

create or replace function ninjin_private.ensure_user()
returns uuid language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); p jsonb;
begin
 p:=ninjin_private.nl_me();
 if coalesce((p->>'blocked')::boolean,false) then raise exception 'Restricted'; end if;
 if not coalesce((p->>'nickname_set')::boolean,false) then raise exception 'Username required'; end if;
 return u;
end; $$;

create or replace function ninjin_private.nl_set_nickname(p_name text)
returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); p jsonb; v_name text;
begin
 p:=ninjin_private.nl_me();
 if coalesce((p->>'blocked')::boolean,false) then raise exception 'Restricted'; end if;
 v_name:=regexp_replace(p_name,'^\\s+|\\s+$','','g');
 if v_name is null or char_length(v_name) not between 1 and 32 or position('@' in v_name)>0 or v_name ~ '[[:cntrl:]]' or v_name ~ '^[[:space:]　]+$' then raise exception 'Invalid name'; end if;
 update ninjin_private.profiles set nickname=v_name,nickname_set=true where user_id=u and not blocked;
 if not found then raise exception 'Restricted'; end if;
end; $$;
