-- Kiểm thử: quên mật khẩu (makhoiphuc) + bộ câu hỏi phân loại bệnh án.
-- Chạy trên database đã có schema 14_12. Mọi dữ liệu thử bị ROLLBACK ở cuối.
-- Mỗi dòng in ra bắt đầu bằng PASS hoặc FAIL.
-- Câu hỏi trong file này là DỮ LIỆU THỬ, không phải nội dung lâm sàng.

\set QUIET on
\set ON_ERROR_STOP on
\pset format unaligned
\pset tuples_only on

BEGIN;

-- Bản thử dùng SHA-256 thay cho HMAC-SHA256 của backend (cùng độ dài 32 byte).
CREATE FUNCTION pg_temp.hm(p TEXT) RETURNS BYTEA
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
LANGUAGE sql AS $$ SELECT ma_nguoi FROM public.nguoi WHERE ho_ten = p_ten $$;

CREATE FUNCTION pg_temp.ch(p_ma_mau BIGINT, p_code TEXT) RETURNS BIGINT
LANGUAGE sql AS $$ SELECT ma_cau_hoi FROM public.cauhoi WHERE ma_mau = p_ma_mau AND ma_code = p_code $$;

-- Dữ liệu nền: 2 bệnh nhân DÙNG CHUNG số điện thoại, 1 bác sĩ
INSERT INTO public.nguoi (ho_ten, so_dien_thoai)
VALUES ('Benh nhan A', '0900000001'), ('Benh nhan B', '0900000001'), ('Bac si C', '0900000003');
INSERT INTO public.benhnhan (ma_benh_nhan) SELECT pg_temp.ng('Benh nhan A');
INSERT INTO public.benhnhan (ma_benh_nhan) SELECT pg_temp.ng('Benh nhan B');
INSERT INTO public.chinhanh (ten_chi_nhanh, dia_chi) VALUES ('Chi nhanh thu', 'Ha Noi');
INSERT INTO public.nhanvien (ma_nhan_vien, ma_chi_nhanh)
SELECT pg_temp.ng('Bac si C'), max(ma_chi_nhanh) FROM public.chinhanh;
INSERT INTO public.taikhoan (ma_nguoi, ma_vai_tro, ten_dang_nhap, mat_khau_ma_hoa)
SELECT pg_temp.ng(x.ho_ten), v.ma_vai_tro, x.ten_dn, 'hash_cu'
FROM (VALUES ('Benh nhan A', 'benh_nhan', 'bn_a'),
             ('Benh nhan B', 'benh_nhan', 'bn_b'),
             ('Bac si C',    'bac_si',    'bs_c')) AS x(ho_ten, vai_tro, ten_dn)
JOIN public.vaitro v ON v.ten_vai_tro = x.vai_tro;


\echo '======== PHẦN 1: QUÊN MẬT KHẨU ========'

\echo '== Tạo mã và giới hạn gửi'
SELECT pg_temp.kt('Tạo mã (tên đăng nhập không phân biệt hoa thường, có khoảng trắng)',
       ket_qua || ' ' || kenh || ' ' || dia_chi_gui, 'OK SMS 0900000001')
FROM public.fn_tao_ma_khoi_phuc('  BN_A ', pg_temp.hm('111111'));
SELECT pg_temp.loi('Kênh EMAIL chưa hỗ trợ (bảng nguoi chưa có email)',
       format('SELECT * FROM public.fn_tao_ma_khoi_phuc(%L, %L::BYTEA, p_kenh => %L)', 'bs_c', pg_temp.hm('e'), 'EMAIL'), 'P0001');
SELECT pg_temp.kt('Tên đăng nhập không tồn tại', ket_qua, 'KHONG_TIM_THAY')
FROM public.fn_tao_ma_khoi_phuc('khong_co_ai', pg_temp.hm('000000'));
SELECT pg_temp.kt('Yêu cầu lại trong 60 giây', ket_qua, 'CHO_GUI_LAI')
FROM public.fn_tao_ma_khoi_phuc('bn_a', pg_temp.hm('222222'));
SELECT pg_temp.kt('Cấp mã mới (bỏ thời gian chờ)', ket_qua, 'OK')
FROM public.fn_tao_ma_khoi_phuc('bn_a', pg_temp.hm('222222'), p_cho_gui_lai => INTERVAL '0');
SELECT pg_temp.kt('Mã cũ bị vô hiệu khi cấp mã mới', ly_do_vo_hieu, 'CAP_MA_MOI')
FROM public.makhoiphuc WHERE ma_hash = pg_temp.hm('111111');
SELECT pg_temp.kt('Mã cũ không dùng được nữa', public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('111111')), 'SAI_MA');
SELECT pg_temp.kt('Kiểm tra đúng mã mới', public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('222222')), 'OK');
SELECT pg_temp.kt('Kiểm tra chưa làm mã bị dùng', (thoi_diem_su_dung IS NULL)::TEXT, 'true')
FROM public.makhoiphuc WHERE ma_hash = pg_temp.hm('222222');
SELECT ket_qua FROM public.fn_tao_ma_khoi_phuc('bn_a', pg_temp.hm('3'), p_cho_gui_lai => INTERVAL '0') \g /dev/null
SELECT ket_qua FROM public.fn_tao_ma_khoi_phuc('bn_a', pg_temp.hm('4'), p_cho_gui_lai => INTERVAL '0') \g /dev/null
SELECT ket_qua FROM public.fn_tao_ma_khoi_phuc('bn_a', pg_temp.hm('5'), p_cho_gui_lai => INTERVAL '0') \g /dev/null
SELECT pg_temp.kt('Quá 5 mã trong 1 giờ', ket_qua, 'QUA_GIOI_HAN')
FROM public.fn_tao_ma_khoi_phuc('bn_a', pg_temp.hm('6'), p_cho_gui_lai => INTERVAL '0');

\echo '== Nhập sai, hết hạn'
SELECT ket_qua FROM public.fn_tao_ma_khoi_phuc('bn_a', pg_temp.hm('777777'), p_cho_gui_lai => INTERVAL '0', p_toi_da_moi_gio => 100) \g /dev/null
SELECT pg_temp.kt('Sai lần 1', public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('sai')), 'SAI_MA');
SELECT public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('sai')) \g /dev/null
SELECT public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('sai')) \g /dev/null
SELECT pg_temp.kt('Sai lần 4', public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('sai')), 'SAI_MA');
SELECT pg_temp.kt('Sai lần 5 => hết lượt', public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('sai')), 'HET_LUOT');
SELECT pg_temp.kt('Mã bị vô hiệu', ly_do_vo_hieu, 'NHAP_SAI_QUA_SO_LAN')
FROM public.makhoiphuc WHERE ma_hash = pg_temp.hm('777777');
SELECT pg_temp.kt('Nhập đúng sau khi hết lượt', public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('777777')), 'KHONG_HOP_LE');
SELECT ket_qua FROM public.fn_tao_ma_khoi_phuc('bn_a', pg_temp.hm('888888'), p_cho_gui_lai => INTERVAL '0', p_toi_da_moi_gio => 100) \g /dev/null
UPDATE public.makhoiphuc
SET thoi_diem_tao = now() - INTERVAL '10 minutes', thoi_diem_het_han = now() - INTERVAL '5 minutes'
WHERE ma_hash = pg_temp.hm('888888');
SELECT pg_temp.kt('Mã quá hạn', public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('888888')), 'HET_HAN');

\echo '== Đặt lại mật khẩu'
SELECT public.fn_tao_phien_dang_nhap(pg_temp.tk('bn_a'), sha256('RT'::BYTEA), 'ANDROID') AS p1 \gset
SELECT ket_qua FROM public.fn_tao_ma_khoi_phuc('bn_a', pg_temp.hm('999999'), p_cho_gui_lai => INTERVAL '0', p_toi_da_moi_gio => 100) \g /dev/null
SELECT pg_temp.loi('Mật khẩu mới rỗng',
       format('SELECT public.fn_dat_lai_mat_khau(%L, %L::BYTEA, %L)', 'bn_a', pg_temp.hm('999999'), '  '), 'P0001');
SELECT pg_temp.kt('Đặt lại bằng mã sai', public.fn_dat_lai_mat_khau('bn_a', pg_temp.hm('sai'), 'hash_moi'), 'SAI_MA');
SELECT pg_temp.kt('Mật khẩu chưa đổi khi mã sai', mat_khau_ma_hoa, 'hash_cu') FROM public.taikhoan WHERE ten_dang_nhap = 'bn_a';
SELECT pg_temp.kt('Đặt lại bằng mã đúng', public.fn_dat_lai_mat_khau('bn_a', pg_temp.hm('999999'), 'hash_moi'), 'OK');
SELECT pg_temp.kt('Mật khẩu đã đổi', mat_khau_ma_hoa, 'hash_moi') FROM public.taikhoan WHERE ten_dang_nhap = 'bn_a';
SELECT pg_temp.kt('Mọi phiên đăng nhập bị thu hồi', ly_do_thu_hoi, 'DOI_MAT_KHAU')
FROM public.phiendangnhap WHERE ma_phien_dang_nhap = :p1;
SELECT pg_temp.kt('Dùng lại mã đã dùng', public.fn_dat_lai_mat_khau('bn_a', pg_temp.hm('999999'), 'hash_khac'), 'KHONG_HOP_LE');

\echo '== Dùng chung số điện thoại, tài khoản bị khóa'
-- Tách 2 câu lệnh: truy vấn chung câu lệnh với hàm sẽ đọc snapshot trước khi hàm ghi.
SELECT ma_khoi_phuc_moi AS mkp_b, dia_chi_gui AS sdt_b
FROM public.fn_tao_ma_khoi_phuc('bn_b', pg_temp.hm('454545')) \gset
SELECT pg_temp.kt('Mã của bn_b gắn đúng tài khoản bn_b, gửi tới số dùng chung',
       t.ten_dang_nhap || ' ' || :'sdt_b', 'bn_b 0900000001')
FROM public.makhoiphuc m JOIN public.taikhoan t USING (ma_tai_khoan)
WHERE m.ma_khoi_phuc = :mkp_b;
SELECT pg_temp.kt('Mã của bn_b không dùng cho bn_a', public.fn_kiem_tra_ma_khoi_phuc('bn_a', pg_temp.hm('454545')), 'KHONG_HOP_LE');
UPDATE public.taikhoan SET trang_thai_hoat_dong = FALSE WHERE ten_dang_nhap = 'bn_b';
SELECT pg_temp.kt('Tài khoản bị khóa không xin mã được', ket_qua, 'KHONG_TIM_THAY')
FROM public.fn_tao_ma_khoi_phuc('bn_b', pg_temp.hm('565656'), p_cho_gui_lai => INTERVAL '0');
SELECT pg_temp.kt('Tài khoản bị khóa không dùng mã cũ được', public.fn_kiem_tra_ma_khoi_phuc('bn_b', pg_temp.hm('454545')), 'KHONG_HOP_LE');
UPDATE public.taikhoan SET trang_thai_hoat_dong = TRUE WHERE ten_dang_nhap = 'bn_b';

\echo '== Ràng buộc'
SELECT pg_temp.loi('Hash không đủ 32 byte',
       format('INSERT INTO public.makhoiphuc (ma_tai_khoan, ma_hash, kenh_gui, dia_chi_nhan, thoi_diem_het_han) VALUES (%s, %L::BYTEA, %L, %L, now() + INTERVAL %L)',
              pg_temp.tk('bs_c'), convert_to('123456', 'UTF8'), 'SMS', '0900000003', '5 minutes'), '23514');
SELECT pg_temp.loi('Hai mã còn hiệu lực cho một tài khoản',
       format('INSERT INTO public.makhoiphuc (ma_tai_khoan, ma_hash, kenh_gui, dia_chi_nhan, thoi_diem_het_han) VALUES (%s, %L::BYTEA, %L, %L, now() + INTERVAL %L)',
              pg_temp.tk('bn_b'), pg_temp.hm('x'), 'SMS', '0900000001', '5 minutes'), '23505');
SELECT pg_temp.loi('Địa chỉ không khớp kênh (SMS nhưng ghi email)',
       format('INSERT INTO public.makhoiphuc (ma_tai_khoan, ma_hash, kenh_gui, dia_chi_nhan, thoi_diem_het_han) VALUES (%s, %L::BYTEA, %L, %L, now() + INTERVAL %L)',
              pg_temp.tk('bs_c'), pg_temp.hm('y'), 'SMS', 'bs.c@example.com', '5 minutes'), '23514');
INSERT INTO public.makhoiphuc (ma_tai_khoan, ma_hash, kenh_gui, dia_chi_nhan, thoi_diem_het_han)
VALUES (pg_temp.tk('bs_c'), pg_temp.hm('z'), 'EMAIL', 'bs.c@example.com', now() + INTERVAL '5 minutes');
SELECT pg_temp.kt('Bảng đã sẵn sàng cho kênh EMAIL', count(*)::TEXT, '1')
FROM public.makhoiphuc WHERE kenh_gui = 'EMAIL';


\echo '======== PHẦN 2: BỘ CÂU HỎI PHÂN LOẠI ========'

\echo '== Soạn mẫu (NHAP)'
INSERT INTO public.maubieu (ma_code, loai_mau, ten_mau, ma_nguoi_tao)
VALUES ('PHAN_LOAI_MAY_DAY', 'PHAN_LOAI', 'Phan loai me day (du lieu thu)', pg_temp.ng('Bac si C'))
RETURNING ma_mau AS m1 \gset
INSERT INTO public.phanmau (ma_mau, tieu_de, thu_tu) VALUES (:m1, 'Thoi gian', 1), (:m1, 'Bieu hien', 2);
SELECT ma_phan AS s1 FROM public.phanmau WHERE ma_mau = :m1 AND thu_tu = 1 \gset
SELECT ma_phan AS s2 FROM public.phanmau WHERE ma_mau = :m1 AND thu_tu = 2 \gset
INSERT INTO public.cauhoi (ma_phan, ma_code, noi_dung, loai_cau_hoi, bat_buoc, thu_tu, don_vi, gia_tri_nho_nhat, gia_tri_lon_nhat)
VALUES (:s1, 'THOI_GIAN_TUAN', 'Bi bao lau roi?', 'SO', TRUE, 1, 'tuan', 0, 520),
       (:s1, 'NGAY_BAT_DAU', 'Bat dau tu ngay nao?', 'NGAY', FALSE, 2, NULL, NULL, NULL),
       (:s2, 'KIEU_XUAT_HIEN', 'Xuat hien the nao?', 'CHON_MOT', TRUE, 1, NULL, NULL, NULL),
       (:s2, 'CO_PHU_MACH', 'Co sung phu khong?', 'CO_KHONG', TRUE, 2, NULL, NULL, NULL),
       (:s2, 'GHI_CHU', 'Ghi chu them', 'CHU', FALSE, 4, NULL, NULL, NULL);
INSERT INTO public.cauhoi (ma_phan, ma_code, noi_dung, loai_cau_hoi, bat_buoc, thu_tu, ma_cau_hoi_cha, dieu_kien_hien_thi)
VALUES (:s2, 'VI_TRI_PHU', 'Sung phu o dau?', 'CHON_NHIEU', TRUE, 3, pg_temp.ch(:m1, 'CO_PHU_MACH'), '{"bang": true}');
INSERT INTO public.luachon (ma_cau_hoi, ma_code, noi_dung, thu_tu)
VALUES (pg_temp.ch(:m1, 'KIEU_XUAT_HIEN'), 'LIEN_TUC', 'Gan nhu hang ngay', 1),
       (pg_temp.ch(:m1, 'KIEU_XUAT_HIEN'), 'TUNG_DOT', 'Tung dot', 2),
       (pg_temp.ch(:m1, 'VI_TRI_PHU'), 'MOI', 'Moi', 1),
       (pg_temp.ch(:m1, 'VI_TRI_PHU'), 'MI_MAT', 'Mi mat', 2),
       (pg_temp.ch(:m1, 'VI_TRI_PHU'), 'LUOI', 'Luoi', 3);
SELECT pg_temp.kt('Trigger tự điền mẫu cho câu hỏi', count(*)::TEXT, '6') FROM public.cauhoi WHERE ma_mau = :m1;
SELECT pg_temp.kt('Trigger tự điền loại cho lựa chọn', string_agg(DISTINCT l.loai_cau_hoi, ','), 'CHON_MOT,CHON_NHIEU')
FROM public.luachon l JOIN public.cauhoi q USING (ma_cau_hoi) WHERE q.ma_mau = :m1;
SELECT pg_temp.loi('Đổi câu có lựa chọn sang loại CHU',
       format('UPDATE public.cauhoi SET loai_cau_hoi = %L WHERE ma_cau_hoi = %s', 'CHU', pg_temp.ch(:m1, 'KIEU_XUAT_HIEN')), '23514');

-- Mẫu khác (NHAP) để thử ràng buộc "cùng mẫu"
INSERT INTO public.maubieu (ma_code, loai_mau, ten_mau) VALUES ('MAU_KHAC', 'PHAN_LOAI', 'Mau khac') RETURNING ma_mau AS m2 \gset
INSERT INTO public.phanmau (ma_mau, tieu_de, thu_tu) VALUES (:m2, 'Phan', 1);
INSERT INTO public.cauhoi (ma_phan, ma_code, noi_dung, loai_cau_hoi, thu_tu)
SELECT ma_phan, 'CAU_X', 'Cau x', 'CHU', 1 FROM public.phanmau WHERE ma_mau = :m2;
SELECT pg_temp.loi('Câu hỏi cha thuộc mẫu khác',
       format('INSERT INTO public.cauhoi (ma_phan, ma_code, noi_dung, loai_cau_hoi, thu_tu, ma_cau_hoi_cha) SELECT ma_phan, %L, %L, %L, 2, %s FROM public.phanmau WHERE ma_mau = %s',
              'CAU_Y', 'Cau y', 'CHU', pg_temp.ch(:m1, 'CO_PHU_MACH'), :m2), '23503');

\echo '== Phát hành (medrec01)'
SELECT pg_temp.kt('Chưa phát hành => chưa có bộ câu hỏi', (public.fn_bo_cau_hoi_phan_loai() IS NULL)::TEXT, 'true');
SELECT pg_temp.loi('Chưa phát hành => không mở phiếu được', 'SELECT public.fn_tao_phieu_phan_loai()', 'P0001');
INSERT INTO public.maubieu (ma_code, loai_mau, ten_mau) VALUES ('MAU_RONG', 'PHAN_LOAI', 'Mau rong') RETURNING ma_mau AS m_rong \gset
SELECT pg_temp.loi('Phát hành mẫu chưa có câu hỏi', format('SELECT public.fn_phat_hanh_mau(%s)', :m_rong), 'P0001');
SELECT public.fn_phat_hanh_mau(:m1) \g /dev/null
SELECT pg_temp.kt('Mẫu đang dùng, có thời điểm phát hành', trang_thai || ' ' || (thoi_diem_phat_hanh IS NOT NULL), 'DANG_DUNG true')
FROM public.maubieu WHERE ma_mau = :m1;
SELECT public.fn_bo_cau_hoi_phan_loai() AS bo \gset
SELECT pg_temp.kt('Bộ câu hỏi: số phần, số câu, câu đầu tiên',
       jsonb_array_length(:'bo'::JSONB -> 'phan') || ' '
       || (SELECT sum(jsonb_array_length(p -> 'cau_hoi')) FROM jsonb_array_elements(:'bo'::JSONB -> 'phan') p) || ' '
       || (:'bo'::JSONB #>> '{phan,0,cau_hoi,0,ma_code}'),
       '2 6 THOI_GIAN_TUAN');
SELECT pg_temp.kt('Câu con mang mã câu cha và điều kiện',
       (:'bo'::JSONB #>> '{phan,1,cau_hoi,2,ma_code_cau_hoi_cha}') || ' ' || (:'bo'::JSONB #>> '{phan,1,cau_hoi,2,dieu_kien_hien_thi}'),
       'CO_PHU_MACH {"bang": true}');

\echo '== Khóa mẫu đã phát hành'
SELECT pg_temp.loi('Sửa nội dung câu hỏi', format('UPDATE public.cauhoi SET noi_dung = %L WHERE ma_cau_hoi = %s', 'moi', pg_temp.ch(:m1, 'GHI_CHU')), 'P0001');
SELECT pg_temp.loi('Thêm lựa chọn', format('INSERT INTO public.luachon (ma_cau_hoi, ma_code, noi_dung, thu_tu) VALUES (%s, %L, %L, 3)', pg_temp.ch(:m1, 'KIEU_XUAT_HIEN'), 'KHAC', 'Khac'), 'P0001');
SELECT pg_temp.loi('Thêm phần', format('INSERT INTO public.phanmau (ma_mau, tieu_de, thu_tu) VALUES (%s, %L, 3)', :m1, 'Them'), 'P0001');
SELECT pg_temp.loi('Đổi tên mẫu', format('UPDATE public.maubieu SET ten_mau = %L WHERE ma_mau = %s', 'Ten moi', :m1), 'P0001');
SELECT pg_temp.loi('Đưa về NHAP', format('UPDATE public.maubieu SET trang_thai = %L WHERE ma_mau = %s', 'NHAP', :m1), 'P0001');
SELECT pg_temp.loi('Xóa mẫu đã phát hành', format('DELETE FROM public.maubieu WHERE ma_mau = %s', :m1), 'P0001');

\echo '== Trả lời (medrec02)'
SELECT public.fn_tao_phieu_phan_loai() AS ph1 \gset
SELECT pg_temp.kt('Lưu đủ 6 loại câu trả lời',
       public.fn_luu_cau_tra_loi(:ph1, '{"THOI_GIAN_TUAN": 8, "NGAY_BAT_DAU": "2026-10-01", "KIEU_XUAT_HIEN": "TUNG_DOT", "CO_PHU_MACH": true, "VI_TRI_PHU": ["MI_MAT", "MOI"], "GHI_CHU": "ngua ve dem"}')::TEXT,
       '6');
SELECT pg_temp.kt('Đọc lại đúng như đã lưu',
       (public.fn_doc_cau_tra_loi(:ph1) = '{"THOI_GIAN_TUAN": 8, "NGAY_BAT_DAU": "2026-10-01", "KIEU_XUAT_HIEN": "TUNG_DOT", "CO_PHU_MACH": true, "VI_TRI_PHU": ["MOI", "MI_MAT"], "GHI_CHU": "ngua ve dem"}'::JSONB)::TEXT,
       'true');
SELECT public.fn_luu_cau_tra_loi(:ph1, '{"THOI_GIAN_TUAN": 10, "VI_TRI_PHU": ["LUOI"], "GHI_CHU": null}') \g /dev/null
SELECT pg_temp.kt('Ghi đè câu cũ, null để xóa câu',
       (public.fn_doc_cau_tra_loi(:ph1) ->> 'THOI_GIAN_TUAN') || ' ' || (public.fn_doc_cau_tra_loi(:ph1) ->> 'VI_TRI_PHU') || ' '
       || (public.fn_doc_cau_tra_loi(:ph1) ? 'GHI_CHU'),
       '10 ["LUOI"] false');
SELECT pg_temp.loi('Sai kiểu (SO nhận chuỗi)', format('SELECT public.fn_luu_cau_tra_loi(%s, %L)', :ph1, '{"THOI_GIAN_TUAN": "tam"}'), 'P0001');
SELECT pg_temp.loi('Mã câu hỏi lạ', format('SELECT public.fn_luu_cau_tra_loi(%s, %L)', :ph1, '{"CAU_LA": 1}'), 'P0001');
SELECT pg_temp.loi('Lựa chọn lạ', format('SELECT public.fn_luu_cau_tra_loi(%s, %L)', :ph1, '{"KIEU_XUAT_HIEN": "XYZ"}'), 'P0001');
SELECT pg_temp.loi('Số ngoài khoảng 0-520', format('SELECT public.fn_luu_cau_tra_loi(%s, %L)', :ph1, '{"THOI_GIAN_TUAN": 1000}'), 'P0001');
SELECT pg_temp.loi('Chọn nhiều nhưng mảng rỗng', format('SELECT public.fn_luu_cau_tra_loi(%s, %L)', :ph1, '{"VI_TRI_PHU": []}'), 'P0001');
SELECT pg_temp.loi('Ngày không hợp lệ', format('SELECT public.fn_luu_cau_tra_loi(%s, %L)', :ph1, '{"NGAY_BAT_DAU": "2026-13-45"}'), '22008');
SELECT pg_temp.loi('Trả lời câu hỏi của mẫu khác',
       format('INSERT INTO public.cautraloi (ma_phieu, ma_cau_hoi, gia_tri_chu) VALUES (%s, %s, %L)', :ph1, pg_temp.ch(:m2, 'CAU_X'), 'x'), '23503');
SELECT pg_temp.loi('Giá trị nằm sai cột (câu CHU nhận số)',
       format('INSERT INTO public.cautraloi (ma_phieu, ma_cau_hoi, gia_tri_so) VALUES (%s, %s, 5)', :ph1, pg_temp.ch(:m1, 'GHI_CHU')), '23514');
SELECT public.fn_tao_phieu_phan_loai() AS ph_tam \gset
SELECT pg_temp.loi('Lựa chọn của câu khác',
       format('INSERT INTO public.cautraloi (ma_phieu, ma_cau_hoi, ma_lua_chon) SELECT %s, %s, ma_lua_chon FROM public.luachon WHERE ma_code = %L AND ma_cau_hoi = %s',
              :ph_tam, pg_temp.ch(:m1, 'KIEU_XUAT_HIEN'), 'LUOI', pg_temp.ch(:m1, 'VI_TRI_PHU')), '23503');

\echo '== Nộp phiếu'
SELECT public.fn_tao_phieu_phan_loai() AS ph2 \gset
SELECT public.fn_luu_cau_tra_loi(:ph2, '{"CO_PHU_MACH": false}') \g /dev/null
SELECT pg_temp.loi('Nộp khi thiếu câu bắt buộc', format('SELECT public.fn_nop_phieu_phan_loai(%s, %L, %L)', :ph2, 'CAP', 'QT_V1'), 'P0001');
SELECT pg_temp.loi('Nộp phiếu phân loại thiếu kết quả gợi ý', format('SELECT public.fn_nop_phieu_phan_loai(%s, NULL, NULL)', :ph1), 'P0001');
SELECT pg_temp.loi('Nộp phiếu phân loại bằng hàm nộp thường', format('SELECT public.fn_nop_phieu(%s)', :ph1), 'P0001');
SELECT public.fn_nop_phieu_phan_loai(:ph1, 'CAP', 'QT_2026_12') \g /dev/null
SELECT pg_temp.kt('Phiếu đã nộp, kết quả nằm ở bảng con phieuphanloai',
       p.trang_thai || ' ' || k.ket_qua_goi_y || ' ' || k.phien_ban_quy_tac, 'DA_NOP CAP QT_2026_12')
FROM public.phieutraloi p JOIN public.phieuphanloai k USING (ma_phieu) WHERE p.ma_phieu = :ph1;
SELECT pg_temp.loi('Sửa câu trả lời sau khi nộp', format('SELECT public.fn_luu_cau_tra_loi(%s, %L)', :ph1, '{"THOI_GIAN_TUAN": 3}'), 'P0001');
SELECT pg_temp.loi('Sửa trực tiếp bảng câu trả lời sau khi nộp', format('UPDATE public.cautraloi SET gia_tri_so = 3 WHERE ma_phieu = %s AND gia_tri_so IS NOT NULL', :ph1), 'P0001');
SELECT pg_temp.loi('Bỏ lựa chọn sau khi nộp', format('DELETE FROM public.cautraloiluachon WHERE ma_cau_tra_loi IN (SELECT ma_cau_tra_loi FROM public.cautraloi WHERE ma_phieu = %s)', :ph1), 'P0001');
SELECT pg_temp.loi('Sửa kết quả gợi ý sau khi nộp', format('UPDATE public.phieuphanloai SET ket_qua_goi_y = %L WHERE ma_phieu = %s', 'MAN', :ph1), 'P0001');
SELECT pg_temp.loi('Xóa kết quả phân loại', format('DELETE FROM public.phieuphanloai WHERE ma_phieu = %s', :ph1), 'P0001');
SELECT pg_temp.loi('Đổi phiếu đã nộp về đang trả lời', format('UPDATE public.phieutraloi SET trang_thai = %L, thoi_diem_nop = NULL WHERE ma_phieu = %s', 'DANG_TRA_LOI', :ph1), 'P0001');
SELECT pg_temp.loi('Xóa phiếu đã nộp', format('DELETE FROM public.phieutraloi WHERE ma_phieu = %s', :ph1), 'P0001');

\echo '== Bác sĩ chốt (gắn vào hồ sơ)'
INSERT INTO public.hosobenhan (ma_benh_nhan, loai_benh_an) VALUES (pg_temp.ng('Benh nhan A'), 'MAN') RETURNING ma_ho_so AS hs_a \gset
INSERT INTO public.benhanmaydayman (ma_ho_so) VALUES (:hs_a);
SET CONSTRAINTS ALL IMMEDIATE;
SELECT pg_temp.loi('Người không phải nhân viên xác nhận',
       format('SELECT public.fn_xac_nhan_phan_loai(%s, %s, %s)', :ph1, :hs_a, pg_temp.ng('Benh nhan A')), 'P0001');
SELECT pg_temp.loi('Xác nhận phiếu chưa nộp',
       format('SELECT public.fn_xac_nhan_phan_loai(%s, %s, %s)', :ph2, :hs_a, pg_temp.ng('Bac si C')), 'P0001');
SELECT public.fn_xac_nhan_phan_loai(:ph1, :hs_a, pg_temp.ng('Bac si C')) \g /dev/null
SELECT pg_temp.kt('Phiếu ẩn danh được gắn bệnh nhân của hồ sơ', (ma_benh_nhan = pg_temp.ng('Benh nhan A'))::TEXT, 'true')
FROM public.phieutraloi WHERE ma_phieu = :ph1;
SELECT pg_temp.kt('Đối chiếu: app gợi ý CAP, bác sĩ chốt MAN',
       ket_qua_goi_y || ' ' || ket_qua_bac_si_chot || ' ' || khop, 'CAP MAN false')
FROM public.v_doi_chieu_phan_loai WHERE ma_phieu = :ph1;
SELECT pg_temp.loi('Xác nhận lần hai',
       format('SELECT public.fn_xac_nhan_phan_loai(%s, %s, %s)', :ph1, :hs_a, pg_temp.ng('Bac si C')), 'P0001');
SELECT public.fn_tao_phieu_phan_loai(pg_temp.ng('Benh nhan B')) AS ph3 \gset
SELECT public.fn_luu_cau_tra_loi(:ph3, '{"THOI_GIAN_TUAN": 2, "KIEU_XUAT_HIEN": "LIEN_TUC", "CO_PHU_MACH": false}') \g /dev/null
SELECT public.fn_nop_phieu_phan_loai(:ph3, 'CAP', 'QT_2026_12') \g /dev/null
SELECT pg_temp.loi('Gắn phiếu của bệnh nhân B vào hồ sơ bệnh nhân A',
       format('SELECT public.fn_xac_nhan_phan_loai(%s, %s, %s)', :ph3, :hs_a, pg_temp.ng('Bac si C')), '23503');
SET CONSTRAINTS ALL IMMEDIATE;
SELECT public.fn_tao_phieu_phan_loai() AS ph4 \gset
SELECT public.fn_luu_cau_tra_loi(:ph4, '{"THOI_GIAN_TUAN": 1, "KIEU_XUAT_HIEN": "LIEN_TUC", "CO_PHU_MACH": false}') \g /dev/null
SELECT pg_temp.loi('Nộp phiếu phân loại bằng sửa trực tiếp, không ghi kết quả',
       format('UPDATE public.phieutraloi SET trang_thai = %L, thoi_diem_nop = clock_timestamp() WHERE ma_phieu = %s', 'DA_NOP', :ph4), '23503');

\echo '== Loại mẫu của team khác (danh mục dùng chung)'
SELECT pg_temp.loi('Loại mẫu không có trong danh mục',
       $$INSERT INTO public.maubieu (ma_code, loai_mau, ten_mau) VALUES ('MAU_LA', 'KHONG_CO', 'Mau la')$$, '23503');
INSERT INTO public.danhmucloaimau (ma_loai_mau, ten_loai) VALUES ('KHAO_SAT', 'Khao sat (team khac)');
INSERT INTO public.maubieu (ma_code, loai_mau, ten_mau) VALUES ('KHAO_SAT_1', 'KHAO_SAT', 'Khao sat thu') RETURNING ma_mau AS mk \gset
INSERT INTO public.phanmau (ma_mau, tieu_de, thu_tu) VALUES (:mk, 'Chung', 1);
INSERT INTO public.cauhoi (ma_phan, ma_code, noi_dung, loai_cau_hoi, thu_tu)
SELECT ma_phan, 'HAI_LONG', 'Hai long khong?', 'CO_KHONG', 1 FROM public.phanmau WHERE ma_mau = :mk;
SELECT public.fn_phat_hanh_mau(:mk) \g /dev/null
INSERT INTO public.phieutraloi (ma_mau, ma_benh_nhan) VALUES (:mk, pg_temp.ng('Benh nhan A')) RETURNING ma_phieu AS pk \gset
SELECT public.fn_luu_cau_tra_loi(:pk, '{"HAI_LONG": true}') \g /dev/null
SELECT pg_temp.loi('Nộp phiếu thường bằng hàm phân loại', format('SELECT public.fn_nop_phieu_phan_loai(%s, %L, %L)', :pk, 'CAP', 'X'), 'P0001');
SELECT public.fn_nop_phieu(:pk) \g /dev/null
SELECT pg_temp.kt('Phiếu thường nộp được, không cần bảng con phân loại',
       trang_thai || ' ' || loai_mau || ' ' || (ma_subtype_phan_loai IS NULL), 'DA_NOP KHAO_SAT true')
FROM public.phieutraloi WHERE ma_phieu = :pk;
UPDATE public.phieutraloi SET ma_ho_so = :hs_a WHERE ma_phieu = :pk;
SELECT pg_temp.loi('Phiếu đã gắn hồ sơ thì không gỡ/đổi được',
       format('UPDATE public.phieutraloi SET ma_ho_so = NULL WHERE ma_phieu = %s', :pk), 'P0001');
SELECT pg_temp.kt('Bộ phân loại không bị ảnh hưởng bởi mẫu loại khác',
       public.fn_bo_cau_hoi_phan_loai() ->> 'ma_code', 'PHAN_LOAI_MAY_DAY');

\echo '== Phiên bản mới của bộ câu hỏi'
INSERT INTO public.maubieu (ma_code, phien_ban, loai_mau, ten_mau)
VALUES ('PHAN_LOAI_MAY_DAY', 2, 'PHAN_LOAI', 'Phan loai me day v2') RETURNING ma_mau AS m1v2 \gset
INSERT INTO public.phanmau (ma_mau, tieu_de, thu_tu) VALUES (:m1v2, 'Chung', 1);
INSERT INTO public.cauhoi (ma_phan, ma_code, noi_dung, loai_cau_hoi, thu_tu)
SELECT ma_phan, 'THOI_GIAN_TUAN', 'Bi bao lau roi?', 'SO', 1 FROM public.phanmau WHERE ma_mau = :m1v2;
SELECT public.fn_phat_hanh_mau(:m1v2) \g /dev/null
SELECT pg_temp.kt('Phiên bản cũ tự ngừng, phiên bản mới đang dùng',
       (SELECT trang_thai FROM public.maubieu WHERE ma_mau = :m1) || ' ' || (public.fn_bo_cau_hoi_phan_loai() ->> 'phien_ban'),
       'NGUNG_DUNG 2');
SELECT pg_temp.kt('Phiếu cũ vẫn đọc được', (public.fn_doc_cau_tra_loi(:ph1) ->> 'THOI_GIAN_TUAN'), '10');
SELECT pg_temp.loi('Hai bộ phân loại cùng đang dùng',
       format('UPDATE public.maubieu SET trang_thai = %L WHERE ma_mau = %s', 'DANG_DUNG', :m1), '23505');
SELECT pg_temp.loi('Mở phiếu trên phiên bản đã ngừng',
       format('INSERT INTO public.phieutraloi (ma_mau) VALUES (%s)', :m1), 'P0001');
INSERT INTO public.maubieu (ma_code, loai_mau, ten_mau) VALUES ('PHAN_LOAI_KHAC', 'PHAN_LOAI', 'Bo phan loai khac') RETURNING ma_mau AS m3 \gset
INSERT INTO public.phanmau (ma_mau, tieu_de, thu_tu) VALUES (:m3, 'Chung', 1);
INSERT INTO public.cauhoi (ma_phan, ma_code, noi_dung, loai_cau_hoi, thu_tu)
SELECT ma_phan, 'CAU_Z', 'Cau z', 'CO_KHONG', 1 FROM public.phanmau WHERE ma_mau = :m3;
SELECT pg_temp.loi('Bộ phân loại khác mã cùng đang dùng (sửa trực tiếp)',
       format('UPDATE public.maubieu SET trang_thai = %L WHERE ma_mau = %s', 'DANG_DUNG', :m3), '23505');
SELECT public.fn_phat_hanh_mau(:m3) \g /dev/null
SELECT pg_temp.kt('Phát hành bộ khác mã thì bộ đang dùng tự ngừng',
       (SELECT trang_thai FROM public.maubieu WHERE ma_mau = :m1v2) || ' ' || (public.fn_bo_cau_hoi_phan_loai() ->> 'ma_code'),
       'NGUNG_DUNG PHAN_LOAI_KHAC');
DELETE FROM public.maubieu WHERE ma_mau = :m2;
SELECT pg_temp.kt('Xóa mẫu NHAP kéo theo phần và câu hỏi',
       (SELECT count(*) FROM public.cauhoi WHERE ma_mau = :m2) || ' ' || (SELECT count(*) FROM public.phanmau WHERE ma_mau = :m2), '0 0');

ROLLBACK;
