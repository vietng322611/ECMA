# Demo data

## Tạo

```bat
demo\seed.bat --force
```

Đọc `.env` ở gốc repo (`ECMA_CONNECTION_STRING`, hoặc `POSTGRES_*`). Thêm `--dry-run` để xem trước mà không ghi gì.

Dữ liệu sinh ra: 50 tài khoản `demo_*` (mật khẩu `DemoPass123`), 86 sự kiện/hội nghị trải kín 01/12 - 31/12, agenda cho hội nghị, và khoảng 1500 đăng ký kèm check-in. Mốc thời gian lấy theo `now()` của server, nên sự kiện trước mốc đó là đã kết thúc, sự kiện phủ mốc đó là đang diễn ra.

## Reset

```bat
demo\seed.bat --force --file demo\reset.sql
```

Xóa toàn bộ dữ liệu `demo_*`, không đụng dữ liệu khác. Chạy lại lệnh ở mục Tạo để seed lại.
