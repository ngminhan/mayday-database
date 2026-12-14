# Hướng dẫn cập nhật database Supabase lên bản 14_12

**Dành cho:** người hoặc agent chịu trách nhiệm đưa thay đổi schema lên database MayDay đang chạy trên Supabase.
**Mục tiêu:** đưa database từ bản hiện tại lên bản 14_12 (bản cuối là `14_12/New_restructured.sql`), **không mất dữ liệu**, **không làm hỏng hệ thống của các team khác**, và **không để lộ chức năng mới qua API của Supabase**.
**Thời gian:** khoảng 30–60 phút, tính cả diễn tập.

> Đọc hết hướng dẫn một lượt trước khi chạy lệnh đầu tiên. Gặp bất kỳ điều gì **khác với "Kỳ vọng"** thì **DỪNG** và báo người phụ trách schema. Không tự sửa file, không tự tìm cách làm khác.

---

## 0. Quy tắc bắt buộc

1. **KHÔNG chạy `New_restructured.sql` lên Supabase.** File đó chỉ dùng để tạo database trống. Supabase phải được cập nhật bằng các file migration.
2. **KHÔNG sửa nội dung bất kỳ file `.sql` nào.** File sai thì dừng và báo lại.
3. **Mỗi migration chỉ chạy một lần, đúng thứ tự.** Script kiểm tra ở bước 2 cho biết phải chạy file nào.
4. **Luôn chạy `06_supabase_khoa_truy_cap.sql` sau migration cuối cùng**, kể cả khi có migration bị lỗi giữa chừng. Chưa chạy 06 thì các hàm mới mở ra API cho bất kỳ ai có anon key (chiếm được tài khoản, hủy được hồ sơ).
5. **KHÔNG chạy các file `test_*.sql` lên Supabase.** Chúng chỉ dùng cho database diễn tập không có dữ liệu thật (bước 3).
6. **KHÔNG ghi mật khẩu hay connection string vào file trong repo**, commit, log hay báo cáo. Chỉ để trong biến môi trường.
7. **Bản sao lưu chứa dữ liệu y tế:** chỉ lưu trên máy được phép, không gửi đi, không commit.
8. **KHÔNG khôi phục từ bản sao lưu** khi chưa có người phụ trách đồng ý.

## Các file dùng đến

| File | Vai trò | Có thay đổi database? |
|---|---|---|
| `14_12/kiem_tra_truoc_cap_nhat.sql` | Kiểm tra trước: đang ở bản nào, cần chạy gì, có xung đột không | Không (chỉ đọc) |
| `30_11_ver2/01_migration_phien_refresh_token.sql` | Bảng phiên đăng nhập, refresh token | Có |
| `30_11_ver2/02_migration_bo_sung_phien_refresh_token.sql` | Bổ sung phiên đăng nhập; thời hạn theo vai trò | Có |
| `14_12/03_migration_khoi_phuc_mat_khau_phan_loai.sql` | Quên mật khẩu, biểu mẫu và phân loại bệnh án | Có |
| `14_12/04_migration_huy_ho_so_thong_bao.sql` | Hủy hồ sơ, thông báo, thiết bị nhận thông báo | Có |
| `14_12/05_migration_chi_dinh_can_lam_sang.sql` | Chỉ định cận lâm sàng | Có |
| `14_12/06_supabase_khoa_truy_cap.sql` | Khóa truy cập API cho đối tượng mới. Chạy lại nhiều lần vẫn an toàn | Có (chỉ quyền truy cập) |
| `14_12/kiem_tra_sau_cap_nhat.sql` | Kiểm tra sau: mọi dòng phải PASS | Không (chỉ đọc) |

Mỗi file migration tự chạy trong một transaction: **lỗi ở đâu thì cả file đó không thay đổi gì**.

---

## Bước 1 — Chuẩn bị

1. Lấy code mới nhất của nhánh `release` và kiểm tra đủ file:
   ```bash
   git checkout release && git pull
   ls 30_11_ver2/0[12]_*.sql 14_12/0[3-6]_*.sql 14_12/kiem_tra_*.sql
   ```
   **Kỳ vọng:** liệt kê đủ 8 file như bảng trên.

2. Cài PostgreSQL client (`psql`, `pg_dump`) có **phiên bản chính lớn hơn hoặc bằng** phiên bản của Supabase. Phiên bản Supabase xem ở cột `version()` trong lệnh kiểm tra kết nối (mục 3).
   ```bash
   psql --version && pg_dump --version
   ```

3. Lấy connection string: Supabase Dashboard → nút **Connect**.
   - Dùng **Direct connection** nếu mạng có IPv6; nếu không thì dùng **Session pooler** (cổng **5432**).
   - **Không dùng Transaction pooler (cổng 6543).**
   - User là `postgres` (với Session pooler là `postgres.<mã project>`).

   Đặt vào biến môi trường, chỉ trong terminal đang dùng:
   ```bash
   read -rs SUPABASE_DB_URL && export SUPABASE_DB_URL    # dán connection string rồi Enter, không hiện ra màn hình
   psql "$SUPABASE_DB_URL" -c "select current_user, version();"
   ```
   **Kỳ vọng:** `current_user` là `postgres`.

4. **Báo trước các team** đang dùng database: thời điểm cập nhật, và nhờ họ không đổi schema trong lúc đó. Chọn giờ ít người dùng.

## Bước 2 — Sao lưu và kiểm tra trước

1. **Sao lưu schema `public`** (gồm cả dữ liệu). Lưu ngoài thư mục repo:
   ```bash
   BACKUP="$HOME/mayday_backup_$(date +%Y%m%d_%H%M).dump"
   pg_dump "$SUPABASE_DB_URL" --schema=public --format=custom --file="$BACKUP"
   pg_restore --list "$BACKUP" | grep -c "TABLE DATA"
   ```
   **Kỳ vọng:** lệnh không báo lỗi và đếm ra một số lớn hơn 0. Không sao lưu được thì **DỪNG**.

2. **Chạy kiểm tra trước** (chỉ đọc) và lưu kết quả:
   ```bash
   psql "$SUPABASE_DB_URL" -f 14_12/kiem_tra_truoc_cap_nhat.sql | tee ~/mayday_kiem_tra_truoc.txt
   ```
   Đọc từng mục:

   | Mục | Kỳ vọng | Nếu khác |
   |---|---|---|
   | 1. Phiên bản PostgreSQL | `OK` | `CẢNH BÁO` hoặc `DỪNG` → **DỪNG**, báo lại |
   | 2. Trạng thái | Một dòng `Chạy: …` hoặc `Đã ở bản mới nhất` | `DỪNG: trạng thái không khớp…` → **DỪNG** |
   | 3. Xung đột tên | `(0 rows)` | Có dòng nào → **DỪNG**: team khác đã tạo đối tượng trùng tên |
   | 4. Role API | Đủ 3 dòng: `anon`, `authenticated`, `service_role` | Thiếu → **DỪNG** |
   | 5. Giao dịch chạy lâu | `(0 rows)` | Có dòng → chờ rồi chạy lại mục này; vẫn còn thì hỏi người phụ trách |
   | 6. Số dòng các bảng chính | Một bảng số liệu | **Ghi lại** để so ở bước 5 |

   Ghi lại **danh sách file cần chạy** ở mục 2, ví dụ `Chạy: 01, 02, 03, 04, 05, 06`. Nếu là `Đã ở bản mới nhất`, chuyển thẳng sang bước 5.

## Bước 3 — Diễn tập trên database cục bộ (khuyến nghị mạnh)

Mục đích: chạy đúng chuỗi migration đó trên một bản sao **không có dữ liệu thật**, dựng từ chính repo, để chắc chắn mọi thứ chạy trơn trước khi đụng tới Supabase.

1. Dựng PostgreSQL cục bộ, cùng phiên bản chính với Supabase (ví dụ 15), và tạo các role giống Supabase:
   ```bash
   docker run -d --name mayday_dien_tap -e POSTGRES_PASSWORD=dientap -p 55432:5432 postgres:15
   until docker exec mayday_dien_tap pg_isready -U postgres >/dev/null 2>&1; do sleep 1; done
   export DIEN_TAP_URL='postgresql://postgres:dientap@localhost:55432/postgres'
   psql "$DIEN_TAP_URL" -v ON_ERROR_STOP=1 \
     -c "CREATE ROLE anon NOLOGIN" -c "CREATE ROLE authenticated NOLOGIN" -c "CREATE ROLE service_role NOLOGIN BYPASSRLS" \
     -c "GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role" \
     -c "ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO anon, authenticated, service_role" \
     -c "ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON FUNCTIONS TO anon, authenticated, service_role"
   ```

2. Dựng schema **đúng trạng thái hiện tại của Supabase** (theo mục 2 ở bước 2):

   | Supabase cần chạy | Lệnh dựng bản diễn tập |
   |---|---|
   | `01, 02, …` (bản 29/10 gốc) | `git show 8a396f5:29_10/New_restructured.sql \| psql "$DIEN_TAP_URL" -v ON_ERROR_STOP=1 -q` |
   | `02, 03, …` (đã có 01) | `git show f040722:29_10/New_restructured.sql \| psql "$DIEN_TAP_URL" -v ON_ERROR_STOP=1 -q` |
   | `03, 04, …` (bản 30_11_ver2) | `psql "$DIEN_TAP_URL" -v ON_ERROR_STOP=1 -q -f 30_11_ver2/New_restructured.sql` |
   | `04, …` hoặc `05, …` | Dùng dòng `03, 04, …`, rồi chạy thêm 03 (và 04) trước |

3. Chạy kiểm tra trước trên bản diễn tập:
   ```bash
   psql "$DIEN_TAP_URL" -f 14_12/kiem_tra_truoc_cap_nhat.sql
   ```
   **Kỳ vọng:** mục 2 ra **cùng danh sách file** như trên Supabase.

4. Chạy chuỗi migration và 06 như **bước 4**, nhưng với `$DIEN_TAP_URL`.

5. Kiểm tra kết quả và chạy các bộ test. Các file test chỉ chạy được ở đây, trên database không có dữ liệu thật:
   ```bash
   psql "$DIEN_TAP_URL" -f 14_12/kiem_tra_sau_cap_nhat.sql
   for t in 14_12/test_khoi_phuc_phan_loai.sql 14_12/test_huy_ho_so_thong_bao.sql \
            14_12/test_chi_dinh_can_lam_sang.sql 30_11_ver2/test_refresh_token.sql; do
     echo "$t: $(psql "$DIEN_TAP_URL" -f "$t" 2>&1 | grep -c '^FAIL') FAIL"
   done
   ```
   **Kỳ vọng:** kiểm tra sau ra **14 dòng PASS**; mỗi file test ra **0 FAIL**. Nếu khác → **DỪNG**.

6. Dọn dẹp: `docker rm -f mayday_dien_tap`.

## Bước 4 — Chạy migration trên Supabase

Chạy **đúng các file** trong danh sách ở bước 2, theo thứ tự, và **06 luôn ở cuối**. Ví dụ với `Chạy: 01, 02, 03, 04, 05, 06`:

```bash
# lock_timeout: chờ khóa bảng tối đa 10 giây rồi báo lỗi, thay vì treo và chặn các team khác.
for f in 30_11_ver2/01_migration_phien_refresh_token.sql \
         30_11_ver2/02_migration_bo_sung_phien_refresh_token.sql \
         14_12/03_migration_khoi_phuc_mat_khau_phan_loai.sql \
         14_12/04_migration_huy_ho_so_thong_bao.sql \
         14_12/05_migration_chi_dinh_can_lam_sang.sql; do
  echo "== $f"
  psql "$SUPABASE_DB_URL" -q -v ON_ERROR_STOP=1 -c "SET lock_timeout = '10s'" -f "$f" || { echo "LỖI ở $f"; break; }
done
echo "== 06 (luôn chạy)"
psql "$SUPABASE_DB_URL" -q -v ON_ERROR_STOP=1 -c "SET lock_timeout = '10s'" -f 14_12/06_supabase_khoa_truy_cap.sql
```

Danh sách ngắn hơn (ví dụ `Chạy: 03, 04, 05, 06`) thì **bỏ các dòng 01, 02** khỏi vòng lặp. Chỉ còn `Chạy: 06` thì chỉ chạy lệnh 06.

**Kỳ vọng:**
- Mỗi migration chạy xong không có `ERROR`.
- Migration 02 có thể in `NOTICE: Còn N phiên có ly_do_thu_hoi ngoài danh sách…`. Đây là thông báo, không phải lỗi; ghi lại để báo người phụ trách.
- 06 in đúng dòng: `NOTICE: Đã khóa 18 bảng, 5 view, 51 hàm. Role API tìm thấy: anon, authenticated. service_role: có.` và **không có** `WARNING`.

**Nếu có lỗi:**

| Hiện tượng | Ý nghĩa | Làm gì |
|---|---|---|
| `LỖI ở …` với `canceling statement due to lock timeout` | Có người đang dùng bảng; file đó **không thay đổi gì** | 06 vẫn chạy để khóa phần đã có. Chờ vài phút, chạy lại bước 2 mục 2 để biết file còn thiếu, rồi chạy tiếp từ file đó (và 06 ở cuối) |
| `LỖI ở …` với lỗi khác | File đó không thay đổi gì | 06 vẫn chạy. **DỪNG**, gửi nguyên văn lỗi cho người phụ trách |
| 06 in `WARNING: Chưa có N đối tượng…` | Còn migration chưa chạy xong | Chạy nốt migration (xem bảng trên), rồi **chạy lại 06** |

## Bước 5 — Kiểm tra sau khi cập nhật

```bash
psql "$SUPABASE_DB_URL" -f 14_12/kiem_tra_sau_cap_nhat.sql | tee ~/mayday_kiem_tra_sau.txt
```

**Kỳ vọng:**
- Đủ **14 dòng `PASS`**, không có `FAIL`.
- Bảng số dòng **bằng đúng** số đã ghi ở bước 2. Các migration không thêm hay xóa dòng nào ở các bảng đó.

| Nếu | Làm gì |
|---|---|
| `FAIL 6`, `7`, `8` hoặc `10` | Chạy lại `06_supabase_khoa_truy_cap.sql`, rồi kiểm tra lại |
| `FAIL 1`–`5` | Còn migration chưa chạy: quay lại bước 2 mục 2 |
| `FAIL` khác, hoặc số dòng thay đổi | **DỪNG**, báo người phụ trách kèm hai file kết quả |

Cuối cùng, xóa biến chứa mật khẩu: `unset SUPABASE_DB_URL`.

## Bước 6 — Báo các team

Gửi cho các team (sửa phần trong ngoặc):

> Database đã cập nhật lên bản 14_12 lúc (giờ). Chỉ **thêm** bảng, hàm, cột mới; không đổi tên, không xóa gì. Chi tiết xem `14_12/README.md`.
> - **Team dùng Prisma:** chạy `prisma db pull` để cập nhật schema. **KHÔNG chạy `prisma migrate dev`, `prisma migrate reset` hay `prisma db push`.** Các lệnh này có thể đòi reset hoặc xóa bảng mới, làm mất dữ liệu.
> - Các bảng và hàm mới **không mở qua API Supabase** cho anon/authenticated. Backend kết nối bằng user `postgres` hoặc khóa `service_role` dùng được bình thường. Team dùng role riêng thì báo để được cấp quyền.
> - Bảng `hosobenhan` có thêm 3 cột cho phép NULL (`thoi_diem_huy`, `ma_nguoi_huy`, `ly_do_huy`). Code cũ không cần sửa.

## Mẫu báo cáo kết quả (gửi người phụ trách schema)

```
Cập nhật Supabase lên 14_12 — <ngày giờ>
- Trạng thái trước (bước 2 mục 2): <dòng "Chạy: ...">
- Sao lưu: <tên file>, <số mục TABLE DATA>
- Diễn tập: <đã làm / không làm>; kiểm tra sau <x>/14 PASS; test <số FAIL>
- Các file đã chạy trên Supabase: <danh sách>, lỗi: <không / nguyên văn lỗi>
- NOTICE/WARNING đáng chú ý: <nếu có>
- Kiểm tra sau trên Supabase: <x>/14 PASS; số dòng các bảng chính: <khớp / không khớp>
- Đã báo các team: <có / chưa>
```

## Không được làm

- Chạy `New_restructured.sql` hoặc các file `test_*.sql` lên Supabase.
- Sửa file `.sql`, chạy lại migration đã chạy, hoặc chạy sai thứ tự.
- Bỏ qua 06, hoặc chạy thêm migration mà không chạy lại 06.
- Bật RLS hay thu hồi quyền trên **bảng cũ**. Việc đó làm hỏng app của team đang đọc bảng từ frontend, và cần các team thống nhất trước.
- `DROP` bất cứ thứ gì, hoặc khôi phục từ bản sao lưu khi chưa được đồng ý.
- Đưa connection string hay mật khẩu vào file, commit, log hay báo cáo.
