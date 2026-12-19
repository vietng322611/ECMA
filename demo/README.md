# Demo / black-box test data

## Tạo

```bat
demo\seed.bat --force
```

Đọc `.env` ở gốc repo (`ECMA_CONNECTION_STRING`, hoặc `POSTGRES_*`). Thêm `--dry-run` để xem trước mà không ghi gì. Mốc thời gian tính theo `now()` của PostgreSQL (Asia/Ho_Chi_Minh), nên mỗi lần seed lại sẽ dịch các sự kiện tương đối theo ngày hiện tại. Seed idempotent: chạy lại sẽ dọn fixture cũ trước khi tạo lại.

## Tài khoản (mật khẩu chung `Passw0rd1`)

| Username | Role | Status |
|---|---|---|
| `admin01`, `admin02` | Admin | Active |
| `org01`, `org02` | Organizer | Active |
| `att01`, `att02`, `att03`, `att04`, `att05` | Attendee | Active |
| `inactive01` | Attendee | Inactive |

`att04`, `att05` là tài khoản phụ để seed đủ dữ liệu cho S1/trạng thái đăng ký mà không đụng các tài khoản chính.

## Sự kiện fixture

UUID cố định, chia theo module:

- **EVT**: org01 sở hữu Draft Event (mai 08:00-11:00), Draft Conference C1 (mai 08:00-12:00, chưa có agenda), Published Event sức chứa 100 (2 Confirmed, chưa bắt đầu), Published đã đủ chỗ, Published bắt đầu 00:00 mai (kiểm tra biên ngày UTC+7), Cancelled có/không đăng ký, Completed, Draft đã xóa mềm. org02 có Draft/Published/Cancelled/Completed riêng để kiểm tra phân quyền.
- **SCH**: Conference đã công bố có 4 mục chương trình dính biên (08:00-08:30, 08:30-10:00, 10:00-10:15, 10:15-11:30).
- **SRCH**: Published Event tại "TP. Hồ Chí Minh", Published Conference, Published ongoing, Published full, cùng Draft/Cancelled/Completed.
- **REG**: E1 (`0a000001-...-0008`) Published upcoming capacity 2; E2 (`...-0009`) Published ongoing; S1 (`...-000a`) capacity 10 với 4 Confirmed (1 đã check-in), 1 Cancelled; S0 (`...-000b`) chưa có đăng ký; sự kiện trạng thái đăng ký (`...-000c`) có Confirmed + Self-cancelled + Manager-cancelled; sự kiện đã hủy (`...-000d`) có đăng ký bị hủy theo EVENT; Completed (`...-000f`) có 2 Confirmed (1 check-in).
- **PART**: S1/S0 ở trên dùng cho thống kê; E1 dùng cho danh sách người tham dự và hủy bởi ban tổ chức.

Thứ tự test REG/PART trên E1: seed sẵn 1 đăng ký Self-cancelled của `att03` trên E1; các bước REG tạo tiếp `att01`, `att02` và hủy bởi ban tổ chức. Nếu muốn trạng thái sạch đúng precondition "E1 không có đăng ký", chạy reset rồi seed lại và bỏ qua bước tạo đăng ký hủy đó (hoặc chạy các test REG trước khi test PART/REG-11).

## Reset

```bat
demo\seed.bat --force --file demo\reset.sql
```

Xóa dữ liệu fixture hiện tại (tài khoản test ở trên, kể cả `tester01`/`abcd` do AUTH test tạo, cùng events/agenda/registrations liên quan) và dữ liệu seed `demo_*` cũ. Không đụng dữ liệu khác. Chạy lại lệnh ở mục Tạo để seed lại.
