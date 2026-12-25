begin;
insert into auth.users(id,email,email_confirmed_at) values
('fb100003-0000-4000-8000-000000000001','deletion-test-a@example.invalid',now()),
('fb100003-0000-4000-8000-000000000002','deletion-test-b@example.invalid',now());
insert into ninjin_private.tasks(id,active) values('fb200003-0000-4000-8000-000000000001',true);
set local role authenticated;
select set_config('request.jwt.claim.sub','fb100003-0000-4000-8000-000000000001',true);
do $$ declare t uuid:='fb200003-0000-4000-8000-000000000001'; c uuid; r uuid; begin
 perform public.nl_set_nickname('Deletion tester');
 c:=public.nl_post_comment(t,'private after deletion',null);
 r:=public.nl_post_comment(t,'[deleted]',c);
 perform set_config('request.jwt.claim.sub','fb100003-0000-4000-8000-000000000002',true);
 perform public.nl_set_nickname('Other tester');
 begin perform public.nl_delete_comment(c);raise exception 'Unexpected deletion' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Not permitted' then raise;end if;end;
 perform set_config('request.jwt.claim.sub','fb100003-0000-4000-8000-000000000001',true);
 perform public.nl_delete_comment(c);
 if not exists(select 1 from public.nl_comments_v2(t,0) where id=c and deleted and body is null and nickname is null and not own) then raise exception 'Deleted placeholder wrong';end if;
 if not exists(select 1 from public.nl_comments_v2(t,0) where id=r and not deleted and body='[deleted]' and parent_deleted and parent_name is null and own) then raise exception 'Reply to deleted parent wrong';end if;
 if (select comments from public.nl_summary(array[t]))<>1 then raise exception 'Deleted comment counted';end if;
 begin perform public.nl_post_comment(t,'not allowed',c);raise exception 'Unexpected reply' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Invalid reply' then raise;end if;end;
 begin perform public.nl_edit_comment(c,'not allowed');raise exception 'Unexpected edit' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Not permitted' then raise;end if;end;
end $$;
reset role;
set local role anon;
select set_config('request.jwt.claim.sub','',true);
do $$ declare t uuid:='fb200003-0000-4000-8000-000000000001';begin
 if (select count(*) from public.nl_comments_v2(t,0))<>2 or not exists(select 1 from public.nl_comments_v2(t,0) where deleted and body is null and nickname is null and not own) then raise exception 'Guest placeholder wrong';end if;
 if exists(select 1 from public.nl_comments_v2(t,0) where own) then raise exception 'Guest ownership wrong';end if;
end $$;
reset role;
select 'PASS: deleted placeholders, redaction, replies, counts, permissions' result;
rollback;