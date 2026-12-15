-- KIỂM TRA TRƯỚC KHI CẬP NHẬT 15_12 - CHỈ ĐỌC, không thay đổi dữ liệu.
-- Chạy từ thư mục gốc repo: psql -X -v ON_ERROR_STOP=1 "$SUPABASE_DB_URL" -f 15_12/kiem_tra_truoc_cap_nhat.sql
-- Xem kỳ vọng và cách xử lý trong HUONG_DAN_CAP_NHAT_SUPABASE.md.
BEGIN READ ONLY;

-- 1. Xác nhận đúng database và đối chiếu khoaphong nếu bảng đã có sẵn.
SELECT current_database(),current_user,version(),to_regclass('public.khoaphong') AS khoa_hien_co;
SELECT conname,pg_get_constraintdef(oid) FROM pg_constraint WHERE conrelid=to_regclass('public.khoaphong');
SELECT column_name,data_type,character_maximum_length,is_nullable,identity_generation
FROM information_schema.columns WHERE table_schema='public' AND table_name='khoaphong';

-- 2. Dừng nếu thiếu bản nền hoặc đã chạy một phần 15_12.
DO $$
BEGIN
    IF to_regclass('public.chitietchidinhcanlamsang') IS NULL OR
       to_regprocedure('public.fn_phat_hanh_mau(bigint)') IS NULL OR
       to_regclass('public.v_hosobenhan_hieu_luc') IS NULL OR NOT EXISTS (
           SELECT FROM public.vaitro WHERE ten_vai_tro='bac_si') THEN
        RAISE EXCEPTION 'Thiếu đối tượng 14_12 hoặc vai trò bac_si';
    END IF;
    IF EXISTS (SELECT FROM information_schema.columns WHERE table_schema='public'
        AND (table_name,column_name) IN (('nhanvien','ma_phong_kham'),('nhanvien','ma_khoa_phong'),
        ('phongkham','ma_khoa_phong'),('nguoi','duong_dan_anh_dai_dien'),
        ('maubieu','pham_vi_chia_se'),('hosobenhan','ma_mau_ban_dau'),
        ('phienkham','ma_mau'),('phieutraloi','ma_phien_kham')))
        OR EXISTS (SELECT FROM public.danhmucloaimau WHERE ma_loai_mau='BENH_AN') THEN
        RAISE EXCEPTION 'Có thay đổi trùng 15_12. Không chạy lại 07–09. Đối chiếu từng bước.';
    END IF;
END $$;

-- 3. Đọc kết quả cùng policy của từng bảng trước khi cho phép cập nhật.
-- Quyền cấp toàn bảng cũng áp dụng cho cột mới. Kiểm tra RLS và policy trước khi chạy.
SELECT r.rolname,c.relname,c.relrowsecurity,
    has_table_privilege(r.oid,c.oid,'SELECT, INSERT, UPDATE, DELETE') AS co_quyen
FROM pg_roles r CROSS JOIN pg_class c
WHERE r.rolname IN ('anon','authenticated') AND c.relnamespace='public'::regnamespace
AND c.relname IN ('nguoi','nhanvien','phongkham','hosobenhan','phienkham','maubieu','phieutraloi');
COMMIT;
