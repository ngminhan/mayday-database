-- KIỂM TRA SAU KHI CẬP NHẬT - CHỈ ĐỌC, không thay đổi gì (chạy trong transaction READ ONLY).
-- Chạy: psql "$SUPABASE_DB_URL" -f 14_12/kiem_tra_sau_cap_nhat.sql
-- Mọi dòng phải là PASS (hoặc BỎ QUA nếu database không có role của Supabase).
-- File được sinh tự động từ các file migration 01..05 và 06; không sửa tay.

BEGIN TRANSACTION READ ONLY;

\pset format unaligned
\pset tuples_only on

\echo '== Kết quả kiểm tra'
WITH ds AS (
    SELECT ARRAY[
        'phiendangnhap', 'refreshtoken', 'cauhoi', 'cautraloi',
        'cautraloiluachon', 'danhmucloaimau', 'luachon', 'makhoiphuc',
        'maubieu', 'phanmau', 'phieuphanloai', 'phieutraloi',
        'danhmucloaithongbao', 'thietbinhanthongbao', 'thongbao', 'chidinhcanlamsang',
        'chitietchidinhcanlamsang', 'danhmuccanlamsang'
    ]::TEXT[] AS bang,
           ARRAY[
        'v_phiendangnhap_hieu_luc', 'v_doi_chieu_phan_loai', 'v_hosobenhan_hieu_luc', 'v_thietbinhanthongbao_hieu_luc',
        'v_chidinhcanlamsang_tong_quan'
    ]::TEXT[] AS view,
           ARRAY[
        'fn_don_dep_refresh_token', 'fn_kiem_tra_quyen_thu_hoi', 'fn_lam_moi_refresh_token', 'fn_phien_con_hieu_luc',
        'fn_tao_phien_dang_nhap', 'fn_thu_hoi_moi_phien', 'fn_thu_hoi_phien', 'fn_thu_hoi_phien_theo_tai_khoan',
        'fn_bo_cau_hoi_phan_loai', 'fn_cau_truc_mau', 'fn_dat_lai_mat_khau', 'fn_doc_cau_tra_loi',
        'fn_don_dep_ma_khoi_phuc', 'fn_kiem_tra_cau_bat_buoc', 'fn_kiem_tra_ma_khoi_phuc', 'fn_kiem_tra_mau_con_nhap',
        'fn_luu_cau_tra_loi', 'fn_nop_phieu', 'fn_nop_phieu_phan_loai', 'fn_phat_hanh_mau',
        'fn_tao_ma_khoi_phuc', 'fn_tao_phieu_phan_loai', 'fn_trg_cauhoi', 'fn_trg_cautraloi',
        'fn_trg_cautraloiluachon', 'fn_trg_luachon', 'fn_trg_maubieu', 'fn_trg_phanmau',
        'fn_trg_phieuphanloai', 'fn_trg_phieutraloi', 'fn_xac_minh_ma_khoi_phuc', 'fn_xac_nhan_phan_loai',
        'fn_dang_ky_thiet_bi', 'fn_danh_dau_da_doc', 'fn_danh_dau_doc_tat_ca', 'fn_don_dep_thiet_bi',
        'fn_don_dep_thong_bao', 'fn_go_thiet_bi', 'fn_hosobenhan_thong_tin_huy', 'fn_huy_ho_so',
        'fn_vo_hieu_thiet_bi_theo_phien', 'fn_vo_hieu_thiet_bi_theo_tai_khoan', 'fn_xoa_thong_bao', 'fn_ghi_ket_qua_chi_dinh',
        'fn_huy_chi_dinh', 'fn_huy_muc_chi_dinh', 'fn_tao_chi_dinh_can_lam_sang', 'fn_tinh_trang_thai_chi_dinh',
        'fn_trg_chidinhcanlamsang', 'fn_trg_chitietchidinhcanlamsang', 'fn_trg_chitietchidinhcanlamsang_trang_thai'
    ]::TEXT[] AS ham,
           ARRAY[
        'trg_cauhoi_khoa', 'trg_cautraloi_khoa', 'trg_cautraloiluachon_khoa', 'trg_chidinhcanlamsang_cap_nhat',
        'trg_chidinhcanlamsang_khoa', 'trg_chitietchidinhcanlamsang_kiem_tra', 'trg_chitietchidinhcanlamsang_trang_thai', 'trg_hosobenhan_thong_tin_huy',
        'trg_luachon_khoa', 'trg_maubieu_cap_nhat', 'trg_maubieu_vong_doi', 'trg_phanmau_khoa',
        'trg_phiendangnhap_vo_hieu_thiet_bi', 'trg_phieuphanloai_khoa', 'trg_phieutraloi_khoa', 'trg_taikhoan_thu_hoi_phien',
        'trg_taikhoan_vo_hieu_thiet_bi', 'trg_thietbinhanthongbao_cap_nhat'
    ]::TEXT[] AS trg
),
vai_tro AS (
    SELECT rolname FROM pg_roles WHERE rolname IN ('anon', 'authenticated')
),
ham_moi AS (
    SELECT p.oid, p.proname, p.prosecdef
    FROM pg_proc p, ds
    WHERE p.pronamespace = 'public'::regnamespace AND p.proname = ANY (ds.ham)
),
bang_view_moi AS (
    SELECT c.oid, c.relname, c.relkind, c.relrowsecurity
    FROM pg_class c, ds
    WHERE c.relnamespace = 'public'::regnamespace AND c.relname = ANY (ds.bang || ds.view)
),
kiem_tra(thu_tu, ten, dat, bo_qua) AS (
    SELECT 1, 'Đủ 18 bảng mới',
           (SELECT count(*) FROM bang_view_moi WHERE relkind = 'r') = 18, FALSE
    UNION ALL
    SELECT 2, 'Đủ 5 view mới',
           (SELECT count(*) FROM bang_view_moi WHERE relkind = 'v') = 5, FALSE
    UNION ALL
    SELECT 3, 'Đủ 51 hàm mới',
           (SELECT count(DISTINCT proname) FROM ham_moi) = 51, FALSE
    UNION ALL
    SELECT 4, 'Đủ trigger mới',
           (SELECT count(DISTINCT t.tgname) FROM pg_trigger t, ds
            WHERE NOT t.tgisinternal AND t.tgname = ANY (ds.trg)) = (SELECT cardinality(trg) FROM ds), FALSE
    UNION ALL
    SELECT 5, 'Bảng hosobenhan có 3 cột hủy hồ sơ',
           (SELECT count(*) FROM information_schema.columns
            WHERE table_schema = 'public' AND table_name = 'hosobenhan'
              AND column_name IN ('thoi_diem_huy', 'ma_nguoi_huy', 'ly_do_huy')) = 3, FALSE
    UNION ALL
    SELECT 6, 'Đã bật RLS trên cả 18 bảng mới (đã chạy 06)',
           (SELECT count(*) FROM bang_view_moi WHERE relkind = 'r' AND relrowsecurity) = 18, FALSE
    UNION ALL
    SELECT 7, 'anon/authenticated KHÔNG có quyền trên bảng/view mới',
           NOT EXISTS (SELECT 1 FROM bang_view_moi b, vai_tro r
                       WHERE has_table_privilege(r.rolname, b.oid, 'SELECT, INSERT, UPDATE, DELETE')),
           NOT EXISTS (SELECT 1 FROM vai_tro)
    UNION ALL
    SELECT 8, 'anon/authenticated KHÔNG gọi được hàm mới (kể cả qua RPC)',
           NOT EXISTS (SELECT 1 FROM ham_moi h, vai_tro r
                       WHERE has_function_privilege(r.rolname, h.oid, 'EXECUTE')),
           NOT EXISTS (SELECT 1 FROM vai_tro)
    UNION ALL
    SELECT 9, 'service_role gọi được mọi hàm mới',
           coalesce((SELECT bool_and(has_function_privilege(r.rolname, h.oid, 'EXECUTE'))
                     FROM ham_moi h, pg_roles r WHERE r.rolname = 'service_role'), TRUE),
           NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role')
    UNION ALL
    SELECT 10, '2 trigger trên taikhoan chạy bằng quyền chủ sở hữu (SECURITY DEFINER)',
           (SELECT count(*) FROM ham_moi
            WHERE prosecdef AND proname IN ('fn_thu_hoi_phien_theo_tai_khoan', 'fn_vo_hieu_thiet_bi_theo_tai_khoan')) = 2,
           FALSE
    UNION ALL
    SELECT 11, 'Danh mục loại mẫu có PHAN_LOAI',
           EXISTS (SELECT 1 FROM public.danhmucloaimau WHERE ma_loai_mau = 'PHAN_LOAI'), FALSE
    UNION ALL
    SELECT 12, 'Danh mục loại thông báo có đủ 5 loại khởi tạo',
           (SELECT count(*) FROM public.danhmucloaithongbao
            WHERE ma_loai_thong_bao IN ('HE_THONG', 'NHAC_TAI_KHAM', 'NHAC_NHAT_KY',
                                        'KET_QUA_CAN_LAM_SANG', 'DON_THUOC')) = 5, FALSE
    UNION ALL
    SELECT 13, 'Danh mục cận lâm sàng có đủ 13 mục khởi tạo',
           (SELECT count(*) FROM public.danhmuccanlamsang
            WHERE ma_can_lam_sang IN ('CONG_THUC_MAU', 'CRP', 'IGE_TOAN_PHAN', 'TRYPTASE',
                                      'CHUC_NANG_TUYEN_GIAP', 'ANTI_TPO', 'IGE_KHANG_TPO', 'ASST', 'BAT',
                                      'IGE_KHANG_IL24', 'MAU_LANG', 'ANA_HEP2', 'SIEU_AM_TUYEN_GIAP')) = 13, FALSE
    UNION ALL
    SELECT 14, 'Quyền THU_HOI_PHIEN_DANG_NHAP đã gán cho admin',
           EXISTS (SELECT 1 FROM public.vaitroquyenhan vq
                   JOIN public.vaitro v ON v.ma_vai_tro = vq.ma_vai_tro
                   JOIN public.quyenhan q ON q.ma_quyen_han = vq.ma_quyen_han
                   WHERE v.ten_vai_tro = 'admin' AND q.ten_quyen_han = 'THU_HOI_PHIEN_DANG_NHAP'), FALSE
)
SELECT CASE WHEN bo_qua THEN 'BỎ QUA ' WHEN dat THEN 'PASS ' ELSE 'FAIL ' END || thu_tu || '. ' || ten
FROM kiem_tra ORDER BY thu_tu;

\pset format aligned
\pset tuples_only off
\echo '== Số dòng các bảng chính (phải BẰNG số đã ghi ở bước kiểm tra trước)'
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
