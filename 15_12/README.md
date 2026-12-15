# 15_12 — Bổ sung khoa, ảnh đại diện và mẫu bệnh án

Bản này kế thừa [14_12](../14_12/README.md). Database dùng chung cho nhiều team nên các hồ sơ cấp, mạn và phiếu phân loại vẫn ghi theo cách cũ. **Team backend cần xử lý riêng `TUY_CHINH` trước khi mở chức năng tạo bệnh án theo mẫu của bác sĩ.**

| Phần | API liên quan | Nội dung |
|---|---|---|
| 1 | `admin06`, quản lý khoa và phòng khám | Phân nhân viên vào đúng khoa, phòng và chi nhánh |
| 2 | Tài khoản người dùng | Lưu đường dẫn ảnh đại diện |
| 3 | `tmpl01–05`, `medrec03`, `medrec07` | Tạo, chia sẻ, phát hành mẫu và chọn mẫu theo lần khám |

## Các file

| File | Dùng khi |
|---|---|
| [New_restructured.sql](New_restructured.sql) | Tạo database **mới**, đã gồm 07, 08, 09 |
| [07_migration_khoa_phong.sql](07_migration_khoa_phong.sql) | Phần 1. Chạy trên database **đang ở 14_12** |
| [08_migration_avatar.sql](08_migration_avatar.sql) | Phần 2. Chạy **sau 07** |
| [09_migration_template_benh_an.sql](09_migration_template_benh_an.sql) | Phần 3. Chạy **sau 08** |
| [10_supabase_khoa_truy_cap.sql](10_supabase_khoa_truy_cap.sql) | **Bắt buộc trên Supabase**. Chạy sau 09 để khóa quyền API của phần mới |
| [Kiểm tra trước](kiem_tra_truoc_cap_nhat.sql), [kiểm tra sau](kiem_tra_sau_cap_nhat.sql) | Chỉ đọc, dùng trước và sau khi cập nhật |
| [Hướng dẫn cập nhật Supabase](HUONG_DAN_CAP_NHAT_SUPABASE.md) | Người cập nhật database đọc file này trước khi chạy |
| `test_*.sql` (4 file) | Chỉ chạy trên database thử nghiệm. Mỗi file tự ROLLBACK và in PASS nếu thành công |

**Cách áp dụng**

- **Database mới**, chưa mở cho client — chạy `New_restructured.sql`, [06 của 14_12](../14_12/06_supabase_khoa_truy_cap.sql), rồi 10. Không chạy thêm 07–09.
- **Đang ở 14_12**, đã chạy 06 — kiểm tra trước, chạy lần lượt 07, 08, 09, 10.
- **Cũ hơn 14_12** — làm theo [hướng dẫn 14_12](../14_12/HUONG_DAN_CAP_NHAT_SUPABASE.md) trước.

Cả hai đường cài đặt đều kết thúc bằng `kiem_tra_sau_cap_nhat.sql`. Mỗi migration 07–09 chạy một lần trong transaction riêng. File 10 chạy lại được.

## Ảnh hưởng tới các team khác

| Bảng | Thay đổi | Team đang dùng cần chú ý gì |
|---|---|---|
| `khoaphong` | Tạo nếu chưa có, kiểm tra cấu trúc nếu đã có | Giữ nguyên mã khoa và dữ liệu. Dừng nếu cấu trúc khác bản đã đối chiếu |
| `phongkham`, `nhanvien` | Thêm `ma_khoa_phong`. Riêng `nhanvien` thêm `ma_phong_kham` | Dữ liệu cũ được để NULL. Khi phân công cần ghi đúng bộ chi nhánh, khoa, phòng |
| `nguoi` | Thêm `duong_dan_anh_dai_dien` | Chưa có ảnh thì để NULL |
| `maubieu` | Thêm `pham_vi_chia_se` | Chỉ dùng cho mẫu `BENH_AN`. Mẫu `PHAN_LOAI` giữ nguyên |
| `hosobenhan`, `phienkham` | Cho phép thêm `TUY_CHINH`. Thêm `ma_mau_ban_dau` ở hồ sơ và `ma_mau` ở phiên khám | Không dùng nhánh mặc định “khác CAP thì là MAN” |
| `phieutraloi` | Thêm `ma_phien_kham` | Phiếu bệnh án phải khớp phiên, hồ sơ, bệnh nhân và phiên bản mẫu |

## Phần 1 — Khoa và phòng khám

Một chi nhánh có nhiều khoa, một khoa có nhiều phòng. Mỗi nhân viên có tối đa một khoa và một phòng tại một thời điểm. Ví dụ, nhân viên thuộc khoa A thì không gán được vào phòng của khoa B, kể cả hai khoa cùng chi nhánh.

Phân khoa cho phòng trước, sau đó mới phân nhân viên. Có thể điền khoa trước và để phòng NULL. Migration không tự gán nhân viên cũ vào một khoa bất kỳ.

## Phần 2 — Ảnh đại diện

Backend tải ảnh lên kho tệp rồi lưu khóa tương đối, ví dụ `avatars/123/a.webp`. Khi gỡ ảnh, đặt cột về NULL. Không ghi URL ký tạm thời. Người chưa có hồ sơ bệnh án cũng dùng được ảnh đại diện.

## Phần 3 — Mẫu bệnh án

Dùng lại cây `maubieu → phanmau → cauhoi → luachon` của 14_12. Bác sĩ tạo nháp, tự phát hành và chọn `RIENG_TU` hoặc `CONG_KHAI`. Chỉ tác giả sửa mẫu. Bác sĩ khác có thể dùng hoặc sao chép mẫu công khai đang phát hành.

| Việc cần làm | Hàm hoặc cột dùng đến |
|---|---|
| Xem danh sách và chi tiết | `fn_danh_sach_mau_benh_an()`, `fn_cau_truc_mau(ma_mau)` |
| Phát hành bản nháp | `fn_phat_hanh_mau(ma_mau)` |
| Tạo phiên bản tiếp theo của mẫu mình sở hữu | `fn_sao_chep_mau_benh_an(ma_mau)` |
| Sao chép thành mẫu độc lập | `fn_sao_chep_mau_benh_an(ma_mau, 'MA_MOI')` |
| Ghi và nộp câu trả lời | `fn_luu_cau_tra_loi`, `fn_nop_phieu` |

Ví dụ, hồ sơ chọn mẫu A lúc đăng ký. Bác sĩ nhận ca phải dùng A ở lần khám đầu. Lần hai có thể chọn B. Khi tác giả phát hành phiên bản mới của A, lần khám đầu vẫn trỏ đến phiên bản A đã dùng. Quyền dùng chung mẫu không cấp quyền đọc bệnh án của người khác.

## Kiểm thử

Chạy từ thư mục gốc repo, trên database thử nghiệm đã cài đủ bản 15_12. Dùng Bash và đặt `TEST_DB_URL` trỏ tới database không chứa dữ liệu thật.

```bash
for file in 15_12/test_*.sql 14_12/test_*.sql; do
    psql -X -v ON_ERROR_STOP=1 "$TEST_DB_URL" -f "$file" || break
done
```

**Kỳ vọng** — bốn file mới mỗi file in một dòng PASS. Ba file cũ không có dòng FAIL.

## Chưa làm

- Chưa cập nhật backend, giao diện và kho tệp. Chưa triển khai lên database chung.
- Chưa mở rộng kết quả xét nghiệm chuyên biệt CAP/MAN cho loại `TUY_CHINH`.
- Chưa kiểm thử quyền trên project Supabase thật. Cần kiểm tra lại bằng role backend đang dùng.
