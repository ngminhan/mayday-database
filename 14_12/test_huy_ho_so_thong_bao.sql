-- Kiểm thử: hủy (xóa mềm) hồ sơ + hộp thông báo + thiết bị nhận thông báo đẩy.
-- Chạy trên database đã có schema 14_12. Mọi dữ liệu thử bị ROLLBACK ở cuối.
-- Mỗi dòng in ra bắt đầu bằng PASS hoặc FAIL.

\set QUIET on
\set ON_ERROR_STOP on
\pset format unaligned
\pset tuples_only on

BEGIN;

CREATE FUNCTION pg_temp.kt(p_ten TEXT, p_thuc_te TEXT, p_mong_doi TEXT) RETURNS TEXT
LANGUAGE sql AS $$
    SELECT CASE WHEN p_thuc_te IS NOT DISTINCT FROM p_mong_doi THEN 'PASS ' ELSE 'FAIL ' END
           || p_ten || ' => ' || coalesce(p_thuc_te, 'NULL')
           || CASE WHEN p_thuc_te IS DISTINCT FROM p_mong_doi
                   THEN ' (mong đợi ' || coalesce(p_mong_doi, 'NULL') || ')' ELSE '' END
$$;

CREATE FUNCTION pg_temp.loi(p_ten TEXT, p_sql TEXT, p_sqlstate TEXT) RETURNS TEXT
LANGUAGE plpgsql AS $$
BEGIN
    EXECUTE p_sql;
    RETURN 'FAIL ' || p_ten || ' => không phát sinh lỗi (mong đợi ' || p_sqlstate || ')';
EXCEPTION WHEN OTHERS THEN
    RETURN CASE WHEN SQLSTATE = p_sqlstate THEN 'PASS ' ELSE 'FAIL ' END
           || p_ten || ' => ' || SQLSTATE || ' ' || SQLERRM;
END;
$$;

CREATE FUNCTION pg_temp.tk(p_ten TEXT) RETURNS BIGINT
LANGUAGE sql AS $$ SELECT ma_tai_khoan FROM public.taikhoan WHERE ten_dang_nhap = p_ten $$;

CREATE FUNCTION pg_temp.ng(p_ten TEXT) RETURNS BIGINT
LANGUAGE sql AS $$ SELECT ma_nguoi FROM public.nguoi WHERE ho_ten = p_ten $$;

-- Dữ liệu nền
INSERT INTO public.nguoi (ho_ten, so_dien_thoai)
VALUES ('Benh nhan A', '0900000001'), ('Benh nhan B', '0900000002'), ('Bac si C', '0900000003');
INSERT INTO public.benhnhan (ma_benh_nhan) SELECT pg_temp.ng('Benh nhan A');
INSERT INTO public.benhnhan (ma_benh_nhan) SELECT pg_temp.ng('Benh nhan B');
INSERT INTO public.chinhanh (ten_chi_nhanh, dia_chi) VALUES ('Chi nhanh thu', 'Ha Noi');
INSERT INTO public.nhanvien (ma_nhan_vien, ma_chi_nhanh)
SELECT pg_temp.ng('Bac si C'), max(ma_chi_nhanh) FROM public.chinhanh;
INSERT INTO public.taikhoan (ma_nguoi, ma_vai_tro, ten_dang_nhap, mat_khau_ma_hoa)
SELECT pg_temp.ng(x.ho_ten), v.ma_vai_tro, x.ten_dn, 'hash'
FROM (VALUES ('Benh nhan A', 'benh_nhan', 'bn_a'),
             ('Benh nhan B', 'benh_nhan', 'bn_b'),
             ('Bac si C',    'bac_si',    'bs_c')) AS x(ho_ten, vai_tro, ten_dn)
JOIN public.vaitro v ON v.ten_vai_tro = x.vai_tro;
INSERT INTO public.hosobenhan (ma_benh_nhan, loai_benh_an) VALUES (pg_temp.ng('Benh nhan A'), 'CAP') RETURNING ma_ho_so AS hs1 \gset
INSERT INTO public.benhanmaydaycap (ma_ho_so) VALUES (:hs1);
INSERT INTO public.hosobenhan (ma_benh_nhan, loai_benh_an) VALUES (pg_temp.ng('Benh nhan A'), 'MAN') RETURNING ma_ho_so AS hs2 \gset
INSERT INTO public.benhanmaydayman (ma_ho_so) VALUES (:hs2);
SET CONSTRAINTS ALL IMMEDIATE;


\echo '======== HỦY (XÓA MỀM) HỒ SƠ ========'
SELECT pg_temp.kt('Ban đầu view có 2 hồ sơ', count(*)::TEXT, '2')
FROM public.v_hosobenhan_hieu_luc WHERE ma_benh_nhan = pg_temp.ng('Benh nhan A');
SELECT pg_temp.kt('Hủy hồ sơ', public.fn_huy_ho_so(:hs1, pg_temp.ng('Bac si C'), '  Tao nham  ')::TEXT, 'true');
SELECT pg_temp.kt('Ghi đủ thông tin hủy',
       trang_thai || ' ' || (thoi_diem_huy IS NOT NULL) || ' ' || (ma_nguoi_huy = pg_temp.ng('Bac si C')) || ' ' || ly_do_huy,
       'cancelled true true Tao nham')
FROM public.hosobenhan WHERE ma_ho_so = :hs1;
SELECT pg_temp.kt('Hủy lần hai', public.fn_huy_ho_so(:hs1, pg_temp.ng('Bac si C'))::TEXT, 'false');
SELECT pg_temp.kt('Hủy hồ sơ không tồn tại', public.fn_huy_ho_so(-1, pg_temp.ng('Bac si C'))::TEXT, 'false');
SELECT pg_temp.loi('Hủy mà không ghi người hủy', format('SELECT public.fn_huy_ho_so(%s, NULL)', :hs2), 'P0001');
SELECT pg_temp.kt('View chỉ còn hồ sơ chưa hủy', string_agg(ma_ho_so::TEXT, ','), :'hs2')
FROM public.v_hosobenhan_hieu_luc WHERE ma_benh_nhan = pg_temp.ng('Benh nhan A');
SELECT pg_temp.kt('Dữ liệu hồ sơ đã hủy vẫn còn nguyên',
       (SELECT count(*) FROM public.hosobenhan WHERE ma_ho_so = :hs1) || ' '
       || (SELECT count(*) FROM public.benhanmaydaycap WHERE ma_ho_so = :hs1), '1 1');

\echo '== Team khác chỉ đổi trạng thái trực tiếp (không bị chặn)'
UPDATE public.hosobenhan SET trang_thai = 'cancelled' WHERE ma_ho_so = :hs2;
SELECT pg_temp.kt('Đổi trực tiếp sang cancelled: tự ghi thời điểm hủy',
       (thoi_diem_huy IS NOT NULL) || ' ' || (ma_nguoi_huy IS NULL), 'true true')
FROM public.hosobenhan WHERE ma_ho_so = :hs2;
UPDATE public.hosobenhan SET trang_thai = 'in_progress' WHERE ma_ho_so = :hs2;
SELECT pg_temp.kt('Khôi phục: thông tin hủy được xóa, hồ sơ hiện lại',
       (h.thoi_diem_huy IS NULL) || ' ' || EXISTS (SELECT 1 FROM public.v_hosobenhan_hieu_luc v WHERE v.ma_ho_so = :hs2),
       'true true')
FROM public.hosobenhan h WHERE h.ma_ho_so = :hs2;
-- Giả lập hồ sơ đã 'cancelled' từ trước migration 04 (không có thông tin hủy).
UPDATE public.hosobenhan SET thoi_diem_huy = NULL, ma_nguoi_huy = NULL, ly_do_huy = NULL WHERE ma_ho_so = :hs1;
UPDATE public.hosobenhan SET chan_doan_tuyen_truoc = 'team khac sua' WHERE ma_ho_so = :hs1;
SELECT pg_temp.kt('Hồ sơ hủy từ trước (không có thời điểm hủy) vẫn sửa được cột khác',
       trang_thai || ' ' || chan_doan_tuyen_truoc, 'cancelled team khac sua')
FROM public.hosobenhan WHERE ma_ho_so = :hs1;
SELECT pg_temp.loi('Ghi thời điểm hủy cho hồ sơ chưa hủy',
       format('UPDATE public.hosobenhan SET thoi_diem_huy = now() WHERE ma_ho_so = %s', :hs2), '23514');
SELECT pg_temp.loi('Ghi lý do hủy cho hồ sơ chưa hủy',
       format('UPDATE public.hosobenhan SET ly_do_huy = %L WHERE ma_ho_so = %s', 'x', :hs2), '23514');
SELECT pg_temp.loi('Xóa hẳn hồ sơ vẫn bị chặn như trước (không đổi FK)',
       format('DELETE FROM public.hosobenhan WHERE ma_ho_so = %s', :hs1), '23503');


\echo '======== HỘP THÔNG BÁO ========'
INSERT INTO public.thongbao (ma_tai_khoan, ma_loai_thong_bao, ma_ung_dung, tieu_de, du_lieu)
VALUES (pg_temp.tk('bn_a'), 'HE_THONG', NULL, 'Chao mung', NULL) RETURNING ma_thong_bao AS tb1 \gset
INSERT INTO public.thongbao (ma_tai_khoan, ma_loai_thong_bao, ma_ung_dung, tieu_de, du_lieu)
VALUES (pg_temp.tk('bn_a'), 'NHAC_TAI_KHAM', 'APP_A', 'Ban co lich tai kham', NULL) RETURNING ma_thong_bao AS tb2 \gset
INSERT INTO public.thongbao (ma_tai_khoan, ma_loai_thong_bao, ma_ung_dung, tieu_de, du_lieu)
VALUES (pg_temp.tk('bn_a'), 'DON_THUOC', 'APP_B', 'Ban co cap nhat moi', jsonb_build_object('ma_ho_so', :hs2))
RETURNING ma_thong_bao AS tb3 \gset
INSERT INTO public.thongbao (ma_tai_khoan, ma_loai_thong_bao, tieu_de)
VALUES (pg_temp.tk('bn_b'), 'HE_THONG', 'Chao B');
SELECT pg_temp.loi('Loại thông báo không có trong danh mục',
       format('INSERT INTO public.thongbao (ma_tai_khoan, ma_loai_thong_bao, tieu_de) VALUES (%s, %L, %L)', pg_temp.tk('bn_a'), 'KHONG_CO', 'x'), '23503');
SELECT pg_temp.loi('Dữ liệu kèm không phải JSON object',
       format('INSERT INTO public.thongbao (ma_tai_khoan, ma_loai_thong_bao, tieu_de, du_lieu) VALUES (%s, %L, %L, %L)', pg_temp.tk('bn_a'), 'HE_THONG', 'x', '[1,2]'), '23514');
SELECT pg_temp.loi('Tiêu đề rỗng',
       format('INSERT INTO public.thongbao (ma_tai_khoan, ma_loai_thong_bao, tieu_de) VALUES (%s, %L, %L)', pg_temp.tk('bn_a'), 'HE_THONG', '  '), '23514');
SELECT pg_temp.kt('Danh sách app APP_A thấy thông báo chung + của APP_A', count(*)::TEXT, '2')
FROM public.thongbao
WHERE ma_tai_khoan = pg_temp.tk('bn_a') AND thoi_diem_xoa IS NULL
  AND (ma_ung_dung IS NULL OR ma_ung_dung = 'APP_A');
SELECT pg_temp.kt('Số chưa đọc của bn_a', count(*)::TEXT, '3')
FROM public.thongbao WHERE ma_tai_khoan = pg_temp.tk('bn_a') AND thoi_diem_doc IS NULL AND thoi_diem_xoa IS NULL;

\echo '== Đọc, xóa (notif02, notif04)'
SELECT pg_temp.kt('Đánh dấu đã đọc', public.fn_danh_dau_da_doc(:tb1, pg_temp.tk('bn_a'))::TEXT, 'true');
SELECT thoi_diem_doc AS doc_lan_1 FROM public.thongbao WHERE ma_thong_bao = :tb1 \gset
SELECT pg_temp.kt('Gọi lại vẫn TRUE, giữ thời điểm đọc đầu tiên',
       public.fn_danh_dau_da_doc(:tb1, pg_temp.tk('bn_a')) || ' ' || (SELECT thoi_diem_doc = :'doc_lan_1' FROM public.thongbao WHERE ma_thong_bao = :tb1),
       'true true');
SELECT pg_temp.kt('Người khác đánh dấu thông báo của bn_a', public.fn_danh_dau_da_doc(:tb1, pg_temp.tk('bn_b'))::TEXT, 'false');
SELECT pg_temp.kt('Đọc tất cả trong APP_A (bỏ qua APP_B)', public.fn_danh_dau_doc_tat_ca(pg_temp.tk('bn_a'), 'APP_A')::TEXT, '1');
SELECT pg_temp.kt('Xóa thông báo', public.fn_xoa_thong_bao(:tb3, pg_temp.tk('bn_a'))::TEXT, 'true');
SELECT pg_temp.kt('Xóa lần hai', public.fn_xoa_thong_bao(:tb3, pg_temp.tk('bn_a'))::TEXT, 'false');
SELECT pg_temp.kt('Đánh dấu đọc thông báo đã xóa', public.fn_danh_dau_da_doc(:tb3, pg_temp.tk('bn_a'))::TEXT, 'false');
SELECT pg_temp.kt('Người khác xóa thông báo của bn_a', public.fn_xoa_thong_bao(:tb2, pg_temp.tk('bn_b'))::TEXT, 'false');
INSERT INTO public.danhmucloaithongbao (ma_loai_thong_bao, ten_loai) VALUES ('NHAC_UONG_THUOC', 'Nhac uong thuoc (team khac)');
INSERT INTO public.thongbao (ma_tai_khoan, ma_loai_thong_bao, ma_ung_dung, tieu_de)
VALUES (pg_temp.tk('bn_a'), 'NHAC_UONG_THUOC', 'APP_C', 'Den gio uong thuoc');
SELECT pg_temp.kt('Team khác thêm loại thông báo bằng dữ liệu', count(*)::TEXT, '1')
FROM public.thongbao WHERE ma_loai_thong_bao = 'NHAC_UONG_THUOC';
UPDATE public.thongbao
SET thoi_diem_tao = now() - INTERVAL '200 days', thoi_diem_doc = NULL, thoi_diem_xoa = now() - INTERVAL '100 days'
WHERE ma_thong_bao = :tb3;
SELECT pg_temp.kt('Dọn thông báo đã xóa quá 90 ngày', public.fn_don_dep_thong_bao()::TEXT, '1');


\echo '======== THIẾT BỊ NHẬN THÔNG BÁO ĐẨY ========'
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), sha256('RT1'::BYTEA), 'ANDROID') AS p1 \gset
SELECT public.fn_dang_ky_thiet_bi(pg_temp.tk('bn_a'), 'APP_A', 'FCM', 'tokA', 'ANDROID', :p1) AS d1 \gset
SELECT pg_temp.kt('Đăng ký lại cùng token: không tạo bản ghi mới',
       (public.fn_dang_ky_thiet_bi(pg_temp.tk('bn_a'), 'APP_A', 'FCM', 'tokA', 'ANDROID', :p1) = :d1)::TEXT, 'true');
SELECT public.fn_dang_ky_thiet_bi(pg_temp.tk('bn_a'), 'APP_A', 'FCM', 'tokKhongPhien', 'WEB') \g /dev/null
SELECT pg_temp.kt('Team không dùng phiên đăng nhập vẫn đăng ký được', count(*)::TEXT, '2')
FROM public.v_thietbinhanthongbao_hieu_luc WHERE ma_tai_khoan = pg_temp.tk('bn_a');
SELECT pg_temp.loi('Đăng ký bằng phiên của tài khoản khác',
       format('SELECT public.fn_dang_ky_thiet_bi(%s, %L, %L, %L, NULL, %s)', pg_temp.tk('bn_b'), 'APP_A', 'FCM', 'tokX', :p1), 'P0001');

\echo '== Máy đổi người dùng'
SELECT public.fn_dang_ky_thiet_bi(pg_temp.tk('bn_b'), 'APP_A', 'FCM', 'tokA') \g /dev/null
SELECT pg_temp.kt('Token chuyển sang bn_b, bản ghi của bn_a bị gỡ', ly_do_vo_hieu, 'CHUYEN_TAI_KHOAN')
FROM public.thietbinhanthongbao WHERE ma_thiet_bi = :d1;
SELECT pg_temp.kt('Mỗi tài khoản còn 1 token',
       (SELECT count(*) FROM public.v_thietbinhanthongbao_hieu_luc WHERE ma_tai_khoan = pg_temp.tk('bn_a')) || ' '
       || (SELECT count(*) FROM public.v_thietbinhanthongbao_hieu_luc WHERE ma_tai_khoan = pg_temp.tk('bn_b')), '1 1');

\echo '== Thu hồi phiên, khóa tài khoản'
SELECT public.fn_dang_ky_thiet_bi(pg_temp.tk('bn_a'), 'APP_A', 'FCM', 'tokA2', 'ANDROID', :p1) AS d2 \gset
SELECT public.fn_thu_hoi_phien(:p1, pg_temp.tk('bn_a'), 'MAT_THIET_BI', pg_temp.ng('Benh nhan A')) \g /dev/null
SELECT pg_temp.kt('Báo mất máy => token của phiên đó bị gỡ', ly_do_vo_hieu, 'THU_HOI_PHIEN')
FROM public.thietbinhanthongbao WHERE ma_thiet_bi = :d2;
SELECT pg_temp.kt('Token không gắn phiên không bị ảnh hưởng', string_agg(token, ','), 'tokKhongPhien')
FROM public.v_thietbinhanthongbao_hieu_luc WHERE ma_tai_khoan = pg_temp.tk('bn_a');
SELECT pg_temp.loi('Đăng ký vào phiên đã thu hồi',
       format('SELECT public.fn_dang_ky_thiet_bi(%s, %L, %L, %L, NULL, %s)', pg_temp.tk('bn_a'), 'APP_A', 'FCM', 'tokA3', :p1), 'P0001');
UPDATE public.taikhoan SET trang_thai_hoat_dong = FALSE WHERE ten_dang_nhap = 'bn_a';
SELECT pg_temp.kt('Khóa tài khoản => mọi token còn lại bị gỡ',
       (SELECT ly_do_vo_hieu FROM public.thietbinhanthongbao WHERE token = 'tokKhongPhien') || ' '
       || (SELECT count(*) FROM public.v_thietbinhanthongbao_hieu_luc WHERE ma_tai_khoan = pg_temp.tk('bn_a')),
       'KHOA_TAI_KHOAN 0');
SELECT pg_temp.loi('Tài khoản bị khóa không đăng ký được',
       format('SELECT public.fn_dang_ky_thiet_bi(%s, %L, %L, %L)', pg_temp.tk('bn_a'), 'APP_A', 'FCM', 'tokA4'), 'P0001');
UPDATE public.taikhoan SET trang_thai_hoat_dong = TRUE WHERE ten_dang_nhap = 'bn_a';

\echo '== Gỡ token, phiên hết hạn, ràng buộc'
SELECT pg_temp.kt('Nhà cung cấp báo token hết hiệu lực', public.fn_go_thiet_bi('FCM', 'tokA')::TEXT, '1');
SELECT pg_temp.loi('Lý do gỡ không hợp lệ', $$SELECT public.fn_go_thiet_bi('FCM', 'tokA', 'KHOA_TAI_KHOAN')$$, 'P0001');
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_b'), sha256('RT2'::BYTEA), 'IOS') AS p2 \gset
SELECT public.fn_dang_ky_thiet_bi(pg_temp.tk('bn_b'), 'APP_A', 'APNS', 'tokB', 'IOS', :p2) \g /dev/null
UPDATE public.phiendangnhap
SET thoi_diem_tao = now() - INTERVAL '100 days', thoi_diem_hoat_dong_cuoi = now() - INTERVAL '100 days',
    thoi_diem_het_han = now() - INTERVAL '1 day'
WHERE ma_phien_dang_nhap = :p2;
SELECT pg_temp.kt('Phiên quá hạn tuyệt đối => token không còn trong danh sách gửi', count(*)::TEXT, '0')
FROM public.v_thietbinhanthongbao_hieu_luc WHERE token = 'tokB';
SELECT pg_temp.loi('Nhà cung cấp không hỗ trợ',
       format('SELECT public.fn_dang_ky_thiet_bi(%s, %L, %L, %L)', pg_temp.tk('bn_b'), 'APP_A', 'GCM', 'tokG'), '23514');
SELECT pg_temp.loi('Token quá dài',
       format('SELECT public.fn_dang_ky_thiet_bi(%s, %L, %L, %L)', pg_temp.tk('bn_b'), 'APP_A', 'FCM', repeat('x', 2000)), '23514');
SELECT pg_temp.loi('Hai bản ghi còn hiệu lực cho cùng token',
       format('INSERT INTO public.thietbinhanthongbao (ma_tai_khoan, ma_ung_dung, nha_cung_cap, token) VALUES (%s, %L, %L, %L), (%s, %L, %L, %L)',
              pg_temp.tk('bn_a'), 'APP_A', 'FCM', 'tokDup', pg_temp.tk('bn_b'), 'APP_A', 'FCM', 'tokDup'), '23505');
SELECT pg_temp.loi('Gắn phiên của tài khoản khác (ghi trực tiếp)',
       format('INSERT INTO public.thietbinhanthongbao (ma_tai_khoan, ma_phien_dang_nhap, ma_ung_dung, nha_cung_cap, token) VALUES (%s, %s, %L, %L, %L)',
              pg_temp.tk('bn_b'), :p1, 'APP_A', 'FCM', 'tokY'), '23503');
-- Trigger giữ nguyên thoi_diem_tao nên không lùi thời gian được; thử bằng tham số giữ lại.
SELECT pg_temp.kt('Dọn mặc định (90 ngày): chưa xóa token vừa gỡ', public.fn_don_dep_thiet_bi()::TEXT, '0');
SELECT pg_temp.kt('Dọn với thời gian giữ 0: xóa 4 token đã gỡ', public.fn_don_dep_thiet_bi(INTERVAL '0')::TEXT, '4');
-- Câu lệnh riêng: nếu đếm chung câu lệnh với hàm xóa sẽ đọc snapshot trước khi xóa.
SELECT pg_temp.kt('Token còn hiệu lực được giữ lại', string_agg(token, ','), 'tokB') FROM public.thietbinhanthongbao;

ROLLBACK;
