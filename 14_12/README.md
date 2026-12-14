# 14_12 — Bổ sung theo báo cáo API của team web

Phần bổ sung này trả lời một phần báo cáo `API_CHUA_TRIEN_KHAI.vi.md`. Vì database **dùng chung cho nhiều team**, mọi phần đều theo nguyên tắc: chỉ thêm, không sửa hay xóa cái đang có; danh mục ở tầng ứng dụng là bảng dữ liệu (mỗi team tự thêm); quy tắc nghiệp vụ riêng của từng team để ở backend.

| Phần | API trong báo cáo | Nội dung |
|---|---|---|
| 1 | `forgot-password` | Mã khôi phục mật khẩu (OTP) |
| 2 | `medrec01`, `medrec02` | Khung biểu mẫu dùng chung + bộ câu hỏi phân loại bệnh án |
| 3 | `medrec14` | Hủy (xóa mềm) hồ sơ bệnh án |
| 4 | `notif01`, `notif02`, `notif04` | Hộp thông báo |
| 5 | `token01` | Thiết bị nhận thông báo đẩy |
| 6 | `lab01` | Chỉ định cận lâm sàng (xét nghiệm, chẩn đoán hình ảnh) |

## Các file

| File | Dùng khi |
|---|---|
| `New_restructured.sql` | Tạo database **mới** (đã gồm toàn bộ) |
| `03_migration_khoi_phuc_mat_khau_phan_loai.sql` | Phần 1, 2. Chạy trên database **đang ở bản 30_11_ver2** |
| `04_migration_huy_ho_so_thong_bao.sql` | Phần 3, 4, 5. Chạy **sau 03** |
| `05_migration_chi_dinh_can_lam_sang.sql` | Phần 6. Chạy **sau 04** |
| `06_supabase_khoa_truy_cap.sql` | **Bắt buộc trên Supabase**, chạy sau migration cuối: khóa các bảng, view, hàm mới khỏi API (anon/authenticated) |
| `kiem_tra_truoc_cap_nhat.sql`, `kiem_tra_sau_cap_nhat.sql` | Kiểm tra chỉ đọc trước và sau khi cập nhật database đang chạy |
| `HUONG_DAN_CAP_NHAT_SUPABASE.md` | **Hướng dẫn từng bước cập nhật Supabase**: người đẩy cập nhật đọc file này |
| `test_*.sql` (3 file) | Kiểm thử, tự in PASS/FAIL, ROLLBACK ở cuối. **Chỉ chạy trên database không có dữ liệu thật** |

**Áp dụng database:**
- **Database mới:** chạy `New_restructured.sql`.
- **Đang ở 30_11_ver2:** chạy `03`, `04`, `05`.
- **Đang ở 29/10 gốc:** chạy `../30_11_ver2/01`, `../30_11_ver2/02`, rồi `03`, `04`, `05`.

Mỗi migration chạy một lần, trong transaction. Sao lưu trước khi chạy.

## Ảnh hưởng tới các team khác

Bảng **mới**: 16 bảng, trong đó có 3 bảng danh mục là `danhmucloaimau`, `danhmucloaithongbao` và `danhmuccanlamsang`. Database tăng từ 46 lên 62 bảng, từ 2 lên 6 view. Bảng **đang dùng chung** chỉ thay đổi như sau:

| Bảng | Thay đổi | Có làm hỏng code đang chạy không |
|---|---|---|
| `hosobenhan` | Thêm 3 cột cho phép NULL (`thoi_diem_huy`, `ma_nguoi_huy`, `ly_do_huy`); ràng buộc chỉ áp lên 3 cột mới; trigger **tự điền**, không chặn | Không. Đã thử: database có sẵn hồ sơ `cancelled` cũ, team khác sửa hồ sơ đó vẫn được |
| `phiendangnhap` | Thêm `UNIQUE (ma_phien_dang_nhap, ma_tai_khoan)` | Không. Luôn thỏa vì đã có khóa chính |
| `taikhoan`, `phiendangnhap` | Thêm trigger AFTER: gỡ token thiết bị khi khóa tài khoản hoặc thu hồi phiên | Không. Chỉ ghi vào bảng mới |
| `ketquacanlamsang` | **Không sửa gì**; chỉ bị bảng chi tiết chỉ định tham chiếu tới | Không. Ghi kết quả như cũ; chỉ phiếu kết quả **đang trả lời một chỉ định** thì không xóa được |

Không đổi tên, không đổi kiểu cột, không đổi FK. Team dùng Prisma chỉ cần introspect lại để thấy cột và bảng mới.

---

## Phần 1 — Quên mật khẩu

**Bảng `makhoiphuc`:**
- Chỉ lưu **HMAC-SHA256** (32 byte) của mã OTP.
- Hạn dùng 5 phút; nhập sai tối đa 5 lần; mỗi tài khoản chỉ có một mã còn hiệu lực.
- Có `kenh_gui` và `dia_chi_nhan` (SMS hoặc EMAIL), không gắn cứng với SMS.

| Bước | Gọi | Kết quả |
|---|---|---|
| Nhập **tên đăng nhập** | `fn_tao_ma_khoi_phuc(ten_dang_nhap, hmac_otp, ip)` | `OK` (kèm `kenh`, `dia_chi_gui` để gửi), `KHONG_TIM_THAY`, `CHO_GUI_LAI` (chưa đủ 60 giây), `QUA_GIOI_HAN` (quá 5 mã/giờ) |
| (Tùy chọn) nhập mã | `fn_kiem_tra_ma_khoi_phuc(ten_dang_nhap, hmac_otp)` | `OK`, `SAI_MA`, `HET_LUOT`, `HET_HAN`, `KHONG_HOP_LE`. Chưa dùng mã |
| Đặt mật khẩu mới | `fn_dat_lai_mat_khau(ten_dang_nhap, hmac_otp, mat_khau_moi_da_bam)` | Khi `OK`: mã bị dùng, mật khẩu được đổi, mọi phiên đăng nhập bị thu hồi |
| Job hằng ngày | `fn_don_dep_ma_khoi_phuc()` | Xóa mã cũ hơn 30 ngày |

**Quy tắc bắt buộc:**
- **Hỏi tên đăng nhập, không hỏi số điện thoại**, vì người thân có thể dùng chung số.
- Dùng **HMAC kèm khóa bí mật của server**; OTP 6 số mà dùng SHA-256 thường thì dò ra ngay.
- Bước 1 trả **cùng một thông báo** cho mọi kết quả, để không lộ tài khoản nào tồn tại.
- **Luôn COMMIT** kể cả khi `SAI_MA`, nếu không số lần nhập sai sẽ không được tính.
- **Kênh EMAIL:** bảng đã sẵn sàng, nhưng bảng `nguoi` **chưa có cột email**. Cần các team thống nhất trước khi thêm cột đó.

## Phần 2 — Khung biểu mẫu & bộ câu hỏi phân loại

**Các bảng:**
- `danhmucloaimau` → `maubieu` (mỗi dòng là một phiên bản) → `phanmau` → `cauhoi` → `luachon`.
- `phieutraloi` → `cautraloi` → `cautraloiluachon` (câu chọn nhiều).
- Phiếu loại `PHAN_LOAI` có thêm bảng con **`phieuphanloai`** (kết quả app gợi ý, bác sĩ chốt), giống cách `hosobenhan` có bảng con cấp/mạn.

**Dùng chung cho các team:**
- Team khác thêm loại mẫu của mình bằng một dòng trong `danhmucloaimau`, rồi tạo mẫu.
- Phiếu loại thường nộp bằng `fn_nop_phieu` và không cần bảng con.
- Cây mẫu khớp đặc tả `templates → sections → questions → options`.

**Phân chia trách nhiệm (phân loại):**
- **Database:** lưu câu hỏi, câu trả lời và kết quả.
- **Bác sĩ:** soạn **nội dung câu hỏi** (nhập như dữ liệu) và đưa ra **quy tắc** CAP/MAN; backend cài quy tắc đó.
- **Kết quả chính thức:** bác sĩ chốt, chính là `hosobenhan.loai_benh_an`.

**Vòng đời mẫu:** `NHAP` (sửa thoải mái) → `fn_phat_hanh_mau` → `DANG_DUNG` ↔ `NGUNG_DUNG`.
- Đã phát hành thì khóa nội dung. Muốn sửa thì tạo phiên bản mới; phiên bản cũ tự ngừng.
- Chỉ có **một** bộ phân loại `DANG_DUNG` tại một thời điểm.
- Mỗi câu hỏi và lựa chọn có `ma_code` ổn định để backend viết quy tắc.

| API | Gọi |
|---|---|
| `medrec01` | `fn_bo_cau_hoi_phan_loai()`: JSON phần → câu hỏi → lựa chọn. Với mẫu bất kỳ: `fn_cau_truc_mau(ma_mau)` |
| `medrec02` | Trong **một transaction**:<br>1. `fn_tao_phieu_phan_loai(ma_benh_nhan)` (truyền NULL nếu chưa đăng nhập)<br>2. `fn_luu_cau_tra_loi(ma_phieu, json)`<br>3. Backend đọc `fn_doc_cau_tra_loi(ma_phieu)` và áp quy tắc<br>4. `fn_nop_phieu_phan_loai(ma_phieu, 'CAP' hoặc 'MAN', 'phiên bản quy tắc')` |
| Bác sĩ chốt | `fn_xac_nhan_phan_loai(ma_phieu, ma_ho_so, ma_nhan_vien)` |
| Đánh giá quy tắc | `v_doi_chieu_phan_loai`: so gợi ý của app với kết quả bác sĩ chốt |

**JSON câu trả lời** (dùng chung cho lưu và đọc):
```json
{"THOI_GIAN_TUAN": 8, "NGAY_BAT_DAU": "2026-10-01", "KIEU_XUAT_HIEN": "TUNG_DOT",
 "CO_PHU_MACH": true, "VI_TRI_PHU": ["MOI", "MI_MAT"]}
```
Gửi `null` để xóa câu trả lời của một câu. Các hàm phần 2 báo lỗi bằng exception (`P0001`, thông điệp tiếng Việt); backend trả 400.

## Phần 3 — Hủy (xóa mềm) hồ sơ

Hồ sơ **không bao giờ bị xóa hẳn**, vì luật yêu cầu lưu trữ hồ sơ bệnh án nhiều năm. "Xóa" nghĩa là chuyển `trang_thai = 'cancelled'`, giá trị đã có sẵn.

| Việc | Gọi |
|---|---|
| `medrec14` DELETE | `fn_huy_ho_so(ma_ho_so, ma_nguoi_huy, ly_do)`: TRUE nếu vừa hủy; FALSE nếu không có hoặc đã hủy (API trả 404) |
| Danh sách hồ sơ | Đọc **`v_hosobenhan_hieu_luc`** thay cho bảng gốc |

- Team nào chỉ đổi `trang_thai` trực tiếp thì trigger vẫn tự ghi thời điểm hủy.
- Khôi phục (đổi sang trạng thái khác) thì thông tin hủy bị xóa. Muốn giữ lịch sử hủy/khôi phục thì cần audit log (chưa làm).
- Hồ sơ đã hủy **trước** migration 04 có thể không có thời điểm hủy, vì không biết.
- Ai được hủy hồ sơ: backend của từng team kiểm.

## Phần 4 — Hộp thông báo

**Bảng `thongbao`:** mỗi dòng là một thông báo gửi một tài khoản.
- `ma_loai_thong_bao` lấy từ bảng `danhmucloaithongbao` (đã seed: `HE_THONG`, `NHAC_TAI_KHAM`, `NHAC_NHAT_KY`, `KET_QUA_CAN_LAM_SANG`, `DON_THUOC`; team khác tự thêm).
- `ma_ung_dung` để mỗi app lọc thông báo của mình; NULL nghĩa là mọi app đều hiện.
- `du_lieu` là JSON tùy app, ví dụ đường dẫn mở màn hình.

| API | Gọi |
|---|---|
| Tạo thông báo | `INSERT INTO thongbao (ma_tai_khoan, ma_loai_thong_bao, ma_ung_dung, tieu_de, noi_dung, du_lieu)` |
| `notif01` danh sách | `SELECT ... FROM thongbao WHERE ma_tai_khoan = $1 AND thoi_diem_xoa IS NULL AND (ma_ung_dung IS NULL OR ma_ung_dung = $app) ORDER BY thoi_diem_tao DESC LIMIT/OFFSET` |
| `notif02` đã đọc | `fn_danh_dau_da_doc(ma_thong_bao, ma_tai_khoan)`: gọi lặp an toàn; FALSE nếu không phải của tài khoản đó |
| Đọc tất cả | `fn_danh_dau_doc_tat_ca(ma_tai_khoan, ma_ung_dung)` |
| `notif04` xóa | `fn_xoa_thong_bao(ma_thong_bao, ma_tai_khoan)` (xóa mềm) |
| Job | `fn_don_dep_thong_bao()`: xóa hẳn thông báo đã xóa quá 90 ngày |

**Không đưa chẩn đoán hay kết quả vào `tieu_de`**, vì thông báo đẩy hiện trên màn hình khóa.

## Phần 5 — Thiết bị nhận thông báo đẩy

**Bảng `thietbinhanthongbao`:**
- `nha_cung_cap` nhận `FCM`, `APNS` hoặc `WEB_PUSH`, không gắn cứng FCM.
- `ma_ung_dung` bắt buộc, vì mỗi app có dự án push riêng.
- Gắn với `phiendangnhap` là **tùy chọn**, để team không dùng phiên đăng nhập vẫn đăng ký được.

| Việc | Gọi |
|---|---|
| `token01` đăng ký | `fn_dang_ky_thiet_bi(ma_tai_khoan, ma_ung_dung, nha_cung_cap, token, nen_tang, ma_phien)`: gọi lặp an toàn; token đang ở tài khoản khác (máy đổi người dùng) sẽ bị gỡ khỏi chỗ cũ |
| Lấy token để gửi | `SELECT ... FROM v_thietbinhanthongbao_hieu_luc WHERE ma_tai_khoan = $1 AND ma_ung_dung = $app` |
| Token hết hiệu lực / tắt thông báo / đăng xuất | `fn_go_thiet_bi(nha_cung_cap, token, ly_do, ma_tai_khoan)` |
| Job | `fn_don_dep_thiet_bi()`: xóa token đã gỡ quá 90 ngày |

**Database tự gỡ token** khi phiên bị thu hồi (đăng xuất, mất máy, đổi mật khẩu, token bị đánh cắp) hoặc khi tài khoản bị khóa. Nhờ vậy máy đã mất không nhận thông báo y tế nữa.

## Phần 6 — Chỉ định cận lâm sàng

Đặc tả gọi là `lab_requests`. Tên "cận lâm sàng" khớp với bảng kết quả `ketquacanlamsang` đã có, và dùng được cho cả chẩn đoán hình ảnh.

**Các bảng:**
- `danhmuccanlamsang`: danh mục.
  - Đã seed 13 mục khớp đúng các cột kết quả đang có (công thức máu, CRP, IgE, tryptase, chức năng tuyến giáp, ASST…).
  - Mỗi mục ghi `cot_ket_qua` để backend biết ghi kết quả vào cột nào.
  - `pham_vi` (CAP, MAN, CA_HAI) cho biết mục dùng cho loại bệnh án nào.
  - Team khác thêm mục bằng một dòng dữ liệu; mục ngừng dùng thì đặt `dang_su_dung = FALSE`.
- `chidinhcanlamsang`: phiếu chỉ định, gắn với một phiên khám và bác sĩ chỉ định, có mức ưu tiên `THUONG` hoặc `KHAN`.
- `chitietchidinhcanlamsang`: từng mục trong phiếu. Mục có kết quả thì **trỏ tới một phiếu kết quả `ketquacanlamsang` cùng hồ sơ**; phiếu kết quả này có thể nằm ở lần khám sau.

**Trạng thái phiếu do database tự tính** từ các mục: `CHO_KET_QUA` → `MOT_PHAN` → `HOAN_THANH`. Phiếu chuyển `HUY` khi hủy cả phiếu, và chỉ được hủy khi chưa có kết quả nào.

| Việc | Gọi |
|---|---|
| `lab01` tạo chỉ định | `fn_tao_chi_dinh_can_lam_sang(ma_phien_kham, ma_bac_si, ARRAY['CRP', ...], 'THUONG' hoặc 'KHAN', ly_do, ghi_chu)`. Mã trùng được gộp. Báo lỗi nếu mã không có trong danh mục, đã ngừng dùng, sai loại bệnh án, hoặc hồ sơ đã hủy |
| Có kết quả | Nhập phiếu kết quả vào `ketquacanlamsang` như cũ, rồi gọi `fn_ghi_ket_qua_chi_dinh(ma_chi_dinh, ma_ket_qua, ARRAY[...])`. Truyền NULL thay mảng nghĩa là mọi mục đang chờ |
| Hủy một mục còn chờ | `fn_huy_muc_chi_dinh(ma_chi_dinh, ma_muc)`. Không cho hủy mục cuối cùng; khi đó hãy hủy cả phiếu |
| Hủy cả phiếu | `fn_huy_chi_dinh(ma_chi_dinh, ma_nguoi_huy, ly_do)` |
| Danh sách | `v_chidinhcanlamsang_tong_quan`: số mục, số mục có kết quả, các mục đang chờ |

Ghi trực tiếp vào bảng vẫn được kiểm tra bằng trigger: sai loại bệnh án, kết quả thuộc hồ sơ khác, mở lại phiếu đã hủy, hay đưa mục đã có kết quả về chờ đều bị chặn.

---

## Kiểm thử

```bash
psql -d TEN_DATABASE -f 14_12/test_khoi_phuc_phan_loai.sql
psql -d TEN_DATABASE -f 14_12/test_huy_ho_so_thong_bao.sql
psql -d TEN_DATABASE -f 14_12/test_chi_dinh_can_lam_sang.sql
psql -d TEN_DATABASE -f 30_11_ver2/test_refresh_token.sql      # phần cũ vẫn phải PASS
```

Đã chạy trên PostgreSQL 16.2:
- **89/89, 49/49, 39/39 và 41/41 PASS** trên cả 3 đường: database mới; 30_11_ver2 + 03 + 04 + 05; 29/10 gốc + 01 + 02 + 03 + 04 + 05.
- `pg_dump` schema của database mới và của 30_11_ver2 + 03 + 04 + 05 **giống hệt nhau**.
- Database đang chạy có hồ sơ `cancelled` cũ: migration 04 chạy được, và team khác vẫn sửa được hồ sơ đó.
- Chạy đồng thời:
  - hai yêu cầu quên mật khẩu cho cùng tài khoản: chỉ còn một mã hiệu lực;
  - đăng ký token đúng lúc báo mất máy: token bị gỡ, không lọt.

## Cần các team / bác sĩ quyết

1. **Danh sách câu hỏi và quy tắc phân loại** (bác sĩ cung cấp).
2. **Có thêm cột email vào `nguoi` không**, để mở kênh EMAIL cho quên mật khẩu.
3. **Phạm vi mẫu phiếu động** (các API `tmpl`, `sec`, `ques`, `ansimg`). Khung bảng đã sẵn; với `ansimg`, `tepdinhkem.ma_ho_so` đang bắt buộc có giá trị, nên phiếu chưa gắn hồ sơ thì chưa gắn ảnh được.

## Chưa làm

- Hàm sao chép mẫu đã phát hành thành phiên bản mới.
- Audit log: ai xem hoặc sửa hồ sơ nào, lịch sử hủy/khôi phục.
