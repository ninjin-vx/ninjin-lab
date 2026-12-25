begin;
insert into auth.users(id,email,email_confirmed_at) values
('fb100004-0000-4000-8000-000000000001','avatar-test-a@example.invalid',now()),
('fb100004-0000-4000-8000-000000000002','avatar-test-b@example.invalid',now());
insert into ninjin_private.tasks(id,active) values('fb200004-0000-4000-8000-000000000001',true);
set local role authenticated;
select set_config('request.jwt.claim.sub','fb100004-0000-4000-8000-000000000001',true);
do $$ declare t uuid:='fb200004-0000-4000-8000-000000000001'; a text; b text; c uuid; begin
 a:=(public.nl_me()->>'avatar_key')||'.webp';
 if a is null or ninjin_private.avatar_access(a,true) then raise exception 'Unnamed user allowed to upload';end if;
 perform public.nl_set_nickname('Avatar tester A');
 if not ninjin_private.avatar_access(a,true) or not ninjin_private.avatar_access(a,false) then raise exception 'Owner denied';end if;
 if ninjin_private.avatar_access(a||'/extra.webp',true) or ninjin_private.avatar_access(replace(a,'.webp','.png'),true) then raise exception 'Multiple files allowed';end if;
 c:=public.nl_post_comment(t,'comment',null);
 if not exists(select 1 from public.nl_comments_v3(t,0) where id=c and avatar_path is null and not deleted and own) then raise exception 'Default avatar wrong';end if;
 perform set_config('request.jwt.claim.sub','fb100004-0000-4000-8000-000000000002',true);
 perform public.nl_set_nickname('Avatar tester B');
 b:=(public.nl_me()->>'avatar_key')||'.webp';
 if a=b or ninjin_private.avatar_access(a,true) or ninjin_private.avatar_access(a,false) or not ninjin_private.avatar_access(b,true) then raise exception 'Cross-account access';end if;
 perform set_config('request.jwt.claim.sub','fb100004-0000-4000-8000-000000000001',true);
 perform public.nl_delete_comment(c);
 if not exists(select 1 from public.nl_comments_v3(t,0) where id=c and deleted and avatar_path is null and avatar_version is null and nickname is null and body is null) then raise exception 'Deleted comment leaks avatar';end if;
end $$;
reset role;
update ninjin_private.profiles set blocked=true where user_id='fb100004-0000-4000-8000-000000000001';
set local role authenticated;
do $$ declare a text;begin a:=(public.nl_me()->>'avatar_key')||'.webp';if ninjin_private.avatar_access(a,true) or not ninjin_private.avatar_access(a,false) then raise exception 'Blocked account upload/remove permissions wrong';end if;end $$;
reset role;
set local role anon;
select set_config('request.jwt.claim.sub','',true);
do $$ begin
 if has_function_privilege(current_user,'ninjin_private.avatar_access(text,boolean)','execute') then raise exception 'Anon avatar write helper exposed';end if;
 if not exists(select 1 from public.nl_comments_v3('fb200004-0000-4000-8000-000000000001'::uuid,0) where deleted and nickname is null and avatar_path is null and not own) then raise exception 'Anon deletion wrong';end if;
end $$;
reset role;
do $$ begin
 if not exists(select 1 from storage.buckets where id='ninjin-avatars' and public and file_size_limit=32768 and allowed_mime_types=array['image/webp']::text[]) then raise exception 'Bucket limits wrong';end if;
 if (select count(*) from pg_policies where schemaname='storage' and tablename='objects' and policyname in ('ninjin_avatar_select','ninjin_avatar_insert','ninjin_avatar_update','ninjin_avatar_delete'))<>4 then raise exception 'Missing storage policies';end if;
end $$;
select 'PASS: avatar path isolation, bucket limits, blocked users, guest reads, deleted comment privacy' result;
rollback;