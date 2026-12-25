create or replace function ninjin_private.nl_set_nickname(p_name text)
returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); p jsonb; v_name text;
begin
 p:=ninjin_private.nl_me();
 if coalesce((p->>'blocked')::boolean,false) then raise exception 'Restricted'; end if;
 if coalesce((p->>'nickname_set')::boolean,false) then raise exception 'Username already set'; end if;
 v_name:=regexp_replace(p_name,'^\\s+|\\s+$','','g');
 if v_name is null or char_length(v_name) not between 1 and 32 or position('@' in v_name)>0 or v_name ~ '[[:cntrl:]]' or v_name ~ '^[[:space:]　]+$' then raise exception 'Invalid name'; end if;
 update ninjin_private.profiles set nickname=v_name,nickname_set=true where user_id=u and not blocked and not nickname_set;
 if not found then raise exception 'Username already set'; end if;
end; $$;
