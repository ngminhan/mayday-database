-- Kiểm thử phiên đăng nhập & refresh token.
-- Chạy trên database đã có schema cuối (New_restructured.sql, hoặc 29/10 gốc + migration 01 + 02).
-- Mọi dữ liệu thử bị ROLLBACK ở cuối. Mỗi dòng in ra bắt đầu bằng PASS hoặc FAIL.

\set QUIET on
\set ON_ERROR_STOP on
\pset format unaligned
\pset tuples_only on

BEGIN;

-- Token gốc giả lập: chuỗi ký tự; DB chỉ nhận SHA-256 32 byte.
CREATE FUNCTION pg_temp.h(p TEXT) RETURNS BYTEA
LANGUAGE sql AS $$ SELECT sha256(convert_to(p, 'UTF8')) $$;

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
LANGUAGE sql AS $$ SELECT ma_nguoi FROM public.taikhoan WHERE ten_dang_nhap = p_ten $$;

-- Dữ liệu: 1 bệnh nhân, 1 bác sĩ, 1 admin
WITH n AS (
    INSERT INTO public.nguoi (ho_ten, so_dien_thoai)
    VALUES ('Benh nhan A', '0900000001'), ('Bac si B', '0900000002'), ('Admin C', '0900000003')
    RETURNING ma_nguoi, ho_ten
)
INSERT INTO public.taikhoan (ma_nguoi, ma_vai_tro, ten_dang_nhap, mat_khau_ma_hoa)
SELECT n.ma_nguoi, v.ma_vai_tro, x.ten_dn, 'hash_cu'
FROM n
JOIN (VALUES ('Benh nhan A', 'benh_nhan', 'bn_a'),
             ('Bac si B',    'bac_si',    'bs_b'),
             ('Admin C',     'admin',     'ad_c')) AS x(ho_ten, vai_tro, ten_dn)
  ON x.ho_ten = n.ho_ten
JOIN public.vaitro v ON v.ten_vai_tro = x.vai_tro;

\echo '== Thời hạn theo vai trò'
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), pg_temp.h('A'), 'ANDROID', 'Samsung A54', '10.0.0.1') AS p1 \gset
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bs_b'), pg_temp.h('BS1'), 'WEB', 'May phong kham 3') AS p_bs \gset
SELECT pg_temp.kt('Bệnh nhân: hạn tuyệt đối', (thoi_diem_het_han - thoi_diem_tao)::TEXT, '90 days')
FROM public.phiendangnhap WHERE ma_phien_dang_nhap = :p1;
SELECT pg_temp.kt('Bác sĩ: hạn tuyệt đối', (thoi_diem_het_han - thoi_diem_tao)::TEXT, '12:00:00')
FROM public.phiendangnhap WHERE ma_phien_dang_nhap = :p_bs;
SELECT pg_temp.kt('Bác sĩ: hạn trượt token đầu', (r.thoi_diem_het_han - p.thoi_diem_tao)::TEXT, '08:00:00')
FROM public.refreshtoken r JOIN public.phiendangnhap p USING (ma_phien_dang_nhap)
WHERE p.ma_phien_dang_nhap = :p_bs;

\echo '== Xoay vòng, ân hạn, tái sử dụng'
SELECT pg_temp.kt('A -> B', public.fn_lam_moi_refresh_token(pg_temp.h('A'), pg_temp.h('B'), '10.0.0.1'), 'OK');
SELECT pg_temp.kt('B -> C', public.fn_lam_moi_refresh_token(pg_temp.h('B'), pg_temp.h('C'), '10.0.0.1'), 'OK');
SELECT pg_temp.kt('Mất phản hồi, gửi lại B trong ân hạn', public.fn_lam_moi_refresh_token(pg_temp.h('B'), pg_temp.h('D'), '10.0.0.1'), 'OK');
SELECT pg_temp.kt('Chuỗi token sau ân hạn (* = hiện hành)',
       string_agg(CASE token_hash WHEN pg_temp.h('A') THEN 'A' WHEN pg_temp.h('B') THEN 'B'
                                  WHEN pg_temp.h('C') THEN 'C' WHEN pg_temp.h('D') THEN 'D' END
                  || CASE WHEN thoi_diem_da_su_dung IS NULL THEN '*' ELSE '' END, '>'
                  ORDER BY ma_refresh_token),
       'A>B>C>D*')
FROM public.refreshtoken WHERE ma_phien_dang_nhap = :p1;
SELECT pg_temp.kt('Kẻ gian gửi lại B', public.fn_lam_moi_refresh_token(pg_temp.h('B'), pg_temp.h('X'), '1.2.3.4'), 'TAI_SU_DUNG');
SELECT pg_temp.kt('Lý do thu hồi', ly_do_thu_hoi, 'TAI_SU_DUNG') FROM public.phiendangnhap WHERE ma_phien_dang_nhap = :p1;
SELECT pg_temp.kt('Chủ thật dùng D sau thu hồi', public.fn_lam_moi_refresh_token(pg_temp.h('D'), pg_temp.h('E'), '10.0.0.1'), 'DA_THU_HOI');

SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), pg_temp.h('F'), 'IOS') AS p2 \gset
SELECT pg_temp.kt('F -> G', public.fn_lam_moi_refresh_token(pg_temp.h('F'), pg_temp.h('G')), 'OK');
SELECT pg_temp.kt('Gửi lại F ngoài ân hạn', public.fn_lam_moi_refresh_token(pg_temp.h('F'), pg_temp.h('H'), NULL, INTERVAL '0'), 'TAI_SU_DUNG');

\echo '== Hết hạn, token lạ, đăng nhập thiếu nền tảng'
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), pg_temp.h('P'), 'WEB') AS p3 \gset
UPDATE public.refreshtoken
SET thoi_diem_tao = now() - INTERVAL '31 days', thoi_diem_het_han = now() - INTERVAL '1 day'
WHERE token_hash = pg_temp.h('P');
SELECT pg_temp.kt('Token quá hạn trượt', public.fn_lam_moi_refresh_token(pg_temp.h('P'), pg_temp.h('Q')), 'HET_HAN');
SELECT pg_temp.kt('Token không tồn tại', public.fn_lam_moi_refresh_token(pg_temp.h('khong-co'), pg_temp.h('R')), 'KHONG_HOP_LE');
SELECT pg_temp.loi('Đăng nhập không truyền nền tảng',
       format('SELECT public.fn_tao_phien_dang_nhap(%s, %L::BYTEA, NULL)', pg_temp.tk('bn_a'), pg_temp.h('NT')),
       'P0001');

\echo '== Mất thiết bị & phân quyền thu hồi'
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), pg_temp.h('K1'), 'ANDROID', 'May bi mat') AS p4 \gset
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), pg_temp.h('K2'), 'ANDROID', 'May moi') AS p5 \gset
SELECT pg_temp.kt('Thiết bị hiển thị trong view', count(*)::TEXT, '2')
FROM public.v_phiendangnhap_hieu_luc WHERE ma_tai_khoan = pg_temp.tk('bn_a');
SELECT pg_temp.loi('Bác sĩ (không có quyền) thu hồi phiên bệnh nhân',
       format('SELECT public.fn_thu_hoi_phien(%s, %s, %L, %s)', :p4, pg_temp.tk('bn_a'), 'MAT_THIET_BI', pg_temp.ng('bs_b')),
       'P0001');
SELECT pg_temp.kt('IDOR: bác sĩ truyền mã phiên của bệnh nhân với tài khoản của mình',
       public.fn_thu_hoi_phien(:p4, pg_temp.tk('bs_b'), 'MAT_THIET_BI', pg_temp.ng('bs_b'))::TEXT, 'false');
SELECT pg_temp.kt('Chính chủ báo mất máy', public.fn_thu_hoi_phien(:p4, pg_temp.tk('bn_a'), 'MAT_THIET_BI', pg_temp.ng('bn_a'))::TEXT, 'true');
SELECT pg_temp.kt('Máy mất refresh', public.fn_lam_moi_refresh_token(pg_temp.h('K1'), pg_temp.h('K1b')), 'DA_THU_HOI');
SELECT pg_temp.kt('API nhạy cảm: phiên máy mất', public.fn_phien_con_hieu_luc(:p4)::TEXT, 'false');
SELECT pg_temp.kt('API nhạy cảm: phiên máy mới', public.fn_phien_con_hieu_luc(:p5)::TEXT, 'true');
SELECT pg_temp.kt('Admin thu hồi giúp (QUAN_TRI)', public.fn_thu_hoi_phien(:p5, pg_temp.tk('bn_a'), 'QUAN_TRI', pg_temp.ng('ad_c'))::TEXT, 'true');
SELECT pg_temp.kt('Ghi nhận người thu hồi', (ma_nguoi_thu_hoi = pg_temp.ng('ad_c'))::TEXT, 'true')
FROM public.phiendangnhap WHERE ma_phien_dang_nhap = :p5;
SELECT pg_temp.loi('Lý do hệ thống không dùng thủ công',
       format('SELECT public.fn_thu_hoi_phien(%s, %s, %L, %s)', :p5, pg_temp.tk('bn_a'), 'TAI_SU_DUNG', pg_temp.ng('bn_a')),
       'P0001');

\echo '== Đăng xuất mọi thiết bị khác'
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), pg_temp.h('M1'), 'ANDROID') AS p6 \gset
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), pg_temp.h('M2'), 'IOS') AS p7 \gset
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), pg_temp.h('M3'), 'WEB') AS p8 \gset
SELECT pg_temp.kt('Số phiên bị thu hồi (giữ phiên hiện tại)',
       public.fn_thu_hoi_moi_phien(pg_temp.tk('bn_a'), 'DANG_XUAT', pg_temp.ng('bn_a'), :p8)::TEXT, '3');
SELECT pg_temp.kt('Chỉ còn phiên hiện tại', string_agg(ma_phien_dang_nhap::TEXT, ','), :'p8')
FROM public.v_phiendangnhap_hieu_luc WHERE ma_tai_khoan = pg_temp.tk('bn_a');

\echo '== Trigger đổi mật khẩu / khóa tài khoản'
UPDATE public.taikhoan SET mat_khau_ma_hoa = 'hash_moi' WHERE ma_tai_khoan = pg_temp.tk('bn_a');
SELECT pg_temp.kt('Đổi mật khẩu => thu hồi', ly_do_thu_hoi, 'DOI_MAT_KHAU') FROM public.phiendangnhap WHERE ma_phien_dang_nhap = :p8;
UPDATE public.taikhoan SET trang_thai_hoat_dong = FALSE WHERE ma_tai_khoan = pg_temp.tk('bs_b');
SELECT pg_temp.kt('Khóa tài khoản bác sĩ => thu hồi', ly_do_thu_hoi, 'KHOA_TAI_KHOAN') FROM public.phiendangnhap WHERE ma_phien_dang_nhap = :p_bs;
SELECT pg_temp.loi('Tài khoản bị khóa không đăng nhập được',
       format('SELECT public.fn_tao_phien_dang_nhap(%s, %L::BYTEA, %L)', pg_temp.tk('bs_b'), pg_temp.h('BS2'), 'WEB'),
       'P0001');

\echo '== Ràng buộc'
SELECT pg_temp.loi('Hai token chưa dùng trong một phiên',
       format('INSERT INTO public.refreshtoken (ma_phien_dang_nhap, token_hash, thoi_diem_het_han) VALUES (%s, %L::BYTEA, now() + INTERVAL %L)',
              :p6, pg_temp.h('dup'), '1 day'),
       '23505');
SELECT pg_temp.loi('Thu hồi mà không ghi lý do',
       format('UPDATE public.phiendangnhap SET thoi_diem_thu_hoi = clock_timestamp(), ly_do_thu_hoi = NULL WHERE ma_phien_dang_nhap = %s', :p6),
       '23514');
SELECT pg_temp.loi('Lý do thu hồi ngoài danh sách',
       format('UPDATE public.phiendangnhap SET thoi_diem_thu_hoi = clock_timestamp(), ly_do_thu_hoi = %L WHERE ma_phien_dang_nhap = %s', 'logout', :p6),
       '23514');
SELECT pg_temp.loi('Lưu token gốc thay vì hash 32 byte',
       format('SELECT public.fn_tao_phien_dang_nhap(%s, %L::BYTEA, %L)', pg_temp.tk('ad_c'), convert_to('token-goc-khong-hash', 'UTF8'), 'WEB'),
       '23514');
SELECT pg_temp.loi('Vai trò có hạn trượt dài hơn hạn tuyệt đối',
       $$UPDATE public.vaitro SET thoi_han_refresh_token = INTERVAL '100 days' WHERE ten_vai_tro = 'benh_nhan'$$,
       '23514');
SELECT pg_temp.loi('Xóa phiên khi còn token (FK RESTRICT)',
       format('DELETE FROM public.phiendangnhap WHERE ma_phien_dang_nhap = %s', :p1),
       '23503');

\echo '== Dọn dẹp'
-- Một phiên còn sống của admin, có 1 token đã dùng + 1 token hiện hành
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('ad_c'), pg_temp.h('AD1'), 'WEB') AS p9 \gset
SELECT pg_temp.kt('AD1 -> AD2', public.fn_lam_moi_refresh_token(pg_temp.h('AD1'), pg_temp.h('AD2')), 'OK');
-- Đẩy các phiên đã thu hồi về quá khứ 30 ngày
UPDATE public.phiendangnhap
SET thoi_diem_tao = thoi_diem_tao - INTERVAL '30 days',
    thoi_diem_hoat_dong_cuoi = thoi_diem_hoat_dong_cuoi - INTERVAL '30 days',
    thoi_diem_thu_hoi = thoi_diem_thu_hoi - INTERVAL '30 days',
    thoi_diem_het_han = thoi_diem_tao - INTERVAL '30 days' + INTERVAL '1 day'
WHERE thoi_diem_thu_hoi IS NOT NULL;
SELECT count(*) AS so_token_phien_dong FROM public.refreshtoken r
JOIN public.phiendangnhap p USING (ma_phien_dang_nhap) WHERE p.thoi_diem_thu_hoi IS NOT NULL \gset
-- Gọi riêng: nếu kiểm tra chung câu lệnh, truy vấn sẽ đọc snapshot trước khi xóa.
SELECT pg_temp.kt('Số token bị dọn = số token của phiên đã đóng', public.fn_don_dep_refresh_token()::TEXT, :'so_token_phien_dong');
SELECT pg_temp.kt('Phiên còn sống giữ đủ lịch sử token (để phát hiện tái sử dụng)', count(*)::TEXT, '2')
FROM public.refreshtoken WHERE ma_phien_dang_nhap = :p9;
SELECT pg_temp.kt('Gửi lại AD1 sau dọn dẹp vẫn bị phát hiện', public.fn_lam_moi_refresh_token(pg_temp.h('AD1'), pg_temp.h('AD3'), NULL, INTERVAL '0'), 'TAI_SU_DUNG');
SELECT pg_temp.kt('Dòng phiendangnhap vẫn giữ để truy vết', count(*)::TEXT, '10') FROM public.phiendangnhap;

ROLLBACK;
