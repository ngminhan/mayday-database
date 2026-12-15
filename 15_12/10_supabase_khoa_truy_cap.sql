-- 10: Khóa truy cập API của Supabase cho phần bổ sung bản 15_12.
-- Chạy NGAY sau 09. Database mới chạy New_restructured.sql, 06 của 14_12, rồi file này.
-- Chạy lại được. Không thay thế bước 06 và không thay đổi policy các bảng cũ.
-- Sau đó chạy kiem_tra_sau_cap_nhat.sql để kiểm tra quyền thực tế.
BEGIN;
SET LOCAL search_path = public;
SET LOCAL lock_timeout = '5s';

-- 1. Bật RLS cho khoaphong. Chỉ cấp quyền cho các role có trên database đang chạy.
ALTER TABLE public.khoaphong ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.khoaphong FROM PUBLIC;
DO $$
DECLARE r text; f regprocedure;
BEGIN
    FOR r IN SELECT rolname FROM pg_roles WHERE rolname IN ('anon','authenticated') LOOP
        EXECUTE format('REVOKE ALL ON public.khoaphong FROM %I',r);
    END LOOP;
    IF EXISTS (SELECT FROM pg_roles WHERE rolname='service_role') THEN
        GRANT SELECT, INSERT, UPDATE, DELETE ON public.khoaphong TO service_role;
        FOR f IN SELECT p.oid::regprocedure FROM pg_proc p
            WHERE p.pronamespace='public'::regnamespace AND p.proname IN
            ('fn_bac_si_hien_tai','fn_danh_sach_mau_benh_an','fn_sao_chep_mau_benh_an')
        LOOP
            EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role',f);
        END LOOP;
    END IF;
END $$;

-- 2. Thu hồi quyền gọi hàm qua RPC, kể cả quyền mặc định mà role được hưởng từ PUBLIC.
DO $$
DECLARE f regprocedure; r text;
BEGIN
    FOR f IN SELECT p.oid::regprocedure FROM pg_proc p
        WHERE p.pronamespace='public'::regnamespace AND p.proname IN
        ('fn_bac_si_hien_tai','fn_trg_chu_mau_benh_an','fn_danh_sach_mau_benh_an',
         'fn_sao_chep_mau_benh_an','fn_trg_chon_mau_benh_an','fn_trg_giu_phien_tra_loi','fn_trg_quyen_ghi_cau_tra_loi')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC',f);
        FOR r IN SELECT rolname FROM pg_roles WHERE rolname IN ('anon','authenticated') LOOP
            EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM %I',f,r);
        END LOOP;
    END LOOP;
END $$;
COMMIT;
