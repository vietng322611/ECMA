set client_encoding = 'UTF8';
set standard_conforming_strings = on;

-- delete old demo_* seed data

delete from registrations
where event_id in (select id from events where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003'))
   or user_id in (select id from users where username like 'demo\_%');

delete from agenda_items
where event_id in (select id from events where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003'));

delete from events
where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003');

delete from users where username like 'demo\_%';

-- delete black-box test fixture data, including mutation left by tests
-- test usernames: fixed accounts + tester01/abcd created by AUTH test cases

delete from registrations
where user_id in (select id from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd'))
   or cancelled_by in (select id from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd'))
   or checked_in_by in (select id from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd'))
   or event_id in (select id from events where owner_id in (select id from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd'))
                                    or cancelled_by in (select id from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd')));

delete from agenda_items
where event_id in (select id from events where owner_id in (select id from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd'))
                                    or cancelled_by in (select id from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd')));

delete from events
where owner_id in (select id from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd'))
   or cancelled_by in (select id from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd'));

delete from users where username in ('admin01', 'admin02', 'org01', 'org02', 'att01', 'att02', 'att03', 'att04', 'att05', 'inactive01', 'tester01', 'abcd');
