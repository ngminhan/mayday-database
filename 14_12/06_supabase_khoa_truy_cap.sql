-- 06: Khóa truy cập API của Supabase cho các đối tượng MỚI (từ migration 01 đến 05).
-- Chạy NGAY sau các migration, trên Supabase (hoặc database nào có role anon/authenticated).
-- Chạy lại nhiều lần vẫn an toàn. Database không có các role đó: chỉ bật RLS, bỏ qua phần role.
-- Nếu một migration lỗi giữa chừng: VẪN chạy 06 ngay để khóa phần đã có (script khóa mọi đối
-- tượng đang tồn tại và chỉ báo phần còn thiếu), xử lý lỗi, rồi chạy lại 06 sau migration cuối.
-- Kiểm tra "đã đủ chưa" bằng kiem_tra_sau_cap_nhat.sql.
--
-- Vì sao cần: Supabase tự mở mọi bảng, view, hàm trong schema public ra API (REST/RPC) cho
-- role anon/authenticated. Không khóa thì ai có anon key cũng gọi được fn_tao_phien_dang_nhap
-- (chiếm tài khoản), fn_huy_ho_so (hủy hồ sơ bất kỳ), đọc/ghi thẳng phiendangnhap, refreshtoken...
--
-- Script này KHÔNG đụng bảng/view/hàm có từ trước 01 (các team đang dùng).
-- Backend kết nối bằng user postgres (chủ sở hữu) hoặc service_role vẫn dùng bình thường.
BEGIN;

SET LOCAL search_path = public;

DO $$
DECLARE
    v_bang TEXT[] := ARRAY[
        'phiendangnhap', 'refreshtoken',
        'makhoiphuc',
        'danhmucloaimau', 'maubieu', 'phanmau', 'cauhoi', 'luachon',
        'phieutraloi', 'phieuphanloai', 'cautraloi', 'cautraloiluachon',
        'danhmucloaithongbao', 'thongbao', 'thietbinhanthongbao',
        'danhmuccanlamsang', 'chidinhcanlamsang', 'chitietchidinhcanlamsang'
    ];
    v_view TEXT[] := ARRAY[
        'v_phiendangnhap_hieu_luc', 'v_doi_chieu_phan_loai', 'v_hosobenhan_hieu_luc',
        'v_thietbinhanthongbao_hieu_luc', 'v_chidinhcanlamsang_tong_quan'
    ];
    v_ham TEXT[] := ARRAY[
        'fn_bo_cau_hoi_phan_loai', 'fn_cau_truc_mau', 'fn_dang_ky_thiet_bi', 'fn_danh_dau_da_doc',
        'fn_danh_dau_doc_tat_ca', 'fn_dat_lai_mat_khau', 'fn_doc_cau_tra_loi', 'fn_don_dep_ma_khoi_phuc',
        'fn_don_dep_refresh_token', 'fn_don_dep_thiet_bi', 'fn_don_dep_thong_bao', 'fn_ghi_ket_qua_chi_dinh',
        'fn_go_thiet_bi', 'fn_hosobenhan_thong_tin_huy', 'fn_huy_chi_dinh', 'fn_huy_ho_so',
        'fn_huy_muc_chi_dinh', 'fn_kiem_tra_cau_bat_buoc', 'fn_kiem_tra_ma_khoi_phuc', 'fn_kiem_tra_mau_con_nhap',
        'fn_kiem_tra_quyen_thu_hoi', 'fn_lam_moi_refresh_token', 'fn_luu_cau_tra_loi', 'fn_nop_phieu',
        'fn_nop_phieu_phan_loai', 'fn_phat_hanh_mau', 'fn_phien_con_hieu_luc', 'fn_tao_chi_dinh_can_lam_sang',
        'fn_tao_ma_khoi_phuc', 'fn_tao_phien_dang_nhap', 'fn_tao_phieu_phan_loai', 'fn_thu_hoi_moi_phien',
        'fn_thu_hoi_phien', 'fn_thu_hoi_phien_theo_tai_khoan', 'fn_tinh_trang_thai_chi_dinh', 'fn_trg_cauhoi',
        'fn_trg_cautraloi', 'fn_trg_cautraloiluachon', 'fn_trg_chidinhcanlamsang', 'fn_trg_chitietchidinhcanlamsang',
        'fn_trg_chitietchidinhcanlamsang_trang_thai', 'fn_trg_luachon', 'fn_trg_maubieu', 'fn_trg_phanmau',
        'fn_trg_phieuphanloai', 'fn_trg_phieutraloi', 'fn_vo_hieu_thiet_bi_theo_phien',
        'fn_vo_hieu_thiet_bi_theo_tai_khoan', 'fn_xac_minh_ma_khoi_phuc', 'fn_xac_nhan_phan_loai', 'fn_xoa_thong_bao'
    ];
    -- Trigger đặt trên bảng DÙNG CHUNG (taikhoan) nhưng ghi vào bảng mới đã khóa:
    -- phải chạy bằng quyền chủ sở hữu, nếu không team nào sửa taikhoan qua API sẽ bị lỗi quyền.
    v_trigger_bang_chung TEXT[] := ARRAY['fn_thu_hoi_phien_theo_tai_khoan', 'fn_vo_hieu_thiet_bi_theo_tai_khoan'];

    v_vai_tro_api  TEXT[];
    v_co_service   BOOLEAN;
    v_ten          TEXT;
    v_vai_tro      TEXT;
    v_ham_oid      REGPROCEDURE;
    v_so_ham       INTEGER := 0;
    v_thieu        TEXT[] := '{}';
BEGIN
    SELECT coalesce(array_agg(rolname ORDER BY rolname), '{}') INTO v_vai_tro_api
    FROM pg_roles WHERE rolname IN ('anon', 'authenticated');
    v_co_service := EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role');

    -- Khóa mọi đối tượng đang có; đối tượng chưa có (migration chưa chạy) thì ghi lại để báo.
    FOREACH v_ten IN ARRAY v_bang || v_view LOOP
        IF to_regclass('public.' || v_ten) IS NULL THEN
            v_thieu := v_thieu || v_ten;
        END IF;
    END LOOP;
    SELECT v_thieu || coalesce(array_agg(h ORDER BY h), '{}') INTO v_thieu
    FROM unnest(v_ham) AS h
    WHERE NOT EXISTS (SELECT 1 FROM pg_proc WHERE pronamespace = 'public'::regnamespace AND proname = h);
    v_bang := ARRAY(SELECT b FROM unnest(v_bang) b WHERE to_regclass('public.' || b) IS NOT NULL);
    v_view := ARRAY(SELECT v FROM unnest(v_view) v WHERE to_regclass('public.' || v) IS NOT NULL);

    -- 1. Bảng mới: bật RLS (không tạo policy nào => anon/authenticated không thấy dòng nào)
    --    và thu hồi quyền. Chủ sở hữu (postgres) và service_role (BYPASSRLS) không bị ảnh hưởng.
    FOREACH v_ten IN ARRAY v_bang LOOP
        EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', v_ten);
        FOREACH v_vai_tro IN ARRAY v_vai_tro_api LOOP
            EXECUTE format('REVOKE ALL ON TABLE public.%I FROM %I', v_ten, v_vai_tro);
        END LOOP;
        IF v_co_service THEN
            EXECUTE format('GRANT ALL ON TABLE public.%I TO service_role', v_ten);
        END IF;
    END LOOP;

    -- 2. View mới: mặc định view chạy bằng quyền chủ sở hữu (vượt RLS) => thu hồi quyền,
    --    và (PostgreSQL 15+) cho view chạy bằng quyền người gọi.
    FOREACH v_ten IN ARRAY v_view LOOP
        FOREACH v_vai_tro IN ARRAY v_vai_tro_api LOOP
            EXECUTE format('REVOKE ALL ON TABLE public.%I FROM %I', v_ten, v_vai_tro);
        END LOOP;
        IF v_co_service THEN
            EXECUTE format('GRANT SELECT ON TABLE public.%I TO service_role', v_ten);
        END IF;
        IF current_setting('server_version_num')::INTEGER >= 150000 THEN
            EXECUTE format('ALTER VIEW public.%I SET (security_invoker = true)', v_ten);
        END IF;
    END LOOP;

    -- 3. Hàm mới: thu hồi quyền gọi (kể cả qua RPC) khỏi PUBLIC, anon, authenticated;
    --    cấp lại cho service_role.
    FOR v_ham_oid IN
        SELECT p.oid::REGPROCEDURE FROM pg_proc p
        WHERE p.pronamespace = 'public'::regnamespace AND p.proname = ANY (v_ham)
    LOOP
        EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC', v_ham_oid);
        FOREACH v_vai_tro IN ARRAY v_vai_tro_api LOOP
            EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM %I', v_ham_oid, v_vai_tro);
        END LOOP;
        IF v_co_service THEN
            EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', v_ham_oid);
        END IF;
        v_so_ham := v_so_ham + 1;
    END LOOP;

    -- 4. Trigger trên bảng dùng chung chạy bằng quyền chủ sở hữu, search_path cố định.
    FOR v_ham_oid IN
        SELECT p.oid::REGPROCEDURE FROM pg_proc p
        WHERE p.pronamespace = 'public'::regnamespace AND p.proname = ANY (v_trigger_bang_chung)
    LOOP
        EXECUTE format('ALTER FUNCTION %s SECURITY DEFINER SET search_path = public, pg_temp', v_ham_oid);
    END LOOP;

    RAISE NOTICE 'Đã khóa % bảng, % view, % hàm. Role API tìm thấy: %. service_role: %.',
        cardinality(v_bang), cardinality(v_view), v_so_ham,
        CASE WHEN cardinality(v_vai_tro_api) = 0 THEN 'không có' ELSE array_to_string(v_vai_tro_api, ', ') END,
        CASE WHEN v_co_service THEN 'có' ELSE 'không có' END;
    IF cardinality(v_thieu) > 0 THEN
        RAISE WARNING 'Chưa có % đối tượng (migration chưa chạy xong): %. Chạy nốt migration rồi chạy lại 06.',
            cardinality(v_thieu), array_to_string(v_thieu, ', ');
    END IF;
END;
$$;

COMMIT;
