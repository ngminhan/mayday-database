# 30_11_ver2 — Phiên đăng nhập & refresh token (bản gộp)

Schema dựa trên `29_10/New_restructured.sql`; phần lâm sàng giữ nguyên. Phần refresh token là **bản gộp của hai hướng làm**:

- **Bản trong `29_10/`** (commit `f040722`) — làm nền: khung 2 bảng, tên cột, hash `BYTEA` 32 byte, FK `RESTRICT`, migration 01 và hợp đồng với backend.
- **Bản 30_11_ver2 trước đó** — bổ sung: thông tin thiết bị, lý do thu hồi cố định, người thu hồi, ân hạn khi mất phản hồi, trigger thu hồi, thời hạn theo vai trò, hàm SQL, bộ test.

Bản này thay thế phần refresh token trong `29_10/`.

## Các file

| File | Dùng khi |
|---|---|
| `New_restructured.sql` | Tạo database **mới** (đã gồm toàn bộ) |
| `01_migration_phien_refresh_token.sql` | Bản gốc từ `29_10/`, giữ nguyên từng byte. Database bản 29/10 chưa có bảng phiên |
| `02_migration_bo_sung_phien_refresh_token.sql` | Database **đã chạy migration 01** |
| `test_refresh_token.sql` | Kiểm thử: 41 trường hợp, tự in PASS/FAIL, ROLLBACK ở cuối |

## Áp dụng database

- **Database mới:** chạy `New_restructured.sql`.
- **Database bản 29/10 gốc:** chạy `01`, rồi `02`.
- **Database đã chạy 01:** chỉ chạy `02`.

Lưu ý:
- Sao lưu và chạy thử trên môi trường kiểm thử trước. Mỗi migration chạy một lần, trong transaction; chạy lại sẽ báo lỗi và không thay đổi gì.
- Migration 02 chỉ thêm cột, ràng buộc và đối tượng; không xóa phiên hay token đã có. Phiên tạo trước 02 có `nen_tang` NULL và vẫn refresh bình thường.
- Nếu 02 in thông báo `Còn N phiên có ly_do_thu_hoi ngoài danh sách`: chuẩn hóa các dòng đó về một trong 6 giá trị hợp lệ, rồi chạy `ALTER TABLE public.phiendangnhap VALIDATE CONSTRAINT ck_phien_dang_nhap_ly_do;`.
- Đầu `New_restructured.sql` ghi là file được sinh từ module nguồn, nhưng module và công cụ sinh không có trong repo. Nếu sau này build lại: bảng thuộc module 01; index, hàm, trigger, view và seed thuộc module 93.

```bash
psql -h TEN_HOST -U TEN_USER -d TEN_DATABASE -v ON_ERROR_STOP=1 -f 30_11_ver2/02_migration_bo_sung_phien_refresh_token.sql
```

## Cấu trúc

**`phiendangnhap`** — mỗi dòng là một lần đăng nhập trên một thiết bị; đây là **đơn vị để thu hồi**.

| Cột | Ý nghĩa |
|---|---|
| `nen_tang`, `ten_thiet_bi`, `dia_chi_ip_cuoi` | Hiển thị màn hình "Quản lý thiết bị" |
| `thoi_diem_tao`, `thoi_diem_hoat_dong_cuoi` | Lúc đăng nhập, lần refresh gần nhất |
| `thoi_diem_het_han` | Hạn tuyệt đối; quá mốc này bắt buộc đăng nhập lại |
| `thoi_diem_thu_hoi`, `ly_do_thu_hoi`, `ma_nguoi_thu_hoi` | Thu hồi lúc nào, vì sao, do ai (NULL = hệ thống tự thu hồi) |

Lý do thu hồi (CHECK): `DANG_XUAT`, `MAT_THIET_BI`, `QUAN_TRI` (thu hồi thủ công) và `TAI_SU_DUNG`, `DOI_MAT_KHAU`, `KHOA_TAI_KHOAN` (hệ thống).

**`refreshtoken`** — chuỗi token xoay vòng của một phiên.
- `token_hash`: SHA-256 dạng `BYTEA` 32 byte; không lưu token gốc.
- `ma_token_truoc`: token mà token này thay thế; dùng cho ân hạn.
- `thoi_diem_da_su_dung`: NULL nghĩa là token hiện hành.
- `uq_refresh_token_chua_su_dung`: mỗi phiên chỉ có **một** token chưa dùng, kể cả khi token đó đã hết hạn.

**`vaitro`** — thêm `thoi_han_refresh_token` (hạn trượt) và `han_tuyet_doi_phien`. Giá trị seed (đề xuất; bệnh viện quyết định):

| Vai trò | Hạn trượt | Hạn tuyệt đối | Lý do |
|---|---|---|---|
| admin | 2 giờ | 8 giờ | Quyền cao nhất |
| bac_si, dieu_duong | 8 giờ | 12 giờ | Máy dùng chung tại phòng khám, khoảng một ca |
| benh_nhan | 30 ngày | 90 ngày | App cá nhân, ghi nhật ký UAS/AAS hằng ngày |

**Seed quyền:** `THU_HOI_PHIEN_DANG_NHAP`, gán cho `admin`.

## Hợp đồng với backend

**Token.** Refresh token là chuỗi ngẫu nhiên ≥ 32 byte. Backend gửi xuống DB `sha256(token)` dạng 32 byte. Không lưu và không ghi log token gốc. Các ứng dụng phải thống nhất cách biểu diễn token trước khi hash.

**Không ghi trực tiếp vào hai bảng; gọi hàm:**

| Tình huống | Gọi | Ghi chú |
|---|---|---|
| Đăng nhập thành công | `fn_tao_phien_dang_nhap(ma_tai_khoan, hash, nen_tang, ten_thiet_bi, ip)` | Trả về `ma_phien_dang_nhap`; đưa vào access token dưới dạng claim `sid` |
| Refresh | `fn_lam_moi_refresh_token(hash_cu, hash_moi, ip)` | Trả về `OK`, `KHONG_HOP_LE`, `DA_THU_HOI`, `HET_HAN` hoặc `TAI_SU_DUNG` |
| Đăng xuất / báo mất máy / admin thu hồi | `fn_thu_hoi_phien(ma_phien, ma_tai_khoan, ly_do, ma_nguoi_thu_hoi)` | Người khác chủ tài khoản phải có quyền `THU_HOI_PHIEN_DANG_NHAP` |
| Đăng xuất mọi thiết bị khác | `fn_thu_hoi_moi_phien(ma_tai_khoan, ly_do, ma_nguoi, ma_phien_hien_tai)` | Trả về số phiên bị thu hồi |
| Màn hình "Quản lý thiết bị" | `SELECT ... FROM v_phiendangnhap_hieu_luc WHERE ma_tai_khoan = $1` | |
| API nhạy cảm (hồ sơ, ảnh tổn thương) | `fn_phien_con_hieu_luc(sid)` | Chặn phiên vừa bị thu hồi trong lúc access token chưa hết hạn |
| Job hằng ngày | `fn_don_dep_refresh_token()` | Xem mục "Lưu trữ" bên dưới |

Đổi mật khẩu hoặc khóa tài khoản: trigger `trg_taikhoan_thu_hoi_phien` tự thu hồi mọi phiên. Khi người dùng tự đổi mật khẩu, backend tạo lại phiên mới cho thiết bị hiện tại.

**Quy tắc bắt buộc:**
- **Refresh:** luôn **COMMIT**, kể cả khi kết quả không phải `OK`. Nếu rollback, lệnh thu hồi phiên khi phát hiện tái sử dụng sẽ mất. Chỉ trả token mới cho client sau khi commit thành công. Mọi kết quả khác `OK` thì trả 401 và yêu cầu đăng nhập lại.
- **Thứ tự khóa:** `taikhoan → phiendangnhap → refreshtoken`, giống nhau ở mọi luồng. Nếu backend viết thêm truy vấn ghi vào các bảng này thì phải giữ đúng thứ tự.
- **Access token:** sống 5–15 phút và không lưu DB. Thu hồi phiên không tự vô hiệu access token đã cấp, nên API nhạy cảm phải gọi `fn_phien_con_hieu_luc`.
- **Phía client:**
  - Nhiều request cùng nhận 401 thì chỉ gửi **một** request refresh.
  - Mobile lưu token trong Keystore/Keychain; web dùng cookie `HttpOnly; Secure; SameSite`.
  - Nên khóa app bằng vân tay hoặc PIN, vì app chứa ảnh tổn thương da.

## Xử lý mất token

| Tình huống | Cơ chế |
|---|---|
| Mạng chập, client mất phản hồi refresh | **Ân hạn 30 giây:** gửi lại token cũ vẫn được cấp token mới, không bị đăng xuất oan |
| Gỡ app, đổi máy | Hạn trượt theo vai trò tự làm phiên chết; hạn tuyệt đối chặn việc kéo dài vô hạn |
| Token bị sao chép | **Phát hiện tái sử dụng:** token đã dùng bị gửi lại ngoài ân hạn thì thu hồi cả phiên |
| Mất điện thoại (hệ thống không tự biết) | Người dùng thu hồi qua màn hình thiết bị, hoặc gọi phòng khám để admin thu hồi giúp |
| Lộ CSDL hoặc backup | Chỉ có hash, không dùng được |

## Lưu trữ

`fn_don_dep_refresh_token(p_giu_lai DEFAULT 7 ngày)` chỉ xóa token của phiên **đã đóng** (đã thu hồi hoặc quá hạn tuyệt đối) quá `p_giu_lai`.
- Phiên còn sống giữ đủ lịch sử token đã dùng, để vẫn phát hiện được tái sử dụng.
- Dòng `phiendangnhap` không bị xóa: giữ lại để truy vết ai đăng nhập từ đâu.

Bệnh nhân hoạt động nhiều có thể sinh vài chục token mỗi ngày trong suốt 90 ngày của một phiên. Mức này vẫn nhỏ với PostgreSQL. Nếu cần giảm, rút ngắn hạn tuyệt đối của vai trò `benh_nhan`.

## Kiểm thử

```bash
psql -d TEN_DATABASE -f 30_11_ver2/test_refresh_token.sql   # mọi dòng phải là PASS
```

Đã chạy trên PostgreSQL 16.2:
- **41/41 PASS** trên database tạo mới, và trên database 29/10 gốc chạy migration 01 + 02.
- Catalog của hai đường (cột, ràng buộc, index, hàm, trigger, view, comment, seed) **giống hệt**.
- Migration 02 chạy được khi đã có phiên cũ ghi lý do tự do (ràng buộc để NOT VALID, VALIDATE sau khi chuẩn hóa).
- Hai request refresh đồng thời cùng một token: được xếp hàng, không deadlock.
- Đăng nhập đồng thời với khóa tài khoản: lệnh khóa chờ đăng nhập commit, rồi thu hồi phiên mới. Bỏ `FOR SHARE` trong `fn_tao_phien_dang_nhap` thì phiên mới lọt qua, nên dòng đó là bắt buộc.

## Cần quyết / chưa làm

- Thời hạn theo vai trò và thời gian lưu trữ là đề xuất; bệnh viện quyết định.
- **Audit log truy cập hồ sơ** (ai xem hoặc sửa hồ sơ nào) chưa có. `phiendangnhap` chỉ cho biết ai đăng nhập từ đâu.
- Chưa giới hạn số thiết bị đăng nhập cùng lúc cho mỗi tài khoản.
