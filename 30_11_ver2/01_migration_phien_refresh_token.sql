-- Migration PostgreSQL cho database da ton tai; chi chay mot lan.
-- Database moi da co cau truc nay trong New_restructured.sql.
BEGIN;

CREATE TABLE public.phiendangnhap (
    ma_phien_dang_nhap       BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_tai_khoan             BIGINT NOT NULL,
    thoi_diem_tao            TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_hoat_dong_cuoi TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_het_han        TIMESTAMPTZ NOT NULL,
    thoi_diem_thu_hoi        TIMESTAMPTZ,
    ly_do_thu_hoi            TEXT,

    CONSTRAINT pk_phien_dang_nhap PRIMARY KEY (ma_phien_dang_nhap),
    CONSTRAINT fk_phien_dang_nhap_tai_khoan FOREIGN KEY (ma_tai_khoan)
        REFERENCES public.taikhoan (ma_tai_khoan) ON DELETE RESTRICT,
    CONSTRAINT ck_phien_dang_nhap_het_han CHECK (thoi_diem_het_han > thoi_diem_tao),
    CONSTRAINT ck_phien_dang_nhap_hoat_dong CHECK (thoi_diem_hoat_dong_cuoi >= thoi_diem_tao),
    CONSTRAINT ck_phien_dang_nhap_thu_hoi CHECK (
        (thoi_diem_thu_hoi IS NULL AND ly_do_thu_hoi IS NULL)
        OR (thoi_diem_thu_hoi IS NOT NULL AND thoi_diem_thu_hoi >= thoi_diem_tao
            AND ly_do_thu_hoi IS NOT NULL AND btrim(ly_do_thu_hoi) <> '')
    )
);

CREATE TABLE public.refreshtoken (
    ma_refresh_token          BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_dang_nhap        BIGINT NOT NULL,
    token_hash                BYTEA NOT NULL,
    thoi_diem_tao             TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_het_han         TIMESTAMPTZ NOT NULL,
    thoi_diem_da_su_dung      TIMESTAMPTZ,

    CONSTRAINT pk_refresh_token PRIMARY KEY (ma_refresh_token),
    CONSTRAINT uq_refresh_token_hash UNIQUE (token_hash),
    CONSTRAINT fk_refresh_token_phien FOREIGN KEY (ma_phien_dang_nhap)
        REFERENCES public.phiendangnhap (ma_phien_dang_nhap) ON DELETE RESTRICT,
    CONSTRAINT ck_refresh_token_hash_sha256 CHECK (octet_length(token_hash) = 32),
    CONSTRAINT ck_refresh_token_het_han CHECK (thoi_diem_het_han > thoi_diem_tao),
    CONSTRAINT ck_refresh_token_da_su_dung CHECK (thoi_diem_da_su_dung >= thoi_diem_tao)
);

CREATE INDEX idx_phien_dang_nhap_tai_khoan ON public.phiendangnhap (ma_tai_khoan);
CREATE INDEX idx_refresh_token_phien ON public.refreshtoken (ma_phien_dang_nhap);
CREATE UNIQUE INDEX uq_refresh_token_chua_su_dung
    ON public.refreshtoken (ma_phien_dang_nhap)
    WHERE thoi_diem_da_su_dung IS NULL;

COMMENT ON TABLE public.phiendangnhap IS 'Moi lan dang nhap tao mot phien; thu hoi phien de chan refresh token thuoc phien.';
COMMENT ON COLUMN public.phiendangnhap.thoi_diem_hoat_dong_cuoi IS 'Backend quy dinh va cap nhat theo chinh sach het han khong hoat dong.';
COMMENT ON TABLE public.refreshtoken IS 'Luu lich su refresh token de ho tro rotation va phat hien token cu bi dung lai.';
COMMENT ON COLUMN public.refreshtoken.token_hash IS '32 byte SHA-256 cua refresh token ngau nhien manh; khong luu token goc.';
COMMENT ON COLUMN public.refreshtoken.thoi_diem_da_su_dung IS 'Thoi diem da dung token de refresh; NULL neu chua duoc su dung.';

COMMIT;
