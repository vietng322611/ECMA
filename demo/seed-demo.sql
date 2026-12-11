set client_encoding = 'UTF8';
set standard_conforming_strings = on;

-- tables

create table if not exists users (
    id uuid not null default gen_random_uuid(),
    username varchar(20) not null,
    password_hash varchar(500) not null,
    security_stamp varchar(100) not null,
    full_name varchar(100) not null,
    role integer not null,
    status integer not null,
    created_at timestamptz not null,
    constraint pk_users primary key (id)
);

create table if not exists events (
    id uuid not null,
    owner_id uuid not null,
    type integer not null,
    title varchar(100) not null,
    description varchar(3000) not null,
    location varchar(200) not null,
    start_at timestamptz not null,
    end_at timestamptz not null,
    capacity integer not null,
    status integer not null,
    created_at timestamptz not null,
    is_deleted boolean not null,
    cancelled_at timestamptz,
    cancelled_by uuid,
    cancel_reason varchar(200),
    constraint pk_events primary key (id),
    constraint ck_events_cancellation check ((status = 2) = (cancelled_at is not null and cancelled_by is not null and cancel_reason is not null)),
    constraint ck_events_capacity check (capacity between 1 and 10000),
    constraint ck_events_minute_precision check (date_trunc('minute', start_at) = start_at and date_trunc('minute', end_at) = end_at),
    constraint ck_events_not_published_deleted check (not (status = 1 and is_deleted)),
    constraint ck_events_status check (status in (0, 1, 2)),
    constraint ck_events_time check (end_at >= start_at + interval '5 minutes' and end_at <= start_at + interval '30 days'),
    constraint ck_events_type check (type in (0, 1)),
    constraint fk_events_owner foreign key (owner_id) references users (id) on delete restrict,
    constraint fk_events_cancelled_by foreign key (cancelled_by) references users (id) on delete restrict
);

create table if not exists agenda_items (
    id uuid not null,
    event_id uuid not null,
    title varchar(100) not null,
    content varchar(1000),
    start_at timestamptz not null,
    end_at timestamptz not null,
    constraint pk_agenda_items primary key (id),
    constraint ck_agenda_min_duration check (end_at >= start_at + interval '5 minutes'),
    constraint ck_agenda_minute_precision check (date_trunc('minute', start_at) = start_at and date_trunc('minute', end_at) = end_at),
    constraint "FK_agenda_items_events_event_id" foreign key (event_id) references events (id) on delete cascade
);

create table if not exists registrations (
    id uuid not null,
    event_id uuid not null,
    user_id uuid not null,
    code varchar(16) not null,
    status integer not null,
    registered_at timestamptz not null,
    cancel_source integer,
    cancelled_at timestamptz,
    cancel_reason varchar(200),
    cancelled_by uuid,
    checked_in_at timestamptz,
    checked_in_by uuid,
    constraint pk_registrations primary key (id),
    constraint ck_registrations_cancel_source check (cancel_source is null or cancel_source in (0, 1, 2)),
    constraint ck_registrations_cancellation check (
        (status = 1) = (cancel_source is not null and cancelled_at is not null and cancelled_by is not null and cancel_reason is not null)
        and (status = 0) = (cancel_source is null and cancelled_at is null and cancelled_by is null and cancel_reason is null)
    ),
    constraint ck_registrations_check_in check ((checked_in_at is null) = (checked_in_by is null) and (checked_in_at is null or status = 0)),
    constraint ck_registrations_code check (code ~ '^REG-[A-Z0-9]{12}$'),
    constraint ck_registrations_status check (status in (0, 1)),
    constraint fk_registrations_event foreign key (event_id) references events (id) on delete restrict,
    constraint fk_registrations_user foreign key (user_id) references users (id) on delete restrict,
    constraint fk_registrations_cancelled_by foreign key (cancelled_by) references users (id) on delete restrict,
    constraint fk_registrations_checked_in_by foreign key (checked_in_by) references users (id) on delete restrict
);

create unique index if not exists uq_users_username on users (username);
create index if not exists ix_events_created on events (created_at);
create index if not exists ix_events_owner_created on events (owner_id, created_at);
create index if not exists "IX_events_cancelled_by" on events (cancelled_by);
create index if not exists ix_agenda_event_start on agenda_items (event_id, start_at);
create index if not exists ix_registrations_event_registered on registrations (event_id, registered_at);
create index if not exists ix_registrations_user_registered on registrations (user_id, registered_at);
create index if not exists "IX_registrations_cancelled_by" on registrations (cancelled_by);
create index if not exists "IX_registrations_checked_in_by" on registrations (checked_in_by);
create unique index if not exists uq_registrations_code on registrations (code);
create unique index if not exists uq_registrations_event_user on registrations (event_id, user_id);

-- clean previous demo data

delete from registrations
where event_id in (select id from events where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003'))
   or user_id in (select id from users where username like 'demo\_%');

delete from agenda_items
where event_id in (select id from events where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003'));

delete from events
where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003');

delete from users where username like 'demo\_%';

-- users

insert into users (id, username, password_hash, security_stamp, full_name, role, status, created_at) values
('10000000-0000-4000-8000-000000000001', 'demo_admin', 'AQAAAAIAAzRQAAAAENhvjnZ5IahisqcznlYhbL0aMUofitdkOdeqOErm2b6trDm78X2KK7aa8o0OQnJKPw==', replace(gen_random_uuid()::text, '-', ''), 'Quản trị viên Demo', 2, 0, now() - interval '120 days'),
('10000000-0000-4000-8000-000000000002', 'demo_admin_2', 'AQAAAAIAAzRQAAAAENhvjnZ5IahisqcznlYhbL0aMUofitdkOdeqOErm2b6trDm78X2KK7aa8o0OQnJKPw==', replace(gen_random_uuid()::text, '-', ''), 'Quản trị viên Dự phòng', 2, 0, now() - interval '118 days'),
('30000000-0000-4000-8000-000000000001', 'demo_organizer_1', 'AQAAAAIAAzRQAAAAEG0RrOQJmQSGWuWiPidRSBl8MP+jyo+uG3Ju0iBPeyFj4Yy0Ck3LR+EocGDbWj8lgQ==', replace(gen_random_uuid()::text, '-', ''), 'Nguyễn Minh Anh', 1, 0, now() - interval '115 days'),
('30000000-0000-4000-8000-000000000002', 'demo_organizer_2', 'AQAAAAIAAzRQAAAAEG0RrOQJmQSGWuWiPidRSBl8MP+jyo+uG3Ju0iBPeyFj4Yy0Ck3LR+EocGDbWj8lgQ==', replace(gen_random_uuid()::text, '-', ''), 'Trần Thu Hà', 1, 0, now() - interval '112 days'),
('30000000-0000-4000-8000-000000000003', 'demo_organizer_3', 'AQAAAAIAAzRQAAAAEG0RrOQJmQSGWuWiPidRSBl8MP+jyo+uG3Ju0iBPeyFj4Yy0Ck3LR+EocGDbWj8lgQ==', replace(gen_random_uuid()::text, '-', ''), 'Phan Quốc Vinh', 1, 0, now() - interval '110 days');

insert into users (id, username, password_hash, security_stamp, full_name, role, status, created_at)
select md5('demo-user-' || i)::uuid,
       'demo_att_' || lpad(i::text, 2, '0'),
       'AQAAAAIAAzRQAAAAEA/6ZNM6YeN7cuyGW444TMCY76GMXBNEFCsBKgp89fI6AV3O1FTh/3+k6bFDcRlEaQ==',
       replace(gen_random_uuid()::text, '-', ''),
       (array['Nguyễn', 'Trần', 'Lê', 'Phạm', 'Hoàng', 'Vũ', 'Đặng', 'Bùi', 'Đỗ', 'Ngô'])[1 + (i * 3) % 10]
           || ' ' || (array['Văn An', 'Thị Bình', 'Minh Châu', 'Quốc Cường', 'Thu Dung', 'Hải Đăng', 'Ngọc Hà', 'Tuấn Kiệt'])[1 + (i * 5) % 8],
       0, 0,
       now() - make_interval(days => 100 - i)
from generate_series(1, 45) i;

-- events

insert into events (id, owner_id, type, title, description, location, start_at, end_at, capacity, status, created_at, is_deleted, cancelled_at, cancelled_by, cancel_reason)
with cal as (
    select d::date as day
    from generate_series(date_trunc('month', now())::date,
                         (date_trunc('month', now()) + interval '1 month - 1 day')::date,
                         interval '1 day') d
), slots as (
    select c.day, s.n as slot
    from cal c
    cross join lateral generate_series(1, 2 + abs(hashtextextended('count' || c.day, 0)) % 3) s(n)
), base as (
    select sl.day, sl.slot,
           case when sl.day = current_date and sl.slot = 1 then date_trunc('hour', now()) - interval '2 hours'
                when sl.day = current_date and sl.slot = 2 then date_trunc('hour', now()) - interval '1 hour'
                else sl.day + (array['08:00', '09:30', '14:00', '15:30', '18:00'])[1 + (abs(hashtextextended('t' || sl.day || sl.slot, 0)) % 5)::int]::time
           end as start_at,
           case when sl.day = current_date and sl.slot = 1 then 6
                when sl.day = current_date and sl.slot = 2 then 5
                else 2 + (abs(hashtextextended('days' || sl.day || sl.slot, 0)) % 6)::int
           end as hours,
           (abs(hashtextextended('kind' || sl.day || sl.slot, 0)) % 3) = 0 as is_conf,
           (80 + abs(hashtextextended('cap' || sl.day || sl.slot, 0)) % 220)::int as capacity,
           (abs(hashtextextended('tix' || sl.day || sl.slot, 0)) % 10)::int as tix,
           (array['30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003']::uuid[])[1 + (abs(hashtextextended('own' || sl.day || sl.slot, 0)) % 3)::int] as owner_id
    from slots sl
), shaped as (
    select b.*,
           b.start_at + make_interval(hours => b.hours) as end_at,
           least(b.start_at - make_interval(days => 10 + (abs(hashtextextended('cr' || b.day || b.slot, 0)) % 15)::int),
                 now() - interval '2 hours') as created_at
    from base b
), ranked as (
    select s.*, row_number() over (order by s.start_at, s.slot) as k from shaped s
), decided as (
    select r.*,
           case when r.end_at <= now() then 1
                when r.start_at <= now() then 1
                when r.k % 23 = 7 then 2
                when r.k % 17 = 5 then 2
                when r.k % 11 = 0 then 0
                when r.k % 29 = 3 then 0
                else 1 end as st
    from ranked r
)
select md5('event-' || d.day || '-' || d.slot)::uuid,
       d.owner_id,
       case when d.is_conf then 1 else 0 end,
       case when d.is_conf
            then 'Hội nghị ' || (array['chuyển đổi số trong giáo dục', 'trí tuệ nhân tạo ứng dụng', 'an toàn thông tin doanh nghiệp', 'kinh tế số và thương mại điện tử', 'công nghệ chuỗi khối', 'dữ liệu lớn và phân tích', 'điện toán đám mây', 'khởi nghiệp đổi mới sáng tạo', 'thành phố thông minh', 'năng lượng tái tạo'])[1 + d.tix % 10]
            else (array['Hội thảo kỹ thuật phần mềm', 'Workshop thiết kế sản phẩm', 'Seminar kiến trúc hệ thống', 'Meetup cộng đồng lập trình', 'Tọa đàm kỹ năng nghề nghiệp', 'Lớp học trực tuyến mở', 'Cuộc thi lập trình', 'Ngày hội tuyển dụng công nghệ'])[1 + d.tix % 8]
                 || ' - Phiên ' || d.slot
       end,
       case when d.is_conf then 'Chương trình quy tụ các chuyên gia, diễn giả và cộng đồng quan tâm đến '
                 || (array['chuyển đổi số trong giáo dục', 'trí tuệ nhân tạo ứng dụng', 'an toàn thông tin doanh nghiệp', 'kinh tế số và thương mại điện tử', 'công nghệ chuỗi khối', 'dữ liệu lớn và phân tích', 'điện toán đám mây', 'khởi nghiệp đổi mới sáng tạo', 'thành phố thông minh', 'năng lượng tái tạo'])[1 + d.tix % 10]
            else 'Buổi sinh hoạt chuyên đề dành cho người làm công nghệ, tập trung vào '
                 || (array['kỹ thuật phần mềm', 'thiết kế sản phẩm', 'kiến trúc hệ thống', 'cộng đồng lập trình', 'kỹ năng nghề nghiệp', 'học trực tuyến', 'lập trình thi đấu', 'tuyển dụng công nghệ'])[1 + d.tix % 8]
       end || ' Nội dung gồm báo cáo chuyên đề, thảo luận nhóm và phần hỏi đáp với diễn giả.',
       (array['Trung tâm Hội nghị Quốc gia, Hà Nội', 'Khách sạn Rex, TP. Hồ Chí Minh', 'Đại học Bách khoa Hà Nội', 'Trung tâm Đổi mới Sáng tạo, Đà Nẵng', 'Innovation Hub, TP. Thủ Đức', 'Cung Văn hóa Hữu nghị Việt Xô', 'Khách sạn Melia, Hà Nội', 'Trường Đại học Cần Thơ'])[1 + (abs(hashtextextended('loc' || d.day || d.slot, 0)) % 8)::int],
       d.start_at,
       d.end_at,
       d.capacity,
       d.st,
       d.created_at,
       d.st = 0 and d.k % 29 = 3,
       case when d.st = 2 then d.start_at - interval '3 days' end,
       case when d.st = 2 then d.owner_id end,
       case when d.st = 2 then (array['Trùng lịch với sự kiện khác', 'Diễn giả chính không thể tham dự', 'Điều kiện tổ chức không đảm bảo', 'Số lượng đăng ký quá thấp'])[1 + (abs(hashtextextended('why' || d.day || d.slot, 0)) % 4)::int] end
from decided d;

-- agenda

insert into agenda_items (id, event_id, title, content, start_at, end_at)
select md5('agenda-' || e.id || i)::uuid,
       e.id,
       (array['Khai mạc và giới thiệu chương trình', 'Phiên báo cáo chính', 'Tọa đàm và hỏi đáp', 'Tổng kết và bế mạc'])[i],
       null,
       e.start_at + make_interval(mins => (i - 1) * 90),
       e.start_at + make_interval(mins => (i - 1) * 90 + 50)
from events e
cross join generate_series(1, 4) i
where e.type = 1
  and e.owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003')
  and e.start_at + make_interval(mins => (i - 1) * 90 + 50) <= e.end_at;

-- registrations

insert into registrations (id, event_id, user_id, code, status, registered_at, cancel_source, cancelled_at, cancel_reason, cancelled_by, checked_in_at, checked_in_by)
with pairs as (
    select e.id as event_id, e.owner_id, e.start_at,
           u.id as user_id,
           abs(hashtextextended('reg' || e.id || u.id, 0)) as hv
    from events e
    join users u on u.role = 0 and u.status = 0 and u.username like 'demo\_%'
    where e.status = 1
      and e.owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003')
      and abs(hashtextextended('reg' || e.id || u.id, 0)) % 100 < 45
), shaped as (
    select p.*,
           p.start_at - make_interval(days => 3 + (p.hv % 18)::int) as registered_at,
           (p.hv % 100) < 12 as is_cancelled,
           (p.hv % 3)::int as source,
           p.start_at + make_interval(mins => (p.hv % 90)::int) <= now() as is_checked_in
    from pairs p
)
select md5('registration-' || s.event_id || s.user_id)::uuid,
       s.event_id,
       s.user_id,
       'REG-' || upper(substr(md5('code' || s.event_id || s.user_id), 1, 12)),
       case when s.is_cancelled then 1 else 0 end,
       s.registered_at,
       case when s.is_cancelled then s.source end,
       case when s.is_cancelled then s.start_at - interval '1 day' end,
       case when s.is_cancelled then (array['Bận việc đột xuất', 'Thay đổi kế hoạch cá nhân', 'Không thu xếp được thời gian'])[1 + s.source] end,
       case when s.is_cancelled then case when s.source = 0 then s.user_id else s.owner_id end end,
       case when not s.is_cancelled and s.is_checked_in and s.hv % 100 < 65 then s.start_at + make_interval(mins => (s.hv % 90)::int) end,
       case when not s.is_cancelled and s.is_checked_in and s.hv % 100 < 65 then s.owner_id end
from shaped s;
