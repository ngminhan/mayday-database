-- KIỂM TRA TRƯỚC KHI CẬP NHẬT - CHỈ ĐỌC, không thay đổi gì (chạy trong transaction READ ONLY).
-- Chạy: psql "$SUPABASE_DB_URL" -f 14_12/kiem_tra_truoc_cap_nhat.sql
-- File được sinh tự động từ các file migration 01..05; không sửa tay.

BEGIN TRANSACTION READ ONLY;

\echo '== 1. Phiên bản PostgreSQL'
SELECT current_setting('server_version') AS phien_ban,
       CASE
           WHEN current_setting('server_version_num')::INTEGER >= 150000 THEN 'OK'
           WHEN current_setting('server_version_num')::INTEGER >= 120000 THEN 'CẢNH BÁO: chưa kiểm thử dưới bản 15 - hỏi người phụ trách'
           ELSE 'DỪNG: cần PostgreSQL 12 trở lên'
       END AS ket_qua;

\echo '== 2. Trạng thái migration và việc cần làm'
WITH tt AS (
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'phiendangnhap' AND column_name = 'thoi_diem_hoat_dong_cuoi') AS m01,
           EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'phiendangnhap' AND column_name = 'nen_tang') AS m02,
           EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'makhoiphuc' AND column_name = 'kenh_gui') AS m03,
           EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'hosobenhan' AND column_name = 'thoi_diem_huy') AS m04,
           EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'chitietchidinhcanlamsang' AND column_name = 'ma_ket_qua_can_lam_sang') AS m05,
           coalesce((SELECT relrowsecurity FROM pg_class
                     WHERE oid = to_regclass('public.chitietchidinhcanlamsang')), FALSE) AS m06
)
SELECT m01, m02, m03, m04, m05, m06,
       CASE
           WHEN NOT (m01 OR m02 OR m03 OR m04 OR m05) THEN 'Chạy: 01, 02, 03, 04, 05, 06'
           WHEN m01 AND NOT (m02 OR m03 OR m04 OR m05) THEN 'Chạy: 02, 03, 04, 05, 06'
           WHEN m01 AND m02 AND NOT (m03 OR m04 OR m05) THEN 'Chạy: 03, 04, 05, 06'
           WHEN m01 AND m02 AND m03 AND NOT (m04 OR m05) THEN 'Chạy: 04, 05, 06'
           WHEN m01 AND m02 AND m03 AND m04 AND NOT m05 THEN 'Chạy: 05, 06'
           WHEN m01 AND m02 AND m03 AND m04 AND m05 AND NOT m06 THEN 'Chạy: 06'
           WHEN m01 AND m02 AND m03 AND m04 AND m05 AND m06 THEN 'Đã ở bản mới nhất - không chạy gì'
           ELSE 'DỪNG: trạng thái không khớp thứ tự migration - báo người phụ trách'
       END AS viec_can_lam
FROM tt;

\echo '== 3. Xung đột tên: đối tượng của migration CHƯA chạy mà đã tồn tại (phải KHÔNG có dòng nào)'
WITH tt AS (
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'phiendangnhap' AND column_name = 'thoi_diem_hoat_dong_cuoi') AS m01,
           EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'phiendangnhap' AND column_name = 'nen_tang') AS m02,
           EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'makhoiphuc' AND column_name = 'kenh_gui') AS m03,
           EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'hosobenhan' AND column_name = 'thoi_diem_huy') AS m04,
           EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'chitietchidinhcanlamsang' AND column_name = 'ma_ket_qua_can_lam_sang') AS m05,
           coalesce((SELECT relrowsecurity FROM pg_class
                     WHERE oid = to_regclass('public.chitietchidinhcanlamsang')), FALSE) AS m06
), doi_tuong(migration, loai, ten) AS (VALUES
    ('01', 'bang', 'phiendangnhap'),
    ('01', 'bang', 'refreshtoken'),
    ('02', 'view', 'v_phiendangnhap_hieu_luc'),
    ('02', 'ham', 'fn_don_dep_refresh_token'),
    ('02', 'ham', 'fn_kiem_tra_quyen_thu_hoi'),
    ('02', 'ham', 'fn_lam_moi_refresh_token'),
    ('02', 'ham', 'fn_phien_con_hieu_luc'),
    ('02', 'ham', 'fn_tao_phien_dang_nhap'),
    ('02', 'ham', 'fn_thu_hoi_moi_phien'),
    ('02', 'ham', 'fn_thu_hoi_phien'),
    ('02', 'ham', 'fn_thu_hoi_phien_theo_tai_khoan'),
    ('03', 'bang', 'cauhoi'),
    ('03', 'bang', 'cautraloi'),
    ('03', 'bang', 'cautraloiluachon'),
    ('03', 'bang', 'danhmucloaimau'),
    ('03', 'bang', 'luachon'),
    ('03', 'bang', 'makhoiphuc'),
    ('03', 'bang', 'maubieu'),
    ('03', 'bang', 'phanmau'),
    ('03', 'bang', 'phieuphanloai'),
    ('03', 'bang', 'phieutraloi'),
    ('03', 'view', 'v_doi_chieu_phan_loai'),
    ('03', 'ham', 'fn_bo_cau_hoi_phan_loai'),
    ('03', 'ham', 'fn_cau_truc_mau'),
    ('03', 'ham', 'fn_dat_lai_mat_khau'),
    ('03', 'ham', 'fn_doc_cau_tra_loi'),
    ('03', 'ham', 'fn_don_dep_ma_khoi_phuc'),
    ('03', 'ham', 'fn_kiem_tra_cau_bat_buoc'),
    ('03', 'ham', 'fn_kiem_tra_ma_khoi_phuc'),
    ('03', 'ham', 'fn_kiem_tra_mau_con_nhap'),
    ('03', 'ham', 'fn_luu_cau_tra_loi'),
    ('03', 'ham', 'fn_nop_phieu'),
    ('03', 'ham', 'fn_nop_phieu_phan_loai'),
    ('03', 'ham', 'fn_phat_hanh_mau'),
    ('03', 'ham', 'fn_tao_ma_khoi_phuc'),
    ('03', 'ham', 'fn_tao_phieu_phan_loai'),
    ('03', 'ham', 'fn_trg_cauhoi'),
    ('03', 'ham', 'fn_trg_cautraloi'),
    ('03', 'ham', 'fn_trg_cautraloiluachon'),
    ('03', 'ham', 'fn_trg_luachon'),
    ('03', 'ham', 'fn_trg_maubieu'),
    ('03', 'ham', 'fn_trg_phanmau'),
    ('03', 'ham', 'fn_trg_phieuphanloai'),
    ('03', 'ham', 'fn_trg_phieutraloi'),
    ('03', 'ham', 'fn_xac_minh_ma_khoi_phuc'),
    ('03', 'ham', 'fn_xac_nhan_phan_loai'),
    ('04', 'bang', 'danhmucloaithongbao'),
    ('04', 'bang', 'thietbinhanthongbao'),
    ('04', 'bang', 'thongbao'),
    ('04', 'view', 'v_hosobenhan_hieu_luc'),
    ('04', 'view', 'v_thietbinhanthongbao_hieu_luc'),
    ('04', 'ham', 'fn_dang_ky_thiet_bi'),
    ('04', 'ham', 'fn_danh_dau_da_doc'),
    ('04', 'ham', 'fn_danh_dau_doc_tat_ca'),
    ('04', 'ham', 'fn_don_dep_thiet_bi'),
    ('04', 'ham', 'fn_don_dep_thong_bao'),
    ('04', 'ham', 'fn_go_thiet_bi'),
    ('04', 'ham', 'fn_hosobenhan_thong_tin_huy'),
    ('04', 'ham', 'fn_huy_ho_so'),
    ('04', 'ham', 'fn_vo_hieu_thiet_bi_theo_phien'),
    ('04', 'ham', 'fn_vo_hieu_thiet_bi_theo_tai_khoan'),
    ('04', 'ham', 'fn_xoa_thong_bao'),
    ('05', 'bang', 'chidinhcanlamsang'),
    ('05', 'bang', 'chitietchidinhcanlamsang'),
    ('05', 'bang', 'danhmuccanlamsang'),
    ('05', 'view', 'v_chidinhcanlamsang_tong_quan'),
    ('05', 'ham', 'fn_ghi_ket_qua_chi_dinh'),
    ('05', 'ham', 'fn_huy_chi_dinh'),
    ('05', 'ham', 'fn_huy_muc_chi_dinh'),
    ('05', 'ham', 'fn_tao_chi_dinh_can_lam_sang'),
    ('05', 'ham', 'fn_tinh_trang_thai_chi_dinh'),
    ('05', 'ham', 'fn_trg_chidinhcanlamsang'),
    ('05', 'ham', 'fn_trg_chitietchidinhcanlamsang'),
    ('05', 'ham', 'fn_trg_chitietchidinhcanlamsang_trang_thai'),
    ('02', 'cot', 'vaitro.thoi_han_refresh_token'),
    ('02', 'cot', 'phiendangnhap.nen_tang'),
    ('04', 'cot', 'hosobenhan.thoi_diem_huy'),
    ('04', 'cot', 'hosobenhan.ma_nguoi_huy'),
    ('04', 'cot', 'hosobenhan.ly_do_huy')
)
SELECT d.migration, d.loai, d.ten AS da_ton_tai
FROM doi_tuong d CROSS JOIN tt
WHERE NOT CASE d.migration
              WHEN '01' THEN tt.m01 WHEN '02' THEN tt.m02 WHEN '03' THEN tt.m03
              WHEN '04' THEN tt.m04 WHEN '05' THEN tt.m05 END
  AND CASE d.loai
          WHEN 'ham' THEN EXISTS (SELECT 1 FROM pg_proc
                                  WHERE pronamespace = 'public'::regnamespace AND proname = d.ten)
          WHEN 'cot' THEN EXISTS (SELECT 1 FROM information_schema.columns
                                  WHERE table_schema = 'public'
                                    AND table_name = split_part(d.ten, '.', 1)
                                    AND column_name = split_part(d.ten, '.', 2))
          ELSE to_regclass('public.' || d.ten) IS NOT NULL
      END
ORDER BY 1, 2, 3;

\echo '== 4. Role API của Supabase (Supabase phải có đủ anon, authenticated, service_role)'
SELECT rolname AS vai_tro, rolbypassrls AS vuot_rls
FROM pg_roles WHERE rolname IN ('anon', 'authenticated', 'service_role') ORDER BY 1;

\echo '== 5. Giao dịch chạy lâu hơn 1 phút (nên KHÔNG có; có thì chờ hoặc hỏi người phụ trách)'
SELECT pid, usename, now() - xact_start AS da_chay, state, left(query, 80) AS cau_lenh
FROM pg_stat_activity
WHERE datname = current_database()
  AND xact_start < now() - INTERVAL '1 minute'
  AND pid <> pg_backend_pid();

\echo '== 6. Số dòng các bảng chính (GHI LẠI để so sau khi cập nhật)'
SELECT 'nguoi' AS bang, count(*) AS so_dong FROM public.nguoi
UNION ALL SELECT 'benhnhan', count(*) FROM public.benhnhan
UNION ALL SELECT 'nhanvien', count(*) FROM public.nhanvien
UNION ALL SELECT 'taikhoan', count(*) FROM public.taikhoan
UNION ALL SELECT 'hosobenhan', count(*) FROM public.hosobenhan
UNION ALL SELECT 'phienkham', count(*) FROM public.phienkham
UNION ALL SELECT 'ketquacanlamsang', count(*) FROM public.ketquacanlamsang
UNION ALL SELECT 'donthuoc', count(*) FROM public.donthuoc
UNION ALL SELECT 'tepdinhkem', count(*) FROM public.tepdinhkem;

ROLLBACK;
