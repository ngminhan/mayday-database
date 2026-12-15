-- KIỂM TRA SAU KHI CẬP NHẬT 15_12 - CHỈ ĐỌC, không thay đổi dữ liệu.
-- Chạy từ thư mục gốc repo: psql -X -v ON_ERROR_STOP=1 "$SUPABASE_DB_URL" -f 15_12/kiem_tra_sau_cap_nhat.sql
-- Xem kỳ vọng và cách xử lý trong HUONG_DAN_CAP_NHAT_SUPABASE.md.
BEGIN READ ONLY;

-- 1. Kiểm tra các cột, loại mẫu, ràng buộc, trigger và quyền API. Gặp lỗi thì dừng ở mục đầu tiên sai.
DO $$
DECLARE r text; f regprocedure;
BEGIN
    IF (SELECT count(*) FROM information_schema.columns WHERE table_schema='public'
        AND (table_name,column_name) IN (('nhanvien','ma_phong_kham'),('nhanvien','ma_khoa_phong'),
        ('phongkham','ma_khoa_phong'),('nguoi','duong_dan_anh_dai_dien'),
        ('maubieu','pham_vi_chia_se'),('hosobenhan','ma_mau_ban_dau'),
        ('phienkham','ma_mau'),('phieutraloi','ma_phien_kham')))<>8 OR NOT EXISTS
        (SELECT FROM public.danhmucloaimau WHERE ma_loai_mau='BENH_AN') THEN RAISE EXCEPTION 'Thiếu cột hoặc loại mẫu'; END IF;
    IF (SELECT count(*) FROM pg_constraint WHERE connamespace='public'::regnamespace AND convalidated
        AND conname IN ('fk_nv_khoa_cn','fk_nv_phong_khoa','fk_phong_khoa_cn','ck_nguoi_anh_dai_dien',
        'ck_mau_ba_chu','ck_hoso_mau_ban_dau','ck_phien_mau','fk_tra_loi_phien_mau',
        'fk_tra_loi_phien_hoso','ck_tra_loi_phien'))<>10 THEN RAISE EXCEPTION 'Thiếu constraint'; END IF;
    IF (SELECT count(*) FROM pg_trigger WHERE tgrelid IN ('public.maubieu'::regclass,
        'public.phieutraloi'::regclass,'public.phienkham'::regclass,'public.hosobenhan'::regclass)
        AND tgenabled IN ('O','A') AND tgname IN ('trg_chu_mau_benh_an','trg_chon_mau_ho_so',
        'trg_chon_mau_phien','trg_giu_phien_tra_loi'))<>4 THEN RAISE EXCEPTION 'Thiếu trigger'; END IF;
    IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.khoaphong'::regclass) THEN
        RAISE EXCEPTION 'Thiếu RLS khoaphong'; END IF;
    FOR r IN SELECT rolname FROM pg_roles WHERE rolname IN ('anon','authenticated') LOOP
        IF has_table_privilege(r,'public.khoaphong','SELECT,INSERT,UPDATE,DELETE') OR
           has_table_privilege(r,'public.maubieu','SELECT,INSERT,UPDATE,DELETE') THEN
            RAISE EXCEPTION 'Kiểm tra lại bước 06 và 10 cho %',r;
        END IF;
        FOREACH f IN ARRAY ARRAY['public.fn_bac_si_hien_tai()'::regprocedure,
          'public.fn_danh_sach_mau_benh_an()'::regprocedure,
          'public.fn_sao_chep_mau_benh_an(bigint,text)'::regprocedure,
          'public.fn_cau_truc_mau(bigint)'::regprocedure] LOOP
            IF has_function_privilege(r,f,'EXECUTE') THEN RAISE EXCEPTION 'Quyền RPC % trên %',r,f; END IF;
        END LOOP;
    END LOOP;
END $$;
-- 2. Nhân viên cũ chưa phân đủ khoa, phòng được tính riêng để các team bổ sung sau.
SELECT 'PASS 15_12' AS ket_qua, count(*) FILTER (WHERE ma_khoa_phong IS NULL OR ma_phong_kham IS NULL)
    AS nhan_vien_chua_phan_du FROM public.nhanvien;
COMMIT;
