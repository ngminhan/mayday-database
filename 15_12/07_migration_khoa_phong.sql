-- Migration 07: khoa, phòng khám và phân công nhân viên.
-- Chạy trên database ĐANG Ở bản 14_12, chỉ chạy một lần. Sau đó chạy 08.
-- Database mới dùng New_restructured.sql (đã gồm 07, 08, 09).
-- Giữ các khoa đã nhập. Nhân viên chưa phân công vẫn dùng được như cũ.
BEGIN;
SET LOCAL search_path = public;
SET LOCAL lock_timeout = '5s';

-- Có nơi đã tạo khoaphong trước khi cập nhật. Giữ nguyên bảng và mã khoa ở đó.
CREATE TABLE IF NOT EXISTS public.khoaphong (
    ma_khoa_phong BIGINT GENERATED ALWAYS AS IDENTITY,
    ten_khoa_phong VARCHAR(150) NOT NULL,
    loai_khoa VARCHAR(50) NOT NULL,
    mo_ta TEXT,
    ma_chi_nhanh BIGINT NOT NULL,
    CONSTRAINT pk_khoa_phong PRIMARY KEY (ma_khoa_phong),
    CONSTRAINT uq_khoa_phong_chi_nhanh_ten UNIQUE (ma_chi_nhanh, ten_khoa_phong),
    CONSTRAINT fk_khoa_phong_chi_nhanh FOREIGN KEY (ma_chi_nhanh)
        REFERENCES public.chinhanh(ma_chi_nhanh) ON DELETE RESTRICT,
    CONSTRAINT ck_khoa_phong_ten CHECK (btrim(ten_khoa_phong) <> ''),
    CONSTRAINT ck_khoa_phong_loai CHECK (btrim(loai_khoa) <> '')
);

-- IF NOT EXISTS chỉ kiểm tra tên bảng. Đối chiếu thêm cột và ràng buộc trước khi tạo FK.
-- Nếu khác, dừng để team database đối chiếu. KHÔNG xóa bảng cũ để chạy tiếp.
DO $$
BEGIN
    IF (SELECT count(*) FROM information_schema.columns WHERE table_schema='public' AND table_name='khoaphong') <> 5
       OR (SELECT count(*) FROM information_schema.columns
        WHERE table_schema='public' AND table_name='khoaphong' AND
        ((column_name='ma_khoa_phong' AND data_type='bigint' AND identity_generation='ALWAYS')
         OR (column_name='ma_chi_nhanh' AND data_type='bigint' AND is_nullable='NO')
         OR (column_name='ten_khoa_phong' AND character_maximum_length=150 AND is_nullable='NO')
         OR (column_name='loai_khoa' AND character_maximum_length=50 AND is_nullable='NO')
         OR (column_name='mo_ta' AND data_type='text' AND is_nullable='YES'))) <> 5
       OR (SELECT count(*) FROM pg_constraint WHERE conrelid='public.khoaphong'::regclass
           AND convalidated AND (conname::text,pg_get_constraintdef(oid)) IN (
             ('pk_khoa_phong','PRIMARY KEY (ma_khoa_phong)'),
             ('uq_khoa_phong_chi_nhanh_ten','UNIQUE (ma_chi_nhanh, ten_khoa_phong)'),
             ('fk_khoa_phong_chi_nhanh','FOREIGN KEY (ma_chi_nhanh) REFERENCES chinhanh(ma_chi_nhanh) ON DELETE RESTRICT'),
             ('ck_khoa_phong_ten',$ck$CHECK ((btrim((ten_khoa_phong)::text) <> ''::text))$ck$),
             ('ck_khoa_phong_loai',$ck$CHECK ((btrim((loai_khoa)::text) <> ''::text))$ck$)
           )) <> 5 THEN
        RAISE EXCEPTION 'khoaphong khác cấu trúc đã kiểm tra. Dừng và đối chiếu DDL.';
    END IF;
END $$;

-- 1. Phòng khám và khoa phải cùng chi nhánh. Giữ ma_chi_nhanh để code cũ vẫn đọc được.
ALTER TABLE public.khoaphong ADD CONSTRAINT uq_khoa_chi_nhanh UNIQUE (ma_khoa_phong, ma_chi_nhanh);
ALTER TABLE public.phongkham
    ADD COLUMN ma_khoa_phong BIGINT,
    ADD CONSTRAINT fk_phong_khoa_cn FOREIGN KEY (ma_khoa_phong,ma_chi_nhanh)
        REFERENCES public.khoaphong(ma_khoa_phong,ma_chi_nhanh),
    ADD CONSTRAINT uq_phong_khoa UNIQUE (ma_phong_kham,ma_khoa_phong);

-- 2. Có thể phân khoa trước, phân phòng sau. Đã chọn phòng thì bắt buộc có khoa.
-- Cần CHECK riêng vì FK ghép bỏ qua dòng có một trong hai cột NULL.
ALTER TABLE public.nhanvien
    ADD COLUMN ma_khoa_phong BIGINT,
    ADD COLUMN ma_phong_kham BIGINT,
    ADD CONSTRAINT ck_nv_phong_can_khoa CHECK (ma_phong_kham IS NULL OR ma_khoa_phong IS NOT NULL),
    ADD CONSTRAINT fk_nv_khoa_cn FOREIGN KEY (ma_khoa_phong,ma_chi_nhanh)
        REFERENCES public.khoaphong(ma_khoa_phong,ma_chi_nhanh),
    ADD CONSTRAINT fk_nv_phong_khoa FOREIGN KEY (ma_phong_kham,ma_khoa_phong)
        REFERENCES public.phongkham(ma_phong_kham,ma_khoa_phong);
CREATE INDEX idx_phong_khoa ON public.phongkham(ma_khoa_phong);
CREATE INDEX idx_nv_khoa_phong ON public.nhanvien(ma_khoa_phong,ma_phong_kham);

-- 3. Khóa truy cập trực tiếp qua API ngay trong transaction tạo bảng.
-- Không để khoảng trống truy cập API giữa 07 và 10.
ALTER TABLE public.khoaphong ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.khoaphong FROM PUBLIC;
DO $$
DECLARE r text;
BEGIN
    FOR r IN SELECT rolname FROM pg_roles WHERE rolname IN ('anon','authenticated') LOOP
        EXECUTE format('REVOKE ALL ON public.khoaphong FROM %I',r);
    END LOOP;
END $$;
COMMIT;
