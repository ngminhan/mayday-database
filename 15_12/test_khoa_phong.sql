-- Kiểm thử: phân khoa và phòng cho nhân viên.
-- Chỉ chạy trên database thử nghiệm có schema 15_12. Không dùng dữ liệu thật.
-- Cuối file ROLLBACK rồi in PASS. Nếu có lỗi, dừng ở câu gây lỗi. Sequence có thể tăng.
BEGIN;
DO $$
DECLARE a bigint; b bigint; k bigint; k2 bigint; p bigint; n bigint;
BEGIN
    INSERT INTO public.chinhanh(ten_chi_nhanh,dia_chi) VALUES ('CN A','A') RETURNING ma_chi_nhanh INTO a;
    INSERT INTO public.chinhanh(ten_chi_nhanh,dia_chi) VALUES ('CN B','B') RETURNING ma_chi_nhanh INTO b;
    INSERT INTO public.khoaphong(ma_chi_nhanh,ten_khoa_phong,loai_khoa) VALUES (a,'A','K') RETURNING ma_khoa_phong INTO k;
    INSERT INTO public.khoaphong(ma_chi_nhanh,ten_khoa_phong,loai_khoa) VALUES (a,'B','K') RETURNING ma_khoa_phong INTO k2;

    -- Không trùng tên khoa trong chi nhánh, không gán phòng sang chi nhánh khác.
    BEGIN
        INSERT INTO public.khoaphong(ma_chi_nhanh,ten_khoa_phong,loai_khoa) VALUES (a,'A','K');
        RAISE EXCEPTION 'Trùng khoa';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    BEGIN
        INSERT INTO public.phongkham(ma_chi_nhanh,ma_khoa_phong,ten_phong_kham) VALUES (b,k,'P');
        RAISE EXCEPTION 'Sai chi nhánh';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;
    INSERT INTO public.phongkham(ma_chi_nhanh,ma_khoa_phong,ten_phong_kham) VALUES (a,k,'P') RETURNING ma_phong_kham INTO p;
    INSERT INTO public.nguoi(ho_ten,so_dien_thoai) VALUES ('NV 15','0900051512') RETURNING ma_nguoi INTO n;
    INSERT INTO public.nhanvien(ma_nhan_vien,ma_chi_nhanh) VALUES (n,a);

    -- Nhân viên cũ chưa phân công. Thử gán thiếu khoa, sai khoa rồi đúng khoa.
    BEGIN
        UPDATE public.nhanvien SET ma_phong_kham=p WHERE ma_nhan_vien=n;
        RAISE EXCEPTION 'Phòng thiếu khoa';
    EXCEPTION WHEN check_violation THEN NULL; END;
    BEGIN
        UPDATE public.nhanvien SET ma_phong_kham=p,ma_khoa_phong=k2 WHERE ma_nhan_vien=n;
        RAISE EXCEPTION 'Sai khoa';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;
    UPDATE public.nhanvien SET ma_phong_kham=p,ma_khoa_phong=k WHERE ma_nhan_vien=n;

    -- Không xóa được khoa đang có phòng và nhân viên.
    BEGIN
        DELETE FROM public.khoaphong WHERE ma_khoa_phong=k;
        RAISE EXCEPTION 'Xóa khoa đang được dùng';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
SELECT 'PASS khoa, phòng, nhân viên';
