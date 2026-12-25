begin;
-- Synthetic identities and task: rolled back even on success, no existing rows updated.
insert into auth.users(id,email,email_confirmed_at) values
('fb100002-0000-4000-8000-000000000001','nickname-test-a@example.invalid',now()),
('fb100002-0000-4000-8000-000000000002','nickname-test-b@example.invalid',now());
insert into ninjin_private.tasks(id,active) values('fb200002-0000-4000-8000-000000000001',true);
set local role anon;
do $$ begin
 if (select count(*) from public.nl_summary(array['fb200002-0000-4000-8000-000000000001'::uuid]))<>1 then raise exception 'Guest read failed';end if;
 if has_function_privilege(current_user,'public.nl_set_nickname(text)','execute') then raise exception 'Guest can set name';end if;
end $$;
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub','fb100002-0000-4000-8000-000000000001',true);
do $$ declare t uuid:='fb200002-0000-4000-8000-000000000001'; c uuid; r uuid; begin
 if (public.nl_me()->>'nickname_set')::boolean is distinct from false then raise exception 'Default name is marked configured';end if;
 begin perform public.nl_set_like(t,true);raise exception 'UNEXPECTED permitted like' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Username required' then raise; end if;end;
 begin perform public.nl_post_comment(t,'not allowed',null);raise exception 'UNEXPECTED permitted post' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Username required' then raise; end if;end;
 begin perform public.nl_set_nickname(' ');raise exception 'UNEXPECTED permitted empty' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Invalid name' then raise; end if;end;
 begin perform public.nl_set_nickname('email@example.invalid');raise exception 'UNEXPECTED permitted email' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Invalid name' then raise; end if;end;
 begin perform public.nl_set_nickname(repeat('字',33));raise exception 'UNEXPECTED permitted long' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Invalid name' then raise; end if;end;
 perform public.nl_set_nickname('にんじん测试');
 if (public.nl_me()->>'nickname_set')::boolean is distinct from true or public.nl_me()->>'nickname'<>'にんじん测试' then raise exception 'Set name failed';end if;
 perform public.nl_set_like(t,true);perform public.nl_set_like(t,true);
 if not exists(select 1 from public.nl_summary(array[t]) where likes=1 and liked) then raise exception 'Like dedup failed';end if;
 c:=public.nl_post_comment(t,'test',null);
 r:=public.nl_post_comment(t,'reply',c);
 begin perform public.nl_set_nickname('New Name');raise exception 'UNEXPECTED permitted rename' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Username already set' then raise; end if;end;
 begin perform public.nl_set_nickname('にんじん测试');raise exception 'UNEXPECTED permitted second set' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Username already set' then raise; end if;end;
 if not exists(select 1 from public.nl_comments(t,0) where id=c and nickname='にんじん测试' and own) or not exists(select 1 from public.nl_comments(t,0) where id=r and parent_name='にんじん测试') then raise exception 'Existing username changed';end if;
 perform set_config('request.jwt.claim.sub','fb100002-0000-4000-8000-000000000002',true);
 perform public.nl_set_nickname('Other User');
 begin perform public.nl_edit_comment(c,'not mine');raise exception 'UNEXPECTED permitted edit' using errcode='XX000';exception when raise_exception then if sqlerrm<>'Not permitted' then raise;end if;end;
 perform set_config('request.jwt.claim.sub','fb100002-0000-4000-8000-000000000001',true);
 perform public.nl_set_like(t,false);
 perform public.nl_edit_comment(c,'edited');
 perform public.nl_delete_comment(r);
 if not exists(select 1 from public.nl_comments(t,0) where id=c and nickname='にんじん测试' and body='edited') then raise exception 'Edit failed';end if;
end $$;
reset role;
select 'PASS: name required, validation, immutable username, existing feedback, ownership' result;
rollback;