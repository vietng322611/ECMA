delete from registrations
where event_id in (select id from events where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003'))
   or user_id in (select id from users where username like 'demo\_%');

delete from agenda_items
where event_id in (select id from events where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003'));

delete from events
where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003');

delete from users where username like 'demo\_%';
