-- Kiểm thử: tạo hồ sơ CAP và MAN theo cách của 14_12.
-- Chỉ chạy trên database thử nghiệm có schema 15_12. Không dùng dữ liệu thật.
-- Cuối file ROLLBACK rồi in PASS. Nếu có lỗi, dừng ở câu gây lỗi. Sequence có thể tăng.
BEGIN;
DO $$
DECLARE n bigint; h bigint; t text;

-- Chạy thêm ba file test gốc trong 14_12 để kiểm tra các chức năng cũ.
BEGIN
    IF NOT EXISTS (SELECT FROM public.vaitro WHERE ten_vai_tro='benh_nhan') THEN
        RAISE EXCEPTION 'Mất vai trò bệnh nhân';
    END IF;
    INSERT INTO public.nguoi(ho_ten,so_dien_thoai) VALUES('BN 15','0900121500') RETURNING ma_nguoi INTO n;
    INSERT INTO public.benhnhan(ma_benh_nhan) VALUES (n);
    FOREACH t IN ARRAY ARRAY['CAP','MAN'] LOOP
        INSERT INTO public.hosobenhan(ma_benh_nhan,loai_benh_an) VALUES(n,t) RETURNING ma_ho_so INTO h;
        IF t='CAP' THEN INSERT INTO public.benhanmaydaycap(ma_ho_so) VALUES(h);
        ELSE INSERT INTO public.benhanmaydayman(ma_ho_so) VALUES(h); END IF;
        IF NOT EXISTS (SELECT FROM public.v_hosobenhan_hieu_luc WHERE ma_ho_so=h) THEN
            RAISE EXCEPTION 'Thiếu hồ sơ chuẩn %',t;
        END IF;
    END LOOP;
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
SELECT 'PASS CAP/MAN';
