begin;
do $ begin if exists(select 1 from ninjin_private.tasks) then raise exception 'Run only on an empty test registry'; end if; end $;
insert into auth.users(id,email,email_confirmed_at) values
('fb100001-0000-4000-8000-000000000001','feedback-test-a@example.invalid',now()),
('fb100001-0000-4000-8000-000000000002','feedback-test-b@example.invalid',now());
set local role service_role;
select public.nl_sync_tasks(array['fb200001-0000-4000-8000-000000000001'::uuid,'fb200001-0000-4000-8000-000000000002'::uuid]);
reset role;
set local role anon;
do $$ begin
 if (select count(*) from public.nl_summary(array['fb200001-0000-4000-8000-000000000001'::uuid]))<>1 then raise exception 'Guest read failed';end if;
 if has_function_privilege(current_user,'public.nl_set_like(uuid,boolean)','execute') or has_function_privilege(current_user,'public.nl_post_comment(uuid,text,uuid)','execute') or has_table_privilege(current_user,'ninjin_private.likes','select') then raise exception 'Guest privileges unsafe';end if;
end $$;
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub','fb100001-0000-4000-8000-000000000001',true);
do $$ declare t uuid:='fb200001-0000-4000-8000-000000000001';c uuid;r uuid;begin
 if has_function_privilege(current_user,'public.nl_sync_tasks(uuid[])','execute') or has_table_privilege(current_user,'ninjin_private.comments','select') then raise exception 'Client privileges unsafe';end if;
 perform public.nl_set_nickname('Feedback test A');
 perform public.nl_set_like(t,true);perform public.nl_set_like(t,true);
 if not exists(select 1 from public.nl_summary(array[t]) where likes=1 and liked) then raise exception 'Dedup failed';end if;
 perform public.nl_set_like(t,false);
 if not exists(select 1 from public.nl_summary(array[t]) where likes=0 and not liked) then raise exception 'Unlike failed';end if;
 c:=public.nl_post_comment(t,'integration test',null);
 r:=public.nl_post_comment(t,'reply test',c);
 perform public.nl_edit_comment(c,'edited');
 if not exists(select 1 from public.nl_comments(t,0) where id=c and own and body='edited') then raise exception 'Edit failed';end if;
 if not exists(select 1 from public.nl_comments(t,0) where id=r and parent_id=c) then raise exception 'Reply failed';end if;
 perform set_config('request.jwt.claim.sub','fb100001-0000-4000-8000-000000000002',true);
 perform public.nl_set_nickname('Feedback test B');
 begin perform public.nl_edit_comment(c,'not mine');raise exception 'UNEXPECTED permitted edit' using errcode='XX000';exception when raise_exception then null;end;
 begin perform public.nl_delete_comment(c);raise exception 'UNEXPECTED permitted delete' using errcode='XX000';exception when raise_exception then null;end;
 begin perform public.nl_set_priority(t,2::smallint);raise exception 'UNEXPECTED permitted priority' using errcode='XX000';exception when raise_exception then null;end;
 perform set_config('request.jwt.claim.sub','fb100001-0000-4000-8000-000000000001',true);
 perform public.nl_delete_comment(r);
 if exists(select 1 from public.nl_comments(t,0) where id=r) then raise exception 'Delete failed';end if;
end $$;
reset role;
select 'PASS: guest, UUID registry, likes, replies, edit, delete, ownership, admin isolation' as result;
rollback;
