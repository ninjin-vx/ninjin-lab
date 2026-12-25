-- TEST PROJECT ONLY. All fixtures are synthetic and rolled back. Never run against production.
begin;
insert into auth.users(id,email,email_confirmed_at,aud,role,is_anonymous) values ('904b019a-9b36-4d9a-b81d-244ea099fa01','mute-test-admin@example.invalid',now(),'authenticated','authenticated',false),('904b019a-9b36-4d9a-b81d-244ea099fa02','mute-test-author@example.invalid',now(),'authenticated','authenticated',false),('904b019a-9b36-4d9a-b81d-244ea099fa03','mute-test-other@example.invalid',now(),'authenticated','authenticated',false);
insert into ninjin_private.profiles(user_id,nickname,nickname_set) values ('904b019a-9b36-4d9a-b81d-244ea099fa01','TEST admin',true),('904b019a-9b36-4d9a-b81d-244ea099fa02','TEST muted',true),('904b019a-9b36-4d9a-b81d-244ea099fa03','TEST other',true);
insert into ninjin_private.admins(user_id) values ('904b019a-9b36-4d9a-b81d-244ea099fa01');
insert into ninjin_private.tasks(id) values ('904b019a-9b36-4d9a-b81d-244ea099fa04');
insert into ninjin_private.comments(id,task_id,user_id,body) values ('904b019a-9b36-4d9a-b81d-244ea099fa05','904b019a-9b36-4d9a-b81d-244ea099fa04','904b019a-9b36-4d9a-b81d-244ea099fa02','muted before');
insert into ninjin_private.comments(id,task_id,user_id,body,parent_id) values ('904b019a-9b36-4d9a-b81d-244ea099fa06','904b019a-9b36-4d9a-b81d-244ea099fa04','904b019a-9b36-4d9a-b81d-244ea099fa03','visible reply','904b019a-9b36-4d9a-b81d-244ea099fa05');
reset role; set local role authenticated; select set_config('request.jwt.claims','{"sub":"904b019a-9b36-4d9a-b81d-244ea099fa01","role":"authenticated"}',true); select set_config('request.jwt.claim.sub','904b019a-9b36-4d9a-b81d-244ea099fa01',true);
select public.nl_set_muted_commenter('904b019a-9b36-4d9a-b81d-244ea099fa05',true);
do $$begin
 if (select count(*) from public.nl_muted_users() where user_id='904b019a-9b36-4d9a-b81d-244ea099fa02')<>1 then raise exception 'admin list'; end if;
 if not exists(select 1 from public.nl_comments_v4('904b019a-9b36-4d9a-b81d-244ea099fa04') where id='904b019a-9b36-4d9a-b81d-244ea099fa05' and author_muted and can_mute) then raise exception 'admin visibility'; end if;
end$$;
reset role; set local role authenticated; select set_config('request.jwt.claims','{"sub":"904b019a-9b36-4d9a-b81d-244ea099fa02","role":"authenticated"}',true); select set_config('request.jwt.claim.sub','904b019a-9b36-4d9a-b81d-244ea099fa02',true);
select public.nl_post_comment('904b019a-9b36-4d9a-b81d-244ea099fa04','muted after',null);
select public.nl_set_like('904b019a-9b36-4d9a-b81d-244ea099fa04',true);
do $$begin
 if (select count(*) from public.nl_comments_v4('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>3 then raise exception 'author visibility'; end if;
 if exists(select 1 from public.nl_comments_v4('904b019a-9b36-4d9a-b81d-244ea099fa04') where author_muted or can_mute) then raise exception 'author flags leaked'; end if;
 if public.nl_me() ? 'muted' then raise exception 'author status leaked'; end if;
 if (select comments from public.nl_summary(array['904b019a-9b36-4d9a-b81d-244ea099fa04'::uuid]))<>3 then raise exception 'author count'; end if;
end$$;
reset role; set local role authenticated; select set_config('request.jwt.claims','{"sub":"904b019a-9b36-4d9a-b81d-244ea099fa03","role":"authenticated"}',true); select set_config('request.jwt.claim.sub','904b019a-9b36-4d9a-b81d-244ea099fa03',true);
do $$begin
 if (select count(*) from public.nl_comments_v4('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>1 then raise exception 'other count'; end if;
 if not exists(select 1 from public.nl_comments_v4('904b019a-9b36-4d9a-b81d-244ea099fa04') where id='904b019a-9b36-4d9a-b81d-244ea099fa06' and parent_id is null and parent_name is null and not parent_deleted and not author_muted and not can_mute) then raise exception 'parent leak'; end if;
 if (select count(*) from public.nl_comments_v3('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>1 or (select count(*) from public.nl_comments_v2('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>1 or (select count(*) from public.nl_comments('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>1 then raise exception 'legacy API leak'; end if;
 if (select comments from public.nl_summary(array['904b019a-9b36-4d9a-b81d-244ea099fa04'::uuid]))<>1 or (select likes from public.nl_summary(array['904b019a-9b36-4d9a-b81d-244ea099fa04'::uuid]))<>1 then raise exception 'other count / likes'; end if;
 begin perform public.nl_set_muted_user('904b019a-9b36-4d9a-b81d-244ea099fa02',false); raise exception 'unexpected mutation'; exception when others then if sqlerrm<>'Not permitted' then raise; end if; end;
 begin perform public.nl_muted_users(); raise exception 'unexpected admin list'; exception when others then if sqlerrm<>'Not permitted' then raise; end if; end;
 begin perform public.nl_post_comment('904b019a-9b36-4d9a-b81d-244ea099fa04','guess','904b019a-9b36-4d9a-b81d-244ea099fa05'); raise exception 'unexpected reply'; exception when others then if sqlerrm<>'Invalid reply' then raise; end if; end;
end$$;
reset role; set local role anon; select set_config('request.jwt.claims','{"role":"anon"}',true); select set_config('request.jwt.claim.sub','',true);
do $$begin
 if (select count(*) from public.nl_comments_v4('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>1 or (select count(*) from public.nl_comments_v3('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>1 or (select count(*) from public.nl_comments_v2('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>1 or (select count(*) from public.nl_comments('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>1 then raise exception 'guest API leak'; end if;
 if (select comments from public.nl_summary(array['904b019a-9b36-4d9a-b81d-244ea099fa04'::uuid]))<>1 then raise exception 'guest count'; end if;
 if has_function_privilege('anon','public.nl_muted_users()','execute') or has_function_privilege('anon','public.nl_set_muted_user(uuid,boolean)','execute') then raise exception 'guest grants'; end if;
end$$;
reset role; set local role authenticated; select set_config('request.jwt.claims','{"sub":"904b019a-9b36-4d9a-b81d-244ea099fa01","role":"authenticated"}',true); select set_config('request.jwt.claim.sub','904b019a-9b36-4d9a-b81d-244ea099fa01',true);
select public.nl_set_muted_user('904b019a-9b36-4d9a-b81d-244ea099fa02',false);
reset role; set local role authenticated; select set_config('request.jwt.claims','{"sub":"904b019a-9b36-4d9a-b81d-244ea099fa03","role":"authenticated"}',true); select set_config('request.jwt.claim.sub','904b019a-9b36-4d9a-b81d-244ea099fa03',true);
do $$begin
 if (select count(*) from public.nl_comments_v4('904b019a-9b36-4d9a-b81d-244ea099fa04'))<>3 or (select comments from public.nl_summary(array['904b019a-9b36-4d9a-b81d-244ea099fa04'::uuid]))<>3 then raise exception 'unmute failed'; end if;
end$$;
reset role;
select 'PASS: admin, author, other user, guest, legacy RPCs, counts, likes, parent masking, unauthorized mutation, and unmute' as result;
rollback;