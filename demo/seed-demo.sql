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

-- clean previous demo data (old demo_* seed)

delete from registrations
where event_id in (select id from events where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003'))
   or user_id in (select id from users where username like 'demo\_%');

delete from agenda_items
where event_id in (select id from events where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003'));

delete from events
where owner_id in ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003');

delete from users where username like 'demo\_%';

-- clean previous black-box test fixture data, including mutation left by tests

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

-- test accounts (password: Passw0rd1)

insert into users (id, username, password_hash, security_stamp, full_name, role, status, created_at) values
('11111111-1111-4111-8111-111111111111', 'admin01', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Quản trị viên Một', 2, 0, now() - interval '120 days'),
('11111111-1111-4111-8111-111111111112', 'admin02', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Quản trị viên Hai', 2, 0, now() - interval '118 days'),
('22222222-2222-4222-8222-222222222221', 'org01', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Nguyễn Minh Anh', 1, 0, now() - interval '115 days'),
('22222222-2222-4222-8222-222222222222', 'org02', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Trần Thu Hà', 1, 0, now() - interval '112 days'),
('33333333-3333-4333-8333-333333333331', 'att01', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Lê Văn An', 0, 0, now() - interval '110 days'),
('33333333-3333-4333-8333-333333333332', 'att02', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Phạm Thị Bình', 0, 0, now() - interval '108 days'),
('33333333-3333-4333-8333-333333333333', 'att03', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Hoàng Văn Cường', 0, 0, now() - interval '106 days'),
('33333333-3333-4333-8333-333333333334', 'att04', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Đỗ Thị Dung', 0, 0, now() - interval '104 days'),
('33333333-3333-4333-8333-333333333335', 'att05', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Vũ Văn Đăng', 0, 0, now() - interval '102 days'),
('33333333-3333-4333-8333-333333333339', 'inactive01', 'AQAAAAIAAzRQAAAAEC8avPCWgzZ05S2yUyrsFeIHrZgZAaojw+Ix7onEPp4SU047Ofe335U8IiWrjUfarg==', replace(gen_random_uuid()::text, '-', ''), 'Bùi Thị Em', 0, 1, now() - interval '100 days');

-- events

with base as (
    select
        (date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh') as d0,
        ((date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') + interval '1 day') at time zone 'Asia/Ho_Chi_Minh') as d1,
        ((date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') + interval '2 days') at time zone 'Asia/Ho_Chi_Minh') as d2,
        ((date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') + interval '3 days') at time zone 'Asia/Ho_Chi_Minh') as d3,
        ((date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') + interval '4 days') at time zone 'Asia/Ho_Chi_Minh') as d4,
        ((date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') + interval '5 days') at time zone 'Asia/Ho_Chi_Minh') as d5,
        ((date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') + interval '6 days') at time zone 'Asia/Ho_Chi_Minh') as d6,
        ((date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') + interval '7 days') at time zone 'Asia/Ho_Chi_Minh') as d7,
        ((date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') + interval '8 days') at time zone 'Asia/Ho_Chi_Minh') as d8
),
fixture as (
    -- org01: Draft Event, tomorrow 08:00-11:00
    select '0a000001-0000-4000-8000-000000000001'::uuid as id, '22222222-2222-4222-8222-222222222221'::uuid as owner_id,
           0 as type, 'Sự kiện Bản nháp Hợp lệ'::varchar(100) as title,
           'Sự kiện bản nháp dùng để kiểm thử công bố.'::varchar(3000) as description,
           'Trung tâm Hội nghị Quốc gia, Hà Nội'::varchar(200) as location,
           d1 + interval '8 hours' as start_at, d1 + interval '11 hours' as end_at, 100 as capacity, 0 as status,
           false as is_deleted, null::timestamptz as cancelled_at, null::uuid as cancelled_by, null::varchar(200) as cancel_reason
    from base
    union all
    -- org01: Draft Conference C1, tomorrow 08:00-12:00, no agenda
    select '0a000001-0000-4000-8000-000000000002'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           1, 'Hội nghị C1 - Lập trình', 'Hội nghị bản nháp chưa có chương trình.', 'Trung tâm Hội nghị Quốc gia, Hà Nội',
           d1 + interval '8 hours', d1 + interval '12 hours', 150, 0, false, null, null, null
    from base
    union all
    -- org01: Published Event capacity 100, tomorrow+2 09:00-12:00, 2 Confirmed registrations
    select '0a000001-0000-4000-8000-000000000003'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Hội thảo Sản phẩm (Sức chứa 100)', 'Sự kiện đã công bố dùng để kiểm thử chỉnh sửa và hủy.', 'Đại học Bách khoa Hà Nội',
           d2 + interval '9 hours', d2 + interval '12 hours', 100, 1, false, null, null, null
    from base
    union all
    -- org01: Published upcoming Event at Ho Chi Minh
    select '0a000001-0000-4000-8000-000000000004'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Hội thảo Chuyển đổi số Doanh nghiệp', 'Sự kiện tại Hồ Chí Minh dùng để kiểm thử tìm kiếm theo địa điểm.', 'Trung tâm Hội nghị, 123 Lê Lợi, TP. Hồ Chí Minh',
           d3 + interval '9 hours', d3 + interval '11 hours', 80, 1, false, null, null, null
    from base
    union all
    -- org01: Published upcoming Conference with valid agenda and touching-boundary items
    select '0a000001-0000-4000-8000-000000000005'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           1, 'Hội nghị Công nghệ Thường niên', 'Hội nghị đã công bố có chương trình hợp lệ.', 'Trung tâm Hội nghị Quốc gia, Hà Nội',
           d2 + interval '8 hours', d2 + interval '12 hours', 200, 1, false, null, null, null
    from base
    union all
    -- org01: Published upcoming full event (remaining seats = 0)
    select '0a000001-0000-4000-8000-000000000006'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện Đã đủ chỗ', 'Sự kiện đã công bố với sức chứa một và đã kín chỗ.', 'Trung tâm Hội nghị, Đà Nẵng',
           d4 + interval '9 hours', d4 + interval '11 hours', 1, 1, false, null, null, null
    from base
    union all
    -- org01: Published upcoming event starting at 00:00 UTC+7 tomorrow
    select '0a000001-0000-4000-8000-000000000007'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện Nửa đêm', 'Sự kiện bắt đầu đúng nửa đêm theo giờ Việt Nam.', 'Trung tâm Hội nghị, Cần Thơ',
           d1, d1 + interval '2 hours', 50, 1, false, null, null, null
    from base
    union all
    -- org01: E1, Published upcoming Event capacity 2
    select '0a000001-0000-4000-8000-000000000008'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện E1', 'Sự kiện đăng ký kiểm thử, sức chứa hai.', 'Đại học Bách khoa Hà Nội',
           d5 + interval '9 hours', d5 + interval '11 hours', 2, 1, false, null, null, null
    from base
    union all
    -- org01: E2, Published ongoing Event
    select '0a000001-0000-4000-8000-000000000009'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện E2', 'Sự kiện đang diễn ra dùng để kiểm thử đóng đăng ký.', 'Đại học Bách khoa Hà Nội',
           date_trunc('minute', now()) - interval '2 hours', date_trunc('minute', now()) + interval '6 hours', 20, 1, false, null, null, null
    from base
    union all
    -- org01: S1, Published ongoing Event, capacity 10, 4 Confirmed (1 checked in), 1 Cancelled
    select '0a000001-0000-4000-8000-00000000000a'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện S1', 'Sự kiện thống kê với bốn đăng ký xác nhận và một đăng ký hủy.', 'Trung tâm Hội nghị, Hà Nội',
           date_trunc('minute', now()) - interval '1 hour', date_trunc('minute', now()) + interval '5 hours', 10, 1, false, null, null, null
    from base
    union all
    -- org01: S0, Published upcoming Event with no registrations
    select '0a000001-0000-4000-8000-00000000000b'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện S0', 'Sự kiện chưa có đăng ký để kiểm thử thống kê bằng không.', 'Trung tâm Hội nghị, Hà Nội',
           d8 + interval '14 hours', d8 + interval '16 hours', 20, 1, false, null, null, null
    from base
    union all
    -- org01: Published upcoming Event with SELF, MANAGER cancelled registrations
    select '0a000001-0000-4000-8000-00000000000c'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện Trạng thái Đăng ký', 'Sự kiện có đăng ký xác nhận và các đăng ký đã hủy.', 'Trung tâm Hội nghị, Đà Nẵng',
           d6 + interval '9 hours', d6 + interval '11 hours', 30, 1, false, null, null, null
    from base
    union all
    -- org01: Cancelled Event with EVENT-cancelled registration
    select '0a000001-0000-4000-8000-00000000000d'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện Đã hủy có đăng ký', 'Sự kiện đã hủy với đăng ký bị hủy theo nguồn sự kiện.', 'Trung tâm Hội nghị, Hà Nội',
           d7 + interval '9 hours', d7 + interval '11 hours', 50, 2, false, now() - interval '1 day', '22222222-2222-4222-8222-222222222221'::uuid, 'Diễn giả bận đột xuất'
    from base
    union all
    -- org01: Cancelled Event without registrations
    select '0a000001-0000-4000-8000-00000000000e'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện Đã hủy Không đăng ký', 'Sự kiện đã hủy chưa từng có đăng ký.', 'Trung tâm Hội nghị, Hà Nội',
           d8 + interval '9 hours', d8 + interval '11 hours', 40, 2, false, now() - interval '2 days', '22222222-2222-4222-8222-222222222221'::uuid, 'Trùng lịch tổ chức'
    from base
    union all
    -- org01: Completed Event (Published, past end)
    select '0a000001-0000-4000-8000-00000000000f'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Sự kiện Đã kết thúc', 'Sự kiện đã công bố và quá giờ kết thúc.', 'Trung tâm Hội nghị, Hà Nội',
           d0 - interval '5 days' + interval '9 hours', d0 - interval '5 days' + interval '11 hours', 50, 1, false, null, null, null
    from base
    union all
    -- org01: deleted Draft
    select '0a000001-0000-4000-8000-000000000010'::uuid, '22222222-2222-4222-8222-222222222221'::uuid,
           0, 'Bản nháp Đã xóa', 'Sự kiện bản nháp đã bị xóa mềm.', 'Trung tâm Hội nghị, Hà Nội',
           d2 + interval '13 hours', d2 + interval '15 hours', 40, 0, true, null, null, null
    from base
    union all
    -- org02: Draft Event
    select '0b000001-0000-4000-8000-000000000001'::uuid, '22222222-2222-4222-8222-222222222222'::uuid,
           0, 'Sự kiện org02 Bản nháp', 'Sự kiện bản nháp của người tổ chức thứ hai.', 'Trung tâm Hội nghị, Hà Nội',
           d1 + interval '9 hours', d1 + interval '10 hours', 50, 0, false, null, null, null
    from base
    union all
    -- org02: Published upcoming Event
    select '0b000001-0000-4000-8000-000000000002'::uuid, '22222222-2222-4222-8222-222222222222'::uuid,
           0, 'Hội thảo org02 Công khai', 'Sự kiện đã công bố của người tổ chức thứ hai.', 'Trung tâm Hội nghị, Hà Nội',
           d4 + interval '13 hours', d4 + interval '15 hours', 60, 1, false, null, null, null
    from base
    union all
    -- org02: Cancelled Event
    select '0b000001-0000-4000-8000-000000000003'::uuid, '22222222-2222-4222-8222-222222222222'::uuid,
           0, 'Sự kiện org02 Đã hủy', 'Sự kiện đã hủy của người tổ chức thứ hai.', 'Trung tâm Hội nghị, Hà Nội',
           d5 + interval '13 hours', d5 + interval '15 hours', 40, 2, false, now() - interval '1 day', '22222222-2222-4222-8222-222222222222'::uuid, 'Không đủ diễn giả'
    from base
    union all
    -- org02: Completed Event
    select '0b000001-0000-4000-8000-000000000004'::uuid, '22222222-2222-4222-8222-222222222222'::uuid,
           0, 'Sự kiện org02 Đã kết thúc', 'Sự kiện đã kết thúc của người tổ chức thứ hai.', 'Trung tâm Hội nghị, Hà Nội',
           d0 - interval '4 days' + interval '9 hours', d0 - interval '4 days' + interval '11 hours', 40, 1, false, null, null, null
    from base
)
insert into events (id, owner_id, type, title, description, location, start_at, end_at, capacity, status, created_at, is_deleted, cancelled_at, cancelled_by, cancel_reason)
select id, owner_id, type, title, description, location, start_at, end_at, capacity, status,
       start_at - interval '10 days', is_deleted, cancelled_at, cancelled_by, cancel_reason
from fixture;

-- agenda for the published conference (touching boundary items are valid)

insert into agenda_items (id, event_id, title, content, start_at, end_at)
with base as (
    select ((date_trunc('day', now() at time zone 'Asia/Ho_Chi_Minh') + interval '2 days') at time zone 'Asia/Ho_Chi_Minh') as d2
)
select '0a000001-0000-4000-8000-000000000101'::uuid, '0a000001-0000-4000-8000-000000000005'::uuid,
       'Khai mạc', 'Giới thiệu chương trình hội nghị.', d2 + interval '8 hours', d2 + interval '8 hours 30 minutes' from base
union all
select '0a000001-0000-4000-8000-000000000102'::uuid, '0a000001-0000-4000-8000-000000000005'::uuid,
       'Phiên toàn thể', 'Báo cáo chính của hội nghị.', d2 + interval '8 hours 30 minutes', d2 + interval '10 hours' from base
union all
select '0a000001-0000-4000-8000-000000000103'::uuid, '0a000001-0000-4000-8000-000000000005'::uuid,
       'Nghỉ giải lao', null, d2 + interval '10 hours', d2 + interval '10 hours 15 minutes' from base
union all
select '0a000001-0000-4000-8000-000000000104'::uuid, '0a000001-0000-4000-8000-000000000005'::uuid,
       'Phiên chuyên đề', 'Thảo luận theo nhóm chuyên môn.', d2 + interval '10 hours 15 minutes', d2 + interval '11 hours 30 minutes' from base;

-- registrations

with regs as (
    -- Published Event capacity 100: 2 Confirmed
    select '00000000-0000-4000-8000-000000000001'::uuid as id, '0a000001-0000-4000-8000-000000000003'::uuid as event_id,
           '33333333-3333-4333-8333-333333333331'::uuid as user_id, 'REG-000000000001'::varchar(16) as code, 0 as status,
           null::integer as cancel_source, null::timestamptz as cancelled_at, null::varchar(200) as cancel_reason, null::uuid as cancelled_by,
           null::timestamptz as checked_in_at, null::uuid as checked_in_by
    union all
    select '00000000-0000-4000-8000-000000000002'::uuid, '0a000001-0000-4000-8000-000000000003'::uuid,
           '33333333-3333-4333-8333-333333333332'::uuid, 'REG-000000000002', 0,
           null, null, null, null, null, null
    union all
    -- Full event: 1 Confirmed
    select '00000000-0000-4000-8000-000000000003'::uuid, '0a000001-0000-4000-8000-000000000006'::uuid,
           '33333333-3333-4333-8333-333333333333'::uuid, 'REG-000000000003', 0,
           null, null, null, null, null, null
    union all
    -- E2 ongoing: att01 Confirmed (self-cancel after start test)
    select '00000000-0000-4000-8000-000000000004'::uuid, '0a000001-0000-4000-8000-000000000009'::uuid,
           '33333333-3333-4333-8333-333333333331'::uuid, 'REG-000000000004', 0,
           null, null, null, null, null, null
    union all
    -- E1: one SELF-cancelled registration (att03); confirmed rows appear during REG tests
    select '00000000-0000-4000-8000-000000000005'::uuid, '0a000001-0000-4000-8000-000000000008'::uuid,
           '33333333-3333-4333-8333-333333333333'::uuid, 'REG-000000000005', 1,
           0, null, 'Người tham dự tự hủy', '33333333-3333-4333-8333-333333333333'::uuid, null, null
    union all
    -- S1: 4 Confirmed, 1 checked in, 1 Cancelled (SELF)
    select '00000000-0000-4000-8000-000000000006'::uuid, '0a000001-0000-4000-8000-00000000000a'::uuid,
           '33333333-3333-4333-8333-333333333331'::uuid, 'REG-000000000006', 0,
           null, null, null, null, null, null
    union all
    select '00000000-0000-4000-8000-000000000007'::uuid, '0a000001-0000-4000-8000-00000000000a'::uuid,
           '33333333-3333-4333-8333-333333333332'::uuid, 'REG-000000000007', 0,
           null, null, null, null, null, null
    union all
    select '00000000-0000-4000-8000-000000000008'::uuid, '0a000001-0000-4000-8000-00000000000a'::uuid,
           '33333333-3333-4333-8333-333333333333'::uuid, 'REG-000000000008', 0,
           null, null, null, null, null, null
    union all
    select '00000000-0000-4000-8000-000000000009'::uuid, '0a000001-0000-4000-8000-00000000000a'::uuid,
           '33333333-3333-4333-8333-333333333335'::uuid, 'REG-000000000009', 0,
           null, null, null, null, null, '22222222-2222-4222-8222-222222222221'::uuid
    union all
    select '00000000-0000-4000-8000-00000000000a'::uuid, '0a000001-0000-4000-8000-00000000000a'::uuid,
           '33333333-3333-4333-8333-333333333334'::uuid, 'REG-000000000010', 1,
           0, null, 'Người tham dự tự hủy', '33333333-3333-4333-8333-333333333334'::uuid, null, null
    union all
    -- States event: Confirmed + SELF-cancelled + MANAGER-cancelled
    select '00000000-0000-4000-8000-00000000000b'::uuid, '0a000001-0000-4000-8000-00000000000c'::uuid,
           '33333333-3333-4333-8333-333333333331'::uuid, 'REG-000000000011', 0,
           null, null, null, null, null, null
    union all
    select '00000000-0000-4000-8000-00000000000c'::uuid, '0a000001-0000-4000-8000-00000000000c'::uuid,
           '33333333-3333-4333-8333-333333333334'::uuid, 'REG-000000000012', 1,
           0, null, 'Người tham dự tự hủy', '33333333-3333-4333-8333-333333333334'::uuid, null, null
    union all
    select '00000000-0000-4000-8000-00000000000d'::uuid, '0a000001-0000-4000-8000-00000000000c'::uuid,
           '33333333-3333-4333-8333-333333333335'::uuid, 'REG-000000000013', 1,
           1, null, 'Sai thông tin đăng ký', '22222222-2222-4222-8222-222222222221'::uuid, null, null
    union all
    -- Cancelled event: registration cancelled by EVENT
    select '00000000-0000-4000-8000-00000000000e'::uuid, '0a000001-0000-4000-8000-00000000000d'::uuid,
           '33333333-3333-4333-8333-333333333331'::uuid, 'REG-000000000014', 1,
           2, null, 'Diễn giả bận đột xuất', '22222222-2222-4222-8222-222222222221'::uuid, null, null
    union all
    -- Completed event: Confirmed checked in + Confirmed unchecked
    select '00000000-0000-4000-8000-00000000000f'::uuid, '0a000001-0000-4000-8000-00000000000f'::uuid,
           '33333333-3333-4333-8333-333333333331'::uuid, 'REG-000000000015', 0,
           null, null, null, null, null, '22222222-2222-4222-8222-222222222221'::uuid
    union all
    select '00000000-0000-4000-8000-000000000010'::uuid, '0a000001-0000-4000-8000-00000000000f'::uuid,
           '33333333-3333-4333-8333-333333333332'::uuid, 'REG-000000000016', 0,
           null, null, null, null, null, null
)
insert into registrations (id, event_id, user_id, code, status, registered_at, cancel_source, cancelled_at, cancel_reason, cancelled_by, checked_in_at, checked_in_by)
select r.id,
       r.event_id,
       r.user_id,
       r.code,
       r.status,
       least(e.start_at - interval '1 day', now() - interval '2 hours', coalesce(e.cancelled_at, now()) - interval '2 hours'),
       r.cancel_source,
       case when r.cancel_source = 2 then e.cancelled_at
            when r.cancel_source is not null then least(e.start_at, now()) - interval '30 minutes'
       end,
       r.cancel_reason,
       r.cancelled_by,
       case when r.checked_in_by is not null then e.start_at + interval '10 minutes' end,
       r.checked_in_by
from regs r
join events e on e.id = r.event_id;
