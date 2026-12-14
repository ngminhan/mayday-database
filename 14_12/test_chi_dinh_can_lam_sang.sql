-- Kiểm thử: chỉ định cận lâm sàng (lab01).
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

CREATE FUNCTION pg_temp.ng(p_ten TEXT) RETURNS BIGINT
LANGUAGE sql AS $$ SELECT ma_nguoi FROM public.nguoi WHERE ho_ten = p_ten $$;

CREATE FUNCTION pg_temp.tt(p_ma_chi_dinh BIGINT) RETURNS TEXT
LANGUAGE sql AS $$ SELECT trang_thai FROM public.chidinhcanlamsang WHERE ma_chi_dinh = p_ma_chi_dinh $$;

-- Dữ liệu nền: bệnh nhân A (bệnh án MẠN, 2 lần khám), bệnh nhân B (bệnh án CẤP), bác sĩ C
INSERT INTO public.nguoi (ho_ten, so_dien_thoai)
VALUES ('Benh nhan A', '0900000001'), ('Benh nhan B', '0900000002'), ('Bac si C', '0900000003');
INSERT INTO public.benhnhan (ma_benh_nhan) SELECT pg_temp.ng('Benh nhan A');
INSERT INTO public.benhnhan (ma_benh_nhan) SELECT pg_temp.ng('Benh nhan B');
INSERT INTO public.chinhanh (ten_chi_nhanh, dia_chi) VALUES ('Chi nhanh thu', 'Ha Noi');
INSERT INTO public.nhanvien (ma_nhan_vien, ma_chi_nhanh)
SELECT pg_temp.ng('Bac si C'), max(ma_chi_nhanh) FROM public.chinhanh;
SELECT pg_temp.ng('Bac si C') AS bs \gset

INSERT INTO public.hosobenhan (ma_benh_nhan, loai_benh_an) VALUES (pg_temp.ng('Benh nhan A'), 'MAN') RETURNING ma_ho_so AS hs_a \gset
INSERT INTO public.benhanmaydayman (ma_ho_so) VALUES (:hs_a);
INSERT INTO public.phienkham (ma_ho_so, ma_bac_si, loai_benh_an, ngay_kham, lan_kham_thu)
VALUES (:hs_a, :bs, 'MAN', CURRENT_DATE, 1) RETURNING ma_phien_kham AS pk_a1 \gset
INSERT INTO public.phienkhamman (ma_phien_kham) VALUES (:pk_a1);
INSERT INTO public.phienkham (ma_ho_so, ma_bac_si, loai_benh_an, ngay_kham, lan_kham_thu)
VALUES (:hs_a, :bs, 'MAN', CURRENT_DATE + 14, 2) RETURNING ma_phien_kham AS pk_a2 \gset
INSERT INTO public.phienkhamman (ma_phien_kham) VALUES (:pk_a2);

INSERT INTO public.hosobenhan (ma_benh_nhan, loai_benh_an) VALUES (pg_temp.ng('Benh nhan B'), 'CAP') RETURNING ma_ho_so AS hs_b \gset
INSERT INTO public.benhanmaydaycap (ma_ho_so) VALUES (:hs_b);
INSERT INTO public.phienkham (ma_ho_so, ma_bac_si, loai_benh_an, ngay_kham, lan_kham_thu)
VALUES (:hs_b, :bs, 'CAP', CURRENT_DATE, 1) RETURNING ma_phien_kham AS pk_b1 \gset
INSERT INTO public.phienkhamcap (ma_phien_kham) VALUES (:pk_b1);
SET CONSTRAINTS ALL IMMEDIATE;


\echo '== Danh mục'
SELECT pg_temp.kt('Mọi cột kết quả trong danh mục đều có thật trong schema', count(*)::TEXT, '0')
FROM public.danhmuccanlamsang d, unnest(d.cot_ket_qua) AS c(cot)
WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public'
      AND ic.table_name = split_part(c.cot, '.', 1)
      AND ic.column_name = split_part(c.cot, '.', 2)
);

\echo '== Tạo chỉ định (lab01)'
SELECT public.fn_tao_chi_dinh_can_lam_sang(:pk_a1, :bs,
       ARRAY['CONG_THUC_MAU', 'CRP', 'CHUC_NANG_TUYEN_GIAP', 'ASST', 'CRP'], 'KHAN', 'Danh gia me day man') AS cd1 \gset
SELECT pg_temp.kt('Phiếu mới: trạng thái, số mục (mã trùng được gộp), mức ưu tiên',
       pg_temp.tt(:cd1) || ' ' || (SELECT count(*) FROM public.chitietchidinhcanlamsang WHERE ma_chi_dinh = :cd1)
       || ' ' || (SELECT muc_do_uu_tien FROM public.chidinhcanlamsang WHERE ma_chi_dinh = :cd1),
       'CHO_KET_QUA 4 KHAN');
SELECT pg_temp.loi('Danh sách mục rỗng',
       format('SELECT public.fn_tao_chi_dinh_can_lam_sang(%s, %s, ARRAY[]::TEXT[])', :pk_a1, :bs), 'P0001');
SELECT pg_temp.loi('Mã không có trong danh mục',
       format('SELECT public.fn_tao_chi_dinh_can_lam_sang(%s, %s, ARRAY[%L])', :pk_a1, :bs, 'KHONG_CO'), 'P0001');
SELECT pg_temp.loi('Mục chỉ dùng cho bệnh án CẤP (TRYPTASE) chỉ định ở phiên MẠN',
       format('SELECT public.fn_tao_chi_dinh_can_lam_sang(%s, %s, ARRAY[%L])', :pk_a1, :bs, 'TRYPTASE'), 'P0001');
UPDATE public.danhmuccanlamsang SET dang_su_dung = FALSE WHERE ma_can_lam_sang = 'BAT';
SELECT pg_temp.loi('Mục đã ngừng sử dụng',
       format('SELECT public.fn_tao_chi_dinh_can_lam_sang(%s, %s, ARRAY[%L])', :pk_a1, :bs, 'BAT'), 'P0001');
SELECT pg_temp.loi('Người chỉ định không phải nhân viên',
       format('SELECT public.fn_tao_chi_dinh_can_lam_sang(%s, %s, ARRAY[%L])', :pk_a1, pg_temp.ng('Benh nhan A'), 'CRP'), 'P0001');
SELECT pg_temp.loi('Mức ưu tiên không hợp lệ',
       format('SELECT public.fn_tao_chi_dinh_can_lam_sang(%s, %s, ARRAY[%L], %L)', :pk_a1, :bs, 'CRP', 'GAP'), '23514');
SELECT public.fn_tao_chi_dinh_can_lam_sang(:pk_b1, :bs, ARRAY['TRYPTASE', 'CONG_THUC_MAU']) AS cd_b \gset
SELECT pg_temp.kt('Bệnh án CẤP chỉ định được TRYPTASE', (SELECT count(*) FROM public.chitietchidinhcanlamsang WHERE ma_chi_dinh = :cd_b)::TEXT, '2');

\echo '== Ghi kết quả'
SET CONSTRAINTS ALL DEFERRED;
INSERT INTO public.ketquacanlamsang (ma_phien_kham, loai_ket_qua_can_lam_sang, wbc, crp)
VALUES (:pk_a1, 'MAN', 7.2, 3.1) RETURNING ma_ket_qua_can_lam_sang AS kq1 \gset
INSERT INTO public.ketquacanlamsangman (ma_ket_qua_can_lam_sang, eo, ba_bach_cau) VALUES (:kq1, 0.3, 0.05);
SET CONSTRAINTS ALL DEFERRED;
INSERT INTO public.ketquacanlamsang (ma_phien_kham, loai_ket_qua_can_lam_sang)
VALUES (:pk_b1, 'CAP') RETURNING ma_ket_qua_can_lam_sang AS kq_b \gset
INSERT INTO public.ketquacanlamsangcap (ma_ket_qua_can_lam_sang, tryptase_cap) VALUES (:kq_b, 12.5);
SET CONSTRAINTS ALL IMMEDIATE;
SELECT pg_temp.kt('Ghi kết quả cho 2 mục', public.fn_ghi_ket_qua_chi_dinh(:cd1, :kq1, ARRAY['CONG_THUC_MAU', 'CRP'])::TEXT, '2');
SELECT pg_temp.kt('Phiếu có một phần kết quả', pg_temp.tt(:cd1), 'MOT_PHAN');
SELECT pg_temp.loi('Ghi kết quả cho mục không có trong phiếu',
       format('SELECT public.fn_ghi_ket_qua_chi_dinh(%s, %s, ARRAY[%L])', :cd1, :kq1, 'ANTI_TPO'), 'P0001');
SELECT pg_temp.loi('Phiếu kết quả của hồ sơ khác',
       format('SELECT public.fn_ghi_ket_qua_chi_dinh(%s, %s, ARRAY[%L])', :cd1, :kq_b, 'ASST'), 'P0001');
SET CONSTRAINTS ALL DEFERRED;
INSERT INTO public.ketquacanlamsang (ma_phien_kham, loai_ket_qua_can_lam_sang)
VALUES (:pk_a2, 'MAN') RETURNING ma_ket_qua_can_lam_sang AS kq2 \gset
INSERT INTO public.ketquacanlamsangman (ma_ket_qua_can_lam_sang, tsh, ft4) VALUES (:kq2, 2.1, 14.0);
SET CONSTRAINTS ALL IMMEDIATE;
SELECT pg_temp.kt('Kết quả trả ở lần khám sau (cùng hồ sơ)',
       public.fn_ghi_ket_qua_chi_dinh(:cd1, :kq2, ARRAY['CHUC_NANG_TUYEN_GIAP'])::TEXT, '1');
SELECT pg_temp.kt('Hủy mục còn chờ (ASST)', public.fn_huy_muc_chi_dinh(:cd1, 'ASST')::TEXT, 'true');
SELECT pg_temp.kt('Mọi mục còn hiệu lực đã có kết quả => hoàn thành', pg_temp.tt(:cd1), 'HOAN_THANH');
SELECT pg_temp.kt('View tổng quan', so_muc || ' ' || so_muc_co_ket_qua || ' ' || coalesce(cac_muc_dang_cho::TEXT, '-'), '3 3 -')
FROM public.v_chidinhcanlamsang_tong_quan WHERE ma_chi_dinh = :cd1;
SELECT pg_temp.kt('Sửa liên kết kết quả của mục đã có kết quả',
       public.fn_ghi_ket_qua_chi_dinh(:cd1, :kq2, ARRAY['CRP'])::TEXT, '1');
SELECT pg_temp.kt('Hủy mục đã có kết quả', public.fn_huy_muc_chi_dinh(:cd1, 'CRP')::TEXT, 'false');
SELECT pg_temp.loi('Hủy cả phiếu khi đã có kết quả',
       format('SELECT public.fn_huy_chi_dinh(%s, %s)', :cd1, :bs), 'P0001');

\echo '== Hủy phiếu / hủy mục'
SELECT public.fn_tao_chi_dinh_can_lam_sang(:pk_a2, :bs, ARRAY['CRP', 'MAU_LANG']) AS cd2 \gset
SELECT pg_temp.kt('Hủy một mục', public.fn_huy_muc_chi_dinh(:cd2, 'CRP')::TEXT, 'true');
SELECT pg_temp.loi('Hủy mục cuối cùng (phải hủy cả phiếu)',
       format('SELECT public.fn_huy_muc_chi_dinh(%s, %L)', :cd2, 'MAU_LANG'), 'P0001');
SELECT pg_temp.loi('Hủy phiếu không ghi người hủy', format('SELECT public.fn_huy_chi_dinh(%s, NULL)', :cd2), 'P0001');
SELECT pg_temp.kt('Hủy cả phiếu', public.fn_huy_chi_dinh(:cd2, :bs, 'Doi chi dinh')::TEXT, 'true');
SELECT pg_temp.kt('Phiếu và mọi mục đều hủy',
       pg_temp.tt(:cd2) || ' ' || (SELECT string_agg(DISTINCT trang_thai, ',') FROM public.chitietchidinhcanlamsang WHERE ma_chi_dinh = :cd2),
       'HUY HUY');
SELECT pg_temp.kt('Hủy lần hai', public.fn_huy_chi_dinh(:cd2, :bs)::TEXT, 'false');
SELECT pg_temp.loi('Ghi kết quả vào phiếu đã hủy',
       format('SELECT public.fn_ghi_ket_qua_chi_dinh(%s, %s)', :cd2, :kq2), 'P0001');

\echo '== Ràng buộc khi ghi trực tiếp vào bảng'
SELECT pg_temp.loi('Mở lại phiếu đã hủy',
       format('UPDATE public.chidinhcanlamsang SET trang_thai = %L, thoi_diem_huy = NULL, ma_nguoi_huy = NULL, ly_do_huy = NULL WHERE ma_chi_dinh = %s', 'CHO_KET_QUA', :cd2), 'P0001');
SELECT pg_temp.loi('Mở lại mục của phiếu đã hủy',
       format('UPDATE public.chitietchidinhcanlamsang SET trang_thai = %L WHERE ma_chi_dinh = %s', 'CHO_KET_QUA', :cd2), 'P0001');
SELECT pg_temp.loi('Đưa mục đã có kết quả về chờ',
       format('UPDATE public.chitietchidinhcanlamsang SET trang_thai = %L, ma_ket_qua_can_lam_sang = NULL, thoi_diem_co_ket_qua = NULL WHERE ma_chi_dinh = %s AND ma_can_lam_sang = %L', 'CHO_KET_QUA', :cd1, 'CRP'), 'P0001');
SELECT pg_temp.loi('Có kết quả nhưng thiếu phiếu kết quả',
       format('UPDATE public.chitietchidinhcanlamsang SET trang_thai = %L WHERE ma_chi_dinh = %s AND ma_can_lam_sang = %L', 'CO_KET_QUA', :cd_b, 'TRYPTASE'), '23514');
SELECT pg_temp.loi('Thêm trùng mục vào phiếu',
       format('INSERT INTO public.chitietchidinhcanlamsang (ma_chi_dinh, ma_can_lam_sang) VALUES (%s, %L)', :cd_b, 'TRYPTASE'), '23505');
SELECT pg_temp.loi('Thêm trực tiếp mục sai loại bệnh án',
       format('INSERT INTO public.chitietchidinhcanlamsang (ma_chi_dinh, ma_can_lam_sang) VALUES (%s, %L)', :cd_b, 'ANTI_TPO'), 'P0001');
SELECT pg_temp.loi('Gắn trực tiếp kết quả của hồ sơ khác',
       format('UPDATE public.chitietchidinhcanlamsang SET trang_thai = %L, ma_ket_qua_can_lam_sang = %s, thoi_diem_co_ket_qua = now() WHERE ma_chi_dinh = %s AND ma_can_lam_sang = %L', 'CO_KET_QUA', :kq1, :cd_b, 'TRYPTASE'), 'P0001');
INSERT INTO public.chitietchidinhcanlamsang (ma_chi_dinh, ma_can_lam_sang) VALUES (:cd_b, 'CRP');
SELECT pg_temp.kt('Team thêm mục trực tiếp: trạng thái phiếu tự tính lại', pg_temp.tt(:cd_b), 'CHO_KET_QUA');
SELECT pg_temp.loi('Xóa phiếu kết quả đang được chỉ định tham chiếu',
       format('DELETE FROM public.ketquacanlamsang WHERE ma_ket_qua_can_lam_sang = %s', :kq1), '23503');

\echo '== Không ảnh hưởng luồng cũ'
SET CONSTRAINTS ALL DEFERRED;
INSERT INTO public.ketquacanlamsang (ma_phien_kham, loai_ket_qua_can_lam_sang, crp)
VALUES (:pk_a2, 'MAN', 1.0) RETURNING ma_ket_qua_can_lam_sang AS kq_cu \gset
INSERT INTO public.ketquacanlamsangman (ma_ket_qua_can_lam_sang) VALUES (:kq_cu);
SET CONSTRAINTS ALL IMMEDIATE;
SELECT pg_temp.kt('Team không dùng chỉ định vẫn ghi kết quả như cũ',
       (SELECT crp FROM public.ketquacanlamsang WHERE ma_ket_qua_can_lam_sang = :kq_cu)::TEXT, '1.0000');
SELECT public.fn_huy_ho_so(:hs_b, :bs, 'Thu') \g /dev/null
SELECT pg_temp.loi('Chỉ định cho hồ sơ đã hủy',
       format('SELECT public.fn_tao_chi_dinh_can_lam_sang(%s, %s, ARRAY[%L])', :pk_b1, :bs, 'CRP'), 'P0001');
INSERT INTO public.danhmuccanlamsang (ma_can_lam_sang, ten, nhom, pham_vi)
VALUES ('VITAMIN_D', 'Dinh luong vitamin D (team khac)', 'Sinh hoa', 'CA_HAI');
SELECT pg_temp.kt('Team khác thêm mục danh mục rồi chỉ định được',
       pg_temp.tt(public.fn_tao_chi_dinh_can_lam_sang(:pk_a2, :bs, ARRAY['VITAMIN_D']))::TEXT, 'CHO_KET_QUA');

ROLLBACK;
