-- Kiểm thử: thêm, đổi, gỡ ảnh và từ chối đường dẫn không hợp lệ.
-- Chỉ chạy trên database thử nghiệm có schema 15_12. Không dùng dữ liệu thật.
-- Cuối file ROLLBACK rồi in PASS. Nếu có lỗi, dừng ở câu gây lỗi. Sequence có thể tăng.
BEGIN;
DO $$
DECLARE n bigint; s text;
BEGIN

    -- Tài khoản chưa cần có hồ sơ bệnh án.
    INSERT INTO public.nguoi(ho_ten,so_dien_thoai) VALUES ('Avatar','0900151215') RETURNING ma_nguoi INTO n;
    UPDATE public.nguoi SET duong_dan_anh_dai_dien='avatars/15/a.webp' WHERE ma_nguoi=n;
    UPDATE public.nguoi SET duong_dan_anh_dai_dien='avatars/15/b.jpg' WHERE ma_nguoi=n;
    IF NOT EXISTS(SELECT FROM public.nguoi WHERE ma_nguoi=n AND duong_dan_anh_dai_dien='avatars/15/b.jpg') THEN
        RAISE EXCEPTION 'Không cập nhật được avatar';
    END IF;
    FOREACH s IN ARRAY ARRAY['','  ','../x','avatars/../x','https://example.org/a','a?token=x','/tmp/a'] LOOP
        BEGIN
            UPDATE public.nguoi SET duong_dan_anh_dai_dien=s WHERE ma_nguoi=n;
            RAISE EXCEPTION 'Chấp nhận khóa sai %',s;
        EXCEPTION WHEN check_violation THEN NULL; END;
    END LOOP;
    UPDATE public.nguoi SET duong_dan_anh_dai_dien=NULL WHERE ma_nguoi=n;
END $$;
ROLLBACK;
SELECT 'PASS avatar';
