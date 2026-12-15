# Hướng dẫn cập nhật database Supabase lên bản 15_12

**Dành cho người phụ trách cập nhật database MayDay trên Supabase.**

Mục tiêu là nâng database đang dùng từ 14_12 lên 15_12, giữ dữ liệu cũ và kiểm tra quyền truy cập trước khi các team dùng chức năng mới. Các lệnh dưới đây dùng Bash, chạy từ thư mục gốc repo.

> Đọc hết hướng dẫn trước khi chạy. Nếu kết quả khác phần **Kỳ vọng**, dừng ở bước đó, giữ lại lỗi và đối chiếu với người phụ trách schema.

## 0. Quy tắc bắt buộc

1. **KHÔNG chạy `New_restructured.sql` trên database đang có dữ liệu.** File đó dùng khi tạo database trống.
2. Bản nền phải là **14_12 đã chạy 06**. Nếu cũ hơn, xem [hướng dẫn 14_12](../14_12/HUONG_DAN_CAP_NHAT_SUPABASE.md).
3. Chạy riêng từng file theo thứ tự 07 → 08 → 09 → 10. Mỗi file tự mở và kết thúc transaction. Chỉ 10 được chạy lại.
4. **Không chạy test trên Supabase dùng chung.** Các file test có ROLLBACK nhưng vẫn có thể làm tăng sequence.
5. Không đưa mật khẩu, chuỗi kết nối, bản sao dữ liệu hay log chứa thông tin bệnh nhân vào Git hoặc nhóm chat.

## Các file dùng đến

| File trong 15_12 | Dùng khi |
|---|---|
| [kiem_tra_truoc_cap_nhat.sql](kiem_tra_truoc_cap_nhat.sql) | Bước 2, chỉ đọc |
| [07_migration_khoa_phong.sql](07_migration_khoa_phong.sql) | Tạo hoặc kiểm tra khoa, bổ sung liên kết phòng và nhân viên |
| [08_migration_avatar.sql](08_migration_avatar.sql) | Thêm đường dẫn ảnh đại diện |
| [09_migration_template_benh_an.sql](09_migration_template_benh_an.sql) | Thêm mẫu bệnh án, quyền tác giả và liên kết theo lần khám |
| [10_supabase_khoa_truy_cap.sql](10_supabase_khoa_truy_cap.sql) | Khóa truy cập qua API cho phần mới |
| [kiem_tra_sau_cap_nhat.sql](kiem_tra_sau_cap_nhat.sql) | Bước 5, chỉ đọc |

## Bước 1 — Chuẩn bị

1. Kiểm tra đúng commit đã duyệt, đủ file và có PostgreSQL client.

   ```bash
   git rev-parse --short HEAD
   ls 15_12/0[7-9]_*.sql 15_12/10_*.sql 15_12/kiem_tra_*.sql
   psql --version
   pg_dump --version
   pg_restore --version
   ```

   **Kỳ vọng** — đủ 6 file SQL. Dùng bộ công cụ cùng phiên bản chính với server hoặc mới hơn.

2. Lấy chuỗi kết nối trực tiếp hoặc Session pooler của đúng project. Dùng tài khoản triển khai có quyền sửa schema và quản lý quyền trên các đối tượng liên quan. Nhập trong terminal hiện tại.

   ```bash
   read -rs -p 'Supabase DB URL: ' SUPABASE_DB_URL
   echo
   psql -X -v ON_ERROR_STOP=1 "$SUPABASE_DB_URL" -c 'SELECT current_database(), current_user, version();'
   ```

   **Kỳ vọng** — đúng project, database và tài khoản đã thống nhất. Nếu nhóm có hai địa chỉ kết nối, xác nhận chúng có trỏ cùng database trước khi chạy.

3. Báo các team thời gian bảo trì. Tạm dừng ghi và các request liên quan trong lúc sao lưu, cập nhật và đối chiếu số dòng. Nếu diễn tập mất nhiều thời gian, thực hiện bước 3 trước cửa sổ bảo trì rồi làm lại bước 2 ngay trước khi cập nhật.

## Bước 2 — Sao lưu và kiểm tra trước

1. Xác nhận có bản sao lưu toàn project có thể khôi phục. Tạo thêm bản sao schema `public` gồm cấu trúc và dữ liệu tại nơi lưu trữ được nhóm cho phép, ngoài repo.

   ```bash
   umask 077
   BACKUP="$HOME/mayday_before_15_12_$(date +%Y%m%d_%H%M%S).dump"
   pg_dump "$SUPABASE_DB_URL" --schema=public --format=custom --file="$BACKUP"
   pg_restore --list "$BACKUP" | grep -c 'TABLE DATA'
   ```

   **Kỳ vọng** — cả hai lệnh thành công, số mục TABLE DATA lớn hơn 0. Danh sách này chỉ kiểm tra bản dump đọc được. Xác minh khả năng phục hồi trên môi trường tách biệt. Bản dump public không bao gồm file trong kho ảnh hay toàn bộ cấu hình project.

2. Chạy kiểm tra chỉ đọc.

   ```bash
   psql -X -v ON_ERROR_STOP=1 "$SUPABASE_DB_URL" -f 15_12/kiem_tra_truoc_cap_nhat.sql
   ```

   | Mục | Kỳ vọng | Nếu khác |
   |---|---|---|
   | Database và user | Khớp bước 1 | Dừng, kiểm tra kết nối |
   | `khoaphong` | Chưa có hoặc đã có đúng 5 cột và các ràng buộc trong 07 | Nếu khác, gửi DDL cho team database. Không xóa bảng |
   | Kiểm tra bản nền | Khối DO chạy thành công | Nếu đã có một phần 15_12, dừng và báo người phụ trách schema |
   | Quyền API | Đã kiểm tra quyền của anon, authenticated và policy trên bảng cũ | Nếu có quyền ngoài phạm vi cho phép, dừng để xử lý với người quản trị |

   Quyền trên toàn bảng cũ có thể áp dụng cả cho cột mới. Cột `co_quyen` chỉ cho biết role có ít nhất một quyền trong nhóm kiểm tra. Đọc cả policy trước khi đánh giá. File 10 không đổi chính sách của các bảng cũ.

3. Ghi số dòng để so lại ở bước 5. Nếu đã có `khoaphong`, ghi thêm số khoa bằng `SELECT count(*) FROM public.khoaphong;`.

   ```bash
   DEM_DONG='SELECT (SELECT count(*) FROM public.nhanvien) AS nhan_vien,
     (SELECT count(*) FROM public.phongkham) AS phong,
     (SELECT count(*) FROM public.hosobenhan) AS ho_so,
     (SELECT count(*) FROM public.phienkham) AS phien,
     (SELECT count(*) FROM public.maubieu) AS mau;'
   psql -X -v ON_ERROR_STOP=1 "$SUPABASE_DB_URL" -c "$DEM_DONG"
   ```

## Bước 3 — Diễn tập trên database cục bộ

Dùng PostgreSQL cùng phiên bản chính với server nếu có thể. Ví dụ dưới đây tạo database mới trên máy đang dùng. Kiểm tra trước biến PGHOST và PGPORT để chắc chắn các lệnh kết nối đúng máy local. Không dùng bản dump chứa dữ liệu thật cho bộ test.

```bash
createdb mayday_dien_tap_1512
TEST_DB_URL=mayday_dien_tap_1512
psql -X "$TEST_DB_URL" -c '\conninfo'
```

Nếu tạo database báo đã tồn tại, dừng và dùng tên mới. Khi xác nhận đúng database trống, chạy cả khối sau.

```bash
(
  set -e
  for file in 14_12/New_restructured.sql 14_12/06_supabase_khoa_truy_cap.sql \
              15_12/kiem_tra_truoc_cap_nhat.sql 15_12/0[7-9]_*.sql \
              15_12/10_*.sql 15_12/kiem_tra_sau_cap_nhat.sql \
              15_12/test_*.sql 14_12/test_*.sql; do
    echo "$file"
    psql -X -v ON_ERROR_STOP=1 "$TEST_DB_URL" -f "$file"
  done
)
```

**Kỳ vọng** — có `PASS 15_12`, 4 file test mới đều in PASS, không có lỗi hoặc dòng FAIL ở các test cũ. Nếu máy local thiếu các role Supabase, phần kiểm tra quyền theo role sẽ được bỏ qua. Cần kiểm tra lại ở bước 5 bằng các vai trò thật.

## Bước 4 — Chạy migration trên Supabase

Xác nhận lại bước 2 và thời gian bảo trì. Mỗi file có `lock_timeout` 5 giây. Đây là thời gian chờ lấy khóa, không phải tổng thời gian chạy.

```bash
(
  set -e
  for file in 15_12/07_migration_khoa_phong.sql \
              15_12/08_migration_avatar.sql \
              15_12/09_migration_template_benh_an.sql \
              15_12/10_supabase_khoa_truy_cap.sql; do
    echo "$file"
    psql -X -v ON_ERROR_STOP=1 "$SUPABASE_DB_URL" -f "$file"
  done
)
```

**Kỳ vọng** — mỗi file kết thúc bằng COMMIT. 07 có thể báo NOTICE khi `khoaphong` đã tồn tại. Nếu sau NOTICE có ERROR thì bước này chưa thành công.

| Nếu | Làm gì |
|---|---|
| Chờ khóa quá 5 giây | Chờ giờ ít người dùng, xác minh transaction đã hủy rồi chạy lại đúng file bị lỗi |
| 07 báo cấu trúc khoa khác | Dừng. Gửi định nghĩa cột và constraint cho team database |
| 08 hoặc 09 lỗi | Ghi lại file cuối đã COMMIT và báo người phụ trách schema |
| 10 lỗi sau khi 09 đã COMMIT | Giữ tính năng mới tắt. Xử lý lỗi rồi chạy lại 10 và bước 5 |

Nếu dùng SQL Editor, chạy nguyên từng file theo thứ tự trên. Không chạy cả thư mục hoặc bọc thêm BEGIN và COMMIT bên ngoài.

## Bước 5 — Kiểm tra sau khi cập nhật

```bash
psql -X -v ON_ERROR_STOP=1 "$SUPABASE_DB_URL" -f 15_12/kiem_tra_sau_cap_nhat.sql
psql -X -v ON_ERROR_STOP=1 "$SUPABASE_DB_URL" -c "$DEM_DONG"
```

**Kỳ vọng**

- Một dòng `PASS 15_12` và số `nhan_vien_chua_phan_du`. Số này có thể lớn hơn 0 vì 07 không tự phân công nhân viên cũ.
- Số dòng các bảng đã ghi ở bước 2 không đổi trong thời gian dừng ghi. Nếu có khoa từ trước, kiểm tra lại số khoa.
- Kiểm tra bằng role backend thực tế trên môi trường thử nghiệm. Xác nhận tài khoản dùng được các hàm mới và không lẫn danh tính giữa hai bác sĩ khi dùng chung pool.
- Nếu báo lỗi quyền, kiểm tra bước 06 của 14_12 và bước 10. Nếu sai số dòng hoặc thiếu đối tượng, dừng trước khi mở lại API.

Xóa biến chứa chuỗi kết nối khi hoàn tất bằng `unset SUPABASE_DB_URL`.

## Bước 6 — Báo các team

Mẫu thông báo sau khi kiểm tra đạt, thay nội dung trong ngoặc trước khi gửi.

> Database đã cập nhật lên 15_12 lúc (giờ). Các team xem 15_12/README.md.
> - Team dùng Prisma kiểm tra lại schema và các thay đổi trước khi cập nhật client. Không chạy migrate reset hay db push trên database chung.
> - Backend cần xử lý nhánh TUY_CHINH và truyền mã người dùng theo transaction trước khi bật mẫu bệnh án. CAP và MAN vẫn dùng luồng cũ.
> - Team quản lý nhân viên bổ sung phân công khoa, phòng còn thiếu. Team upload avatar lưu khóa tệp vào nguoi.duong_dan_anh_dai_dien.

## Mẫu báo cáo kết quả (gửi người phụ trách schema)

```text
Cập nhật Supabase lên 15_12 — <ngày giờ, commit>
- Bản nền và tình trạng khoaphong trước khi chạy <...>
- Sao lưu và kiểm tra khôi phục <...>
- Diễn tập, số PASS và FAIL <...>
- Các file đã COMMIT, lỗi hoặc NOTICE <...>
- Kết quả kiểm tra sau, đối chiếu số dòng <...>
- Số nhân viên chưa phân đủ khoa, phòng <...>
- Đã báo các team, chức năng còn tắt <...>
```

## Không được làm

- Chạy lại 07–09 đã COMMIT, bỏ qua 10 hoặc xóa bảng để chạy lại.
- Tự cấp quyền rộng cho client, tắt RLS hay thay đổi quyền của các bảng cũ để bỏ qua lỗi.
- Bật TUY_CHINH khi backend còn xử lý mọi loại ngoài CAP như MAN.
