-- Bản 15_12. Chỉ dùng để tạo database MỚI, chưa có bảng hay dữ liệu.
-- Đã gồm schema 14_12 và phần bổ sung 07, 08, 09 trong cùng một transaction.
-- Trên Supabase chạy tiếp 06 của 14_12 và 10 của 15_12 trước khi mở API.
-- Database đang chạy xem HUONG_DAN_CAP_NHAT_SUPABASE.md, KHÔNG chạy file này.
BEGIN;

SET LOCAL search_path = public;


-- SOURCE: 02_create_chi_nhanh.sql

-- DDL tạo mới. Thứ tự chạy xem README.md; chạy 93 sau tất cả module.


CREATE TABLE public.chinhanh (
    ma_chi_nhanh  BIGINT GENERATED ALWAYS AS IDENTITY,
    ten_chi_nhanh VARCHAR(150) NOT NULL,
    dia_chi       TEXT NOT NULL,
    so_dien_thoai VARCHAR(20),
    trang_thai    BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_chi_nhanh PRIMARY KEY (ma_chi_nhanh),
    CONSTRAINT ck_chi_nhanh_ten CHECK (btrim(ten_chi_nhanh) <> ''),
    CONSTRAINT ck_chi_nhanh_dia_chi CHECK (btrim(dia_chi) <> ''),
    CONSTRAINT ck_chi_nhanh_sdt CHECK (btrim(so_dien_thoai) <> '')
);

CREATE TABLE public.phongkham (
    ma_phong_kham BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ma_chi_nhanh BIGINT NOT NULL REFERENCES public.chinhanh (ma_chi_nhanh) ON DELETE RESTRICT,
    ten_phong_kham VARCHAR(150) NOT NULL CHECK (btrim(ten_phong_kham) <> ''),
    UNIQUE (ma_chi_nhanh, ten_phong_kham)
);

CREATE TABLE public.dacdiemsanphu (
    ma_dac_diem_san_phu BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ten_dac_diem VARCHAR(150) NOT NULL UNIQUE CHECK (btrim(ten_dac_diem) <> ''),
    mo_ta TEXT
);


-- SOURCE: 01_create_nguoi_tai_khoan_phan_quyen.sql

-- DDL tạo mới. Thứ tự chạy xem README.md; chạy 93 sau tất cả module.


CREATE TABLE public.nguoi (
    ma_nguoi                  BIGINT GENERATED ALWAYS AS IDENTITY,
    ho_ten                    VARCHAR(150) NOT NULL,
    ngay_sinh                 DATE,
    gioi_tinh                 VARCHAR(3),
    so_dien_thoai             VARCHAR(10) NOT NULL,
    dia_chi_tinh_tp           VARCHAR(100),
    dia_chi_xa_phuong         VARCHAR(100),
    dia_chi_so_nha_thon_pho   VARCHAR(255),
    thoi_diem_tao             TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_nguoi PRIMARY KEY (ma_nguoi),
    CONSTRAINT ck_nguoi_ho_ten CHECK (btrim(ho_ten) <> ''),
    CONSTRAINT ck_nguoi_ngay_sinh CHECK (ngay_sinh <= CURRENT_DATE),
    CONSTRAINT ck_nguoi_gioi_tinh CHECK (gioi_tinh IN ('Nam', 'Nu')),
    CONSTRAINT ck_nguoi_sdt CHECK (so_dien_thoai ~ '^[0-9]{10}$'),
    CONSTRAINT ck_nguoi_thoi_gian CHECK (thoi_diem_cap_nhat >= thoi_diem_tao)
);

CREATE TABLE public.vaitro (
    ma_vai_tro         BIGINT GENERATED ALWAYS AS IDENTITY,
    ten_vai_tro        VARCHAR(50) NOT NULL,
    ten_hien_thi       VARCHAR(100) NOT NULL,
    mo_ta_vai_tro      TEXT,
    thoi_han_refresh_token INTERVAL NOT NULL DEFAULT INTERVAL '30 days',
    han_tuyet_doi_phien    INTERVAL NOT NULL DEFAULT INTERVAL '90 days',
    thoi_diem_tao      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_vai_tro PRIMARY KEY (ma_vai_tro),
    CONSTRAINT uq_vai_tro_ten UNIQUE (ten_vai_tro),
    CONSTRAINT ck_vai_tro_ten CHECK (btrim(ten_vai_tro) <> ''),
    CONSTRAINT ck_vai_tro_hien_thi CHECK (btrim(ten_hien_thi) <> ''),
    CONSTRAINT ck_vai_tro_thoi_han_phien CHECK (
        thoi_han_refresh_token > INTERVAL '0 seconds'
        AND thoi_han_refresh_token <= han_tuyet_doi_phien
    ),
    CONSTRAINT ck_vai_tro_thoi_gian CHECK (thoi_diem_cap_nhat >= thoi_diem_tao)
);

CREATE TABLE public.quyenhan (
    ma_quyen_han       BIGINT GENERATED ALWAYS AS IDENTITY,
    ten_quyen_han      VARCHAR(100) NOT NULL,
    nhom_quyen         VARCHAR(100),
    mo_ta              TEXT,
    thoi_diem_tao      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_quyen_han PRIMARY KEY (ma_quyen_han),
    CONSTRAINT uq_quyen_han_ten UNIQUE (ten_quyen_han),
    CONSTRAINT ck_quyen_han_ten CHECK (btrim(ten_quyen_han) <> ''),
    CONSTRAINT ck_quyen_han_nhom CHECK (btrim(nhom_quyen) <> ''),
    CONSTRAINT ck_quyen_han_thoi_gian CHECK (thoi_diem_cap_nhat >= thoi_diem_tao)
);

CREATE TABLE public.benhnhan (
    ma_benh_nhan              BIGINT,
    ma_his                    VARCHAR(50),
    nghe_nghiep               VARCHAR(40),
    dan_toc                   VARCHAR(50),
    bhyt_so_the               VARCHAR(30),
    bhyt_gia_tri_den          DATE,
    nguoi_nha_ho_ten_dia_chi  TEXT,
    nguoi_nha_so_dien_thoai   VARCHAR(10),

    CONSTRAINT pk_benh_nhan PRIMARY KEY (ma_benh_nhan),
    CONSTRAINT fk_benh_nhan_nguoi FOREIGN KEY (ma_benh_nhan)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT,
    CONSTRAINT uq_benh_nhan_ma_his UNIQUE (ma_his),
    CONSTRAINT ck_benh_nhan_ma_his CHECK (btrim(ma_his) <> ''),
    CONSTRAINT ck_benh_nhan_nghe_nghiep CHECK (nghe_nghiep IN (
        'Cong nhan', 'Nong dan', 'Hoc sinh - Sinh vien',
        'Can bo cong chuc', 'Khac'
    )),
    CONSTRAINT ck_benh_nhan_bhyt CHECK (btrim(bhyt_so_the) <> ''),
    CONSTRAINT ck_benh_nhan_sdt_nguoi_nha CHECK (
        nguoi_nha_so_dien_thoai ~ '^[0-9]{10}$'
    )
);

-- Lượt sàng lọc báo động đỏ khi mở ứng dụng.
-- ma_benh_nhan được để NULL để hỗ trợ người dùng chưa đăng nhập; có thể gắn sau.
CREATE TABLE public.sanglocbaodongdo (
    ma_luot_sang_loc                BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_ung_dung               UUID NOT NULL DEFAULT gen_random_uuid(),
    ma_benh_nhan                    BIGINT,
    phien_ban_bo_cau_hoi            VARCHAR(30) NOT NULL DEFAULT 'APP_GD1_V1',

    co_kho_tho_kho_khe_nghen_hong   BOOLEAN NOT NULL,
    co_chong_mat_tuc_nguc_sap_ngat  BOOLEAN NOT NULL,
    co_sung_moi_luoi_co_hong        BOOLEAN NOT NULL,
    co_dau_bung_non_lien_tuc        BOOLEAN NOT NULL,

    co_nguy_co_phan_ve BOOLEAN GENERATED ALWAYS AS (
        co_kho_tho_kho_khe_nghen_hong
        OR co_chong_mat_tuc_nguc_sap_ngat
        OR co_sung_moi_luoi_co_hong
        OR co_dau_bung_non_lien_tuc
    ) STORED,
    ket_qua_dieu_huong VARCHAR(30) GENERATED ALWAYS AS (
        CASE
            WHEN co_kho_tho_kho_khe_nghen_hong
              OR co_chong_mat_tuc_nguc_sap_ngat
              OR co_sung_moi_luoi_co_hong
              OR co_dau_bung_non_lien_tuc
            THEN 'NGUY_CO_PHAN_VE'
            ELSE 'CHUYEN_BUOC_1'
        END
    ) STORED,

    xac_nhan_muon_goi_cap_cuu       BOOLEAN,
    da_nhan_nut_goi_cap_cuu         BOOLEAN NOT NULL DEFAULT FALSE,
    so_dien_thoai_cap_cuu           VARCHAR(20),
    thoi_diem_nhan_nut_goi          TIMESTAMPTZ,
    thoi_diem_bat_dau               TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_hoan_tat              TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat              TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_sanglocbaodongdo PRIMARY KEY (ma_luot_sang_loc),
    CONSTRAINT uq_sanglocbaodongdo_phien UNIQUE (ma_phien_ung_dung),
    CONSTRAINT fk_sanglocbaodongdo_benhnhan FOREIGN KEY (ma_benh_nhan)
        REFERENCES public.benhnhan (ma_benh_nhan) ON DELETE RESTRICT,
    CONSTRAINT ck_sanglocbaodongdo_phien_ban CHECK (
        btrim(phien_ban_bo_cau_hoi) <> ''
    ),
    CONSTRAINT ck_sanglocbaodongdo_thoi_gian CHECK (
        thoi_diem_hoan_tat >= thoi_diem_bat_dau
    ),
    CONSTRAINT ck_sanglocbaodongdo_xac_nhan CHECK (
        (co_nguy_co_phan_ve AND xac_nhan_muon_goi_cap_cuu IS NOT NULL)
        OR (NOT co_nguy_co_phan_ve AND xac_nhan_muon_goi_cap_cuu IS NULL)
    ),
    CONSTRAINT ck_sanglocbaodongdo_goi_cap_cuu CHECK (
        (
            da_nhan_nut_goi_cap_cuu
            AND co_nguy_co_phan_ve
            AND xac_nhan_muon_goi_cap_cuu IS TRUE
            AND thoi_diem_nhan_nut_goi IS NOT NULL
            AND so_dien_thoai_cap_cuu IS NOT NULL
            AND btrim(so_dien_thoai_cap_cuu) <> ''
        )
        OR (
            NOT da_nhan_nut_goi_cap_cuu
            AND thoi_diem_nhan_nut_goi IS NULL
            AND so_dien_thoai_cap_cuu IS NULL
        )
    )
);

CREATE TABLE public.nhanvien (
    ma_nhan_vien BIGINT,
    ma_chi_nhanh BIGINT NOT NULL,

    CONSTRAINT pk_nhan_vien PRIMARY KEY (ma_nhan_vien),
    CONSTRAINT fk_nhan_vien_nguoi FOREIGN KEY (ma_nhan_vien)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT,
    CONSTRAINT fk_nhan_vien_chi_nhanh FOREIGN KEY (ma_chi_nhanh)
        REFERENCES public.chinhanh (ma_chi_nhanh) ON DELETE RESTRICT
);

CREATE TABLE public.taikhoan (
    ma_tai_khoan         BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_nguoi             BIGINT NOT NULL,
    ma_vai_tro           BIGINT NOT NULL,
    ten_dang_nhap        VARCHAR(100) NOT NULL,
    mat_khau_ma_hoa      TEXT NOT NULL,
    trang_thai_hoat_dong BOOLEAN NOT NULL DEFAULT TRUE,
    thoi_diem_tao        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat   TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_tai_khoan PRIMARY KEY (ma_tai_khoan),
    CONSTRAINT uq_tai_khoan_nguoi UNIQUE (ma_nguoi),
    CONSTRAINT fk_tai_khoan_nguoi FOREIGN KEY (ma_nguoi)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT,
    CONSTRAINT fk_tai_khoan_vai_tro FOREIGN KEY (ma_vai_tro)
        REFERENCES public.vaitro (ma_vai_tro) ON DELETE RESTRICT,
    CONSTRAINT ck_tai_khoan_ten CHECK (
        btrim(ten_dang_nhap) <> '' AND ten_dang_nhap = btrim(ten_dang_nhap)
    ),
    CONSTRAINT ck_tai_khoan_mat_khau CHECK (btrim(mat_khau_ma_hoa) <> ''),
    CONSTRAINT ck_tai_khoan_thoi_gian CHECK (thoi_diem_cap_nhat >= thoi_diem_tao)
);

-- Phiên đăng nhập & refresh token. Access token (JWT, sống ngắn) KHÔNG lưu DB;
-- chỉ lưu SHA-256 (32 byte) của refresh token. Index, hàm, trigger ở module 93.

-- Một dòng = một lần đăng nhập trên một thiết bị; đơn vị để THU HỒI.
CREATE TABLE public.phiendangnhap (
    ma_phien_dang_nhap       BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_tai_khoan             BIGINT NOT NULL,
    nen_tang                 VARCHAR(10),
    ten_thiet_bi             VARCHAR(150),
    dia_chi_ip_cuoi          INET,
    thoi_diem_tao            TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_hoat_dong_cuoi TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_het_han        TIMESTAMPTZ NOT NULL,
    thoi_diem_thu_hoi        TIMESTAMPTZ,
    ly_do_thu_hoi            TEXT,
    ma_nguoi_thu_hoi         BIGINT,

    CONSTRAINT pk_phien_dang_nhap PRIMARY KEY (ma_phien_dang_nhap),
    CONSTRAINT fk_phien_dang_nhap_tai_khoan FOREIGN KEY (ma_tai_khoan)
        REFERENCES public.taikhoan (ma_tai_khoan) ON DELETE RESTRICT,
    CONSTRAINT fk_phien_dang_nhap_nguoi_thu_hoi FOREIGN KEY (ma_nguoi_thu_hoi)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT,
    CONSTRAINT ck_phien_dang_nhap_nen_tang CHECK (nen_tang IN ('ANDROID', 'IOS', 'WEB')),
    CONSTRAINT ck_phien_dang_nhap_thiet_bi CHECK (btrim(ten_thiet_bi) <> ''),
    CONSTRAINT ck_phien_dang_nhap_het_han CHECK (thoi_diem_het_han > thoi_diem_tao),
    CONSTRAINT ck_phien_dang_nhap_hoat_dong CHECK (thoi_diem_hoat_dong_cuoi >= thoi_diem_tao),
    CONSTRAINT ck_phien_dang_nhap_ly_do CHECK (ly_do_thu_hoi IN (
        'DANG_XUAT', 'MAT_THIET_BI', 'TAI_SU_DUNG',
        'DOI_MAT_KHAU', 'KHOA_TAI_KHOAN', 'QUAN_TRI'
    )),
    -- Đã thu hồi thì phải có cả thời điểm lẫn lý do; chưa thu hồi thì cả ba cột NULL.
    CONSTRAINT ck_phien_dang_nhap_thu_hoi CHECK (
        (thoi_diem_thu_hoi IS NULL AND ly_do_thu_hoi IS NULL AND ma_nguoi_thu_hoi IS NULL)
        OR (thoi_diem_thu_hoi IS NOT NULL AND thoi_diem_thu_hoi >= thoi_diem_tao
            AND ly_do_thu_hoi IS NOT NULL)
    )
);

-- Một dòng = một token trong chuỗi xoay vòng của một phiên.
CREATE TABLE public.refreshtoken (
    ma_refresh_token      BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_dang_nhap    BIGINT NOT NULL,
    ma_token_truoc        BIGINT,
    token_hash            BYTEA NOT NULL,
    thoi_diem_tao         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_het_han     TIMESTAMPTZ NOT NULL,
    thoi_diem_da_su_dung  TIMESTAMPTZ,

    CONSTRAINT pk_refresh_token PRIMARY KEY (ma_refresh_token),
    CONSTRAINT uq_refresh_token_hash UNIQUE (token_hash),
    CONSTRAINT uq_refresh_token_truoc UNIQUE (ma_token_truoc),
    CONSTRAINT fk_refresh_token_phien FOREIGN KEY (ma_phien_dang_nhap)
        REFERENCES public.phiendangnhap (ma_phien_dang_nhap) ON DELETE RESTRICT,
    CONSTRAINT fk_refresh_token_truoc FOREIGN KEY (ma_token_truoc)
        REFERENCES public.refreshtoken (ma_refresh_token) ON DELETE SET NULL,
    CONSTRAINT ck_refresh_token_hash_sha256 CHECK (octet_length(token_hash) = 32),
    CONSTRAINT ck_refresh_token_khac_truoc CHECK (ma_token_truoc <> ma_refresh_token),
    CONSTRAINT ck_refresh_token_het_han CHECK (thoi_diem_het_han > thoi_diem_tao),
    CONSTRAINT ck_refresh_token_da_su_dung CHECK (thoi_diem_da_su_dung >= thoi_diem_tao)
);

-- Mã khôi phục mật khẩu (OTP). Chỉ lưu HMAC-SHA256 (32 byte) của mã, không lưu mã gốc.
-- Không gắn cứng với SMS: kenh_gui + dia_chi_nhan để thêm kênh khác (EMAIL) về sau.
-- Hàm xử lý ở module 93.
CREATE TABLE public.makhoiphuc (
    ma_khoi_phuc        BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_tai_khoan        BIGINT NOT NULL,
    ma_hash             BYTEA NOT NULL,
    kenh_gui            VARCHAR(10) NOT NULL,
    dia_chi_nhan        VARCHAR(255) NOT NULL,
    dia_chi_ip          INET,
    thoi_diem_tao       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_het_han   TIMESTAMPTZ NOT NULL,
    so_lan_nhap_sai     SMALLINT NOT NULL DEFAULT 0,
    thoi_diem_su_dung   TIMESTAMPTZ,
    thoi_diem_vo_hieu   TIMESTAMPTZ,
    ly_do_vo_hieu       TEXT,

    CONSTRAINT pk_ma_khoi_phuc PRIMARY KEY (ma_khoi_phuc),
    CONSTRAINT fk_ma_khoi_phuc_tai_khoan FOREIGN KEY (ma_tai_khoan)
        REFERENCES public.taikhoan (ma_tai_khoan) ON DELETE RESTRICT,
    CONSTRAINT ck_ma_khoi_phuc_hash CHECK (octet_length(ma_hash) = 32),
    CONSTRAINT ck_ma_khoi_phuc_kenh CHECK (kenh_gui IN ('SMS', 'EMAIL')),
    CONSTRAINT ck_ma_khoi_phuc_dia_chi CHECK (
        (kenh_gui = 'SMS' AND dia_chi_nhan ~ '^[0-9]{10}$')
        OR (kenh_gui = 'EMAIL' AND dia_chi_nhan ~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$')
    ),
    CONSTRAINT ck_ma_khoi_phuc_het_han CHECK (thoi_diem_het_han > thoi_diem_tao),
    CONSTRAINT ck_ma_khoi_phuc_nhap_sai CHECK (so_lan_nhap_sai BETWEEN 0 AND 5),
    CONSTRAINT ck_ma_khoi_phuc_su_dung CHECK (thoi_diem_su_dung >= thoi_diem_tao),
    CONSTRAINT ck_ma_khoi_phuc_ly_do CHECK (ly_do_vo_hieu IN ('CAP_MA_MOI', 'NHAP_SAI_QUA_SO_LAN')),
    -- Mã chỉ kết thúc theo một trong hai cách: đã dùng, hoặc bị vô hiệu (kèm lý do).
    CONSTRAINT ck_ma_khoi_phuc_vo_hieu CHECK (
        (thoi_diem_vo_hieu IS NULL AND ly_do_vo_hieu IS NULL)
        OR (thoi_diem_vo_hieu IS NOT NULL AND ly_do_vo_hieu IS NOT NULL
            AND thoi_diem_vo_hieu >= thoi_diem_tao AND thoi_diem_su_dung IS NULL)
    )
);

-- Thông báo trong ứng dụng & thiết bị nhận thông báo đẩy (push). Dùng chung cho các team:
-- loại thông báo là bảng danh mục; ma_ung_dung để mỗi app lọc thông báo/token của mình.
-- Hàm xử lý ở module 93.

CREATE TABLE public.danhmucloaithongbao (
    ma_loai_thong_bao  VARCHAR(30) NOT NULL,
    ten_loai           VARCHAR(150) NOT NULL,
    mo_ta              TEXT,

    CONSTRAINT pk_danh_muc_loai_thong_bao PRIMARY KEY (ma_loai_thong_bao),
    CONSTRAINT ck_danh_muc_loai_thong_bao_ma CHECK (ma_loai_thong_bao ~ '^[A-Z0-9_]+$'),
    CONSTRAINT ck_danh_muc_loai_thong_bao_ten CHECK (btrim(ten_loai) <> '')
);

-- Mỗi dòng là một thông báo gửi tới MỘT tài khoản. ma_ung_dung NULL = mọi ứng dụng đều hiện.
-- Thông báo đẩy hiện trên màn hình khóa: KHÔNG đưa chẩn đoán/kết quả vào tieu_de.
CREATE TABLE public.thongbao (
    ma_thong_bao       BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_tai_khoan       BIGINT NOT NULL,
    ma_loai_thong_bao  VARCHAR(30) NOT NULL,
    ma_ung_dung        VARCHAR(50),
    tieu_de            VARCHAR(200) NOT NULL,
    noi_dung           TEXT,
    du_lieu            JSONB,
    thoi_diem_tao      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_doc      TIMESTAMPTZ,
    thoi_diem_xoa      TIMESTAMPTZ,

    CONSTRAINT pk_thong_bao PRIMARY KEY (ma_thong_bao),
    CONSTRAINT fk_thong_bao_tai_khoan FOREIGN KEY (ma_tai_khoan)
        REFERENCES public.taikhoan (ma_tai_khoan) ON DELETE RESTRICT,
    CONSTRAINT fk_thong_bao_loai FOREIGN KEY (ma_loai_thong_bao)
        REFERENCES public.danhmucloaithongbao (ma_loai_thong_bao) ON DELETE RESTRICT,
    CONSTRAINT ck_thong_bao_ung_dung CHECK (ma_ung_dung ~ '^[A-Z0-9_]+$'),
    CONSTRAINT ck_thong_bao_tieu_de CHECK (btrim(tieu_de) <> ''),
    CONSTRAINT ck_thong_bao_du_lieu CHECK (jsonb_typeof(du_lieu) = 'object'),
    CONSTRAINT ck_thong_bao_doc CHECK (thoi_diem_doc >= thoi_diem_tao),
    CONSTRAINT ck_thong_bao_xoa CHECK (thoi_diem_xoa >= thoi_diem_tao)
);

-- Token nhận thông báo đẩy của một thiết bị. Không gắn cứng FCM (nha_cung_cap).
-- ma_phien_dang_nhap tùy chọn: team dùng phiên đăng nhập thì token tự bị gỡ khi phiên bị
-- thu hồi (đăng xuất, mất máy); team không dùng vẫn đăng ký được.
-- ma_ung_dung bắt buộc: token chỉ gửi được từ đúng dự án push của app đã đăng ký.
CREATE TABLE public.thietbinhanthongbao (
    ma_thiet_bi         BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_tai_khoan        BIGINT NOT NULL,
    ma_phien_dang_nhap  BIGINT,
    ma_ung_dung         VARCHAR(50) NOT NULL,
    nha_cung_cap        VARCHAR(10) NOT NULL,
    nen_tang            VARCHAR(10),
    token               TEXT NOT NULL,
    du_lieu_bo_sung     JSONB,
    thoi_diem_tao       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat  TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_vo_hieu   TIMESTAMPTZ,
    ly_do_vo_hieu       TEXT,

    CONSTRAINT pk_thiet_bi_nhan_thong_bao PRIMARY KEY (ma_thiet_bi),
    CONSTRAINT fk_tbntb_tai_khoan FOREIGN KEY (ma_tai_khoan)
        REFERENCES public.taikhoan (ma_tai_khoan) ON DELETE RESTRICT,
    CONSTRAINT ck_tbntb_ung_dung CHECK (ma_ung_dung ~ '^[A-Z0-9_]+$'),
    CONSTRAINT ck_tbntb_nha_cung_cap CHECK (nha_cung_cap IN ('FCM', 'APNS', 'WEB_PUSH')),
    CONSTRAINT ck_tbntb_nen_tang CHECK (nen_tang IN ('ANDROID', 'IOS', 'WEB')),
    CONSTRAINT ck_tbntb_token CHECK (btrim(token) <> '' AND length(token) <= 1024),
    CONSTRAINT ck_tbntb_du_lieu CHECK (jsonb_typeof(du_lieu_bo_sung) = 'object'),
    CONSTRAINT ck_tbntb_cap_nhat CHECK (thoi_diem_cap_nhat >= thoi_diem_tao),
    CONSTRAINT ck_tbntb_ly_do CHECK (ly_do_vo_hieu IN (
        'DANG_XUAT', 'THU_HOI_PHIEN', 'KHOA_TAI_KHOAN',
        'TOKEN_HET_HIEU_LUC', 'CHUYEN_TAI_KHOAN', 'NGUOI_DUNG_TAT'
    )),
    CONSTRAINT ck_tbntb_vo_hieu CHECK (
        (thoi_diem_vo_hieu IS NULL AND ly_do_vo_hieu IS NULL)
        OR (thoi_diem_vo_hieu IS NOT NULL AND ly_do_vo_hieu IS NOT NULL
            AND thoi_diem_vo_hieu >= thoi_diem_tao)
    )
);

CREATE TABLE public.vaitroquyenhan (
    ma_vai_tro   BIGINT,
    ma_quyen_han BIGINT,
    thoi_diem_gan TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ma_nguoi_gan BIGINT,

    CONSTRAINT pk_vai_tro_quyen_han PRIMARY KEY (ma_vai_tro, ma_quyen_han),
    CONSTRAINT fk_vtqh_vai_tro FOREIGN KEY (ma_vai_tro)
        REFERENCES public.vaitro (ma_vai_tro) ON DELETE CASCADE,
    CONSTRAINT fk_vtqh_quyen_han FOREIGN KEY (ma_quyen_han)
        REFERENCES public.quyenhan (ma_quyen_han) ON DELETE CASCADE,
    CONSTRAINT fk_vtqh_nguoi_gan FOREIGN KEY (ma_nguoi_gan)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT
);


-- SOURCE: 20_create_ho_so_phien_kham_lam_sang.sql

-- DDL tạo mới. Thứ tự chạy xem README.md; chạy 93 sau tất cả module.


CREATE TABLE public.hosobenhan (
    ma_ho_so                         BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_benh_nhan                     BIGINT NOT NULL,
    loai_benh_an                     TEXT NOT NULL,

    -- Cột kỹ thuật để kiểm tra subtype bắt buộc
    ma_subtype_cap BIGINT GENERATED ALWAYS AS (
        CASE WHEN loai_benh_an = 'CAP' THEN ma_ho_so END
    ) STORED,
    ma_subtype_man BIGINT GENERATED ALWAYS AS (
        CASE WHEN loai_benh_an = 'MAN' THEN ma_ho_so END
    ) STORED,

    thoi_diem_kham_lan_dau           TIMESTAMPTZ,
    ngay_bat_dau_dieu_tri_ngoai_tru  DATE,
    ngay_ket_thuc_dieu_tri_ngoai_tru DATE,
    chan_doan_tuyen_truoc            TEXT,
    chan_doan_ban_dau_phong_kham     TEXT,
    ket_qua_dieu_tri_bao_hiem       TEXT,
    thoi_gian_khoi_phat_tuan        NUMERIC(12,2),
    trang_thai                       TEXT NOT NULL DEFAULT 'draft',
    tien_su_gia_dinh                TEXT,
    tien_su_gia_dinh_ghi_ro         TEXT,
    da_dieu_tri_truoc_kham          BOOLEAN,

    CONSTRAINT pk_hosobenhan PRIMARY KEY (ma_ho_so),
    CONSTRAINT uq_hosobenhan_ma_loai UNIQUE (ma_ho_so, loai_benh_an),
    CONSTRAINT fk_hosobenhan_benhnhan FOREIGN KEY (ma_benh_nhan)
        REFERENCES public.benhnhan (ma_benh_nhan) ON DELETE RESTRICT,
    CONSTRAINT ck_hosobenhan_loai CHECK (loai_benh_an IN ('CAP', 'MAN')),
    CONSTRAINT ck_hosobenhan_thoi_gian CHECK (
        thoi_gian_khoi_phat_tuan >= 0
        AND thoi_gian_khoi_phat_tuan < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_hosobenhan_ngay_dieu_tri CHECK (
        ngay_ket_thuc_dieu_tri_ngoai_tru >= ngay_bat_dau_dieu_tri_ngoai_tru
    ),
    CONSTRAINT ck_hosobenhan_trang_thai CHECK (
        trang_thai IN ('draft', 'pending', 'in_progress', 'completed', 'cancelled')
    ),
    CONSTRAINT ck_hosobenhan_tien_su_gia_dinh CHECK (
        tien_su_gia_dinh IN ('Co', 'Khong', 'Khong ro')
    ),
    CONSTRAINT ck_hosobenhan_ket_qua CHECK (
        ket_qua_dieu_tri_bao_hiem IN (
            'Khoi benh', 'Do', 'Khong do', 'Nang hon', 'Chet', 'Bien chung'
        )
    )
);

CREATE TABLE public.benhanmaydaycap (
    ma_ho_so BIGINT,

    loai_benh_an TEXT GENERATED ALWAYS AS ('CAP'::TEXT) STORED,

    nhap_vien                        BOOLEAN,
    cd_soc_phan_ve                   BOOLEAN,
    cd_phan_ve                       BOOLEAN,
    cd_may_day_cap_nang              BOOLEAN,
    cd_may_day_cap_thong_thuong      BOOLEAN,

    tien_su_benh_nen_da              TEXT,
    tien_su_benh_nen_ho_hap          TEXT,
    tien_su_benh_nen_tuan_hoan       TEXT,
    tien_su_benh_tim_mach_ghi_ro     TEXT,
    tien_su_benh_tieu_hoa_man_tinh_ghi_ro TEXT,
    tien_su_benh_nen_tieu_hoa        TEXT,

    nhom_yeu_to_nghi_ngo             TEXT,
    co_nghi_ngo_dot_nay              BOOLEAN,
    ten_yeu_to_nghi_ngo              TEXT,
    loai_tien_su                     TEXT,
    da_tung_phan_ung_truoc_day       BOOLEAN,

    thoi_gian_tiep_xuc_den_khoi_phat INTERVAL,
    thoi_gian_keo_dai_tb             INTERVAL,
    dot_gan_nhat_cach                INTERVAL,

    tien_su_phan_ve_ghi_ro           TEXT,
    tien_su_di_ung_ghi_ro            TEXT,

    da_dieu_tri_benh_dot_nay         BOOLEAN,
    tuoi_lan_dau_bi_benh             INTEGER,
    so_lan_may_day_cap_truoc         INTEGER,

    thoi_diem_cap_nhat               TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    benh_phu                         TEXT,

    CONSTRAINT pk_benhanmaydaycap PRIMARY KEY (ma_ho_so),
    CONSTRAINT fk_benhanmaydaycap_hoso FOREIGN KEY (ma_ho_so, loai_benh_an)
        REFERENCES public.hosobenhan (ma_ho_so, loai_benh_an)
        DEFERRABLE INITIALLY DEFERRED,
    CONSTRAINT ck_benhanmaydaycap_tuoi CHECK (tuoi_lan_dau_bi_benh >= 0),
    CONSTRAINT ck_benhanmaydaycap_so_lan CHECK (so_lan_may_day_cap_truoc >= 0),
    CONSTRAINT ck_benhanmaydaycap_tiep_xuc CHECK (
        thoi_gian_tiep_xuc_den_khoi_phat >= INTERVAL '0 seconds'
    ),
    CONSTRAINT ck_benhanmaydaycap_keo_dai CHECK (
        thoi_gian_keo_dai_tb >= INTERVAL '0 seconds'
    ),
    CONSTRAINT ck_benhanmaydaycap_dot_gan_nhat CHECK (
        dot_gan_nhat_cach >= INTERVAL '0 seconds'
    )
);

CREATE TABLE public.benhanmaydayman (
    ma_ho_so BIGINT,

    loai_benh_an TEXT GENERATED ALWAYS AS ('MAN'::TEXT) STORED,

    chan_doan_chinh    TEXT,
    phan_nhom_csu     TEXT,

    chung_da_ve_noi                BOOLEAN,
    may_day_cholinergic            BOOLEAN,
    may_day_do_lanh                BOOLEAN,
    may_day_adrenergic             BOOLEAN,
    may_day_do_nuoc                BOOLEAN,
    may_day_do_anh_sang            BOOLEAN,
    may_day_cam_ung_khac           BOOLEAN,
    may_day_cam_ung_khac_ghi_ro    TEXT,

    bieu_hien_qua_trinh_benh       TEXT,

    CONSTRAINT pk_benhanmaydayman PRIMARY KEY (ma_ho_so),
    CONSTRAINT fk_benhanmaydayman_hoso FOREIGN KEY (ma_ho_so, loai_benh_an)
        REFERENCES public.hosobenhan (ma_ho_so, loai_benh_an)
        DEFERRABLE INITIALLY DEFERRED,
    CONSTRAINT ck_benhanmaydayman_chan_doan CHECK (
        chan_doan_chinh IN ('CSU', 'CIndU', 'CSU + CIndU', 'Phu mach don thuan')
    ),
    CONSTRAINT ck_benhanmaydayman_csu CHECK (
        phan_nhom_csu IN (
            'CSU Type I', 'CSU Type IIb',
            'Chong lap Type I + Type IIb', 'Khong xac dinh'
        )
    ),
    CONSTRAINT ck_benhanmaydayman_bieu_hien CHECK (
        bieu_hien_qua_trinh_benh IN (
            'Chi san phu', 'Chi phu mach', 'San phu + phu mach'
        )
    )
);

CREATE TABLE public.phienkham (
    ma_phien_kham   BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_ho_so        BIGINT NOT NULL,
    ma_bac_si       BIGINT NOT NULL,
    ma_phong_kham   BIGINT,
    loai_benh_an    TEXT NOT NULL,

    ma_subtype_cap BIGINT GENERATED ALWAYS AS (
        CASE WHEN loai_benh_an = 'CAP' THEN ma_phien_kham END
    ) STORED,
    ma_subtype_man BIGINT GENERATED ALWAYS AS (
        CASE WHEN loai_benh_an = 'MAN' THEN ma_phien_kham END
    ) STORED,

    ngay_kham          DATE NOT NULL,
    lan_kham_thu       INTEGER NOT NULL,
    loai_phien_kham    TEXT,
    luu_huyet_thanh    BOOLEAN,
    sot                BOOLEAN,
    sot_nhiet_do_c     NUMERIC(4,1),
    ngay_hen_tai_kham  DATE,
    tom_tat_buoi_kham  TEXT,
    huong_xu_tri_lan_sau TEXT,
    dan_do             TEXT,

    CONSTRAINT pk_phienkham PRIMARY KEY (ma_phien_kham),
    CONSTRAINT uq_phienkham_ma_loai UNIQUE (ma_phien_kham, loai_benh_an),
    CONSTRAINT uq_phienkham_lan_kham UNIQUE (ma_ho_so, lan_kham_thu),
    CONSTRAINT fk_phienkham_hoso FOREIGN KEY (ma_ho_so, loai_benh_an)
        REFERENCES public.hosobenhan (ma_ho_so, loai_benh_an),
    CONSTRAINT fk_phienkham_bacsi FOREIGN KEY (ma_bac_si)
        REFERENCES public.nhanvien (ma_nhan_vien) ON DELETE RESTRICT,
    CONSTRAINT ck_phienkham_loai CHECK (loai_benh_an IN ('CAP', 'MAN')),
    CONSTRAINT ck_phienkham_lan_kham CHECK (lan_kham_thu > 0),
    CONSTRAINT ck_phienkham_nhiet_do CHECK (
        sot_nhiet_do_c > 0 AND sot_nhiet_do_c < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_phienkham_ngay_hen CHECK (ngay_hen_tai_kham >= ngay_kham)
);

CREATE TABLE public.tiensubanthan (
    ma_tien_su_ban_than BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_ho_so            BIGINT NOT NULL,

    tien_su_co_dia               VARCHAR(10),
    co_dia_viem_da_co_dia         BOOLEAN,
    co_dia_hen                    BOOLEAN,
    co_dia_viem_mui_di_ung        BOOLEAN,
    co_dia_khac                   BOOLEAN,
    co_dia_khac_ghi_ro            TEXT,
    tien_su_tuyen_giap            BOOLEAN,
    tien_su_tuyen_giap_ghi_ro    TEXT,
    tien_su_tu_mien              BOOLEAN,
    tien_su_tu_mien_ghi_ro       TEXT,
    tien_su_di_ung               VARCHAR(10),
    di_ung_thuoc                 BOOLEAN,
    di_ung_thuoc_ghi_ro          TEXT,
    di_ung_thuc_an               BOOLEAN,
    di_ung_thuc_an_ghi_ro        TEXT,
    di_ung_di_nguyen_khac        BOOLEAN,
    di_ung_di_nguyen_khac_ghi_ro TEXT,
    tien_su_phan_ve              BOOLEAN,
    tien_su_phan_ve_ghi_ro       TEXT,
    tien_su_viem_nhiem_man       BOOLEAN,
    tien_su_viem_nhiem_man_ghi_ro TEXT,
    tien_su_benh_khac            BOOLEAN,
    tien_su_benh_khac_ghi_ro     TEXT,

    CONSTRAINT pk_tiensubanthan PRIMARY KEY (ma_tien_su_ban_than),
    CONSTRAINT uq_tiensubanthan_hoso UNIQUE (ma_ho_so),
    CONSTRAINT fk_tiensubanthan_hoso FOREIGN KEY (ma_ho_so)
        REFERENCES public.hosobenhan (ma_ho_so) ON DELETE RESTRICT,
    CONSTRAINT ck_tsbt_tien_su_co_dia CHECK (
        tien_su_co_dia IS NULL OR tien_su_co_dia IN ('CO', 'KHONG', 'KHONG_RO')
    ),
    CONSTRAINT ck_tsbt_tuyen_giap_ghi_ro CHECK (btrim(tien_su_tuyen_giap_ghi_ro) <> ''),
    CONSTRAINT ck_tsbt_tu_mien_ghi_ro CHECK (btrim(tien_su_tu_mien_ghi_ro) <> ''),
    CONSTRAINT ck_tsbt_tien_su_di_ung CHECK (
        tien_su_di_ung IS NULL OR tien_su_di_ung IN ('CO', 'KHONG', 'KHONG_RO')
    ),
    CONSTRAINT ck_tsbt_phan_ve_ghi_ro CHECK (btrim(tien_su_phan_ve_ghi_ro) <> ''),
    CONSTRAINT ck_tsbt_viem_nhiem_man_ghi_ro CHECK (btrim(tien_su_viem_nhiem_man_ghi_ro) <> ''),
    CONSTRAINT ck_tsbt_benh_khac_ghi_ro CHECK (btrim(tien_su_benh_khac_ghi_ro) <> '')
);

CREATE TABLE public.hoancanhkhoiphatdiung (
    ma_hoan_canh_khoi_phat BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_ho_so               BIGINT NOT NULL,

    thuc_an_nghi_ngo       TEXT,
    thuc_an_thoi_gian      NUMERIC,
    thuc_an_tung_bi        BOOLEAN,
    thuc_an_loai_tien_su   VARCHAR,
    thuc_an_tien_su_ghi_ro TEXT,

    thuoc_nghi_ngo         TEXT,
    thuoc_thoi_gian        NUMERIC,
    thuoc_tung_bi          BOOLEAN,
    thuoc_loai_tien_su     VARCHAR,
    thuoc_tien_su_ghi_ro   TEXT,

    con_trung_nghi_ngo         TEXT,
    con_trung_thoi_gian        NUMERIC,
    con_trung_tung_bi          BOOLEAN,
    con_trung_loai_tien_su     VARCHAR,
    con_trung_tien_su_ghi_ro   TEXT,

    khac_nghi_ngo          TEXT,
    khac_thoi_gian         NUMERIC,
    khac_tung_bi           BOOLEAN,
    khac_loai_tien_su      VARCHAR,
    khac_tien_su_ghi_ro    TEXT,

    CONSTRAINT pk_hoancanhkhoiphatdiung PRIMARY KEY (ma_hoan_canh_khoi_phat),
    CONSTRAINT uq_hoancanhkhoiphatdiung_hoso UNIQUE (ma_ho_so),
    CONSTRAINT fk_hoancanhkhoiphatdiung_hoso FOREIGN KEY (ma_ho_so)
        REFERENCES public.hosobenhan (ma_ho_so) ON DELETE RESTRICT,
    CONSTRAINT ck_hoan_canh_thuc_an_thoi_gian CHECK (
        thuc_an_thoi_gian >= 0 AND thuc_an_thoi_gian < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_hoan_canh_thuoc_thoi_gian CHECK (
        thuoc_thoi_gian >= 0 AND thuoc_thoi_gian < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_hoan_canh_con_trung_thoi_gian CHECK (
        con_trung_thoi_gian >= 0 AND con_trung_thoi_gian < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_hoan_canh_khac_thoi_gian CHECK (
        khac_thoi_gian >= 0 AND khac_thoi_gian < 'Infinity'::NUMERIC
    )
);

CREATE TABLE public.phienkhamcap (
    ma_phien_kham BIGINT,

    loai_benh_an TEXT GENERATED ALWAYS AS ('CAP'::TEXT) STORED,

    trieu_chung_da                  TEXT,
    trieu_chung_ho_hap              TEXT,
    so_voi_thuong_ngay_ho_hap       TEXT,
    trieu_chung_tuan_hoan           TEXT,
    so_voi_thuong_ngay_tuan_hoan    TEXT,
    trieu_chung_tieu_hoa            TEXT,
    so_voi_thuong_ngay_tieu_hoa     TEXT,
    co_san_phu                      BOOLEAN,
    co_anh_san_phu                  BOOLEAN,
    so_lan_non                      INTEGER,

    CONSTRAINT pk_phienkhamcap PRIMARY KEY (ma_phien_kham),
    CONSTRAINT fk_phienkhamcap_phienkham FOREIGN KEY (ma_phien_kham, loai_benh_an)
        REFERENCES public.phienkham (ma_phien_kham, loai_benh_an)
        DEFERRABLE INITIALLY DEFERRED,
    CONSTRAINT ck_phienkhamcap_so_lan_non CHECK (so_lan_non >= 0)
);

CREATE TYPE public.thoi_gian_ton_tai_phu_mach_co_dung_thuoc_enum AS ENUM (
    '<1 h',
    '1-16 hrs',
    '6-12',
    '12-24',
    '24-48',
    '48-72',
    '>72',
    'khong xuat hien'
);

CREATE TYPE public.thoi_gian_ton_tai_phu_mach_khong_dung_thuoc_enum AS ENUM (
    '<1 h',
    '1-16 hrs',
    '6-12',
    '12-24',
    '24-48',
    '48-72',
    '>72',
    'khong ro'
);

CREATE TABLE public.phienkhamman (
    ma_phien_kham BIGINT,

    loai_benh_an TEXT GENERATED ALWAYS AS ('MAN'::TEXT) STORED,

    hien_tai_co_san_phu              BOOLEAN,
    uu_the_ngau_nhien                BOOLEAN,
    vi_tri_san_phu                   TEXT,
    yeu_to_lam_nang_sa_phu           TEXT,
    hoan_canh_xuat_hien_san_phu      TEXT,

    trong_dot_co_phu_mach            BOOLEAN,
    hien_tai_co_phu_mach             BOOLEAN,
    so_lan_phu_mach_dot_nay          INTEGER,
    hoan_canh_xuat_hien_phu_mach     TEXT,
    so_lan_phu_mach_nang_phai_nhap_vien INTEGER,

    thoi_gian_ton_tai_phu_mach_co_dung_thuoc     public.thoi_gian_ton_tai_phu_mach_co_dung_thuoc_enum,
    thoi_gian_ton_tai_phu_mach_khong_dung_thuoc   public.thoi_gian_ton_tai_phu_mach_khong_dung_thuoc_enum,

    diem_aas7                        SMALLINT,
    ben_phu_mach                     TEXT,

    thoi_gian_ngau_nhien_tuan        NUMERIC(12,2),
    uu_the_kich_thich                BOOLEAN,
    thoi_gian_kich_thich_tuan        NUMERIC(12,2),
    uu_the_tuong_duong               BOOLEAN,
    uu_the_khong_ro                  BOOLEAN,

    thu_tu_xuat_hien_so_voi_san_phu  TEXT,
    phu_mach_1_tuan_gan_day          BOOLEAN,
    chan_doan_tai_kham                TEXT,
    khoang_cach_xuat_hien            TEXT,

    phu_mi_mat      BOOLEAN,
    phu_luoi        BOOLEAN,
    phu_moi         BOOLEAN,
    phu_vung_mat_khac BOOLEAN,
    phu_thanh_quan   BOOLEAN,
    phu_ban_chan     BOOLEAN,
    phu_sinh_duc    BOOLEAN,
    phu_vi_tri_khac BOOLEAN,
    phu_vi_tri_khac_ghi_ro TEXT,
    phu_ban_tay     BOOLEAN,
    bat_thuong_co_quan_khac         BOOLEAN,
    bat_thuong_co_quan_khac_ghi_ro  TEXT,

    CONSTRAINT pk_phienkhamman PRIMARY KEY (ma_phien_kham),
    CONSTRAINT fk_phienkhamman_phienkham FOREIGN KEY (ma_phien_kham, loai_benh_an)
        REFERENCES public.phienkham (ma_phien_kham, loai_benh_an)
        DEFERRABLE INITIALLY DEFERRED,
    CONSTRAINT ck_phienkhamman_so_lan_phu CHECK (so_lan_phu_mach_dot_nay >= 0),
    CONSTRAINT ck_phienkhamman_so_lan_nhap_vien CHECK (so_lan_phu_mach_nang_phai_nhap_vien >= 0),
    CONSTRAINT ck_phienkhamman_aas7 CHECK (diem_aas7 BETWEEN 0 AND 105),
    CONSTRAINT ck_phienkhamman_tuan_ngau_nhien CHECK (
        thoi_gian_ngau_nhien_tuan >= 0
        AND thoi_gian_ngau_nhien_tuan < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_phienkhamman_tuan_kich_thich CHECK (
        thoi_gian_kich_thich_tuan >= 0
        AND thoi_gian_kich_thich_tuan < 'Infinity'::NUMERIC
    )
);

CREATE TABLE public.benhsucacdotbenhtruoc (
    ma_tien_su                BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_ho_so                  BIGINT NOT NULL,

    tung_co_dot_tuong_tu      BOOLEAN,
    tuoi_khoi_phat            SMALLINT,
    so_dot_truoc              INTEGER,
    kieu_dien_bien            VARCHAR,
    bieu_hien_san_phu         BOOLEAN,
    bieu_hien_phu_mach        BOOLEAN,
    bieu_hien_khac_ghi_ro     TEXT,

    da_tung_nhap_vien         VARCHAR(10),
    so_lan_nhap_vien          INTEGER,
    thoi_gian_tu_dot_gan_nhat NUMERIC,
    dien_bien_cac_dot_truoc   TEXT,

    CONSTRAINT pk_benhsucacdotbenhtruoc PRIMARY KEY (ma_tien_su),
    CONSTRAINT uq_benhsucacdotbenhtruoc_hoso UNIQUE (ma_ho_so),
    CONSTRAINT fk_benhsucacdotbenhtruoc_benh_an_man FOREIGN KEY (ma_ho_so)
        REFERENCES public.benhanmaydayman (ma_ho_so) ON DELETE RESTRICT,
    CONSTRAINT ck_benh_su_tuoi CHECK (tuoi_khoi_phat >= 0),
    CONSTRAINT ck_benh_su_so_dot CHECK (so_dot_truoc >= 0),
    CONSTRAINT ck_benh_su_so_lan_nhap_vien CHECK (so_lan_nhap_vien >= 0),
    CONSTRAINT ck_benh_su_da_tung_nhap_vien CHECK (
        da_tung_nhap_vien IN ('Có', 'Không', 'Không rõ')
    ),
    CONSTRAINT ck_benh_su_nhap_vien_so_lan_nhat_quan CHECK (
        (da_tung_nhap_vien = 'Có' AND (so_lan_nhap_vien IS NULL OR so_lan_nhap_vien > 0))
        OR (da_tung_nhap_vien = 'Không' AND so_lan_nhap_vien = 0)
        OR (da_tung_nhap_vien = 'Không rõ' AND so_lan_nhap_vien IS NULL)
        OR (da_tung_nhap_vien IS NULL AND so_lan_nhap_vien IS NULL)
    ),
    CONSTRAINT ck_benh_su_thoi_gian CHECK (
        thoi_gian_tu_dot_gan_nhat >= 0
        AND thoi_gian_tu_dot_gan_nhat < 'Infinity'::NUMERIC
    )
);

CREATE TABLE public.chitietthuocdieutritruocdo (
    ma_thuoc_dieu_tri_truoc_do BIGINT GENERATED ALWAYS AS IDENTITY,
    ten_thuoc                 VARCHAR(255) NOT NULL,
    lieu_dung                 VARCHAR(100),
    thoi_gian_dung            VARCHAR(100),
    tuan_thu                  TEXT,
    dap_ung                   TEXT,
    thoi_diem_tao             TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_chitietthuocdieutritruocdo PRIMARY KEY (ma_thuoc_dieu_tri_truoc_do),
    CONSTRAINT ck_chitietthuocdieutritruocdo_ten_thuoc CHECK (btrim(ten_thuoc) <> '')
);

CREATE TABLE public.tinhtrangnhiemtrung (
    ma_tinh_trang_nhiem_trung BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_ho_so                  BIGINT NOT NULL,

    ho_hap_ho          BOOLEAN,
    ho_hap_dau_hong    BOOLEAN,
    ho_hap_hat_hoi     BOOLEAN,
    ho_hap_so_mui      BOOLEAN,
    ho_hap_thoi_gian   NUMERIC,
    ho_hap_khoang_cach NUMERIC,

    tiet_nieu_tieu_rat    BOOLEAN,
    tiet_nieu_tieu_buot   BOOLEAN,
    tiet_nieu_thoi_gian   NUMERIC,
    tiet_nieu_khoang_cach NUMERIC,

    da_mun          BOOLEAN,
    da_nhot         BOOLEAN,
    da_thoi_gian    NUMERIC,
    da_khoang_cach  NUMERIC,

    khac_ghi_ro       TEXT,
    khac_thoi_gian    NUMERIC,
    khac_khoang_cach  NUMERIC,

    CONSTRAINT pk_tinhtrangnhiemtrung PRIMARY KEY (ma_tinh_trang_nhiem_trung),
    CONSTRAINT uq_tinhtrangnhiemtrung_hoso UNIQUE (ma_ho_so),
    CONSTRAINT fk_tinhtrangnhiemtrung_benh_an_cap FOREIGN KEY (ma_ho_so)
        REFERENCES public.benhanmaydaycap (ma_ho_so) ON DELETE RESTRICT,
    CONSTRAINT ck_nhiem_trung_ho_hap_thoi_gian CHECK (
        ho_hap_thoi_gian >= 0 AND ho_hap_thoi_gian < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_nhiem_trung_ho_hap_khoang_cach CHECK (
        ho_hap_khoang_cach >= 0 AND ho_hap_khoang_cach < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_nhiem_trung_tiet_nieu_thoi_gian CHECK (
        tiet_nieu_thoi_gian >= 0 AND tiet_nieu_thoi_gian < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_nhiem_trung_tiet_nieu_khoang_cach CHECK (
        tiet_nieu_khoang_cach >= 0 AND tiet_nieu_khoang_cach < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_nhiem_trung_da_thoi_gian CHECK (
        da_thoi_gian >= 0 AND da_thoi_gian < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_nhiem_trung_da_khoang_cach CHECK (
        da_khoang_cach >= 0 AND da_khoang_cach < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_nhiem_trung_khac_thoi_gian CHECK (
        khac_thoi_gian >= 0 AND khac_thoi_gian < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_nhiem_trung_khac_khoang_cach CHECK (
        khac_khoang_cach >= 0 AND khac_khoang_cach < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_nhiem_trung_khac_ghi_ro CHECK (btrim(khac_ghi_ro) <> '')
);

CREATE TABLE public.dauhieusinhton (
    ma_dau_hieu_sinh_ton BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_kham        BIGINT NOT NULL,
    ma_bac_si            BIGINT,

    thoi_diem            TIMESTAMPTZ,
    tri_giac             VARCHAR,

    nhiet_do             NUMERIC,
    spo2                 NUMERIC,
    mach                 NUMERIC,
    huyet_ap_tam_thu     NUMERIC,
    huyet_ap_tam_truong  NUMERIC,
    nhip_tho             NUMERIC,

    thoi_diem_tao        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat   TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_dauhieusinhton PRIMARY KEY (ma_dau_hieu_sinh_ton),
    CONSTRAINT fk_dauhieusinhton_phienkham FOREIGN KEY (ma_phien_kham)
        REFERENCES public.phienkham (ma_phien_kham) ON DELETE RESTRICT,
    CONSTRAINT fk_dauhieusinhton_bacsi FOREIGN KEY (ma_bac_si)
        REFERENCES public.nhanvien (ma_nhan_vien) ON DELETE RESTRICT,
    CONSTRAINT ck_dhst_nhiet_do CHECK (
        nhiet_do > '-Infinity'::NUMERIC AND nhiet_do < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_dhst_spo2 CHECK (spo2 BETWEEN 0 AND 100),
    CONSTRAINT ck_dhst_mach CHECK (mach >= 0 AND mach < 'Infinity'::NUMERIC),
    CONSTRAINT ck_dhst_huyet_ap_tam_thu CHECK (
        huyet_ap_tam_thu >= 0 AND huyet_ap_tam_thu < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_dhst_huyet_ap_tam_truong CHECK (
        huyet_ap_tam_truong >= 0 AND huyet_ap_tam_truong < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_dhst_nhip_tho CHECK (
        nhip_tho >= 0 AND nhip_tho < 'Infinity'::NUMERIC
    )
);

CREATE TABLE public.chitiettonthuongcaptinh (
    ma_chi_tiet_ton_thuong_cap_tinh BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_kham                   BIGINT NOT NULL,

    dang_ton_thuong         VARCHAR,
    dang_ton_thuong_khac    TEXT,
    kich_thuoc_max_mm       NUMERIC,
    kich_thuoc_min_mm       NUMERIC,
    kich_thuoc_dong_deu_mm  NUMERIC,
    loai_kich_thuoc         VARCHAR,
    thoi_gian_ton_tai_tb    NUMERIC,
    dien_bien               TEXT,
    so_luong_san_phu        INTEGER,
    phu_mach_ben            BOOLEAN,
    vi_tri                  TEXT,
    vi_tri_dac_biet_ghi_ro  TEXT,

    CONSTRAINT pk_chitiettonthuongcaptinh PRIMARY KEY (ma_chi_tiet_ton_thuong_cap_tinh),
    CONSTRAINT fk_chitiettonthuongcaptinh_phien_cap FOREIGN KEY (ma_phien_kham)
        REFERENCES public.phienkhamcap (ma_phien_kham) ON DELETE RESTRICT,
    CONSTRAINT ck_ton_thuong_cap_kich_thuoc_max CHECK (
        kich_thuoc_max_mm >= 0 AND kich_thuoc_max_mm < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_ton_thuong_cap_kich_thuoc_min CHECK (
        kich_thuoc_min_mm >= 0 AND kich_thuoc_min_mm < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_ton_thuong_cap_kich_thuoc_dong_deu CHECK (
        kich_thuoc_dong_deu_mm >= 0 AND kich_thuoc_dong_deu_mm < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_ton_thuong_cap_min_max CHECK (
        kich_thuoc_max_mm >= kich_thuoc_min_mm
    ),
    CONSTRAINT ck_ton_thuong_cap_thoi_gian CHECK (
        thoi_gian_ton_tai_tb >= 0 AND thoi_gian_ton_tai_tb < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_ton_thuong_cap_so_luong CHECK (so_luong_san_phu >= 0)
);

CREATE TABLE public.chitiettonthuongsanphu (
    ma_chi_tiet_ton_thuong BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_kham          BIGINT NOT NULL,

    dang_ton_thuong        VARCHAR,
    kich_thuoc             NUMERIC,
    thoi_gian_ton_tai      NUMERIC,
    thoi_diem              TIMESTAMPTZ,
    tinh_trang_dung_thuoc  VARCHAR,  -- Đã sửa typo: ting_trang -> tinh_trang
    ma_dac_diem_san_phu    BIGINT,
    so_luong               INTEGER,
    vi_tri                 TEXT,

    CONSTRAINT pk_chitiettonthuongsanphu PRIMARY KEY (ma_chi_tiet_ton_thuong),
    CONSTRAINT fk_chitiettonthuongsanphu_phien_man FOREIGN KEY (ma_phien_kham)
        REFERENCES public.phienkhamman (ma_phien_kham) ON DELETE RESTRICT,
    CONSTRAINT ck_san_phu_kich_thuoc CHECK (
        kich_thuoc >= 0 AND kich_thuoc < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_san_phu_thoi_gian CHECK (
        thoi_gian_ton_tai >= 0 AND thoi_gian_ton_tai < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_san_phu_so_luong CHECK (so_luong >= 0)
);


-- SOURCE: 30_create_can_lam_sang_nghiem_phap.sql

-- DDL tạo mới. Thứ tự chạy xem README.md; chạy 93 sau tất cả module.


CREATE TABLE public.loainghiemphap (
    ma_nghiem_phap       BIGINT GENERATED ALWAYS AS IDENTITY,
    ten_nghiem_phap      VARCHAR(150) NOT NULL,
    phuong_phap_thuc_hien TEXT,
    thoi_gian_chuan      NUMERIC(10,2),
    thoi_diem_tao        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat   TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_loai_nghiem_phap PRIMARY KEY (ma_nghiem_phap),
    CONSTRAINT uq_loai_nghiem_phap_ten UNIQUE (ten_nghiem_phap),
    CONSTRAINT ck_loai_nghiem_phap_ten CHECK (btrim(ten_nghiem_phap) <> ''),
    CONSTRAINT ck_loai_nghiem_phap_thoi_gian_chuan CHECK (
        thoi_gian_chuan >= 0 AND thoi_gian_chuan < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_loai_nghiem_phap_thoi_gian CHECK (thoi_diem_cap_nhat >= thoi_diem_tao)
);

CREATE TABLE public.ketquacanlamsang (
    ma_ket_qua_can_lam_sang    BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_kham              BIGINT NOT NULL,
    loai_ket_qua_can_lam_sang  VARCHAR(3) NOT NULL,
    wbc                        NUMERIC(12,4),
    crp                        NUMERIC(12,4),
    ige_toan_phan              NUMERIC(12,4),
    can_lam_sang_khac_ghi_chu  TEXT,
    xet_nghiem_khac            TEXT,
    thoi_diem_thuc_hien        TIMESTAMPTZ,
    thoi_diem_cap_nhat         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_kqcls PRIMARY KEY (ma_ket_qua_can_lam_sang),
    CONSTRAINT uq_kqcls_ma_loai UNIQUE (ma_ket_qua_can_lam_sang, loai_ket_qua_can_lam_sang),
    CONSTRAINT fk_kqcls_phien_kham FOREIGN KEY (ma_phien_kham, loai_ket_qua_can_lam_sang)
        REFERENCES public.phienkham (ma_phien_kham, loai_benh_an) ON DELETE RESTRICT,
    CONSTRAINT ck_kqcls_loai CHECK (loai_ket_qua_can_lam_sang IN ('CAP', 'MAN')),
    CONSTRAINT ck_kqcls_wbc CHECK (wbc >= 0 AND wbc < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_crp CHECK (crp >= 0 AND crp < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_ige CHECK (ige_toan_phan >= 0 AND ige_toan_phan < 'Infinity'::NUMERIC)
);

CREATE TABLE public.ketquacanlamsangcap (
    ma_ket_qua_can_lam_sang BIGINT,
    loai_ket_qua_can_lam_sang VARCHAR(3) GENERATED ALWAYS AS ('CAP'::VARCHAR(3)) STORED,
    lym          NUMERIC(12,4),
    neu          NUMERIC(12,4),
    plt          NUMERIC(12,4),
    tryptase_cap NUMERIC(12,4),
    tryptase_nen NUMERIC(12,4),
    nlr          NUMERIC GENERATED ALWAYS AS (round(neu / nullif(lym, 0), 6)) STORED,
    plr          NUMERIC GENERATED ALWAYS AS (round(plt / nullif(lym, 0), 6)) STORED,

    CONSTRAINT pk_kqcls_cap PRIMARY KEY (ma_ket_qua_can_lam_sang),
    CONSTRAINT fk_kqcls_cap_cha FOREIGN KEY (ma_ket_qua_can_lam_sang, loai_ket_qua_can_lam_sang)
        REFERENCES public.ketquacanlamsang (ma_ket_qua_can_lam_sang, loai_ket_qua_can_lam_sang)
        ON DELETE CASCADE,
    CONSTRAINT ck_kqcls_cap_lym CHECK (lym >= 0 AND lym < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_cap_neu CHECK (neu >= 0 AND neu < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_cap_plt CHECK (plt >= 0 AND plt < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_cap_tryptase_cap CHECK (tryptase_cap >= 0 AND tryptase_cap < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_cap_tryptase_nen CHECK (tryptase_nen >= 0 AND tryptase_nen < 'Infinity'::NUMERIC)
);

CREATE TABLE public.ketquacanlamsangman (
    ma_ket_qua_can_lam_sang BIGINT,
    loai_ket_qua_can_lam_sang VARCHAR(3) GENERATED ALWAYS AS ('MAN'::VARCHAR(3)) STORED,
    test_huyet_thanh_tu_than  VARCHAR(12),
    ige_khang_tpo_ket_qua     VARCHAR(12),
    bat_ket_qua               VARCHAR(12),
    ige_khang_il24_ket_qua    VARCHAR(12),
    asst_duong_kinh_mm        NUMERIC(12,4),
    eo                        NUMERIC(12,4),
    ba_bach_cau               NUMERIC(12,4),
    anti_tpo                  NUMERIC(12,4),
    tsh                       NUMERIC(12,4),
    ft4                       NUMERIC(12,4),
    ft3                       NUMERIC(12,4),
    mau_lang_2h               NUMERIC(12,4),
    mau_lang_1h               NUMERIC(12,4),
    ana_hep2                  VARCHAR(12),
    sieu_am_tuyen_giap        TEXT,

    CONSTRAINT pk_kqcls_man PRIMARY KEY (ma_ket_qua_can_lam_sang),
    CONSTRAINT fk_kqcls_man_cha FOREIGN KEY (ma_ket_qua_can_lam_sang, loai_ket_qua_can_lam_sang)
        REFERENCES public.ketquacanlamsang (ma_ket_qua_can_lam_sang, loai_ket_qua_can_lam_sang)
        ON DELETE CASCADE,
    CONSTRAINT ck_kqcls_man_test_ht CHECK (test_huyet_thanh_tu_than IN ('Duong tinh', 'Am tinh', 'Chua lam')),
    CONSTRAINT ck_kqcls_man_ige_tpo CHECK (ige_khang_tpo_ket_qua IN ('Duong tinh', 'Am tinh', 'Chua lam')),
    CONSTRAINT ck_kqcls_man_bat CHECK (bat_ket_qua IN ('Duong tinh', 'Am tinh', 'Chua lam')),
    CONSTRAINT ck_kqcls_man_ige_il24 CHECK (ige_khang_il24_ket_qua IN ('Duong tinh', 'Am tinh', 'Chua lam')),
    CONSTRAINT ck_kqcls_man_asst CHECK (asst_duong_kinh_mm >= 0 AND asst_duong_kinh_mm < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_man_eo CHECK (eo >= 0 AND eo < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_man_ba CHECK (ba_bach_cau >= 0 AND ba_bach_cau < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_man_anti_tpo CHECK (anti_tpo >= 0 AND anti_tpo < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_man_tsh CHECK (tsh >= 0 AND tsh < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_man_ft4 CHECK (ft4 >= 0 AND ft4 < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_man_ft3 CHECK (ft3 >= 0 AND ft3 < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_man_ml_2h CHECK (mau_lang_2h >= 0 AND mau_lang_2h < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_man_ml_1h CHECK (mau_lang_1h >= 0 AND mau_lang_1h < 'Infinity'::NUMERIC),
    CONSTRAINT ck_kqcls_man_ana CHECK (ana_hep2 IN ('Duong tinh', 'Am tinh')),
    CONSTRAINT ck_kqcls_man_asst_logic CHECK (
        asst_duong_kinh_mm IS NULL OR test_huyet_thanh_tu_than IS NOT DISTINCT FROM 'Duong tinh'
    )
);

CREATE TABLE public.phiennghiemphapkichthich (
    ma_phien_nghiem_phap       BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_kham              BIGINT NOT NULL,
    ngung_khang_histamine      BOOLEAN,
    thoi_gian_ngung_histamine  NUMERIC(8,2),
    ngung_corticoid            BOOLEAN,
    thoi_gian_ngung_corticoid  NUMERIC(8,2),
    thoi_diem_cap_nhat         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_phien_nghiem_phap PRIMARY KEY (ma_phien_nghiem_phap),
    CONSTRAINT uq_phien_nghiem_phap_phien_kham UNIQUE (ma_phien_kham),
    CONSTRAINT fk_phien_np_phien_kham_man FOREIGN KEY (ma_phien_kham)
        REFERENCES public.phienkhamman (ma_phien_kham) ON DELETE RESTRICT,
    CONSTRAINT ck_phien_np_histamine_val CHECK (
        thoi_gian_ngung_histamine >= 0 AND thoi_gian_ngung_histamine < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_phien_np_corticoid_val CHECK (
        thoi_gian_ngung_corticoid >= 0 AND thoi_gian_ngung_corticoid < 'Infinity'::NUMERIC
    ),
    CONSTRAINT ck_phien_np_histamine CHECK (
        thoi_gian_ngung_histamine IS NULL OR ngung_khang_histamine IS TRUE
    ),
    CONSTRAINT ck_phien_np_corticoid CHECK (
        thoi_gian_ngung_corticoid IS NULL OR ngung_corticoid IS TRUE
    )
);

CREATE TABLE public.chitietketquanghiemphap (
    ma_chi_tiet_ket_qua_nghiem_phap BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_nghiem_phap            BIGINT NOT NULL,
    loai_nghiem_phap                BIGINT NOT NULL,
    ket_qua                        VARCHAR(12),
    nguong_gia_tri_so               NUMERIC(12,4),
    nguong_gia_tri_chu              TEXT,
    don_vi_do                       VARCHAR(30),
    diem_ngua_nrs                   SMALLINT,
    diem_bong_rat_nrs               SMALLINT,
    diem_dau_nrs                    SMALLINT,
    can_nguyen_khac_ten             TEXT,

    CONSTRAINT pk_chi_tiet_kqnp PRIMARY KEY (ma_chi_tiet_ket_qua_nghiem_phap),
    CONSTRAINT fk_chi_tiet_kqnp_phien FOREIGN KEY (ma_phien_nghiem_phap)
        REFERENCES public.phiennghiemphapkichthich (ma_phien_nghiem_phap) ON DELETE RESTRICT,
    CONSTRAINT fk_chi_tiet_kqnp_loai FOREIGN KEY (loai_nghiem_phap)
        REFERENCES public.loainghiemphap (ma_nghiem_phap) ON DELETE RESTRICT,
    CONSTRAINT ck_chi_tiet_kqnp_ket_qua CHECK (ket_qua IN ('Duong tinh', 'Am tinh')),
    CONSTRAINT ck_chi_tiet_kqnp_nguong CHECK (
        nguong_gia_tri_so IS NULL OR nguong_gia_tri_chu IS NULL
    ),
    CONSTRAINT ck_chi_tiet_kqnp_don_vi CHECK (
        (nguong_gia_tri_so IS NULL AND nguong_gia_tri_chu IS NULL)
        OR don_vi_do IS NOT NULL
    ),
    CONSTRAINT ck_chi_tiet_kqnp_nguong_khong_am CHECK (
        don_vi_do NOT IN ('phut', 'kg', 'nm', 'diem') OR nguong_gia_tri_so >= 0
    ),
    CONSTRAINT ck_chi_tiet_kqnp_nguong_chu CHECK (btrim(nguong_gia_tri_chu) <> ''),
    CONSTRAINT ck_chi_tiet_kqnp_don_vi_val CHECK (btrim(don_vi_do) <> ''),
    CONSTRAINT ck_chi_tiet_kqnp_can_nguyen CHECK (btrim(can_nguyen_khac_ten) <> ''),
    CONSTRAINT ck_chi_tiet_kqnp_ngua_nrs CHECK (diem_ngua_nrs BETWEEN 0 AND 10),
    CONSTRAINT ck_chi_tiet_kqnp_bong_nrs CHECK (diem_bong_rat_nrs BETWEEN 0 AND 10),
    CONSTRAINT ck_chi_tiet_kqnp_dau_nrs CHECK (diem_dau_nrs BETWEEN 0 AND 10),
    CONSTRAINT ck_chi_tiet_kqnp_nguong_so CHECK (nguong_gia_tri_so < 'Infinity'::NUMERIC)
);


-- Chỉ định cận lâm sàng (xét nghiệm, chẩn đoán hình ảnh) - lab01 trong đặc tả (lab_requests).
-- Chỉ THÊM bảng mới; không sửa ketquacanlamsang. Mỗi mục chỉ định trỏ tới phiếu kết quả
-- đã có, nên team không dùng chỉ định vẫn ghi kết quả như cũ. Hàm xử lý ở module 93.

-- Danh mục cận lâm sàng: mỗi team/bệnh viện tự thêm mục bằng dữ liệu.
-- cot_ket_qua: các cột kết quả tương ứng trong schema (dạng 'bang.cot'), để backend biết ghi
-- kết quả vào đâu; NULL nếu mục không có cột riêng (ghi ở can_lam_sang_khac_ghi_chu).
CREATE TABLE public.danhmuccanlamsang (
    ma_can_lam_sang  VARCHAR(30) NOT NULL,
    ten              VARCHAR(200) NOT NULL,
    nhom             VARCHAR(100),
    pham_vi          VARCHAR(6) NOT NULL DEFAULT 'CA_HAI',
    cot_ket_qua      TEXT[],
    dang_su_dung     BOOLEAN NOT NULL DEFAULT TRUE,
    mo_ta            TEXT,

    CONSTRAINT pk_danh_muc_can_lam_sang PRIMARY KEY (ma_can_lam_sang),
    CONSTRAINT ck_dmcls_ma CHECK (ma_can_lam_sang ~ '^[A-Z0-9_]+$'),
    CONSTRAINT ck_dmcls_ten CHECK (btrim(ten) <> ''),
    CONSTRAINT ck_dmcls_nhom CHECK (btrim(nhom) <> ''),
    CONSTRAINT ck_dmcls_pham_vi CHECK (pham_vi IN ('CAP', 'MAN', 'CA_HAI'))
);

-- Một phiếu chỉ định trong một phiên khám. Trạng thái do hệ thống tự tính từ các mục:
-- CHO_KET_QUA -> MOT_PHAN -> HOAN_THANH; HUY khi hủy cả phiếu (chưa có kết quả nào).
CREATE TABLE public.chidinhcanlamsang (
    ma_chi_dinh         BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_kham       BIGINT NOT NULL,
    ma_bac_si           BIGINT NOT NULL,
    muc_do_uu_tien      VARCHAR(10) NOT NULL DEFAULT 'THUONG',
    ly_do_chi_dinh      TEXT,
    ghi_chu             TEXT,
    trang_thai          VARCHAR(20) NOT NULL DEFAULT 'CHO_KET_QUA',
    thoi_diem_chi_dinh  TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat  TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_huy       TIMESTAMPTZ,
    ma_nguoi_huy        BIGINT,
    ly_do_huy           TEXT,

    CONSTRAINT pk_chi_dinh_cls PRIMARY KEY (ma_chi_dinh),
    CONSTRAINT fk_cdcls_phien_kham FOREIGN KEY (ma_phien_kham)
        REFERENCES public.phienkham (ma_phien_kham) ON DELETE RESTRICT,
    CONSTRAINT fk_cdcls_bac_si FOREIGN KEY (ma_bac_si)
        REFERENCES public.nhanvien (ma_nhan_vien) ON DELETE RESTRICT,
    CONSTRAINT fk_cdcls_nguoi_huy FOREIGN KEY (ma_nguoi_huy)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT,
    CONSTRAINT ck_cdcls_uu_tien CHECK (muc_do_uu_tien IN ('THUONG', 'KHAN')),
    CONSTRAINT ck_cdcls_trang_thai CHECK (trang_thai IN ('CHO_KET_QUA', 'MOT_PHAN', 'HOAN_THANH', 'HUY')),
    CONSTRAINT ck_cdcls_ly_do CHECK (btrim(ly_do_chi_dinh) <> ''),
    CONSTRAINT ck_cdcls_ghi_chu CHECK (btrim(ghi_chu) <> ''),
    CONSTRAINT ck_cdcls_thoi_gian CHECK (thoi_diem_cap_nhat >= thoi_diem_chi_dinh),
    CONSTRAINT ck_cdcls_huy CHECK (
        (trang_thai = 'HUY' AND thoi_diem_huy >= thoi_diem_chi_dinh AND ma_nguoi_huy IS NOT NULL)
        OR (trang_thai <> 'HUY' AND thoi_diem_huy IS NULL AND ma_nguoi_huy IS NULL AND ly_do_huy IS NULL)
    ),
    CONSTRAINT ck_cdcls_ly_do_huy CHECK (btrim(ly_do_huy) <> '')
);

-- Từng mục trong phiếu. Có kết quả = trỏ tới một phiếu kết quả ketquacanlamsang
-- (cùng hồ sơ; có thể ở lần khám sau). Một phiếu kết quả có thể trả lời nhiều mục.
CREATE TABLE public.chitietchidinhcanlamsang (
    ma_chi_tiet              BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_chi_dinh              BIGINT NOT NULL,
    ma_can_lam_sang          VARCHAR(30) NOT NULL,
    trang_thai               VARCHAR(20) NOT NULL DEFAULT 'CHO_KET_QUA',
    ma_ket_qua_can_lam_sang  BIGINT,
    thoi_diem_co_ket_qua     TIMESTAMPTZ,
    ghi_chu                  TEXT,

    CONSTRAINT pk_ct_chi_dinh_cls PRIMARY KEY (ma_chi_tiet),
    CONSTRAINT uq_ctcdcls_muc UNIQUE (ma_chi_dinh, ma_can_lam_sang),
    CONSTRAINT fk_ctcdcls_chi_dinh FOREIGN KEY (ma_chi_dinh)
        REFERENCES public.chidinhcanlamsang (ma_chi_dinh) ON DELETE RESTRICT,
    CONSTRAINT fk_ctcdcls_danh_muc FOREIGN KEY (ma_can_lam_sang)
        REFERENCES public.danhmuccanlamsang (ma_can_lam_sang) ON DELETE RESTRICT,
    CONSTRAINT fk_ctcdcls_ket_qua FOREIGN KEY (ma_ket_qua_can_lam_sang)
        REFERENCES public.ketquacanlamsang (ma_ket_qua_can_lam_sang) ON DELETE RESTRICT,
    CONSTRAINT ck_ctcdcls_trang_thai CHECK (trang_thai IN ('CHO_KET_QUA', 'CO_KET_QUA', 'HUY')),
    CONSTRAINT ck_ctcdcls_ket_qua CHECK (
        (trang_thai = 'CO_KET_QUA' AND ma_ket_qua_can_lam_sang IS NOT NULL AND thoi_diem_co_ket_qua IS NOT NULL)
        OR (trang_thai <> 'CO_KET_QUA' AND ma_ket_qua_can_lam_sang IS NULL AND thoi_diem_co_ket_qua IS NULL)
    ),
    CONSTRAINT ck_ctcdcls_ghi_chu CHECK (btrim(ghi_chu) <> '')
);

-- SOURCE: 05_dieu_tri_va_theo_doi.sql

-- DDL tạo mới. Thứ tự chạy xem README.md; chạy 93 sau tất cả module.


CREATE TABLE public.thuoc (
    ma_thuoc           VARCHAR(50) NOT NULL,
    ten_thuoc          VARCHAR(255) NOT NULL,
    hoat_chat          VARCHAR(255),
    nhom_dieu_tri      VARCHAR(100),
    thoi_diem_tao      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_thuoc PRIMARY KEY (ma_thuoc),
    CONSTRAINT ck_thuoc_ten CHECK (btrim(ten_thuoc) <> ''),
    CONSTRAINT ck_thuoc_nhom_dieu_tri CHECK (nhom_dieu_tri IS NULL OR nhom_dieu_tri IN (
        'Khang histamine H1 TH2', 'Sinh hoc/dich', 'Uc che mien dich',
        'Corticosteroid toan than', 'Khac'
    ))
);

CREATE TABLE public.donthuoc (
    ma_don_thuoc               BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_ho_so                   BIGINT NOT NULL,
    ngay_ke_don                DATE NOT NULL DEFAULT CURRENT_DATE,
    trang_thai_don             VARCHAR(50) DEFAULT 'DANG_DIEU_TRI',
    ghi_chu_dieu_tri           TEXT,
    ngung_thuoc_lan_sau        BOOLEAN DEFAULT FALSE,
    thuoc_can_ngung_truoc_tai_kham TEXT,
    thoi_diem_tao              TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_donthuoc PRIMARY KEY (ma_don_thuoc),
    CONSTRAINT fk_donthuoc_hosobenhan FOREIGN KEY (ma_ho_so)
        REFERENCES public.hosobenhan (ma_ho_so) ON DELETE RESTRICT,
    CONSTRAINT ck_donthuoc_trang_thai CHECK (
        trang_thai_don IN ('DANG_DIEU_TRI', 'HOAN_THANH', 'HUY')
    )
);

CREATE TABLE public.tepdinhkem (
    ma_tep_dinh_kem    BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_ho_so           BIGINT NOT NULL,
    ma_tai_khoan       BIGINT,
    ten_tep_goc        VARCHAR(255) NOT NULL,
    duong_dan_luu_tru  VARCHAR(500) NOT NULL,
    duong_dan_url      VARCHAR(500),
    dinh_dang_tep      VARCHAR(50),
    loai_phuong_tien   VARCHAR(50),
    dung_luong_byte    BIGINT,
    phan_loai_muc_dich VARCHAR(100),
    mo_ta_tep          TEXT,
    diem_do_mo         NUMERIC(6,2),
    thoi_diem_tao      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_tepdinhkem PRIMARY KEY (ma_tep_dinh_kem),
    CONSTRAINT fk_tepdinhkem_hosobenhan FOREIGN KEY (ma_ho_so)
        REFERENCES public.hosobenhan (ma_ho_so) ON DELETE RESTRICT,
    CONSTRAINT fk_tepdinhkem_taikhoan FOREIGN KEY (ma_tai_khoan)
        REFERENCES public.taikhoan (ma_tai_khoan) ON DELETE SET NULL,
    CONSTRAINT ck_tep_dung_luong CHECK (dung_luong_byte > 0),
    CONSTRAINT ck_tep_ten_goc CHECK (btrim(ten_tep_goc) <> ''),
    CONSTRAINT ck_tep_duong_dan CHECK (btrim(duong_dan_luu_tru) <> '')
);

CREATE TABLE public.chukytheodoiuas7 (
    ma_chu_ky          BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_benh_nhan       BIGINT NOT NULL,
    ngay_bat_dau       DATE NOT NULL,
    ngay_ket_thuc      DATE NOT NULL,
    trang_thai_chu_ky  VARCHAR(50) DEFAULT 'DANG_THEO_DOI',
    thoi_diem_tao      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_chukytheodoiuas7 PRIMARY KEY (ma_chu_ky),
    CONSTRAINT fk_chukyuas7_benhnhan FOREIGN KEY (ma_benh_nhan)
        REFERENCES public.benhnhan (ma_benh_nhan) ON DELETE RESTRICT,
    CONSTRAINT ck_chukyuas7_ngay CHECK (ngay_ket_thuc = ngay_bat_dau + 6)
);

CREATE TABLE public.chitietdonthuoc (
    ma_chi_tiet_don_thuoc BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_don_thuoc          BIGINT NOT NULL,
    ma_thuoc              VARCHAR(50),
    ten_thuoc_bo_sung     VARCHAR(255),
    lieu_dung             VARCHAR(100) NOT NULL,
    thoi_gian_dung        VARCHAR(100) NOT NULL,
    ma_ke_hoach_dieu_tri  VARCHAR(50),
    thoi_diem_tao         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_chitietdonthuoc PRIMARY KEY (ma_chi_tiet_don_thuoc),
    CONSTRAINT fk_chitietdonthuoc_donthuoc FOREIGN KEY (ma_don_thuoc)
        REFERENCES public.donthuoc (ma_don_thuoc) ON DELETE RESTRICT,
    CONSTRAINT fk_chitietdonthuoc_thuoc FOREIGN KEY (ma_thuoc)
        REFERENCES public.thuoc (ma_thuoc) ON DELETE RESTRICT
);

CREATE TABLE public.chidanngungthuoc (
    ma_chi_dan_ngung      BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_don_thuoc          BIGINT NOT NULL,
    thuoc_can_ngung       VARCHAR(255) NOT NULL,
    ngung_tu_ngay         DATE,
    thoi_gian_ngung_ngay  INTEGER,
    muc_dich              VARCHAR(100),
    muc_dich_khac_ghi_ro  VARCHAR(255),

    CONSTRAINT pk_chidanngungthuoc PRIMARY KEY (ma_chi_dan_ngung),
    CONSTRAINT fk_chidanngungthuoc_donthuoc FOREIGN KEY (ma_don_thuoc)
        REFERENCES public.donthuoc (ma_don_thuoc) ON DELETE RESTRICT,
    CONSTRAINT ck_chidan_thoi_gian CHECK (thoi_gian_ngung_ngay >= 0),
    CONSTRAINT ck_chidan_muc_dich CHECK (
        muc_dich IS NULL OR muc_dich IN (
            'Test huyet thanh tu than', 'Test kich thich', 'Khac'
        )
    )
);

CREATE TABLE public.nhatkyuashangngay (
    ma_nhat_ky_uas             BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_chu_ky                  BIGINT,
    ma_ho_so_man               BIGINT,
    ma_benh_nhan               BIGINT NOT NULL,
    ngay_cham_diem             DATE NOT NULL,
    ngay_thu_may_trong_chu_ky  SMALLINT,
    diem_san_phu_hss           SMALLINT NOT NULL,
    diem_ngua_iss              SMALLINT NOT NULL,
    diem_uas_ngay              SMALLINT GENERATED ALWAYS AS (
        diem_san_phu_hss + diem_ngua_iss
    ) STORED,
    trang_thai_dung_thuoc      VARCHAR(50),
    trang_thai_ngay            VARCHAR(50) DEFAULT 'HOP_LE',
    thoi_diem_cap_nhat         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_nhatkyuashangngay PRIMARY KEY (ma_nhat_ky_uas),
    CONSTRAINT uq_nhatkyuas_benhnhan_ngay UNIQUE (ma_benh_nhan, ngay_cham_diem),
    CONSTRAINT fk_nhatkyuas_chuky FOREIGN KEY (ma_chu_ky)
        REFERENCES public.chukytheodoiuas7 (ma_chu_ky) ON DELETE RESTRICT,
    CONSTRAINT fk_nhatkyuas_benhanman FOREIGN KEY (ma_ho_so_man)
        REFERENCES public.benhanmaydayman (ma_ho_so) ON DELETE RESTRICT,
    CONSTRAINT fk_nhatkyuas_benhnhan FOREIGN KEY (ma_benh_nhan)
        REFERENCES public.benhnhan (ma_benh_nhan) ON DELETE RESTRICT,
    CONSTRAINT ck_nhatkyuas_hss CHECK (diem_san_phu_hss BETWEEN 0 AND 3),
    CONSTRAINT ck_nhatkyuas_iss CHECK (diem_ngua_iss BETWEEN 0 AND 3),
    CONSTRAINT ck_nhatkyuas_thu_may CHECK (ngay_thu_may_trong_chu_ky BETWEEN 1 AND 7)
);

CREATE TABLE public.danhgiamucdohoatdongbenh (
    ma_danh_gia_hoat_dong              BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_kham_man                  BIGINT NOT NULL,
    du_du_lieu_7_ngay                  BOOLEAN DEFAULT TRUE,
    ma_nguoi_danh_gia                  BIGINT,
    thoi_diem_danh_gia                 TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    hss7_san_phu_khong_dung_thuoc      SMALLINT,
    hss7_san_phu_dung_thuoc_deu        SMALLINT,
    hss7_san_phu_dung_thuoc_khong_deu  SMALLINT,
    iss7_ngua_khong_dung_thuoc         SMALLINT,
    iss7_ngua_dung_thuoc_deu           SMALLINT,
    iss7_ngua_dung_thuoc_khong_deu     SMALLINT,
    uas7_tong_khong_dung_thuoc         SMALLINT,
    uas7_tong_dung_thuoc_deu           SMALLINT,
    uas7_tong_dung_thuoc_khong_deu     SMALLINT,
    ghi_chu                            TEXT,

    CONSTRAINT pk_danhgiamucdohoatdongbenh PRIMARY KEY (ma_danh_gia_hoat_dong),
    CONSTRAINT fk_danhgiahoatdong_phienkhamman FOREIGN KEY (ma_phien_kham_man)
        REFERENCES public.phienkhamman (ma_phien_kham) ON DELETE RESTRICT,
    CONSTRAINT ck_danhgia_hss7_1 CHECK (hss7_san_phu_khong_dung_thuoc BETWEEN 0 AND 21),
    CONSTRAINT ck_danhgia_hss7_2 CHECK (hss7_san_phu_dung_thuoc_deu BETWEEN 0 AND 21),
    CONSTRAINT ck_danhgia_hss7_3 CHECK (hss7_san_phu_dung_thuoc_khong_deu BETWEEN 0 AND 21),
    CONSTRAINT ck_danhgia_iss7_1 CHECK (iss7_ngua_khong_dung_thuoc BETWEEN 0 AND 21),
    CONSTRAINT ck_danhgia_iss7_2 CHECK (iss7_ngua_dung_thuoc_deu BETWEEN 0 AND 21),
    CONSTRAINT ck_danhgia_iss7_3 CHECK (iss7_ngua_dung_thuoc_khong_deu BETWEEN 0 AND 21),
    CONSTRAINT ck_danhgia_uas7_1 CHECK (uas7_tong_khong_dung_thuoc BETWEEN 0 AND 42),
    CONSTRAINT ck_danhgia_uas7_2 CHECK (uas7_tong_dung_thuoc_deu BETWEEN 0 AND 42),
    CONSTRAINT ck_danhgia_uas7_3 CHECK (uas7_tong_dung_thuoc_khong_deu BETWEEN 0 AND 42)
);

CREATE TABLE public.nhatkyaashangngay (
    ma_nhat_ky_aas       BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_benh_nhan         BIGINT NOT NULL,
    ma_ho_so_man         BIGINT,
    ngay_theo_doi        DATE NOT NULL,
    co_dot_sung_phu      BOOLEAN NOT NULL DEFAULT FALSE,
    thoi_diem_xuat_hien  VARCHAR(50),
    muc_kho_chiu         SMALLINT,
    han_che_hoat_dong    SMALLINT,
    anh_huong_ngoai_hinh SMALLINT,
    do_nang_tong_the     SMALLINT,
    diem_aas_ngay        SMALLINT GENERATED ALWAYS AS (
        CASE
            WHEN co_dot_sung_phu = TRUE
            THEN muc_kho_chiu + han_che_hoat_dong +
                 anh_huong_ngoai_hinh + do_nang_tong_the
            ELSE 0
        END
    ) STORED,
    thoi_diem_cap_nhat   TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_nhatkyaashangngay PRIMARY KEY (ma_nhat_ky_aas),
    CONSTRAINT uq_nhatkyaas_benhnhan_ngay UNIQUE (ma_benh_nhan, ngay_theo_doi),
    CONSTRAINT fk_nhatkyaas_benhnhan FOREIGN KEY (ma_benh_nhan)
        REFERENCES public.benhnhan (ma_benh_nhan) ON DELETE RESTRICT,
    CONSTRAINT fk_nhatkyaas_benhanman FOREIGN KEY (ma_ho_so_man)
        REFERENCES public.benhanmaydayman (ma_ho_so) ON DELETE RESTRICT,
    CONSTRAINT ck_aas_kho_chiu CHECK (muc_kho_chiu BETWEEN 0 AND 3),
    CONSTRAINT ck_aas_han_che CHECK (han_che_hoat_dong BETWEEN 0 AND 3),
    CONSTRAINT ck_aas_ngoai_hinh CHECK (anh_huong_ngoai_hinh BETWEEN 0 AND 3),
    CONSTRAINT ck_aas_do_nang CHECK (do_nang_tong_the BETWEEN 0 AND 3)
);

CREATE TABLE public.ketquaproms (
    ma_ket_qua_proms     BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phien_kham_man    BIGINT NOT NULL,
    uct_diem             SMALLINT,
    aect_diem            SMALLINT,
    act_diem_legacy      SMALLINT,
    dlqi_diem            SMALLINT,
    cu_q2ol_diem         NUMERIC(5,2),
    thoi_diem_cap_nhat   TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_ketquaproms PRIMARY KEY (ma_ket_qua_proms),
    CONSTRAINT fk_ketquaproms_phienkhamman FOREIGN KEY (ma_phien_kham_man)
        REFERENCES public.phienkhamman (ma_phien_kham) ON DELETE RESTRICT,
    CONSTRAINT ck_proms_uct CHECK (uct_diem BETWEEN 0 AND 16),
    CONSTRAINT ck_proms_aect CHECK (aect_diem BETWEEN 0 AND 16),
    CONSTRAINT ck_proms_act CHECK (act_diem_legacy BETWEEN 0 AND 16),
    CONSTRAINT ck_proms_dlqi CHECK (dlqi_diem BETWEEN 0 AND 30),
    CONSTRAINT ck_proms_cu_q2ol CHECK (cu_q2ol_diem >= 0)
);

CREATE TABLE public.dottonthuongda (
    ma_dot_ton_thuong_da                      BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_benh_nhan                              BIGINT NOT NULL,
    ma_ho_so_man                              BIGINT,
    ten_dot_ton_thuong_da                     VARCHAR(255),
    thoi_diem_xuat_hien                       TIMESTAMPTZ,
    hoan_canh_xuat_hien                       VARCHAR(255),
    hoan_canh_xuat_hien_khac                  TEXT,
    ten_thuoc_dung_gan_thoi_diem_xuat_hien    VARCHAR(255),
    thoi_gian_dung_thuoc_truoc_khi_xuat_hien  VARCHAR(100),
    don_vi_thoi_gian                          VARCHAR(50),
    chi_tiet_dot_ton_thuong                   TEXT,
    thoi_diem_tao                             TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat                        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_dottonthuongda PRIMARY KEY (ma_dot_ton_thuong_da),
    CONSTRAINT fk_dottonthuongda_benhnhan FOREIGN KEY (ma_benh_nhan)
        REFERENCES public.benhnhan (ma_benh_nhan) ON DELETE RESTRICT,
    CONSTRAINT fk_dottonthuongda_benhanman FOREIGN KEY (ma_ho_so_man)
        REFERENCES public.benhanmaydayman (ma_ho_so) ON DELETE RESTRICT
);

CREATE TABLE public.vitritonthuong (
    ma_vi_tri_ton_thuong                      BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_dot_ton_thuong_da                      BIGINT NOT NULL,
    vi_tri_co_the                             VARCHAR(255),
    thoi_diem_xuat_hien                       TIMESTAMPTZ,
    ten_thuoc_lien_quan                       VARCHAR(255),
    thoi_gian_dung_thuoc_truoc_khi_xuat_hien  VARCHAR(100),
    hoan_canh_xuat_hien                       VARCHAR(255),
    hoan_canh_xuat_hien_khac                  TEXT,
    don_vi_thoi_gian                          VARCHAR(50),
    thoi_diem_tao                             TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat                        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_vitritonthuong PRIMARY KEY (ma_vi_tri_ton_thuong),
    CONSTRAINT fk_vitritonthuong_dottonthuongda FOREIGN KEY (ma_dot_ton_thuong_da)
        REFERENCES public.dottonthuongda (ma_dot_ton_thuong_da) ON DELETE RESTRICT
);

CREATE TABLE public.anhchuptonthuong (
    ma_anh                BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_tep_dinh_kem       BIGINT NOT NULL,
    ma_dot_ton_thuong_da  BIGINT,
    ma_vi_tri_ton_thuong  BIGINT,
    thoi_diem_chup        TIMESTAMPTZ NOT NULL,
    moc_tien_trien        VARCHAR(50),
    diem_ngua_nrs         SMALLINT,
    diem_dau_nrs          SMALLINT,
    diem_bong_rat_nrs     SMALLINT,
    so_luong_not_san      INTEGER,
    chi_so_auas_cuc_bo    NUMERIC(5,2),
    url_anh               VARCHAR(500),
    thoi_diem_tao         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat    TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_anhchuptonthuong PRIMARY KEY (ma_anh),
    CONSTRAINT fk_anhtonthuong_tepdinhkem FOREIGN KEY (ma_tep_dinh_kem)
        REFERENCES public.tepdinhkem (ma_tep_dinh_kem) ON DELETE RESTRICT,
    CONSTRAINT fk_anhtonthuong_dottonthuongda FOREIGN KEY (ma_dot_ton_thuong_da)
        REFERENCES public.dottonthuongda (ma_dot_ton_thuong_da) ON DELETE RESTRICT,
    CONSTRAINT fk_anhtonthuong_vitritonthuong FOREIGN KEY (ma_vi_tri_ton_thuong)
        REFERENCES public.vitritonthuong (ma_vi_tri_ton_thuong) ON DELETE RESTRICT,
    CONSTRAINT ck_anh_ngua_nrs CHECK (diem_ngua_nrs BETWEEN 0 AND 10),
    CONSTRAINT ck_anh_dau_nrs CHECK (diem_dau_nrs BETWEEN 0 AND 10),
    CONSTRAINT ck_anh_bong_rat_nrs CHECK (diem_bong_rat_nrs BETWEEN 0 AND 10),
    CONSTRAINT ck_anh_so_luong CHECK (so_luong_not_san >= 0)
);


-- SOURCE: 06_create_bieu_mau_phieu_tra_loi.sql

-- DDL tạo mới. Thứ tự chạy xem README.md; chạy 93 sau tất cả module.
-- Khung biểu mẫu dùng chung cho các team. Hiện có loại PHAN_LOAI (bộ câu hỏi phân loại
-- bệnh án, medrec01/medrec02); team khác thêm loại mẫu mới bằng một dòng trong danhmucloaimau.
-- Database chỉ chứa câu hỏi/câu trả lời/kết quả; NỘI DUNG câu hỏi do bác sĩ soạn (nhập như dữ liệu),
-- QUY TẮC nghiệp vụ (VD suy ra CAP/MAN) nằm ở backend. Cây mẫu -> phần -> câu hỏi -> lựa chọn
-- khớp đặc tả templates -> sections -> questions -> options.


-- Danh mục loại mẫu: mỗi team thêm loại của mình, không phải sửa schema.
CREATE TABLE public.danhmucloaimau (
    ma_loai_mau  VARCHAR(30) NOT NULL,
    ten_loai     VARCHAR(150) NOT NULL,
    mo_ta        TEXT,

    CONSTRAINT pk_danh_muc_loai_mau PRIMARY KEY (ma_loai_mau),
    CONSTRAINT ck_danh_muc_loai_mau_ma CHECK (ma_loai_mau ~ '^[A-Z0-9_]+$'),
    CONSTRAINT ck_danh_muc_loai_mau_ten CHECK (btrim(ten_loai) <> '')
);

-- Mỗi dòng là MỘT PHIÊN BẢN mẫu; các phiên bản cùng ma_code là một mẫu.
-- Chỉ mẫu NHAP được sửa nội dung; muốn sửa mẫu đã phát hành thì tạo phiên bản mới.
CREATE TABLE public.maubieu (
    ma_mau               BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_code              VARCHAR(50) NOT NULL,
    phien_ban            INTEGER NOT NULL DEFAULT 1,
    loai_mau             VARCHAR(30) NOT NULL,
    ten_mau              VARCHAR(200) NOT NULL,
    mo_ta                TEXT,
    trang_thai           VARCHAR(20) NOT NULL DEFAULT 'NHAP',
    ma_nguoi_tao         BIGINT,
    thoi_diem_tao        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_cap_nhat   TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_phat_hanh  TIMESTAMPTZ,

    CONSTRAINT pk_mau_bieu PRIMARY KEY (ma_mau),
    CONSTRAINT uq_mau_bieu_phien_ban UNIQUE (ma_code, phien_ban),
    CONSTRAINT uq_mau_bieu_loai UNIQUE (ma_mau, loai_mau),
    CONSTRAINT fk_mau_bieu_loai FOREIGN KEY (loai_mau)
        REFERENCES public.danhmucloaimau (ma_loai_mau) ON DELETE RESTRICT,
    CONSTRAINT fk_mau_bieu_nguoi_tao FOREIGN KEY (ma_nguoi_tao)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT,
    CONSTRAINT ck_mau_bieu_code CHECK (ma_code ~ '^[A-Z0-9_]+$'),
    CONSTRAINT ck_mau_bieu_phien_ban CHECK (phien_ban >= 1),
    CONSTRAINT ck_mau_bieu_ten CHECK (btrim(ten_mau) <> ''),
    CONSTRAINT ck_mau_bieu_trang_thai CHECK (trang_thai IN ('NHAP', 'DANG_DUNG', 'NGUNG_DUNG')),
    CONSTRAINT ck_mau_bieu_phat_hanh CHECK (
        (trang_thai = 'NHAP' AND thoi_diem_phat_hanh IS NULL)
        OR (trang_thai <> 'NHAP' AND thoi_diem_phat_hanh >= thoi_diem_tao)
    ),
    CONSTRAINT ck_mau_bieu_thoi_gian CHECK (thoi_diem_cap_nhat >= thoi_diem_tao)
);

CREATE TABLE public.phanmau (
    ma_phan   BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_mau    BIGINT NOT NULL,
    tieu_de   VARCHAR(200) NOT NULL,
    mo_ta     TEXT,
    thu_tu    INTEGER NOT NULL,

    CONSTRAINT pk_phan_mau PRIMARY KEY (ma_phan),
    CONSTRAINT uq_phan_mau_mau UNIQUE (ma_phan, ma_mau),
    CONSTRAINT uq_phan_mau_thu_tu UNIQUE (ma_mau, thu_tu) DEFERRABLE INITIALLY DEFERRED,
    CONSTRAINT fk_phan_mau_mau FOREIGN KEY (ma_mau)
        REFERENCES public.maubieu (ma_mau) ON DELETE CASCADE,
    CONSTRAINT ck_phan_mau_tieu_de CHECK (btrim(tieu_de) <> ''),
    CONSTRAINT ck_phan_mau_thu_tu CHECK (thu_tu >= 1)
);

-- ma_code là khóa ổn định để backend viết quy tắc (VD 'THOI_GIAN_BENH_TUAN'),
-- không phụ thuộc mã số tự tăng giữa các phiên bản mẫu.
CREATE TABLE public.cauhoi (
    ma_cau_hoi          BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_mau              BIGINT NOT NULL,
    ma_phan             BIGINT NOT NULL,
    ma_code             VARCHAR(50) NOT NULL,
    noi_dung            TEXT NOT NULL,
    loai_cau_hoi        VARCHAR(20) NOT NULL,
    bat_buoc            BOOLEAN NOT NULL DEFAULT TRUE,
    thu_tu              INTEGER NOT NULL,
    don_vi              VARCHAR(30),
    gia_tri_nho_nhat    NUMERIC,
    gia_tri_lon_nhat    NUMERIC,
    ma_cau_hoi_cha      BIGINT,
    dieu_kien_hien_thi  JSONB,

    CONSTRAINT pk_cau_hoi PRIMARY KEY (ma_cau_hoi),
    CONSTRAINT uq_cau_hoi_mau UNIQUE (ma_cau_hoi, ma_mau),
    CONSTRAINT uq_cau_hoi_mau_loai UNIQUE (ma_cau_hoi, ma_mau, loai_cau_hoi),
    CONSTRAINT uq_cau_hoi_loai UNIQUE (ma_cau_hoi, loai_cau_hoi),
    CONSTRAINT uq_cau_hoi_code UNIQUE (ma_mau, ma_code),
    CONSTRAINT uq_cau_hoi_thu_tu UNIQUE (ma_phan, thu_tu) DEFERRABLE INITIALLY DEFERRED,
    -- Câu hỏi phải nằm trong một phần của CÙNG mẫu.
    CONSTRAINT fk_cau_hoi_phan FOREIGN KEY (ma_phan, ma_mau)
        REFERENCES public.phanmau (ma_phan, ma_mau) ON DELETE CASCADE,
    -- Câu hỏi cha (hiển thị có điều kiện) phải thuộc CÙNG mẫu.
    CONSTRAINT fk_cau_hoi_cha FOREIGN KEY (ma_cau_hoi_cha, ma_mau)
        REFERENCES public.cauhoi (ma_cau_hoi, ma_mau) ON DELETE CASCADE,
    CONSTRAINT ck_cau_hoi_code CHECK (ma_code ~ '^[A-Z0-9_]+$'),
    CONSTRAINT ck_cau_hoi_noi_dung CHECK (btrim(noi_dung) <> ''),
    CONSTRAINT ck_cau_hoi_loai CHECK (loai_cau_hoi IN (
        'CHU', 'SO', 'NGAY', 'CO_KHONG', 'CHON_MOT', 'CHON_NHIEU'
    )),
    CONSTRAINT ck_cau_hoi_thu_tu CHECK (thu_tu >= 1),
    CONSTRAINT ck_cau_hoi_khoang_so CHECK (
        (gia_tri_nho_nhat IS NULL AND gia_tri_lon_nhat IS NULL AND don_vi IS NULL)
        OR loai_cau_hoi = 'SO'
    ),
    CONSTRAINT ck_cau_hoi_min_max CHECK (gia_tri_nho_nhat <= gia_tri_lon_nhat),
    CONSTRAINT ck_cau_hoi_don_vi CHECK (btrim(don_vi) <> ''),
    CONSTRAINT ck_cau_hoi_cha CHECK (ma_cau_hoi_cha <> ma_cau_hoi),
    CONSTRAINT ck_cau_hoi_dieu_kien CHECK (
        dieu_kien_hien_thi IS NULL
        OR (ma_cau_hoi_cha IS NOT NULL AND jsonb_typeof(dieu_kien_hien_thi) = 'object')
    )
);

-- Lựa chọn chỉ có ở câu CHON_MOT / CHON_NHIEU (FK kèm loai_cau_hoi bảo đảm điều này;
-- đổi loại câu hỏi có lựa chọn sang loại khác sẽ bị chặn).
CREATE TABLE public.luachon (
    ma_lua_chon   BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_cau_hoi    BIGINT NOT NULL,
    loai_cau_hoi  VARCHAR(20) NOT NULL,
    ma_code       VARCHAR(50) NOT NULL,
    noi_dung      TEXT NOT NULL,
    thu_tu        INTEGER NOT NULL,

    CONSTRAINT pk_lua_chon PRIMARY KEY (ma_lua_chon),
    CONSTRAINT uq_lua_chon_cau_hoi UNIQUE (ma_lua_chon, ma_cau_hoi),
    CONSTRAINT uq_lua_chon_code UNIQUE (ma_cau_hoi, ma_code),
    CONSTRAINT uq_lua_chon_thu_tu UNIQUE (ma_cau_hoi, thu_tu) DEFERRABLE INITIALLY DEFERRED,
    CONSTRAINT fk_lua_chon_cau_hoi FOREIGN KEY (ma_cau_hoi, loai_cau_hoi)
        REFERENCES public.cauhoi (ma_cau_hoi, loai_cau_hoi) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_lua_chon_loai CHECK (loai_cau_hoi IN ('CHON_MOT', 'CHON_NHIEU')),
    CONSTRAINT ck_lua_chon_code CHECK (ma_code ~ '^[A-Z0-9_]+$'),
    CONSTRAINT ck_lua_chon_noi_dung CHECK (btrim(noi_dung) <> ''),
    CONSTRAINT ck_lua_chon_thu_tu CHECK (thu_tu >= 1)
);

-- Một lần trả lời một mẫu (dùng chung mọi loại mẫu). Có thể chưa gắn bệnh nhân/hồ sơ
-- (VD phân loại trước khi có hồ sơ); gắn sau, mỗi liên kết chỉ gắn một lần.
-- loai_mau do trigger điền từ mẫu; dùng làm khóa cho bảng con theo loại (phieuphanloai).
CREATE TABLE public.phieutraloi (
    ma_phieu          BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_mau            BIGINT NOT NULL,
    loai_mau          VARCHAR(30) NOT NULL,
    ma_benh_nhan      BIGINT,
    ma_ho_so          BIGINT,
    ma_nguoi_tra_loi  BIGINT,
    trang_thai        VARCHAR(20) NOT NULL DEFAULT 'DANG_TRA_LOI',
    thoi_diem_tao     TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_diem_nop     TIMESTAMPTZ,

    -- Cột kỹ thuật: phiếu PHAN_LOAI đã nộp bắt buộc có dòng phieuphanloai (FK ở module 93).
    ma_subtype_phan_loai BIGINT GENERATED ALWAYS AS (
        CASE WHEN loai_mau = 'PHAN_LOAI' AND trang_thai = 'DA_NOP' THEN ma_phieu END
    ) STORED,

    CONSTRAINT pk_phieu_tra_loi PRIMARY KEY (ma_phieu),
    CONSTRAINT uq_phieu_tra_loi_mau UNIQUE (ma_phieu, ma_mau),
    CONSTRAINT uq_phieu_tra_loi_loai UNIQUE (ma_phieu, loai_mau),
    CONSTRAINT fk_phieu_tra_loi_mau FOREIGN KEY (ma_mau, loai_mau)
        REFERENCES public.maubieu (ma_mau, loai_mau) ON DELETE RESTRICT,
    CONSTRAINT fk_phieu_tra_loi_benh_nhan FOREIGN KEY (ma_benh_nhan)
        REFERENCES public.benhnhan (ma_benh_nhan) ON DELETE RESTRICT,
    CONSTRAINT fk_phieu_tra_loi_nguoi_tra_loi FOREIGN KEY (ma_nguoi_tra_loi)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT,
    CONSTRAINT ck_phieu_tra_loi_trang_thai CHECK (trang_thai IN ('DANG_TRA_LOI', 'DA_NOP')),
    CONSTRAINT ck_phieu_tra_loi_nop CHECK (
        (trang_thai = 'DANG_TRA_LOI' AND thoi_diem_nop IS NULL)
        OR (trang_thai = 'DA_NOP' AND thoi_diem_nop >= thoi_diem_tao)
    ),
    CONSTRAINT ck_phieu_tra_loi_ho_so CHECK (ma_ho_so IS NULL OR ma_benh_nhan IS NOT NULL)
);

-- Bảng con cho phiếu PHAN_LOAI: kết quả app gợi ý và việc bác sĩ chốt.
-- Kết quả bác sĩ chốt chính là hosobenhan.loai_benh_an của hồ sơ được gắn.
CREATE TABLE public.phieuphanloai (
    ma_phieu            BIGINT,
    loai_mau            VARCHAR(30) GENERATED ALWAYS AS ('PHAN_LOAI'::VARCHAR(30)) STORED,
    ket_qua_goi_y       VARCHAR(3) NOT NULL,
    phien_ban_quy_tac   VARCHAR(30) NOT NULL,
    thoi_diem_tao       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ma_nguoi_xac_nhan   BIGINT,
    thoi_diem_xac_nhan  TIMESTAMPTZ,

    CONSTRAINT pk_phieu_phan_loai PRIMARY KEY (ma_phieu),
    CONSTRAINT fk_phieu_phan_loai_phieu FOREIGN KEY (ma_phieu, loai_mau)
        REFERENCES public.phieutraloi (ma_phieu, loai_mau) ON DELETE RESTRICT,
    -- Người chốt phải là nhân viên y tế.
    CONSTRAINT fk_phieu_phan_loai_nguoi_xac_nhan FOREIGN KEY (ma_nguoi_xac_nhan)
        REFERENCES public.nhanvien (ma_nhan_vien) ON DELETE RESTRICT,
    CONSTRAINT ck_phieu_phan_loai_ket_qua CHECK (ket_qua_goi_y IN ('CAP', 'MAN')),
    CONSTRAINT ck_phieu_phan_loai_quy_tac CHECK (btrim(phien_ban_quy_tac) <> ''),
    CONSTRAINT ck_phieu_phan_loai_xac_nhan CHECK (
        (ma_nguoi_xac_nhan IS NULL AND thoi_diem_xac_nhan IS NULL)
        OR (ma_nguoi_xac_nhan IS NOT NULL AND thoi_diem_xac_nhan >= thoi_diem_tao)
    )
);

-- Mỗi câu trả lời lưu vào đúng một cột theo loại câu hỏi. ma_mau và loai_cau_hoi được
-- trigger tự điền từ câu hỏi; FK kép bảo đảm câu hỏi thuộc đúng mẫu của phiếu.
CREATE TABLE public.cautraloi (
    ma_cau_tra_loi      BIGINT GENERATED ALWAYS AS IDENTITY,
    ma_phieu            BIGINT NOT NULL,
    ma_mau              BIGINT NOT NULL,
    ma_cau_hoi          BIGINT NOT NULL,
    loai_cau_hoi        VARCHAR(20) NOT NULL,
    gia_tri_chu         TEXT,
    gia_tri_so          NUMERIC,
    gia_tri_ngay        DATE,
    gia_tri_co_khong    BOOLEAN,
    ma_lua_chon         BIGINT,
    thoi_diem_cap_nhat  TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_cau_tra_loi PRIMARY KEY (ma_cau_tra_loi),
    CONSTRAINT uq_cau_tra_loi_phieu_cau_hoi UNIQUE (ma_phieu, ma_cau_hoi),
    CONSTRAINT uq_cau_tra_loi_loai UNIQUE (ma_cau_tra_loi, ma_cau_hoi, loai_cau_hoi),
    CONSTRAINT fk_cau_tra_loi_phieu FOREIGN KEY (ma_phieu, ma_mau)
        REFERENCES public.phieutraloi (ma_phieu, ma_mau) ON DELETE CASCADE,
    CONSTRAINT fk_cau_tra_loi_cau_hoi FOREIGN KEY (ma_cau_hoi, ma_mau, loai_cau_hoi)
        REFERENCES public.cauhoi (ma_cau_hoi, ma_mau, loai_cau_hoi) ON DELETE RESTRICT,
    CONSTRAINT fk_cau_tra_loi_lua_chon FOREIGN KEY (ma_lua_chon, ma_cau_hoi)
        REFERENCES public.luachon (ma_lua_chon, ma_cau_hoi) ON DELETE RESTRICT,
    CONSTRAINT ck_cau_tra_loi_gia_tri CHECK (
        num_nonnulls(gia_tri_chu, gia_tri_so, gia_tri_ngay, gia_tri_co_khong, ma_lua_chon)
            = CASE WHEN loai_cau_hoi = 'CHON_NHIEU' THEN 0 ELSE 1 END
        AND CASE loai_cau_hoi
            WHEN 'CHU'        THEN gia_tri_chu IS NOT NULL AND btrim(gia_tri_chu) <> ''
            WHEN 'SO'         THEN gia_tri_so IS NOT NULL
                                   AND gia_tri_so > '-Infinity'::NUMERIC
                                   AND gia_tri_so < 'Infinity'::NUMERIC
            WHEN 'NGAY'       THEN gia_tri_ngay IS NOT NULL
            WHEN 'CO_KHONG'   THEN gia_tri_co_khong IS NOT NULL
            WHEN 'CHON_MOT'   THEN ma_lua_chon IS NOT NULL
            WHEN 'CHON_NHIEU' THEN TRUE
            ELSE FALSE
        END
    )
);

-- Các lựa chọn của câu CHON_NHIEU.
CREATE TABLE public.cautraloiluachon (
    ma_cau_tra_loi  BIGINT NOT NULL,
    ma_cau_hoi      BIGINT NOT NULL,
    loai_cau_hoi    VARCHAR(20) NOT NULL DEFAULT 'CHON_NHIEU',
    ma_lua_chon     BIGINT NOT NULL,

    CONSTRAINT pk_cau_tra_loi_lua_chon PRIMARY KEY (ma_cau_tra_loi, ma_lua_chon),
    CONSTRAINT fk_ctllc_cau_tra_loi FOREIGN KEY (ma_cau_tra_loi, ma_cau_hoi, loai_cau_hoi)
        REFERENCES public.cautraloi (ma_cau_tra_loi, ma_cau_hoi, loai_cau_hoi) ON DELETE CASCADE,
    CONSTRAINT fk_ctllc_lua_chon FOREIGN KEY (ma_lua_chon, ma_cau_hoi)
        REFERENCES public.luachon (ma_lua_chon, ma_cau_hoi) ON DELETE RESTRICT,
    CONSTRAINT ck_ctllc_loai CHECK (loai_cau_hoi = 'CHON_NHIEU')
);

-- SOURCE: 93_finalize_constraints_indexes_triggers.sql

-- Chạy sau 02, 01, 20, 30, 05, 06. Không phải migration.


ALTER TABLE public.hosobenhan
    ADD CONSTRAINT fk_hoso_bat_buoc_cap
    FOREIGN KEY (ma_subtype_cap)
    REFERENCES public.benhanmaydaycap (ma_ho_so)
    DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE public.hosobenhan
    ADD CONSTRAINT fk_hoso_bat_buoc_man
    FOREIGN KEY (ma_subtype_man)
    REFERENCES public.benhanmaydayman (ma_ho_so)
    DEFERRABLE INITIALLY DEFERRED;
ALTER TABLE public.phienkham
    ADD CONSTRAINT fk_phien_bat_buoc_cap
    FOREIGN KEY (ma_subtype_cap)
    REFERENCES public.phienkhamcap (ma_phien_kham)
    DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE public.phienkham
    ADD CONSTRAINT fk_phien_bat_buoc_man
    FOREIGN KEY (ma_subtype_man)
    REFERENCES public.phienkhamman (ma_phien_kham)
    DEFERRABLE INITIALLY DEFERRED;
CREATE INDEX idx_nhan_vien_chi_nhanh ON public.nhanvien (ma_chi_nhanh);
CREATE UNIQUE INDEX uq_tai_khoan_ten_dang_nhap ON public.taikhoan (lower(ten_dang_nhap));
CREATE INDEX idx_tai_khoan_vai_tro ON public.taikhoan (ma_vai_tro);
CREATE INDEX idx_vtqh_quyen_han ON public.vaitroquyenhan (ma_quyen_han);
CREATE INDEX idx_vtqh_nguoi_gan ON public.vaitroquyenhan (ma_nguoi_gan);
CREATE INDEX idx_hosobenhan_benhnhan ON public.hosobenhan (ma_benh_nhan);
CREATE INDEX idx_phienkham_hoso_ngay ON public.phienkham (ma_ho_so, ngay_kham);
CREATE INDEX idx_phienkham_bacsi ON public.phienkham (ma_bac_si);
CREATE INDEX idx_phienkham_phong ON public.phienkham (ma_phong_kham);
CREATE INDEX idx_dhst_phien_thoi_diem ON public.dauhieusinhton (ma_phien_kham, thoi_diem);
CREATE INDEX idx_dhst_bacsi ON public.dauhieusinhton (ma_bac_si);
CREATE INDEX idx_ton_thuong_cap_phien ON public.chitiettonthuongcaptinh (ma_phien_kham);
CREATE INDEX idx_san_phu_phien ON public.chitiettonthuongsanphu (ma_phien_kham);
CREATE INDEX idx_donthuoc_ma_ho_so ON public.donthuoc (ma_ho_so);
CREATE INDEX idx_chitietdonthuoc_ma_don_thuoc ON public.chitietdonthuoc (ma_don_thuoc);
CREATE INDEX idx_chitietdonthuoc_ma_thuoc ON public.chitietdonthuoc (ma_thuoc);
CREATE INDEX idx_chidanngungthuoc_ma_don_thuoc ON public.chidanngungthuoc (ma_don_thuoc);
CREATE INDEX idx_chukyuas7_benhnhan ON public.chukytheodoiuas7 (ma_benh_nhan);
CREATE INDEX idx_nhatkyuas_chuky ON public.nhatkyuashangngay (ma_chu_ky);
CREATE INDEX idx_nhatkyuas_hoso_man ON public.nhatkyuashangngay (ma_ho_so_man);
CREATE INDEX idx_nhatkyaas_hoso_man ON public.nhatkyaashangngay (ma_ho_so_man);
CREATE INDEX idx_danhgia_phienkhamman ON public.danhgiamucdohoatdongbenh (ma_phien_kham_man);
CREATE INDEX idx_ketquaproms_phienkhamman ON public.ketquaproms (ma_phien_kham_man);
CREATE INDEX idx_tepdinhkem_ma_ho_so ON public.tepdinhkem (ma_ho_so);
CREATE INDEX idx_tepdinhkem_tai_khoan ON public.tepdinhkem (ma_tai_khoan);
CREATE INDEX idx_dottonthuong_benhnhan ON public.dottonthuongda (ma_benh_nhan);
CREATE INDEX idx_dottonthuong_hoso_man ON public.dottonthuongda (ma_ho_so_man);
CREATE INDEX idx_vitritonthuong_dot ON public.vitritonthuong (ma_dot_ton_thuong_da);
CREATE INDEX idx_anhchup_ma_tep ON public.anhchuptonthuong (ma_tep_dinh_kem);
CREATE INDEX idx_anhchup_dot ON public.anhchuptonthuong (ma_dot_ton_thuong_da);
CREATE INDEX idx_anhchup_vitri ON public.anhchuptonthuong (ma_vi_tri_ton_thuong);
CREATE INDEX idx_kqcls_phien_kham ON public.ketquacanlamsang (ma_phien_kham);
CREATE INDEX idx_chi_tiet_kqnp_phien ON public.chitietketquanghiemphap (ma_phien_nghiem_phap);
CREATE INDEX idx_chi_tiet_kqnp_loai ON public.chitietketquanghiemphap (loai_nghiem_phap);
CREATE OR REPLACE FUNCTION public.fn_cap_nhat_thoi_gian()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_ARGV[0] = 'protect_tao' THEN
        NEW.thoi_diem_tao := OLD.thoi_diem_tao;
    END IF;
    NEW.thoi_diem_cap_nhat := clock_timestamp();
    RETURN NEW;
END;
$$;
CREATE OR REPLACE FUNCTION public.fn_cap_nhat_cha_kqcls()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE public.ketquacanlamsang
    SET thoi_diem_cap_nhat = clock_timestamp()
    WHERE ma_ket_qua_can_lam_sang = NEW.ma_ket_qua_can_lam_sang;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_nguoi_cap_nhat
    BEFORE UPDATE ON public.nguoi FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_taikhoan_cap_nhat
    BEFORE UPDATE ON public.taikhoan FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_vaitro_cap_nhat
    BEFORE UPDATE ON public.vaitro FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_quyenhan_cap_nhat
    BEFORE UPDATE ON public.quyenhan FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_thuoc_cap_nhat
    BEFORE UPDATE ON public.thuoc FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_loainghiemphap_cap_nhat
    BEFORE UPDATE ON public.loainghiemphap FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_donthuoc_cap_nhat
    BEFORE UPDATE ON public.donthuoc FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_tepdinhkem_cap_nhat
    BEFORE UPDATE ON public.tepdinhkem FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_dottonthuongda_cap_nhat
    BEFORE UPDATE ON public.dottonthuongda FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_vitritonthuong_cap_nhat
    BEFORE UPDATE ON public.vitritonthuong FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_anhchuptonthuong_cap_nhat
    BEFORE UPDATE ON public.anhchuptonthuong FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

CREATE TRIGGER trg_chukyuas7_cap_nhat
    BEFORE UPDATE ON public.chukytheodoiuas7 FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');
CREATE TRIGGER trg_kqcls_cap_nhat
    BEFORE UPDATE ON public.ketquacanlamsang FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian();

CREATE TRIGGER trg_phiennp_cap_nhat
    BEFORE UPDATE ON public.phiennghiemphapkichthich FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian();

CREATE TRIGGER trg_dauhieusinhton_cap_nhat
    BEFORE UPDATE ON public.dauhieusinhton FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');
CREATE TRIGGER trg_kqcls_cap_cap_nhat_cha
    AFTER INSERT OR UPDATE ON public.ketquacanlamsangcap FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_cha_kqcls();

CREATE TRIGGER trg_kqcls_man_cap_nhat_cha
    AFTER INSERT OR UPDATE ON public.ketquacanlamsangman FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_cha_kqcls();
COMMENT ON TABLE public.nguoi IS 'Supertype: thông tin chung của bệnh nhân và nhân viên.';
COMMENT ON TABLE public.benhnhan IS 'Subtype của Nguoi; ma_benh_nhan đồng thời là PK và FK tới Nguoi.';
COMMENT ON TABLE public.nhanvien IS 'Subtype của Nguoi; mỗi nhân viên thuộc một chi nhánh.';
COMMENT ON TABLE public.chinhanh IS 'Chi nhánh phòng khám.';
COMMENT ON TABLE public.vaitro IS 'Vai trò hệ thống (Admin, Bác sĩ, ...).';
COMMENT ON TABLE public.taikhoan IS 'Tài khoản đăng nhập; mỗi người tối đa một tài khoản.';
COMMENT ON TABLE public.quyenhan IS 'Danh mục quyền hạn ứng dụng.';
COMMENT ON TABLE public.vaitroquyenhan IS 'Thực thể kết hợp N:M giữa VaiTro và QuyenHan.';
COMMENT ON TABLE public.thuoc IS 'Danh mục thuốc điều trị.';

COMMENT ON TABLE public.hosobenhan IS 'Hồ sơ bệnh án của bệnh nhân; phân loại cấp hoặc mạn.';
COMMENT ON TABLE public.benhanmaydaycap IS 'Thông tin chuyên biệt của bệnh án mề đay cấp.';
COMMENT ON TABLE public.benhanmaydayman IS 'Thông tin chuyên biệt của bệnh án mề đay mạn.';
COMMENT ON TABLE public.phienkham IS 'Các lần khám thuộc một hồ sơ bệnh án.';
COMMENT ON TABLE public.phienkhamcap IS 'Thông tin chuyên biệt của phiên khám cấp.';
COMMENT ON TABLE public.phienkhamman IS 'Thông tin chuyên biệt của phiên khám mạn.';
COMMENT ON TABLE public.tiensubanthan IS 'Tiền sử bản thân ghi nhận theo hồ sơ bệnh án.';
COMMENT ON TABLE public.benhsucacdotbenhtruoc IS 'Bản tổng hợp bệnh sử các đợt trước của bệnh án mạn.';
COMMENT ON TABLE public.hoancanhkhoiphatdiung IS 'Hoàn cảnh khởi phát dị ứng ghi nhận theo hồ sơ.';
COMMENT ON TABLE public.tinhtrangnhiemtrung IS 'Tình trạng nhiễm trùng ghi nhận trong bệnh án cấp.';
COMMENT ON TABLE public.dauhieusinhton IS 'Các lần đo dấu hiệu sinh tồn trong phiên khám.';
COMMENT ON TABLE public.chitiettonthuongcaptinh IS 'Chi tiết tổn thương ghi nhận trong phiên khám cấp.';
COMMENT ON TABLE public.chitiettonthuongsanphu IS 'Chi tiết tổn thương sẩn phù trong phiên khám mạn.';

COMMENT ON TABLE public.donthuoc IS 'Đơn thuốc theo hồ sơ bệnh án.';
COMMENT ON TABLE public.chitietdonthuoc IS 'Chi tiết từng thuốc trong đơn.';
COMMENT ON TABLE public.chidanngungthuoc IS 'Chỉ dẫn ngừng thuốc trước tái khám.';
COMMENT ON TABLE public.chukytheodoiuas7 IS 'Chu kỳ theo dõi UAS7 (7 ngày).';
COMMENT ON TABLE public.nhatkyuashangngay IS 'Nhật ký UAS hằng ngày của bệnh nhân.';
COMMENT ON TABLE public.danhgiamucdohoatdongbenh IS 'Đánh giá mức độ hoạt động bệnh theo phiên khám mạn.';
COMMENT ON TABLE public.nhatkyaashangngay IS 'Nhật ký AAS hằng ngày (phù mạch).';
COMMENT ON TABLE public.ketquaproms IS 'Kết quả đo lường PROMs (UCT, AE-CT, DLQI, CU-Q2oL).';
COMMENT ON TABLE public.tepdinhkem IS 'Tệp đính kèm (ảnh, tài liệu) theo hồ sơ.';
COMMENT ON TABLE public.dottonthuongda IS 'Đợt tổn thương da của bệnh nhân.';
COMMENT ON TABLE public.vitritonthuong IS 'Vị trí tổn thương trên cơ thể theo đợt.';
COMMENT ON TABLE public.anhchuptonthuong IS 'Ảnh chụp tổn thương liên kết với tệp đính kèm.';

COMMENT ON TABLE public.ketquacanlamsang IS 'Supertype kết quả cận lâm sàng.';
COMMENT ON TABLE public.ketquacanlamsangcap IS 'Subtype cấp; NLR và PLR tự tính từ NEU, PLT, LYM.';
COMMENT ON TABLE public.ketquacanlamsangman IS 'Subtype mạn; IgE kháng TPO định tính khác anti_tpo định lượng.';
COMMENT ON TABLE public.loainghiemphap IS 'Danh mục loại nghiệm pháp kích thích.';
COMMENT ON TABLE public.phiennghiemphapkichthich IS 'Phiên nghiệm pháp kích thích (1:1 với phiên khám mạn).';
COMMENT ON TABLE public.chitietketquanghiemphap IS 'Chi tiết kết quả từng loại nghiệm pháp.';
COMMENT ON COLUMN public.benhnhan.ma_his IS 'Mã HIS dạng chuỗi; NULL nếu chưa đồng bộ HIS.';
COMMENT ON COLUMN public.taikhoan.mat_khau_ma_hoa IS 'Lưu password hash, không lưu mật khẩu rõ.';
COMMENT ON COLUMN public.vaitroquyenhan.ma_nguoi_gan IS 'Tham chiếu Nguoi; NULL khi hệ thống khởi tạo.';
COMMENT ON COLUMN public.nguoi.so_dien_thoai IS '10 chữ số; không UNIQUE vì người thân có thể dùng chung số.';

COMMENT ON COLUMN public.phienkham.sot_nhiet_do_c IS 'Đơn vị: độ C.';
COMMENT ON COLUMN public.phienkham.ma_phong_kham IS 'FK tới danh mục phòng khám; NULL khi chưa phân phòng.';

COMMENT ON COLUMN public.dauhieusinhton.nhiet_do IS 'Đơn vị: độ C.';
COMMENT ON COLUMN public.dauhieusinhton.spo2 IS 'Độ bão hòa oxy ngoại vi, đơn vị: %.';
COMMENT ON COLUMN public.dauhieusinhton.mach IS 'Đơn vị: lần/phút.';
COMMENT ON COLUMN public.dauhieusinhton.nhip_tho IS 'Đơn vị: lần/phút.';
COMMENT ON COLUMN public.dauhieusinhton.huyet_ap_tam_thu IS 'Đơn vị: mmHg.';
COMMENT ON COLUMN public.dauhieusinhton.huyet_ap_tam_truong IS 'Đơn vị: mmHg.';

COMMENT ON COLUMN public.phienkhamman.diem_aas7 IS 'Điểm AAS7, từ 0 đến 105.';

COMMENT ON COLUMN public.chitiettonthuongcaptinh.kich_thuoc_max_mm IS 'Đơn vị: mm.';
COMMENT ON COLUMN public.chitiettonthuongcaptinh.kich_thuoc_min_mm IS 'Đơn vị: mm.';
COMMENT ON COLUMN public.chitiettonthuongcaptinh.kich_thuoc_dong_deu_mm IS 'Đơn vị: mm.';

COMMENT ON COLUMN public.phiennghiemphapkichthich.thoi_gian_ngung_histamine IS 'Đơn vị: ngày.';
COMMENT ON COLUMN public.phiennghiemphapkichthich.thoi_gian_ngung_corticoid IS 'Đơn vị: ngày.';
COMMENT ON COLUMN public.loainghiemphap.thoi_gian_chuan IS 'Quy ước: phút. NULL nếu chưa xác định.';
COMMENT ON COLUMN public.chitietketquanghiemphap.loai_nghiem_phap IS 'FK tới loainghiemphap.ma_nghiem_phap.';
COMMENT ON COLUMN public.chitietketquanghiemphap.don_vi_do IS 'Quy ước: diem, phut, degC, kg, nm.';

COMMENT ON COLUMN public.ketquacanlamsang.wbc IS 'Đơn vị: G/L';
COMMENT ON COLUMN public.ketquacanlamsang.crp IS 'Đơn vị: mg/L';
COMMENT ON COLUMN public.ketquacanlamsang.ige_toan_phan IS 'Đơn vị: IU/mL';
COMMENT ON COLUMN public.ketquacanlamsangcap.neu IS 'Đơn vị: G/L';
COMMENT ON COLUMN public.ketquacanlamsangcap.lym IS 'Đơn vị: G/L';
COMMENT ON COLUMN public.ketquacanlamsangcap.plt IS 'Đơn vị: G/L';
COMMENT ON COLUMN public.ketquacanlamsangcap.tryptase_cap IS 'Đơn vị: ng/mL';
COMMENT ON COLUMN public.ketquacanlamsangcap.tryptase_nen IS 'Đơn vị: ng/mL';
COMMENT ON COLUMN public.ketquacanlamsangcap.nlr IS 'Tỷ số NEU/LYM, tự tính.';
COMMENT ON COLUMN public.ketquacanlamsangcap.plr IS 'Tỷ số PLT/LYM, tự tính.';
COMMENT ON COLUMN public.ketquacanlamsangman.eo IS 'Đơn vị: G/L';
COMMENT ON COLUMN public.ketquacanlamsangman.ba_bach_cau IS 'Đơn vị: G/L';
COMMENT ON COLUMN public.ketquacanlamsangman.anti_tpo IS 'Đơn vị: IU/mL';
COMMENT ON COLUMN public.ketquacanlamsangman.tsh IS 'Đơn vị: micro-IU/mL';
COMMENT ON COLUMN public.ketquacanlamsangman.ft3 IS 'Đơn vị: pmol/L';
COMMENT ON COLUMN public.ketquacanlamsangman.ft4 IS 'Đơn vị: pmol/L';
COMMENT ON COLUMN public.ketquacanlamsangman.mau_lang_1h IS 'Đơn vị: mm';
COMMENT ON COLUMN public.ketquacanlamsangman.mau_lang_2h IS 'Đơn vị: mm';
COMMENT ON COLUMN public.ketquacanlamsangman.asst_duong_kinh_mm IS 'Đơn vị: mm';
INSERT INTO public.loainghiemphap (ten_nghiem_phap, phuong_phap_thuc_hien)
VALUES
    ('Da vẽ nổi', 'FricTest'),
    ('Mày đay cholinergic', 'Xe đạp lực kế'),
    ('Mày đay do nóng', 'TempTest'),
    ('Mày đay do lạnh - TempTest', 'TempTest'),
    ('Mày đay do lạnh - cục đá', 'Test cục đá'),
    ('Mày đay áp lực chậm', 'Treo tạ'),
    ('Mày đay do ánh sáng', 'UVA/UVB'),
    ('Mày đay do nước', 'Khăn ướt 35–37°C'),
    ('Căn nguyên khác', 'Ghi rõ tên test/phương pháp trong can_nguyen_khac_ten')
ON CONFLICT (ten_nghiem_phap) DO NOTHING;
-- Thời hạn phiên theo vai trò: nhân viên dùng máy chung ở phòng khám => ngắn (một ca);
-- bệnh nhân dùng app cá nhân, ghi nhật ký hằng ngày => dài.
INSERT INTO public.vaitro (ten_vai_tro, ten_hien_thi, mo_ta_vai_tro,
                           thoi_han_refresh_token, han_tuyet_doi_phien)
VALUES
    ('admin', 'Quản trị viên', 'Toàn quyền quản lý hệ thống',
        INTERVAL '2 hours', INTERVAL '8 hours'),
    ('bac_si', 'Bác sĩ', 'Khám bệnh, kê đơn, ghi nhận kết quả',
        INTERVAL '8 hours', INTERVAL '12 hours'),
    ('dieu_duong', 'Điều dưỡng', 'Hỗ trợ bác sĩ, ghi nhận dấu hiệu sinh tồn',
        INTERVAL '8 hours', INTERVAL '12 hours'),
    ('benh_nhan', 'Bệnh nhân', 'Xem hồ sơ, nhật ký theo dõi',
        INTERVAL '30 days', INTERVAL '90 days')
ON CONFLICT (ten_vai_tro) DO NOTHING;
ALTER TABLE public.phienkham
    ADD CONSTRAINT fk_phienkham_phong FOREIGN KEY (ma_phong_kham) REFERENCES public.phongkham (ma_phong_kham) ON DELETE RESTRICT;

ALTER TABLE public.chitiettonthuongsanphu
    ADD CONSTRAINT fk_sanphu_dacdiem FOREIGN KEY (ma_dac_diem_san_phu) REFERENCES public.dacdiemsanphu (ma_dac_diem_san_phu) ON DELETE RESTRICT;

ALTER TABLE public.danhgiamucdohoatdongbenh
    ADD CONSTRAINT fk_danhgia_nguoi FOREIGN KEY (ma_nguoi_danh_gia) REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT;

ALTER TABLE public.hosobenhan
    ADD CONSTRAINT uq_hoso_benhnhan UNIQUE (ma_ho_so, ma_benh_nhan);

ALTER TABLE public.nhatkyuashangngay
    ADD CONSTRAINT fk_nhatkyuashangngay_cung_benhnhan FOREIGN KEY (ma_ho_so_man, ma_benh_nhan) REFERENCES public.hosobenhan (ma_ho_so, ma_benh_nhan) ON DELETE RESTRICT;

ALTER TABLE public.nhatkyaashangngay
    ADD CONSTRAINT fk_nhatkyaashangngay_cung_benhnhan FOREIGN KEY (ma_ho_so_man, ma_benh_nhan) REFERENCES public.hosobenhan (ma_ho_so, ma_benh_nhan) ON DELETE RESTRICT;

ALTER TABLE public.dottonthuongda
    ADD CONSTRAINT fk_dottonthuongda_cung_benhnhan FOREIGN KEY (ma_ho_so_man, ma_benh_nhan) REFERENCES public.hosobenhan (ma_ho_so, ma_benh_nhan) ON DELETE RESTRICT;

ALTER TABLE public.chukytheodoiuas7
    ADD CONSTRAINT uq_chuky_benhnhan_ngay UNIQUE (ma_chu_ky, ma_benh_nhan, ngay_bat_dau);

ALTER TABLE public.nhatkyuashangngay
    ADD COLUMN ngay_bat_dau_chu_ky DATE GENERATED ALWAYS AS
    (ngay_cham_diem - (ngay_thu_may_trong_chu_ky::INTEGER - 1)) STORED;

ALTER TABLE public.nhatkyuashangngay
    ADD CONSTRAINT ck_uas_chuky_ngay CHECK ((ma_chu_ky IS NULL) = (ngay_thu_may_trong_chu_ky IS NULL));

ALTER TABLE public.nhatkyuashangngay
    ADD CONSTRAINT fk_uas_chuky_benhnhan_ngay FOREIGN KEY (ma_chu_ky, ma_benh_nhan, ngay_bat_dau_chu_ky) REFERENCES public.chukytheodoiuas7 (ma_chu_ky, ma_benh_nhan, ngay_bat_dau) ON DELETE RESTRICT;

ALTER TABLE public.nhatkyuashangngay
    ALTER COLUMN trang_thai_ngay SET NOT NULL;

ALTER TABLE public.nhatkyuashangngay
    ADD CONSTRAINT ck_uas_trangthai CHECK (trang_thai_ngay IN ('HOP_LE', 'KHONG_HOP_LE'));

CREATE VIEW public.v_chukytheodoiuas7 AS
SELECT c.*, (
    SELECT count(*)::SMALLINT FROM public.nhatkyuashangngay n
    WHERE n.ma_chu_ky = c.ma_chu_ky AND n.trang_thai_ngay = 'HOP_LE'
) AS so_ngay_hop_le
FROM public.chukytheodoiuas7 c;

ALTER TABLE public.vitritonthuong
    ADD CONSTRAINT uq_vitri_dot UNIQUE (ma_vi_tri_ton_thuong, ma_dot_ton_thuong_da);

ALTER TABLE public.anhchuptonthuong
    ADD CONSTRAINT ck_anh_vitri_can_dot CHECK (ma_vi_tri_ton_thuong IS NULL OR ma_dot_ton_thuong_da IS NOT NULL);

ALTER TABLE public.anhchuptonthuong
    ADD CONSTRAINT fk_anh_vitri_cung_dot FOREIGN KEY (ma_vi_tri_ton_thuong, ma_dot_ton_thuong_da) REFERENCES public.vitritonthuong (ma_vi_tri_ton_thuong, ma_dot_ton_thuong_da) ON DELETE RESTRICT;

ALTER TABLE public.phienkham
    ADD CONSTRAINT uq_phien_hoso UNIQUE (ma_phien_kham, ma_ho_so);

ALTER TABLE public.donthuoc
    ADD COLUMN ma_phien_kham BIGINT NOT NULL;

ALTER TABLE public.donthuoc
    ADD CONSTRAINT fk_donthuoc_phien_hoso FOREIGN KEY (ma_phien_kham, ma_ho_so) REFERENCES public.phienkham (ma_phien_kham, ma_ho_so) ON DELETE RESTRICT;

ALTER TABLE public.chitietdonthuoc
    ADD CONSTRAINT ck_ctdt_mot_thuoc CHECK ((ma_thuoc IS NOT NULL) <> (ten_thuoc_bo_sung IS NOT NULL));

ALTER TABLE public.chitietdonthuoc
    ADD CONSTRAINT ck_ctdt_ten_thuoc_bo_sung CHECK (btrim(ten_thuoc_bo_sung) <> '');

ALTER TABLE public.chitietdonthuoc
    ADD CONSTRAINT ck_ctdt_lieu_dung CHECK (btrim(lieu_dung) <> '');

ALTER TABLE public.chitietdonthuoc
    ADD CONSTRAINT ck_ctdt_thoi_gian_dung CHECK (btrim(thoi_gian_dung) <> '');

ALTER TABLE public.chitietdonthuoc
    ADD CONSTRAINT ck_ctdt_ma_ke_hoach_dieu_tri CHECK (btrim(ma_ke_hoach_dieu_tri) <> '');

ALTER TABLE public.nhatkyaashangngay
    ADD CONSTRAINT ck_aas_day_du_diem CHECK ((co_dot_sung_phu AND muc_kho_chiu IS NOT NULL AND han_che_hoat_dong IS NOT NULL AND anh_huong_ngoai_hinh IS NOT NULL AND do_nang_tong_the IS NOT NULL) OR (NOT co_dot_sung_phu AND muc_kho_chiu IS NULL AND han_che_hoat_dong IS NULL AND anh_huong_ngoai_hinh IS NULL AND do_nang_tong_the IS NULL));

ALTER TABLE public.ketquacanlamsang
    ADD COLUMN ma_subtype_cap BIGINT GENERATED ALWAYS AS (CASE WHEN loai_ket_qua_can_lam_sang = 'CAP' THEN ma_ket_qua_can_lam_sang END) STORED;

ALTER TABLE public.ketquacanlamsang
    ADD CONSTRAINT fk_kqcls_bat_buoc_cap FOREIGN KEY (ma_subtype_cap) REFERENCES public.ketquacanlamsangcap (ma_ket_qua_can_lam_sang) DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE public.ketquacanlamsang
    ADD COLUMN ma_subtype_man BIGINT GENERATED ALWAYS AS (CASE WHEN loai_ket_qua_can_lam_sang = 'MAN' THEN ma_ket_qua_can_lam_sang END) STORED;

ALTER TABLE public.ketquacanlamsang
    ADD CONSTRAINT fk_kqcls_bat_buoc_man FOREIGN KEY (ma_subtype_man) REFERENCES public.ketquacanlamsangman (ma_ket_qua_can_lam_sang) DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE public.benhanmaydayman
    ADD CONSTRAINT ck_detail_may_day_cam_ung_khac CHECK (((may_day_cam_ung_khac IS TRUE) AND may_day_cam_ung_khac_ghi_ro IS NOT NULL AND btrim(may_day_cam_ung_khac_ghi_ro) <> '') OR (NOT (may_day_cam_ung_khac IS TRUE) AND may_day_cam_ung_khac_ghi_ro IS NULL));

ALTER TABLE public.tiensubanthan
    ADD CONSTRAINT ck_detail_tien_su_tuyen_giap CHECK (((tien_su_tuyen_giap IS TRUE) AND tien_su_tuyen_giap_ghi_ro IS NOT NULL AND btrim(tien_su_tuyen_giap_ghi_ro) <> '') OR (NOT (tien_su_tuyen_giap IS TRUE) AND tien_su_tuyen_giap_ghi_ro IS NULL));

ALTER TABLE public.tiensubanthan
    ADD CONSTRAINT ck_detail_tien_su_tu_mien CHECK (((tien_su_tu_mien IS TRUE) AND tien_su_tu_mien_ghi_ro IS NOT NULL AND btrim(tien_su_tu_mien_ghi_ro) <> '') OR (NOT (tien_su_tu_mien IS TRUE) AND tien_su_tu_mien_ghi_ro IS NULL));

ALTER TABLE public.tiensubanthan
    ADD CONSTRAINT ck_detail_tien_su_phan_ve CHECK (((tien_su_phan_ve IS TRUE) AND tien_su_phan_ve_ghi_ro IS NOT NULL AND btrim(tien_su_phan_ve_ghi_ro) <> '') OR (NOT (tien_su_phan_ve IS TRUE) AND tien_su_phan_ve_ghi_ro IS NULL));

ALTER TABLE public.tiensubanthan
    ADD CONSTRAINT ck_detail_tien_su_viem_nhiem_man CHECK (((tien_su_viem_nhiem_man IS TRUE) AND tien_su_viem_nhiem_man_ghi_ro IS NOT NULL AND btrim(tien_su_viem_nhiem_man_ghi_ro) <> '') OR (NOT (tien_su_viem_nhiem_man IS TRUE) AND tien_su_viem_nhiem_man_ghi_ro IS NULL));

ALTER TABLE public.tiensubanthan
    ADD CONSTRAINT ck_detail_tien_su_benh_khac CHECK (((tien_su_benh_khac IS TRUE) AND tien_su_benh_khac_ghi_ro IS NOT NULL AND btrim(tien_su_benh_khac_ghi_ro) <> '') OR (NOT (tien_su_benh_khac IS TRUE) AND tien_su_benh_khac_ghi_ro IS NULL));

ALTER TABLE public.phienkhamman
    ADD CONSTRAINT ck_detail_phu_vi_tri_khac CHECK (((phu_vi_tri_khac IS TRUE) AND phu_vi_tri_khac_ghi_ro IS NOT NULL AND btrim(phu_vi_tri_khac_ghi_ro) <> '') OR (NOT (phu_vi_tri_khac IS TRUE) AND phu_vi_tri_khac_ghi_ro IS NULL));

ALTER TABLE public.phienkhamman
    ADD CONSTRAINT ck_detail_phienkhamman_bat_thuong_co_quan_khac CHECK (((bat_thuong_co_quan_khac IS TRUE) AND bat_thuong_co_quan_khac_ghi_ro IS NOT NULL AND btrim(bat_thuong_co_quan_khac_ghi_ro) <> '') OR (NOT (bat_thuong_co_quan_khac IS TRUE) AND bat_thuong_co_quan_khac_ghi_ro IS NULL));

ALTER TABLE public.hosobenhan
    ADD CONSTRAINT ck_hoso_giadinh_detail CHECK (((tien_su_gia_dinh IS NOT DISTINCT FROM 'Co') AND tien_su_gia_dinh_ghi_ro IS NOT NULL AND btrim(tien_su_gia_dinh_ghi_ro) <> '') OR (NOT (tien_su_gia_dinh IS NOT DISTINCT FROM 'Co') AND tien_su_gia_dinh_ghi_ro IS NULL));

ALTER TABLE public.chidanngungthuoc
    ADD CONSTRAINT ck_ngung_mucdich_detail CHECK (((muc_dich IS NOT DISTINCT FROM 'Khac') AND muc_dich_khac_ghi_ro IS NOT NULL AND btrim(muc_dich_khac_ghi_ro) <> '') OR (NOT (muc_dich IS NOT DISTINCT FROM 'Khac') AND muc_dich_khac_ghi_ro IS NULL));

ALTER TABLE public.dottonthuongda
    ADD CONSTRAINT ck_dottonthuongda_hoancanh CHECK (((hoan_canh_xuat_hien IS NOT DISTINCT FROM 'Khac') AND hoan_canh_xuat_hien_khac IS NOT NULL AND btrim(hoan_canh_xuat_hien_khac) <> '') OR (NOT (hoan_canh_xuat_hien IS NOT DISTINCT FROM 'Khac') AND hoan_canh_xuat_hien_khac IS NULL));

ALTER TABLE public.vitritonthuong
    ADD CONSTRAINT ck_vitritonthuong_hoancanh CHECK (((hoan_canh_xuat_hien IS NOT DISTINCT FROM 'Khac') AND hoan_canh_xuat_hien_khac IS NOT NULL AND btrim(hoan_canh_xuat_hien_khac) <> '') OR (NOT (hoan_canh_xuat_hien IS NOT DISTINCT FROM 'Khac') AND hoan_canh_xuat_hien_khac IS NULL));

ALTER TABLE public.chitiettonthuongcaptinh
    ADD CONSTRAINT ck_dang_tonthuong_khac CHECK (((dang_ton_thuong IS NOT DISTINCT FROM 'Khac') AND dang_ton_thuong_khac IS NOT NULL AND btrim(dang_ton_thuong_khac) <> '') OR (NOT (dang_ton_thuong IS NOT DISTINCT FROM 'Khac') AND dang_ton_thuong_khac IS NULL));

ALTER TABLE public.hoancanhkhoiphatdiung
    ADD CONSTRAINT ck_hoancanh_thuc_an_tiensu CHECK (((thuc_an_tung_bi IS TRUE) AND thuc_an_tien_su_ghi_ro IS NOT NULL AND btrim(thuc_an_tien_su_ghi_ro) <> '') OR (NOT (thuc_an_tung_bi IS TRUE) AND thuc_an_tien_su_ghi_ro IS NULL));

ALTER TABLE public.hoancanhkhoiphatdiung
    ADD CONSTRAINT ck_hoancanh_thuoc_tiensu CHECK (((thuoc_tung_bi IS TRUE) AND thuoc_tien_su_ghi_ro IS NOT NULL AND btrim(thuoc_tien_su_ghi_ro) <> '') OR (NOT (thuoc_tung_bi IS TRUE) AND thuoc_tien_su_ghi_ro IS NULL));

ALTER TABLE public.hoancanhkhoiphatdiung
    ADD CONSTRAINT ck_hoancanh_con_trung_tiensu CHECK (((con_trung_tung_bi IS TRUE) AND con_trung_tien_su_ghi_ro IS NOT NULL AND btrim(con_trung_tien_su_ghi_ro) <> '') OR (NOT (con_trung_tung_bi IS TRUE) AND con_trung_tien_su_ghi_ro IS NULL));

ALTER TABLE public.hoancanhkhoiphatdiung
    ADD CONSTRAINT ck_hoancanh_khac_tiensu CHECK (((khac_tung_bi IS TRUE) AND khac_tien_su_ghi_ro IS NOT NULL AND btrim(khac_tien_su_ghi_ro) <> '') OR (NOT (khac_tung_bi IS TRUE) AND khac_tien_su_ghi_ro IS NULL));

ALTER TABLE public.donthuoc
    ADD CONSTRAINT ck_donthuoc_ngung_detail CHECK (((ngung_thuoc_lan_sau IS TRUE) AND thuoc_can_ngung_truoc_tai_kham IS NOT NULL AND btrim(thuoc_can_ngung_truoc_tai_kham) <> '') OR (NOT (ngung_thuoc_lan_sau IS TRUE) AND thuoc_can_ngung_truoc_tai_kham IS NULL));

ALTER TABLE public.loainghiemphap
    ADD COLUMN la_can_nguyen_khac BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.loainghiemphap
    ADD CONSTRAINT uq_nghiemphap_phanloai UNIQUE (ma_nghiem_phap, la_can_nguyen_khac);

UPDATE public.loainghiemphap SET la_can_nguyen_khac = TRUE WHERE ten_nghiem_phap = 'Căn nguyên khác';

ALTER TABLE public.chitietketquanghiemphap
    ADD COLUMN la_can_nguyen_khac BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.chitietketquanghiemphap
    ADD CONSTRAINT fk_kqnp_phanloai FOREIGN KEY (loai_nghiem_phap, la_can_nguyen_khac) REFERENCES public.loainghiemphap (ma_nghiem_phap, la_can_nguyen_khac) ON DELETE RESTRICT;

ALTER TABLE public.chitietketquanghiemphap
    ADD CONSTRAINT ck_kqnp_can_nguyen_detail CHECK (((la_can_nguyen_khac IS TRUE) AND can_nguyen_khac_ten IS NOT NULL AND btrim(can_nguyen_khac_ten) <> '') OR (NOT (la_can_nguyen_khac IS TRUE) AND can_nguyen_khac_ten IS NULL));

CREATE TRIGGER trg_benhanmaydaycap_cap_nhat BEFORE UPDATE ON public.benhanmaydaycap FOR EACH ROW EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian();

CREATE TRIGGER trg_nhatkyuashangngay_cap_nhat BEFORE UPDATE ON public.nhatkyuashangngay FOR EACH ROW EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian();

CREATE TRIGGER trg_sanglocbaodongdo_cap_nhat
    BEFORE UPDATE ON public.sanglocbaodongdo FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian();

CREATE INDEX idx_sanglocbaodongdo_benhnhan
    ON public.sanglocbaodongdo (ma_benh_nhan)
    WHERE ma_benh_nhan IS NOT NULL;

CREATE INDEX idx_sanglocbaodongdo_nguyco_thoigian
    ON public.sanglocbaodongdo (thoi_diem_hoan_tat DESC)
    WHERE co_nguy_co_phan_ve;

COMMENT ON TABLE public.sanglocbaodongdo IS
    'Mỗi dòng là một lượt sàng lọc báo động đỏ đã hoàn tất trước đăng nhập hoặc trước bước định danh.';

COMMENT ON COLUMN public.sanglocbaodongdo.ma_phien_ung_dung IS
    'Mã UUID duy nhất để ứng dụng gửi lại an toàn khi retry cùng một lượt sàng lọc.';

COMMENT ON COLUMN public.sanglocbaodongdo.da_nhan_nut_goi_cap_cuu IS
    'Chỉ ghi nhận thao tác yêu cầu mở cuộc gọi; không khẳng định cuộc gọi đã kết nối.';

COMMENT ON COLUMN public.sanglocbaodongdo.co_kho_tho_kho_khe_nghen_hong IS
    'Khó thở, thở khò khè hoặc cảm giác nghẹn họng.';

COMMENT ON COLUMN public.sanglocbaodongdo.co_chong_mat_tuc_nguc_sap_ngat IS
    'Chóng mặt, xây xẩm mặt mày, tức ngực hoặc cảm thấy sắp ngất.';

COMMENT ON COLUMN public.sanglocbaodongdo.co_sung_moi_luoi_co_hong IS
    'Sưng nề nhanh ở môi, lưỡi hoặc cổ họng.';

COMMENT ON COLUMN public.sanglocbaodongdo.co_dau_bung_non_lien_tuc IS
    'Đau bụng quặn hoặc nôn mửa liên tục.';

CREATE TRIGGER trg_nhatkyaashangngay_cap_nhat BEFORE UPDATE ON public.nhatkyaashangngay FOR EACH ROW EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian();

CREATE TRIGGER trg_ketquaproms_cap_nhat BEFORE UPDATE ON public.ketquaproms FOR EACH ROW EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian();

CREATE INDEX idx_danhgiamucdohoatdongbenh_ma_nguoi_danh_gia ON public.danhgiamucdohoatdongbenh (ma_nguoi_danh_gia);

CREATE INDEX idx_donthuoc_ma_phien_kham ON public.donthuoc (ma_phien_kham);

CREATE INDEX idx_chitiettonthuongsanphu_ma_dac_diem_san_phu ON public.chitiettonthuongsanphu (ma_dac_diem_san_phu);

CREATE INDEX idx_hosobenhan_subtype_cap ON public.hosobenhan (ma_subtype_cap) WHERE ma_subtype_cap IS NOT NULL;

CREATE INDEX idx_hosobenhan_subtype_man ON public.hosobenhan (ma_subtype_man) WHERE ma_subtype_man IS NOT NULL;

CREATE INDEX idx_phienkham_subtype_cap ON public.phienkham (ma_subtype_cap) WHERE ma_subtype_cap IS NOT NULL;

CREATE INDEX idx_phienkham_subtype_man ON public.phienkham (ma_subtype_man) WHERE ma_subtype_man IS NOT NULL;

CREATE INDEX idx_ketquacanlamsang_subtype_cap ON public.ketquacanlamsang (ma_subtype_cap) WHERE ma_subtype_cap IS NOT NULL;

CREATE INDEX idx_ketquacanlamsang_subtype_man ON public.ketquacanlamsang (ma_subtype_man) WHERE ma_subtype_man IS NOT NULL;

COMMENT ON COLUMN public.chitietdonthuoc.ma_ke_hoach_dieu_tri IS 'Mã tham chiếu kế hoạch từ hệ thống ngoài, không phải FK nội bộ; NULL nếu không sử dụng.';

COMMENT ON COLUMN public.danhgiamucdohoatdongbenh.ma_nguoi_danh_gia IS 'Người thực hiện đánh giá, tham chiếu nguoi; có thể là nhân viên hoặc bệnh nhân.';

COMMENT ON VIEW public.v_chukytheodoiuas7 IS 'Đọc chu kỳ kèm số ngày HOP_LE tính trực tiếp từ nhật ký. Không ghi so_ngay_hop_le vào bảng chu kỳ.';

COMMENT ON COLUMN public.chitietketquanghiemphap.la_can_nguyen_khac IS 'Phải khớp danh mục loại nghiệm pháp; TRUE bắt buộc can_nguyen_khac_ten.';


-- ===== Phiên đăng nhập & refresh token =====

CREATE INDEX idx_phien_dang_nhap_tai_khoan ON public.phiendangnhap (ma_tai_khoan);
CREATE INDEX idx_phien_dang_nhap_nguoi_thu_hoi ON public.phiendangnhap (ma_nguoi_thu_hoi);
CREATE INDEX idx_phien_dang_nhap_het_han ON public.phiendangnhap (thoi_diem_het_han);
CREATE INDEX idx_refresh_token_phien ON public.refreshtoken (ma_phien_dang_nhap);
-- Mỗi phiên chỉ có ĐÚNG MỘT token chưa dùng (kể cả khi token đó đã hết hạn).
CREATE UNIQUE INDEX uq_refresh_token_chua_su_dung
    ON public.refreshtoken (ma_phien_dang_nhap)
    WHERE thoi_diem_da_su_dung IS NULL;

-- ----- Hàm, trigger, view, seed quyền cho phiên đăng nhập -----
-- Thứ tự khóa thống nhất ở mọi luồng: taikhoan -> phiendangnhap -> refreshtoken.
-- Mọi hàm dùng clock_timestamp() để thời điểm thu hồi/sử dụng không nhỏ hơn
-- thời điểm tạo khi cùng chạy trong một transaction.

-- Khóa tài khoản hoặc đổi mật khẩu => thu hồi mọi phiên của tài khoản.
-- Khi người dùng tự đổi mật khẩu, backend tạo lại phiên mới cho thiết bị hiện tại.
CREATE OR REPLACE FUNCTION public.fn_thu_hoi_phien_theo_tai_khoan()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_ly_do TEXT;
BEGIN
    IF OLD.trang_thai_hoat_dong AND NOT NEW.trang_thai_hoat_dong THEN
        v_ly_do := 'KHOA_TAI_KHOAN';
    ELSIF NEW.mat_khau_ma_hoa IS DISTINCT FROM OLD.mat_khau_ma_hoa THEN
        v_ly_do := 'DOI_MAT_KHAU';
    ELSE
        RETURN NEW;
    END IF;

    UPDATE public.phiendangnhap
    SET thoi_diem_thu_hoi = clock_timestamp(), ly_do_thu_hoi = v_ly_do
    WHERE ma_tai_khoan = NEW.ma_tai_khoan AND thoi_diem_thu_hoi IS NULL;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_taikhoan_thu_hoi_phien
    AFTER UPDATE OF trang_thai_hoat_dong, mat_khau_ma_hoa ON public.taikhoan
    FOR EACH ROW EXECUTE FUNCTION public.fn_thu_hoi_phien_theo_tai_khoan();

-- Đăng nhập thành công: tạo phiên + token đầu tiên. Thời hạn lấy theo vai trò.
CREATE OR REPLACE FUNCTION public.fn_tao_phien_dang_nhap(
    p_ma_tai_khoan BIGINT,
    p_token_hash   BYTEA,
    p_nen_tang     TEXT,
    p_ten_thiet_bi TEXT DEFAULT NULL,
    p_ip           INET DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_thoi_han   INTERVAL;
    v_tuyet_doi  INTERVAL;
    v_ma_phien   BIGINT;
    v_bay_gio    TIMESTAMPTZ;
BEGIN
    IF p_nen_tang IS NULL THEN
        RAISE EXCEPTION 'Phải truyền nền tảng: ANDROID, IOS hoặc WEB';
    END IF;

    -- FOR SHARE: lệnh khóa tài khoản chạy đồng thời phải chờ phiên này commit rồi
    -- trigger mới thu hồi, nên không lọt phiên mới của tài khoản vừa bị khóa.
    SELECT v.thoi_han_refresh_token, v.han_tuyet_doi_phien
    INTO v_thoi_han, v_tuyet_doi
    FROM public.taikhoan t
    JOIN public.vaitro v ON v.ma_vai_tro = t.ma_vai_tro
    WHERE t.ma_tai_khoan = p_ma_tai_khoan AND t.trang_thai_hoat_dong
    FOR SHARE OF t;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Tài khoản % không tồn tại hoặc đã bị khóa', p_ma_tai_khoan;
    END IF;

    v_bay_gio := clock_timestamp();

    INSERT INTO public.phiendangnhap
        (ma_tai_khoan, nen_tang, ten_thiet_bi, dia_chi_ip_cuoi,
         thoi_diem_tao, thoi_diem_hoat_dong_cuoi, thoi_diem_het_han)
    VALUES
        (p_ma_tai_khoan, p_nen_tang, p_ten_thiet_bi, p_ip,
         v_bay_gio, v_bay_gio, v_bay_gio + v_tuyet_doi)
    RETURNING ma_phien_dang_nhap INTO v_ma_phien;

    INSERT INTO public.refreshtoken (ma_phien_dang_nhap, token_hash, thoi_diem_het_han)
    VALUES (v_ma_phien, p_token_hash, v_bay_gio + v_thoi_han);

    RETURN v_ma_phien;
END;
$$;

-- Làm mới token (xoay vòng). Trả về: OK | KHONG_HOP_LE | DA_THU_HOI | HET_HAN | TAI_SU_DUNG.
-- KHÔNG raise lỗi: nếu raise thì transaction rollback và lệnh thu hồi phiên
-- khi phát hiện tái sử dụng bị mất. Backend phải COMMIT với mọi kết quả,
-- và chỉ trả token mới cho client sau khi commit thành công.
CREATE OR REPLACE FUNCTION public.fn_lam_moi_refresh_token(
    p_hash_cu   BYTEA,
    p_hash_moi  BYTEA,
    p_ip        INET DEFAULT NULL,
    p_an_han    INTERVAL DEFAULT INTERVAL '30 seconds'
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    v_token     public.refreshtoken%ROWTYPE;
    v_phien     public.phiendangnhap%ROWTYPE;
    v_thoi_han  INTERVAL;
    v_ma_truoc  BIGINT;
    v_bay_gio   TIMESTAMPTZ := clock_timestamp();
BEGIN
    -- Khóa PHIÊN trước rồi mới đọc token: mọi thao tác ghi lên token của một phiên
    -- đều đi qua khóa này, nên hai request refresh đồng thời được xếp hàng.
    SELECT p.* INTO v_phien
    FROM public.phiendangnhap p
    WHERE p.ma_phien_dang_nhap = (
        SELECT r.ma_phien_dang_nhap FROM public.refreshtoken r
        WHERE r.token_hash = p_hash_cu
    )
    FOR UPDATE;
    IF NOT FOUND THEN
        RETURN 'KHONG_HOP_LE';
    END IF;

    SELECT * INTO v_token FROM public.refreshtoken WHERE token_hash = p_hash_cu;
    IF NOT FOUND THEN
        RETURN 'KHONG_HOP_LE';  -- vừa bị job dọn dẹp xóa
    END IF;

    IF v_phien.thoi_diem_thu_hoi IS NOT NULL THEN
        RETURN 'DA_THU_HOI';
    END IF;

    -- Đọc taikhoan không cần khóa: trigger khóa tài khoản phải chờ khóa phiên ở trên
    -- được nhả rồi mới thu hồi phiên, nên token cấp ra lúc này cũng bị vô hiệu theo.
    SELECT v.thoi_han_refresh_token INTO v_thoi_han
    FROM public.taikhoan t
    JOIN public.vaitro v ON v.ma_vai_tro = t.ma_vai_tro
    WHERE t.ma_tai_khoan = v_phien.ma_tai_khoan AND t.trang_thai_hoat_dong;
    IF NOT FOUND THEN
        RETURN 'DA_THU_HOI';
    END IF;

    IF v_phien.thoi_diem_het_han <= v_bay_gio THEN
        RETURN 'HET_HAN';
    END IF;

    IF v_token.thoi_diem_da_su_dung IS NULL THEN
        -- Trường hợp bình thường: token hiện hành.
        IF v_token.thoi_diem_het_han <= v_bay_gio THEN
            RETURN 'HET_HAN';
        END IF;
        UPDATE public.refreshtoken SET thoi_diem_da_su_dung = v_bay_gio
        WHERE ma_refresh_token = v_token.ma_refresh_token;
        v_ma_truoc := v_token.ma_refresh_token;
    ELSE
        -- Token đã dùng rồi mà bị gửi lại.
        SELECT ma_refresh_token INTO v_ma_truoc
        FROM public.refreshtoken
        WHERE ma_token_truoc = v_token.ma_refresh_token
          AND thoi_diem_da_su_dung IS NULL;

        IF v_ma_truoc IS NOT NULL
           AND v_bay_gio - v_token.thoi_diem_da_su_dung <= p_an_han THEN
            -- Ân hạn: client mất phản hồi của lần refresh trước. Hủy token kế tiếp
            -- (chưa ai dùng) rồi cấp token mới nối tiếp nó.
            UPDATE public.refreshtoken SET thoi_diem_da_su_dung = v_bay_gio
            WHERE ma_refresh_token = v_ma_truoc;
        ELSE
            -- Tái sử dụng thật: token đã bị sao chép => thu hồi cả phiên.
            UPDATE public.phiendangnhap
            SET thoi_diem_thu_hoi = v_bay_gio, ly_do_thu_hoi = 'TAI_SU_DUNG'
            WHERE ma_phien_dang_nhap = v_phien.ma_phien_dang_nhap;
            RETURN 'TAI_SU_DUNG';
        END IF;
    END IF;

    -- Hạn trượt (idle timeout) theo vai trò, không vượt hạn tuyệt đối của phiên.
    INSERT INTO public.refreshtoken
        (ma_phien_dang_nhap, ma_token_truoc, token_hash, thoi_diem_het_han)
    VALUES
        (v_phien.ma_phien_dang_nhap, v_ma_truoc, p_hash_moi,
         LEAST(v_bay_gio + v_thoi_han, v_phien.thoi_diem_het_han));

    UPDATE public.phiendangnhap
    SET thoi_diem_hoat_dong_cuoi = v_bay_gio,
        dia_chi_ip_cuoi = coalesce(p_ip, dia_chi_ip_cuoi)
    WHERE ma_phien_dang_nhap = v_phien.ma_phien_dang_nhap;

    RETURN 'OK';
END;
$$;

-- Chính chủ luôn được thu hồi phiên của mình; người khác phải có quyền
-- THU_HOI_PHIEN_DANG_NHAP (VD: admin thu hồi giúp khi bệnh nhân gọi báo mất máy).
CREATE OR REPLACE FUNCTION public.fn_kiem_tra_quyen_thu_hoi(
    p_ma_tai_khoan      BIGINT,
    p_ma_nguoi_thu_hoi  BIGINT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_ma_nguoi_thu_hoi IS NULL THEN
        RAISE EXCEPTION 'Thu hồi thủ công phải ghi nhận người thu hồi';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.taikhoan
        WHERE ma_tai_khoan = p_ma_tai_khoan AND ma_nguoi = p_ma_nguoi_thu_hoi
    ) THEN
        RETURN;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.taikhoan t
        JOIN public.vaitroquyenhan vq ON vq.ma_vai_tro = t.ma_vai_tro
        JOIN public.quyenhan q ON q.ma_quyen_han = vq.ma_quyen_han
        WHERE t.ma_nguoi = p_ma_nguoi_thu_hoi
          AND t.trang_thai_hoat_dong
          AND q.ten_quyen_han = 'THU_HOI_PHIEN_DANG_NHAP'
    ) THEN
        RAISE EXCEPTION 'Người % không có quyền thu hồi phiên của tài khoản %',
            p_ma_nguoi_thu_hoi, p_ma_tai_khoan;
    END IF;
END;
$$;

-- Thu hồi một phiên: đăng xuất, báo mất thiết bị, hoặc quản trị thu hồi.
-- Điều kiện ma_tai_khoan chặn việc truyền mã phiên của người khác (IDOR).
CREATE OR REPLACE FUNCTION public.fn_thu_hoi_phien(
    p_ma_phien          BIGINT,
    p_ma_tai_khoan      BIGINT,
    p_ly_do             TEXT,
    p_ma_nguoi_thu_hoi  BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_ly_do IS NULL OR p_ly_do NOT IN ('DANG_XUAT', 'MAT_THIET_BI', 'QUAN_TRI') THEN
        RAISE EXCEPTION 'Lý do % không dùng cho thu hồi thủ công', p_ly_do;
    END IF;
    PERFORM public.fn_kiem_tra_quyen_thu_hoi(p_ma_tai_khoan, p_ma_nguoi_thu_hoi);

    UPDATE public.phiendangnhap
    SET thoi_diem_thu_hoi = clock_timestamp(),
        ly_do_thu_hoi     = p_ly_do,
        ma_nguoi_thu_hoi  = p_ma_nguoi_thu_hoi
    WHERE ma_phien_dang_nhap = p_ma_phien
      AND ma_tai_khoan = p_ma_tai_khoan
      AND thoi_diem_thu_hoi IS NULL;
    RETURN FOUND;
END;
$$;

-- Đăng xuất khỏi mọi thiết bị (p_giu_phien = phiên hiện tại nếu muốn giữ lại).
CREATE OR REPLACE FUNCTION public.fn_thu_hoi_moi_phien(
    p_ma_tai_khoan      BIGINT,
    p_ly_do             TEXT,
    p_ma_nguoi_thu_hoi  BIGINT,
    p_giu_phien         BIGINT DEFAULT NULL
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_so_phien INTEGER;
BEGIN
    IF p_ly_do IS NULL OR p_ly_do NOT IN ('DANG_XUAT', 'MAT_THIET_BI', 'QUAN_TRI') THEN
        RAISE EXCEPTION 'Lý do % không dùng cho thu hồi thủ công', p_ly_do;
    END IF;
    PERFORM public.fn_kiem_tra_quyen_thu_hoi(p_ma_tai_khoan, p_ma_nguoi_thu_hoi);

    UPDATE public.phiendangnhap
    SET thoi_diem_thu_hoi = clock_timestamp(),
        ly_do_thu_hoi     = p_ly_do,
        ma_nguoi_thu_hoi  = p_ma_nguoi_thu_hoi
    WHERE ma_tai_khoan = p_ma_tai_khoan
      AND thoi_diem_thu_hoi IS NULL
      AND ma_phien_dang_nhap IS DISTINCT FROM p_giu_phien;
    GET DIAGNOSTICS v_so_phien = ROW_COUNT;
    RETURN v_so_phien;
END;
$$;

-- Dùng cho API nhạy cảm: access token mang claim sid = ma_phien_dang_nhap;
-- kiểm tra để phiên vừa bị thu hồi không còn đọc được hồ sơ trong lúc access token chưa hết hạn.
CREATE OR REPLACE FUNCTION public.fn_phien_con_hieu_luc(p_ma_phien BIGINT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.phiendangnhap p
        JOIN public.taikhoan t ON t.ma_tai_khoan = p.ma_tai_khoan
        WHERE p.ma_phien_dang_nhap = p_ma_phien
          AND p.thoi_diem_thu_hoi IS NULL
          AND p.thoi_diem_het_han > clock_timestamp()
          AND t.trang_thai_hoat_dong
    );
$$;

-- Job định kỳ: chỉ xóa token của phiên ĐÃ ĐÓNG (thu hồi hoặc quá hạn tuyệt đối) quá p_giu_lai.
-- Phiên còn sống giữ đủ lịch sử token đã dùng để còn phát hiện tái sử dụng.
-- Không xóa dòng phiendangnhap: giữ để truy vết ai đăng nhập từ đâu.
CREATE OR REPLACE FUNCTION public.fn_don_dep_refresh_token(
    p_giu_lai INTERVAL DEFAULT INTERVAL '7 days'
)
RETURNS INTEGER
LANGUAGE sql
AS $$
    WITH da_xoa AS (
        DELETE FROM public.refreshtoken r
        USING public.phiendangnhap p
        WHERE p.ma_phien_dang_nhap = r.ma_phien_dang_nhap
          AND (p.thoi_diem_thu_hoi < clock_timestamp() - p_giu_lai
               OR p.thoi_diem_het_han < clock_timestamp() - p_giu_lai)
        RETURNING 1
    )
    SELECT count(*)::INTEGER FROM da_xoa;
$$;

-- Danh sách thiết bị đang đăng nhập (màn hình "Quản lý thiết bị").
CREATE VIEW public.v_phiendangnhap_hieu_luc AS
SELECT p.ma_phien_dang_nhap, p.ma_tai_khoan, p.nen_tang, p.ten_thiet_bi,
       p.thoi_diem_tao, p.thoi_diem_hoat_dong_cuoi, p.dia_chi_ip_cuoi,
       p.thoi_diem_het_han
FROM public.phiendangnhap p
WHERE p.thoi_diem_thu_hoi IS NULL
  AND p.thoi_diem_het_han > clock_timestamp()
  AND EXISTS (
      SELECT 1 FROM public.refreshtoken r
      WHERE r.ma_phien_dang_nhap = p.ma_phien_dang_nhap
        AND r.thoi_diem_da_su_dung IS NULL
        AND r.thoi_diem_het_han > clock_timestamp()
  );

INSERT INTO public.quyenhan (ten_quyen_han, nhom_quyen, mo_ta)
VALUES ('THU_HOI_PHIEN_DANG_NHAP', 'Xác thực',
        'Thu hồi phiên đăng nhập của tài khoản khác (mất thiết bị, nghỉ việc).')
ON CONFLICT (ten_quyen_han) DO NOTHING;

INSERT INTO public.vaitroquyenhan (ma_vai_tro, ma_quyen_han)
SELECT v.ma_vai_tro, q.ma_quyen_han
FROM public.vaitro v, public.quyenhan q
WHERE v.ten_vai_tro = 'admin' AND q.ten_quyen_han = 'THU_HOI_PHIEN_DANG_NHAP'
ON CONFLICT (ma_vai_tro, ma_quyen_han) DO NOTHING;

COMMENT ON TABLE public.phiendangnhap IS 'Mỗi lần đăng nhập trên một thiết bị tạo một phiên; thu hồi phiên để chặn mọi refresh token của phiên. Không nhầm với sanglocbaodongdo.ma_phien_ung_dung.';
COMMENT ON TABLE public.refreshtoken IS 'Lịch sử refresh token của phiên, hỗ trợ xoay vòng và phát hiện token cũ bị dùng lại; chỉ lưu hash.';
COMMENT ON COLUMN public.vaitro.thoi_han_refresh_token IS 'Hạn trượt của refresh token (idle timeout) cho vai trò.';
COMMENT ON COLUMN public.vaitro.han_tuyet_doi_phien IS 'Phiên không được kéo dài quá mốc này kể từ lúc đăng nhập, dù xoay vòng.';
COMMENT ON COLUMN public.phiendangnhap.nen_tang IS 'ANDROID, IOS hoặc WEB. NULL chỉ ở phiên tạo trước migration 02; fn_tao_phien_dang_nhap bắt buộc truyền.';
COMMENT ON COLUMN public.phiendangnhap.thoi_diem_hoat_dong_cuoi IS 'Lần refresh gần nhất; cập nhật bởi fn_lam_moi_refresh_token.';
COMMENT ON COLUMN public.phiendangnhap.thoi_diem_het_han IS 'Hạn tuyệt đối = thoi_diem_tao + vaitro.han_tuyet_doi_phien; hết mốc này bắt buộc đăng nhập lại.';
COMMENT ON COLUMN public.phiendangnhap.ma_nguoi_thu_hoi IS 'Người thu hồi thủ công; NULL khi hệ thống tự thu hồi (tái sử dụng, khóa tài khoản, đổi mật khẩu).';
COMMENT ON COLUMN public.refreshtoken.token_hash IS '32 byte SHA-256 của refresh token ngẫu nhiên mạnh; không lưu token gốc.';
COMMENT ON COLUMN public.refreshtoken.ma_token_truoc IS 'Token mà token này thay thế khi xoay vòng; dùng cho ân hạn khi client mất phản hồi.';
COMMENT ON COLUMN public.refreshtoken.thoi_diem_da_su_dung IS 'Thời điểm đã dùng token để refresh; NULL = token hiện hành. Gửi lại token đã dùng => tái sử dụng.';
COMMENT ON VIEW public.v_phiendangnhap_hieu_luc IS 'Thiết bị đang đăng nhập: chưa thu hồi, chưa quá hạn tuyệt đối, còn token hiện hành chưa hết hạn.';
-- ----- Hết phần phiên đăng nhập -----


-- ===== Quên mật khẩu (makhoiphuc) =====

-- Mỗi tài khoản chỉ có MỘT mã còn hiệu lực (chưa dùng, chưa bị vô hiệu).
CREATE UNIQUE INDEX uq_ma_khoi_phuc_con_hieu_luc
    ON public.makhoiphuc (ma_tai_khoan)
    WHERE thoi_diem_su_dung IS NULL AND thoi_diem_vo_hieu IS NULL;
CREATE INDEX idx_ma_khoi_phuc_tai_khoan_thoi_diem
    ON public.makhoiphuc (ma_tai_khoan, thoi_diem_tao);

-- Bước 1 (forgot-password): tạo mã cho tài khoản theo TÊN ĐĂNG NHẬP (số điện thoại không
-- UNIQUE vì người thân dùng chung). Backend sinh OTP ngẫu nhiên, tính HMAC-SHA256(khóa bí mật
-- của server, OTP) rồi truyền 32 byte vào đây. KHÔNG dùng SHA-256 trần: OTP 6 số dò ra ngay.
-- ket_qua: OK | KHONG_TIM_THAY | CHO_GUI_LAI | QUA_GIOI_HAN. Khi OK, gửi mã qua kenh tới dia_chi_gui.
-- API nên trả CÙNG một thông báo cho mọi kết quả để không lộ tài khoản nào tồn tại.
-- Kênh: hiện chỉ SMS (lấy nguoi.so_dien_thoai). EMAIL sẵn sàng ở bảng nhưng bảng nguoi
-- chưa có cột email; khi các team thống nhất thêm cột đó thì bổ sung nhánh EMAIL ở đây.
CREATE OR REPLACE FUNCTION public.fn_tao_ma_khoi_phuc(
    p_ten_dang_nhap   TEXT,
    p_ma_hash         BYTEA,
    p_ip              INET DEFAULT NULL,
    p_thoi_han        INTERVAL DEFAULT INTERVAL '5 minutes',
    p_cho_gui_lai     INTERVAL DEFAULT INTERVAL '60 seconds',
    p_toi_da_moi_gio  INTEGER DEFAULT 5,
    p_kenh            TEXT DEFAULT 'SMS',
    OUT ket_qua            TEXT,
    OUT ma_khoi_phuc_moi   BIGINT,
    OUT kenh               TEXT,
    OUT dia_chi_gui        TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_tai_khoan  BIGINT;
    v_dia_chi       TEXT;
    v_bay_gio       TIMESTAMPTZ;
    v_lan_cuoi      TIMESTAMPTZ;
    v_so_lan_gio    INTEGER;
BEGIN
    IF p_kenh IS DISTINCT FROM 'SMS' THEN
        RAISE EXCEPTION 'Kênh % chưa hỗ trợ (bảng nguoi chưa có email); hiện chỉ có SMS', p_kenh;
    END IF;

    -- Khóa dòng tài khoản: các yêu cầu đồng thời của cùng tài khoản phải xếp hàng.
    SELECT t.ma_tai_khoan, n.so_dien_thoai INTO v_ma_tai_khoan, v_dia_chi
    FROM public.taikhoan t
    JOIN public.nguoi n ON n.ma_nguoi = t.ma_nguoi
    WHERE lower(t.ten_dang_nhap) = lower(btrim(p_ten_dang_nhap))
      AND t.trang_thai_hoat_dong
    FOR NO KEY UPDATE OF t;
    IF NOT FOUND THEN
        ket_qua := 'KHONG_TIM_THAY';
        RETURN;
    END IF;

    v_bay_gio := clock_timestamp();
    SELECT max(m.thoi_diem_tao),
           count(*) FILTER (WHERE m.thoi_diem_tao > v_bay_gio - INTERVAL '1 hour')
    INTO v_lan_cuoi, v_so_lan_gio
    FROM public.makhoiphuc m
    WHERE m.ma_tai_khoan = v_ma_tai_khoan;

    IF v_lan_cuoi > v_bay_gio - p_cho_gui_lai THEN
        ket_qua := 'CHO_GUI_LAI';
        RETURN;
    END IF;
    IF v_so_lan_gio >= p_toi_da_moi_gio THEN
        ket_qua := 'QUA_GIOI_HAN';
        RETURN;
    END IF;

    UPDATE public.makhoiphuc
    SET thoi_diem_vo_hieu = v_bay_gio, ly_do_vo_hieu = 'CAP_MA_MOI'
    WHERE ma_tai_khoan = v_ma_tai_khoan
      AND thoi_diem_su_dung IS NULL AND thoi_diem_vo_hieu IS NULL;

    INSERT INTO public.makhoiphuc
        (ma_tai_khoan, ma_hash, kenh_gui, dia_chi_nhan, dia_chi_ip, thoi_diem_tao, thoi_diem_het_han)
    VALUES
        (v_ma_tai_khoan, p_ma_hash, p_kenh, v_dia_chi, p_ip, v_bay_gio, v_bay_gio + p_thoi_han)
    RETURNING ma_khoi_phuc INTO ma_khoi_phuc_moi;

    ket_qua := 'OK';
    kenh := p_kenh;
    dia_chi_gui := v_dia_chi;
END;
$$;

-- Dùng chung cho kiểm tra mã và đặt lại mật khẩu.
-- ket_qua: OK | SAI_MA | HET_LUOT | HET_HAN | KHONG_HOP_LE.
-- KHÔNG raise: lần nhập sai phải được COMMIT để đếm đúng số lần thử.
CREATE OR REPLACE FUNCTION public.fn_xac_minh_ma_khoi_phuc(
    p_ten_dang_nhap  TEXT,
    p_ma_hash        BYTEA,
    p_danh_dau_da_dung BOOLEAN,
    OUT ket_qua        TEXT,
    OUT ma_tai_khoan_kq BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma       public.makhoiphuc%ROWTYPE;
    v_bay_gio  TIMESTAMPTZ;
BEGIN
    -- Thứ tự khóa: taikhoan -> makhoiphuc (giống fn_tao_ma_khoi_phuc).
    SELECT t.ma_tai_khoan INTO ma_tai_khoan_kq
    FROM public.taikhoan t
    WHERE lower(t.ten_dang_nhap) = lower(btrim(p_ten_dang_nhap))
      AND t.trang_thai_hoat_dong
    FOR NO KEY UPDATE;
    IF NOT FOUND THEN
        ket_qua := 'KHONG_HOP_LE';
        RETURN;
    END IF;

    SELECT * INTO v_ma
    FROM public.makhoiphuc
    WHERE ma_tai_khoan = ma_tai_khoan_kq
      AND thoi_diem_su_dung IS NULL AND thoi_diem_vo_hieu IS NULL
    FOR UPDATE;
    IF NOT FOUND THEN
        ket_qua := 'KHONG_HOP_LE';
        ma_tai_khoan_kq := NULL;
        RETURN;
    END IF;

    v_bay_gio := clock_timestamp();
    IF v_ma.thoi_diem_het_han <= v_bay_gio THEN
        ket_qua := 'HET_HAN';
        ma_tai_khoan_kq := NULL;
        RETURN;
    END IF;

    IF p_ma_hash IS DISTINCT FROM v_ma.ma_hash THEN
        UPDATE public.makhoiphuc
        SET so_lan_nhap_sai = so_lan_nhap_sai + 1,
            thoi_diem_vo_hieu = CASE WHEN so_lan_nhap_sai + 1 >= 5 THEN v_bay_gio END,
            ly_do_vo_hieu     = CASE WHEN so_lan_nhap_sai + 1 >= 5 THEN 'NHAP_SAI_QUA_SO_LAN' END
        WHERE ma_khoi_phuc = v_ma.ma_khoi_phuc;
        ket_qua := CASE WHEN v_ma.so_lan_nhap_sai + 1 >= 5 THEN 'HET_LUOT' ELSE 'SAI_MA' END;
        ma_tai_khoan_kq := NULL;
        RETURN;
    END IF;

    IF p_danh_dau_da_dung THEN
        UPDATE public.makhoiphuc SET thoi_diem_su_dung = v_bay_gio
        WHERE ma_khoi_phuc = v_ma.ma_khoi_phuc;
    END IF;
    ket_qua := 'OK';
END;
$$;

-- Màn hình "nhập mã OTP" (nếu có bước riêng): kiểm tra mã nhưng chưa dùng mã.
CREATE OR REPLACE FUNCTION public.fn_kiem_tra_ma_khoi_phuc(p_ten_dang_nhap TEXT, p_ma_hash BYTEA)
RETURNS TEXT
LANGUAGE sql
AS $$
    SELECT ket_qua FROM public.fn_xac_minh_ma_khoi_phuc(p_ten_dang_nhap, p_ma_hash, FALSE);
$$;

-- Bước cuối: đúng mã thì dùng mã và đổi mật khẩu trong CÙNG transaction.
-- Đổi mật khẩu kích hoạt trigger trg_taikhoan_thu_hoi_phien => mọi phiên đăng nhập bị thu hồi.
-- p_mat_khau_moi_ma_hoa: mật khẩu ĐÃ băm (bcrypt/argon2) bởi backend.
CREATE OR REPLACE FUNCTION public.fn_dat_lai_mat_khau(
    p_ten_dang_nhap        TEXT,
    p_ma_hash              BYTEA,
    p_mat_khau_moi_ma_hoa  TEXT
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    v_ket_qua  TEXT;
    v_tai_khoan BIGINT;
BEGIN
    IF p_mat_khau_moi_ma_hoa IS NULL OR btrim(p_mat_khau_moi_ma_hoa) = '' THEN
        RAISE EXCEPTION 'Thiếu mật khẩu mới (đã băm)';
    END IF;

    SELECT x.ket_qua, x.ma_tai_khoan_kq INTO v_ket_qua, v_tai_khoan
    FROM public.fn_xac_minh_ma_khoi_phuc(p_ten_dang_nhap, p_ma_hash, TRUE) x;
    IF v_ket_qua <> 'OK' THEN
        RETURN v_ket_qua;
    END IF;

    UPDATE public.taikhoan SET mat_khau_ma_hoa = p_mat_khau_moi_ma_hoa
    WHERE ma_tai_khoan = v_tai_khoan;
    RETURN 'OK';
END;
$$;

-- Job định kỳ: xóa mã cũ (cần giữ ít nhất 1 giờ để đếm giới hạn gửi).
CREATE OR REPLACE FUNCTION public.fn_don_dep_ma_khoi_phuc(
    p_giu_lai INTERVAL DEFAULT INTERVAL '30 days'
)
RETURNS INTEGER
LANGUAGE sql
AS $$
    WITH da_xoa AS (
        DELETE FROM public.makhoiphuc
        WHERE thoi_diem_tao < clock_timestamp() - greatest(p_giu_lai, INTERVAL '1 hour')
        RETURNING 1
    )
    SELECT count(*)::INTEGER FROM da_xoa;
$$;


-- ===== Biểu mẫu & phân loại bệnh án (module 06) =====

INSERT INTO public.danhmucloaimau (ma_loai_mau, ten_loai, mo_ta)
VALUES ('PHAN_LOAI', 'Phân loại bệnh án',
        'Bộ câu hỏi phân loại mề đay cấp/mạn (medrec01, medrec02); chỉ một phiên bản đang dùng.')
ON CONFLICT (ma_loai_mau) DO NOTHING;

ALTER TABLE public.phieutraloi
    ADD CONSTRAINT fk_phieu_tra_loi_ho_so FOREIGN KEY (ma_ho_so, ma_benh_nhan)
        REFERENCES public.hosobenhan (ma_ho_so, ma_benh_nhan) ON DELETE RESTRICT;

-- Phiếu PHAN_LOAI đã nộp bắt buộc có kết quả ở phieuphanloai (kiểm khi COMMIT),
-- giống cách hosobenhan bắt buộc có bảng con CAP/MAN.
ALTER TABLE public.phieutraloi
    ADD CONSTRAINT fk_phieu_tra_loi_phan_loai FOREIGN KEY (ma_subtype_phan_loai)
        REFERENCES public.phieuphanloai (ma_phieu) DEFERRABLE INITIALLY DEFERRED;

-- Mỗi mẫu chỉ một phiên bản đang dùng; và chỉ MỘT bộ câu hỏi phân loại đang dùng.
CREATE UNIQUE INDEX uq_mau_bieu_code_dang_dung
    ON public.maubieu (ma_code) WHERE trang_thai = 'DANG_DUNG';
CREATE UNIQUE INDEX uq_mau_bieu_phan_loai_dang_dung
    ON public.maubieu (loai_mau) WHERE loai_mau = 'PHAN_LOAI' AND trang_thai = 'DANG_DUNG';
CREATE INDEX idx_mau_bieu_loai ON public.maubieu (loai_mau);
CREATE INDEX idx_mau_bieu_nguoi_tao ON public.maubieu (ma_nguoi_tao);
CREATE INDEX idx_cau_hoi_cha ON public.cauhoi (ma_cau_hoi_cha);
CREATE INDEX idx_phieu_tra_loi_mau ON public.phieutraloi (ma_mau);
CREATE INDEX idx_phieu_tra_loi_benh_nhan ON public.phieutraloi (ma_benh_nhan);
CREATE INDEX idx_phieu_tra_loi_ho_so ON public.phieutraloi (ma_ho_so);
CREATE INDEX idx_phieu_tra_loi_nguoi_tra_loi ON public.phieutraloi (ma_nguoi_tra_loi);
CREATE INDEX idx_phieu_tra_loi_subtype_phan_loai
    ON public.phieutraloi (ma_subtype_phan_loai) WHERE ma_subtype_phan_loai IS NOT NULL;
CREATE INDEX idx_phieu_phan_loai_nguoi_xac_nhan ON public.phieuphanloai (ma_nguoi_xac_nhan);
CREATE INDEX idx_cau_tra_loi_cau_hoi ON public.cautraloi (ma_cau_hoi);
CREATE INDEX idx_cau_tra_loi_lua_chon ON public.cautraloi (ma_lua_chon);
CREATE INDEX idx_ctllc_lua_chon ON public.cautraloiluachon (ma_lua_chon);

CREATE TRIGGER trg_maubieu_cap_nhat
    BEFORE UPDATE ON public.maubieu FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

-- Vòng đời mẫu: NHAP -> DANG_DUNG <-> NGUNG_DUNG. Mẫu đã phát hành chỉ được đổi trạng thái;
-- chỉ xóa được mẫu NHAP (xóa kéo theo phần/câu hỏi/lựa chọn).
CREATE OR REPLACE FUNCTION public.fn_trg_maubieu()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF OLD.trang_thai <> 'NHAP' THEN
            RAISE EXCEPTION 'Mẫu % đã phát hành, không xóa được; hãy chuyển sang NGUNG_DUNG', OLD.ma_mau;
        END IF;
        RETURN OLD;
    END IF;

    IF OLD.trang_thai = 'NHAP' THEN
        IF NEW.trang_thai = 'NGUNG_DUNG' THEN
            RAISE EXCEPTION 'Mẫu NHAP phải phát hành (DANG_DUNG) trước khi ngừng dùng';
        END IF;
        IF NEW.trang_thai = 'DANG_DUNG' THEN
            IF NOT EXISTS (SELECT 1 FROM public.cauhoi WHERE ma_mau = NEW.ma_mau) THEN
                RAISE EXCEPTION 'Mẫu % chưa có câu hỏi, không phát hành được', NEW.ma_mau;
            END IF;
            NEW.thoi_diem_phat_hanh := clock_timestamp();
        END IF;
        RETURN NEW;
    END IF;

    IF NEW.trang_thai = 'NHAP' THEN
        RAISE EXCEPTION 'Không đưa mẫu đã phát hành về NHAP; hãy tạo phiên bản mới';
    END IF;
    IF ROW(NEW.ma_code, NEW.phien_ban, NEW.loai_mau, NEW.ten_mau, NEW.mo_ta,
           NEW.ma_nguoi_tao, NEW.thoi_diem_phat_hanh)
       IS DISTINCT FROM
       ROW(OLD.ma_code, OLD.phien_ban, OLD.loai_mau, OLD.ten_mau, OLD.mo_ta,
           OLD.ma_nguoi_tao, OLD.thoi_diem_phat_hanh) THEN
        RAISE EXCEPTION 'Mẫu % đã phát hành, chỉ được đổi trạng thái', OLD.ma_mau;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_maubieu_vong_doi
    BEFORE UPDATE OR DELETE ON public.maubieu FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_maubieu();

-- Chặn sửa nội dung (phần, câu hỏi, lựa chọn) của mẫu đã phát hành.
-- Không thấy mẫu: mẫu đang bị xóa theo dây chuyền, hoặc FK sẽ tự báo lỗi.
CREATE OR REPLACE FUNCTION public.fn_kiem_tra_mau_con_nhap(p_ma_mau BIGINT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai TEXT;
BEGIN
    SELECT trang_thai INTO v_trang_thai FROM public.maubieu WHERE ma_mau = p_ma_mau;
    IF v_trang_thai IS NOT NULL AND v_trang_thai <> 'NHAP' THEN
        RAISE EXCEPTION 'Mẫu % đã phát hành, không sửa nội dung được; hãy tạo phiên bản mới', p_ma_mau;
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.fn_trg_phanmau()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM public.fn_kiem_tra_mau_con_nhap(OLD.ma_mau);
    END IF;
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    PERFORM public.fn_kiem_tra_mau_con_nhap(NEW.ma_mau);
    RETURN NEW;
END;
$$;

-- Tự điền cauhoi.ma_mau từ phần chứa nó.
CREATE OR REPLACE FUNCTION public.fn_trg_cauhoi()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM public.fn_kiem_tra_mau_con_nhap(OLD.ma_mau);
    END IF;
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    IF NEW.ma_mau IS NULL THEN
        SELECT ma_mau INTO NEW.ma_mau FROM public.phanmau WHERE ma_phan = NEW.ma_phan;
    END IF;
    PERFORM public.fn_kiem_tra_mau_con_nhap(NEW.ma_mau);
    RETURN NEW;
END;
$$;

-- Tự điền luachon.loai_cau_hoi từ câu hỏi.
CREATE OR REPLACE FUNCTION public.fn_trg_luachon()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_mau BIGINT;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        SELECT ma_mau INTO v_ma_mau FROM public.cauhoi WHERE ma_cau_hoi = OLD.ma_cau_hoi;
        PERFORM public.fn_kiem_tra_mau_con_nhap(v_ma_mau);
    END IF;
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    SELECT ma_mau, coalesce(NEW.loai_cau_hoi, loai_cau_hoi)
    INTO v_ma_mau, NEW.loai_cau_hoi
    FROM public.cauhoi WHERE ma_cau_hoi = NEW.ma_cau_hoi;
    PERFORM public.fn_kiem_tra_mau_con_nhap(v_ma_mau);
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_phanmau_khoa
    BEFORE INSERT OR UPDATE OR DELETE ON public.phanmau FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_phanmau();
CREATE TRIGGER trg_cauhoi_khoa
    BEFORE INSERT OR UPDATE OR DELETE ON public.cauhoi FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_cauhoi();
CREATE TRIGGER trg_luachon_khoa
    BEFORE INSERT OR UPDATE OR DELETE ON public.luachon FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_luachon();

-- Phiếu: chỉ tạo cho mẫu đang dùng (tự điền loai_mau); đã nộp thì không đổi trạng thái,
-- không xóa; bệnh nhân và hồ sơ chỉ gắn một lần.
CREATE OR REPLACE FUNCTION public.fn_trg_phieutraloi()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai_mau TEXT;
BEGIN
    IF TG_OP = 'INSERT' THEN
        SELECT trang_thai, loai_mau INTO v_trang_thai_mau, NEW.loai_mau
        FROM public.maubieu WHERE ma_mau = NEW.ma_mau;
        IF v_trang_thai_mau IS DISTINCT FROM 'DANG_DUNG' THEN
            RAISE EXCEPTION 'Chỉ tạo phiếu cho mẫu đang dùng (DANG_DUNG)';
        END IF;
        RETURN NEW;
    END IF;

    IF TG_OP = 'DELETE' THEN
        IF OLD.trang_thai = 'DA_NOP' THEN
            RAISE EXCEPTION 'Phiếu % đã nộp, không xóa được', OLD.ma_phieu;
        END IF;
        RETURN OLD;
    END IF;

    IF ROW(NEW.ma_mau, NEW.loai_mau, NEW.thoi_diem_tao)
       IS DISTINCT FROM ROW(OLD.ma_mau, OLD.loai_mau, OLD.thoi_diem_tao) THEN
        RAISE EXCEPTION 'Không đổi mẫu hoặc thời điểm tạo của phiếu';
    END IF;
    IF OLD.ma_benh_nhan IS NOT NULL AND NEW.ma_benh_nhan IS DISTINCT FROM OLD.ma_benh_nhan THEN
        RAISE EXCEPTION 'Phiếu % đã gắn bệnh nhân, không đổi được', OLD.ma_phieu;
    END IF;
    IF OLD.ma_ho_so IS NOT NULL AND NEW.ma_ho_so IS DISTINCT FROM OLD.ma_ho_so THEN
        RAISE EXCEPTION 'Phiếu % đã gắn hồ sơ, không đổi được', OLD.ma_phieu;
    END IF;
    IF OLD.trang_thai = 'DA_NOP'
       AND ROW(NEW.trang_thai, NEW.thoi_diem_nop) IS DISTINCT FROM ROW(OLD.trang_thai, OLD.thoi_diem_nop) THEN
        RAISE EXCEPTION 'Phiếu % đã nộp, không đổi trạng thái được', OLD.ma_phieu;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_phieutraloi_khoa
    BEFORE INSERT OR UPDATE OR DELETE ON public.phieutraloi FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_phieutraloi();

-- Kết quả phân loại: chỉ tạo khi phiếu đã nộp; kết quả gợi ý không sửa được;
-- bác sĩ chốt một lần (khi phiếu đã gắn hồ sơ); không xóa.
CREATE OR REPLACE FUNCTION public.fn_trg_phieuphanloai()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'Không xóa kết quả phân loại của phiếu %', OLD.ma_phieu;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF NOT EXISTS (
            SELECT 1 FROM public.phieutraloi WHERE ma_phieu = NEW.ma_phieu AND trang_thai = 'DA_NOP'
        ) THEN
            RAISE EXCEPTION 'Chỉ ghi kết quả phân loại cho phiếu đã nộp';
        END IF;
        IF NEW.ma_nguoi_xac_nhan IS NOT NULL THEN
            RAISE EXCEPTION 'Bác sĩ chốt sau, bằng fn_xac_nhan_phan_loai';
        END IF;
        RETURN NEW;
    END IF;

    IF ROW(NEW.ket_qua_goi_y, NEW.phien_ban_quy_tac, NEW.thoi_diem_tao)
       IS DISTINCT FROM ROW(OLD.ket_qua_goi_y, OLD.phien_ban_quy_tac, OLD.thoi_diem_tao) THEN
        RAISE EXCEPTION 'Phiếu % đã nộp, không sửa kết quả gợi ý', OLD.ma_phieu;
    END IF;
    IF OLD.ma_nguoi_xac_nhan IS NOT NULL
       AND ROW(NEW.ma_nguoi_xac_nhan, NEW.thoi_diem_xac_nhan)
           IS DISTINCT FROM ROW(OLD.ma_nguoi_xac_nhan, OLD.thoi_diem_xac_nhan) THEN
        RAISE EXCEPTION 'Phiếu % đã được bác sĩ chốt', OLD.ma_phieu;
    END IF;
    IF NEW.ma_nguoi_xac_nhan IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM public.phieutraloi WHERE ma_phieu = NEW.ma_phieu AND ma_ho_so IS NOT NULL
    ) THEN
        RAISE EXCEPTION 'Phải gắn phiếu % vào hồ sơ trước khi chốt', NEW.ma_phieu;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_phieuphanloai_khoa
    BEFORE INSERT OR UPDATE OR DELETE ON public.phieuphanloai FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_phieuphanloai();

-- Câu trả lời: không sửa khi phiếu đã nộp; tự điền ma_mau, loai_cau_hoi từ câu hỏi;
-- kiểm tra khoảng giá trị của câu SO.
CREATE OR REPLACE FUNCTION public.fn_trg_cautraloi()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_cau_hoi public.cauhoi%ROWTYPE;
BEGIN
    IF TG_OP <> 'INSERT' AND EXISTS (
        SELECT 1 FROM public.phieutraloi WHERE ma_phieu = OLD.ma_phieu AND trang_thai = 'DA_NOP'
    ) THEN
        RAISE EXCEPTION 'Phiếu % đã nộp, không sửa câu trả lời được', OLD.ma_phieu;
    END IF;
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    IF EXISTS (
        SELECT 1 FROM public.phieutraloi WHERE ma_phieu = NEW.ma_phieu AND trang_thai = 'DA_NOP'
    ) THEN
        RAISE EXCEPTION 'Phiếu % đã nộp, không sửa câu trả lời được', NEW.ma_phieu;
    END IF;

    SELECT * INTO v_cau_hoi FROM public.cauhoi WHERE ma_cau_hoi = NEW.ma_cau_hoi;
    IF FOUND THEN
        NEW.ma_mau := coalesce(NEW.ma_mau, v_cau_hoi.ma_mau);
        NEW.loai_cau_hoi := coalesce(NEW.loai_cau_hoi, v_cau_hoi.loai_cau_hoi);
        IF NEW.gia_tri_so < v_cau_hoi.gia_tri_nho_nhat OR NEW.gia_tri_so > v_cau_hoi.gia_tri_lon_nhat THEN
            RAISE EXCEPTION 'Câu %: giá trị % ngoài khoảng [%, %]', v_cau_hoi.ma_code,
                NEW.gia_tri_so, v_cau_hoi.gia_tri_nho_nhat, v_cau_hoi.gia_tri_lon_nhat;
        END IF;
    END IF;
    IF TG_OP = 'UPDATE' THEN
        NEW.thoi_diem_cap_nhat := clock_timestamp();
    END IF;
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.fn_trg_cautraloiluachon()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_cau_tra_loi BIGINT;
BEGIN
    v_ma_cau_tra_loi := CASE WHEN TG_OP = 'DELETE' THEN OLD.ma_cau_tra_loi ELSE NEW.ma_cau_tra_loi END;
    IF EXISTS (
        SELECT 1
        FROM public.cautraloi c
        JOIN public.phieutraloi p ON p.ma_phieu = c.ma_phieu
        WHERE c.ma_cau_tra_loi = v_ma_cau_tra_loi AND p.trang_thai = 'DA_NOP'
    ) THEN
        RAISE EXCEPTION 'Phiếu đã nộp, không sửa câu trả lời được';
    END IF;
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    IF NEW.ma_cau_hoi IS NULL THEN
        SELECT ma_cau_hoi INTO NEW.ma_cau_hoi FROM public.cautraloi WHERE ma_cau_tra_loi = NEW.ma_cau_tra_loi;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_cautraloi_khoa
    BEFORE INSERT OR UPDATE OR DELETE ON public.cautraloi FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_cautraloi();
CREATE TRIGGER trg_cautraloiluachon_khoa
    BEFORE INSERT OR UPDATE OR DELETE ON public.cautraloiluachon FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_cautraloiluachon();

-- Phát hành một phiên bản mẫu: tự ngừng phiên bản đang dùng của cùng mẫu,
-- và (với mẫu PHAN_LOAI) bộ phân loại đang dùng.
CREATE OR REPLACE FUNCTION public.fn_phat_hanh_mau(p_ma_mau BIGINT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_mau public.maubieu%ROWTYPE;
BEGIN
    SELECT * INTO v_mau FROM public.maubieu WHERE ma_mau = p_ma_mau FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không có mẫu %', p_ma_mau;
    END IF;
    IF v_mau.trang_thai <> 'NHAP' THEN
        RAISE EXCEPTION 'Mẫu % không ở trạng thái NHAP', p_ma_mau;
    END IF;

    UPDATE public.maubieu SET trang_thai = 'NGUNG_DUNG'
    WHERE trang_thai = 'DANG_DUNG'
      AND (ma_code = v_mau.ma_code
           OR (v_mau.loai_mau = 'PHAN_LOAI' AND loai_mau = 'PHAN_LOAI'));

    UPDATE public.maubieu SET trang_thai = 'DANG_DUNG' WHERE ma_mau = p_ma_mau;
END;
$$;

-- Cấu trúc đầy đủ một mẫu (phần -> câu hỏi -> lựa chọn), đã sắp thứ tự, dạng JSON.
CREATE OR REPLACE FUNCTION public.fn_cau_truc_mau(p_ma_mau BIGINT)
RETURNS JSONB
LANGUAGE sql
STABLE
AS $$
    SELECT jsonb_build_object(
        'ma_mau', m.ma_mau,
        'ma_code', m.ma_code,
        'phien_ban', m.phien_ban,
        'loai_mau', m.loai_mau,
        'ten_mau', m.ten_mau,
        'mo_ta', m.mo_ta,
        'trang_thai', m.trang_thai,
        'phan', coalesce((
            SELECT jsonb_agg(jsonb_build_object(
                'ma_phan', p.ma_phan,
                'tieu_de', p.tieu_de,
                'mo_ta', p.mo_ta,
                'cau_hoi', coalesce((
                    SELECT jsonb_agg(jsonb_build_object(
                        'ma_cau_hoi', q.ma_cau_hoi,
                        'ma_code', q.ma_code,
                        'noi_dung', q.noi_dung,
                        'loai', q.loai_cau_hoi,
                        'bat_buoc', q.bat_buoc,
                        'don_vi', q.don_vi,
                        'nho_nhat', q.gia_tri_nho_nhat,
                        'lon_nhat', q.gia_tri_lon_nhat,
                        'ma_code_cau_hoi_cha', qc.ma_code,
                        'dieu_kien_hien_thi', q.dieu_kien_hien_thi,
                        'lua_chon', coalesce((
                            SELECT jsonb_agg(jsonb_build_object(
                                'ma_code', l.ma_code, 'noi_dung', l.noi_dung
                            ) ORDER BY l.thu_tu)
                            FROM public.luachon l WHERE l.ma_cau_hoi = q.ma_cau_hoi
                        ), '[]'::JSONB)
                    ) ORDER BY q.thu_tu)
                    FROM public.cauhoi q
                    LEFT JOIN public.cauhoi qc ON qc.ma_cau_hoi = q.ma_cau_hoi_cha
                    WHERE q.ma_phan = p.ma_phan
                ), '[]'::JSONB)
            ) ORDER BY p.thu_tu)
            FROM public.phanmau p WHERE p.ma_mau = m.ma_mau
        ), '[]'::JSONB)
    )
    FROM public.maubieu m
    WHERE m.ma_mau = p_ma_mau;
$$;

-- medrec01: bộ câu hỏi phân loại đang dùng (NULL nếu chưa phát hành bộ nào).
CREATE OR REPLACE FUNCTION public.fn_bo_cau_hoi_phan_loai()
RETURNS JSONB
LANGUAGE sql
STABLE
AS $$
    SELECT public.fn_cau_truc_mau(m.ma_mau)
    FROM public.maubieu m
    WHERE m.loai_mau = 'PHAN_LOAI' AND m.trang_thai = 'DANG_DUNG';
$$;

-- medrec02 bước 1: mở phiếu phân loại (bệnh nhân có thể chưa đăng nhập).
CREATE OR REPLACE FUNCTION public.fn_tao_phieu_phan_loai(
    p_ma_benh_nhan     BIGINT DEFAULT NULL,
    p_ma_nguoi_tra_loi BIGINT DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_mau   BIGINT;
    v_ma_phieu BIGINT;
BEGIN
    SELECT ma_mau INTO v_ma_mau
    FROM public.maubieu
    WHERE loai_mau = 'PHAN_LOAI' AND trang_thai = 'DANG_DUNG';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Chưa có bộ câu hỏi phân loại đang dùng';
    END IF;

    INSERT INTO public.phieutraloi (ma_mau, ma_benh_nhan, ma_nguoi_tra_loi)
    VALUES (v_ma_mau, p_ma_benh_nhan, p_ma_nguoi_tra_loi)
    RETURNING ma_phieu INTO v_ma_phieu;
    RETURN v_ma_phieu;
END;
$$;

-- Lưu câu trả lời theo dạng {"MA_CODE_CAU_HOI": giá trị, ...}:
--   CHU, NGAY ("YYYY-MM-DD"), CHON_MOT (mã lựa chọn): chuỗi | SO: số | CO_KHONG: true/false
--   CHON_NHIEU: mảng mã lựa chọn | null: xóa câu trả lời đó.
-- Ghi đè câu trả lời cũ của cùng câu hỏi. Trả về số câu đã xử lý.
CREATE OR REPLACE FUNCTION public.fn_luu_cau_tra_loi(p_ma_phieu BIGINT, p_tra_loi JSONB)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_phieu          public.phieutraloi%ROWTYPE;
    v_cau_hoi        public.cauhoi%ROWTYPE;
    r                RECORD;
    v_kieu_can       TEXT;
    v_ma_lua_chon    BIGINT;
    v_ma_cau_tra_loi BIGINT;
    v_so_cau         INTEGER := 0;
BEGIN
    IF p_tra_loi IS NULL OR jsonb_typeof(p_tra_loi) <> 'object' THEN
        RAISE EXCEPTION 'Câu trả lời phải là JSON object {"MA_CAU_HOI": giá trị}';
    END IF;

    SELECT * INTO v_phieu FROM public.phieutraloi WHERE ma_phieu = p_ma_phieu FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không có phiếu %', p_ma_phieu;
    END IF;
    IF v_phieu.trang_thai <> 'DANG_TRA_LOI' THEN
        RAISE EXCEPTION 'Phiếu % đã nộp, không sửa câu trả lời được', p_ma_phieu;
    END IF;

    FOR r IN SELECT key, value FROM jsonb_each(p_tra_loi) LOOP
        SELECT * INTO v_cau_hoi
        FROM public.cauhoi
        WHERE ma_mau = v_phieu.ma_mau AND ma_code = r.key;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Câu hỏi % không thuộc mẫu của phiếu', r.key;
        END IF;

        v_so_cau := v_so_cau + 1;
        IF jsonb_typeof(r.value) = 'null' THEN
            DELETE FROM public.cautraloi
            WHERE ma_phieu = p_ma_phieu AND ma_cau_hoi = v_cau_hoi.ma_cau_hoi;
            CONTINUE;
        END IF;

        v_kieu_can := CASE v_cau_hoi.loai_cau_hoi
            WHEN 'SO' THEN 'number'
            WHEN 'CO_KHONG' THEN 'boolean'
            WHEN 'CHON_NHIEU' THEN 'array'
            ELSE 'string'
        END;
        IF jsonb_typeof(r.value) <> v_kieu_can THEN
            RAISE EXCEPTION 'Câu % (loại %) cần giá trị kiểu %, nhận %',
                r.key, v_cau_hoi.loai_cau_hoi, v_kieu_can, jsonb_typeof(r.value);
        END IF;

        v_ma_lua_chon := NULL;
        IF v_cau_hoi.loai_cau_hoi = 'CHON_MOT' THEN
            SELECT ma_lua_chon INTO v_ma_lua_chon
            FROM public.luachon
            WHERE ma_cau_hoi = v_cau_hoi.ma_cau_hoi AND ma_code = r.value #>> '{}';
            IF NOT FOUND THEN
                RAISE EXCEPTION 'Lựa chọn % không thuộc câu %', r.value #>> '{}', r.key;
            END IF;
        ELSIF v_cau_hoi.loai_cau_hoi = 'CHON_NHIEU' THEN
            IF jsonb_array_length(r.value) = 0 THEN
                RAISE EXCEPTION 'Câu % cần ít nhất một lựa chọn; gửi null để xóa câu trả lời', r.key;
            END IF;
            IF EXISTS (
                SELECT 1 FROM jsonb_array_elements(r.value) e(gia_tri)
                WHERE jsonb_typeof(e.gia_tri) <> 'string'
                   OR NOT EXISTS (
                       SELECT 1 FROM public.luachon l
                       WHERE l.ma_cau_hoi = v_cau_hoi.ma_cau_hoi AND l.ma_code = e.gia_tri #>> '{}'
                   )
            ) THEN
                RAISE EXCEPTION 'Câu % có lựa chọn không hợp lệ: %', r.key, r.value;
            END IF;
        END IF;

        INSERT INTO public.cautraloi
            (ma_phieu, ma_cau_hoi, gia_tri_chu, gia_tri_so, gia_tri_ngay, gia_tri_co_khong, ma_lua_chon)
        VALUES (
            p_ma_phieu,
            v_cau_hoi.ma_cau_hoi,
            CASE WHEN v_cau_hoi.loai_cau_hoi = 'CHU' THEN r.value #>> '{}' END,
            CASE WHEN v_cau_hoi.loai_cau_hoi = 'SO' THEN (r.value #>> '{}')::NUMERIC END,
            CASE WHEN v_cau_hoi.loai_cau_hoi = 'NGAY' THEN (r.value #>> '{}')::DATE END,
            CASE WHEN v_cau_hoi.loai_cau_hoi = 'CO_KHONG' THEN (r.value #>> '{}')::BOOLEAN END,
            v_ma_lua_chon
        )
        ON CONFLICT (ma_phieu, ma_cau_hoi) DO UPDATE
        SET gia_tri_chu      = EXCLUDED.gia_tri_chu,
            gia_tri_so       = EXCLUDED.gia_tri_so,
            gia_tri_ngay     = EXCLUDED.gia_tri_ngay,
            gia_tri_co_khong = EXCLUDED.gia_tri_co_khong,
            ma_lua_chon      = EXCLUDED.ma_lua_chon
        RETURNING ma_cau_tra_loi INTO v_ma_cau_tra_loi;

        IF v_cau_hoi.loai_cau_hoi = 'CHON_NHIEU' THEN
            DELETE FROM public.cautraloiluachon WHERE ma_cau_tra_loi = v_ma_cau_tra_loi;
            INSERT INTO public.cautraloiluachon (ma_cau_tra_loi, ma_lua_chon)
            SELECT DISTINCT v_ma_cau_tra_loi, l.ma_lua_chon
            FROM jsonb_array_elements_text(r.value) e(ma_code)
            JOIN public.luachon l
              ON l.ma_cau_hoi = v_cau_hoi.ma_cau_hoi AND l.ma_code = e.ma_code;
        END IF;
    END LOOP;

    RETURN v_so_cau;
END;
$$;

-- Đọc lại câu trả lời của phiếu, cùng dạng JSON với fn_luu_cau_tra_loi
-- (backend dùng dữ liệu này để áp quy tắc phân loại).
CREATE OR REPLACE FUNCTION public.fn_doc_cau_tra_loi(p_ma_phieu BIGINT)
RETURNS JSONB
LANGUAGE sql
STABLE
AS $$
    SELECT coalesce(jsonb_object_agg(q.ma_code,
        CASE q.loai_cau_hoi
            WHEN 'CHU'      THEN to_jsonb(c.gia_tri_chu)
            WHEN 'SO'       THEN to_jsonb(c.gia_tri_so)
            WHEN 'NGAY'     THEN to_jsonb(c.gia_tri_ngay)
            WHEN 'CO_KHONG' THEN to_jsonb(c.gia_tri_co_khong)
            WHEN 'CHON_MOT' THEN to_jsonb(l.ma_code)
            WHEN 'CHON_NHIEU' THEN (
                SELECT jsonb_agg(l2.ma_code ORDER BY l2.thu_tu)
                FROM public.cautraloiluachon x
                JOIN public.luachon l2 ON l2.ma_lua_chon = x.ma_lua_chon
                WHERE x.ma_cau_tra_loi = c.ma_cau_tra_loi
            )
        END), '{}'::JSONB)
    FROM public.cautraloi c
    JOIN public.cauhoi q ON q.ma_cau_hoi = c.ma_cau_hoi
    LEFT JOIN public.luachon l ON l.ma_lua_chon = c.ma_lua_chon
    WHERE c.ma_phieu = p_ma_phieu;
$$;

-- Kiểm tra câu bắt buộc (câu không phụ thuộc câu khác; câu con hiện theo điều kiện
-- do backend kiểm). Dùng chung cho mọi cách nộp phiếu.
CREATE OR REPLACE FUNCTION public.fn_kiem_tra_cau_bat_buoc(p_ma_phieu BIGINT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_thieu TEXT;
BEGIN
    SELECT string_agg(q.ma_code, ', ' ORDER BY ph.thu_tu, q.thu_tu) INTO v_thieu
    FROM public.phieutraloi p
    JOIN public.cauhoi q ON q.ma_mau = p.ma_mau
    JOIN public.phanmau ph ON ph.ma_phan = q.ma_phan
    WHERE p.ma_phieu = p_ma_phieu
      AND q.bat_buoc
      AND q.ma_cau_hoi_cha IS NULL
      AND NOT EXISTS (
          SELECT 1 FROM public.cautraloi c
          WHERE c.ma_phieu = p_ma_phieu
            AND c.ma_cau_hoi = q.ma_cau_hoi
            AND (q.loai_cau_hoi <> 'CHON_NHIEU' OR EXISTS (
                SELECT 1 FROM public.cautraloiluachon x WHERE x.ma_cau_tra_loi = c.ma_cau_tra_loi
            ))
      );
    IF v_thieu IS NOT NULL THEN
        RAISE EXCEPTION 'Chưa trả lời câu bắt buộc: %', v_thieu;
    END IF;
END;
$$;

-- Nộp phiếu của mẫu thường (mọi loại trừ PHAN_LOAI).
CREATE OR REPLACE FUNCTION public.fn_nop_phieu(p_ma_phieu BIGINT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_phieu public.phieutraloi%ROWTYPE;
BEGIN
    SELECT * INTO v_phieu FROM public.phieutraloi WHERE ma_phieu = p_ma_phieu FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không có phiếu %', p_ma_phieu;
    END IF;
    IF v_phieu.trang_thai <> 'DANG_TRA_LOI' THEN
        RAISE EXCEPTION 'Phiếu % đã nộp', p_ma_phieu;
    END IF;
    IF v_phieu.loai_mau = 'PHAN_LOAI' THEN
        RAISE EXCEPTION 'Phiếu phân loại phải nộp bằng fn_nop_phieu_phan_loai (kèm kết quả gợi ý)';
    END IF;
    PERFORM public.fn_kiem_tra_cau_bat_buoc(p_ma_phieu);

    UPDATE public.phieutraloi
    SET trang_thai = 'DA_NOP', thoi_diem_nop = clock_timestamp()
    WHERE ma_phieu = p_ma_phieu;
END;
$$;

-- medrec02 bước cuối: nộp phiếu phân loại kèm kết quả backend đã tính theo quy tắc của bác sĩ.
CREATE OR REPLACE FUNCTION public.fn_nop_phieu_phan_loai(
    p_ma_phieu           BIGINT,
    p_ket_qua_goi_y      TEXT,
    p_phien_ban_quy_tac  TEXT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_phieu public.phieutraloi%ROWTYPE;
BEGIN
    IF p_ket_qua_goi_y IS NULL OR p_phien_ban_quy_tac IS NULL THEN
        RAISE EXCEPTION 'Phiếu phân loại cần kết quả gợi ý (CAP/MAN) và phiên bản quy tắc';
    END IF;
    SELECT * INTO v_phieu FROM public.phieutraloi WHERE ma_phieu = p_ma_phieu FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không có phiếu %', p_ma_phieu;
    END IF;
    IF v_phieu.trang_thai <> 'DANG_TRA_LOI' THEN
        RAISE EXCEPTION 'Phiếu % đã nộp', p_ma_phieu;
    END IF;
    IF v_phieu.loai_mau <> 'PHAN_LOAI' THEN
        RAISE EXCEPTION 'Phiếu % không phải phiếu phân loại; dùng fn_nop_phieu', p_ma_phieu;
    END IF;
    PERFORM public.fn_kiem_tra_cau_bat_buoc(p_ma_phieu);

    -- Đổi trạng thái trước, ghi bảng con sau: ràng buộc "phải có bảng con" được kiểm khi COMMIT.
    SET CONSTRAINTS public.fk_phieu_tra_loi_phan_loai DEFERRED;
    UPDATE public.phieutraloi
    SET trang_thai = 'DA_NOP', thoi_diem_nop = clock_timestamp()
    WHERE ma_phieu = p_ma_phieu;
    INSERT INTO public.phieuphanloai (ma_phieu, ket_qua_goi_y, phien_ban_quy_tac)
    VALUES (p_ma_phieu, p_ket_qua_goi_y, p_phien_ban_quy_tac);
END;
$$;

-- Bác sĩ chốt: gắn phiếu phân loại đã nộp vào hồ sơ. Kết quả bác sĩ chốt chính là
-- hosobenhan.loai_benh_an (có thể khác gợi ý của app). Người chốt phải là nhân viên.
CREATE OR REPLACE FUNCTION public.fn_xac_nhan_phan_loai(
    p_ma_phieu       BIGINT,
    p_ma_ho_so       BIGINT,
    p_ma_nhan_vien   BIGINT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_phieu        public.phieutraloi%ROWTYPE;
    v_ma_benh_nhan BIGINT;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.nhanvien WHERE ma_nhan_vien = p_ma_nhan_vien) THEN
        RAISE EXCEPTION 'Chỉ nhân viên y tế được chốt phân loại';
    END IF;
    SELECT ma_benh_nhan INTO v_ma_benh_nhan FROM public.hosobenhan WHERE ma_ho_so = p_ma_ho_so;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không có hồ sơ %', p_ma_ho_so;
    END IF;

    SELECT * INTO v_phieu FROM public.phieutraloi WHERE ma_phieu = p_ma_phieu FOR UPDATE;
    IF NOT FOUND OR v_phieu.loai_mau <> 'PHAN_LOAI' OR v_phieu.trang_thai <> 'DA_NOP' THEN
        RAISE EXCEPTION 'Phiếu % không tồn tại, không phải phiếu phân loại hoặc chưa nộp', p_ma_phieu;
    END IF;
    IF EXISTS (
        SELECT 1 FROM public.phieuphanloai WHERE ma_phieu = p_ma_phieu AND ma_nguoi_xac_nhan IS NOT NULL
    ) THEN
        RAISE EXCEPTION 'Phiếu % đã được bác sĩ chốt', p_ma_phieu;
    END IF;

    -- Phiếu của bệnh nhân khác sẽ bị FK (ma_ho_so, ma_benh_nhan) chặn;
    -- phiếu đã gắn hồ sơ khác sẽ bị trigger chặn.
    UPDATE public.phieutraloi
    SET ma_ho_so = p_ma_ho_so,
        ma_benh_nhan = coalesce(ma_benh_nhan, v_ma_benh_nhan)
    WHERE ma_phieu = p_ma_phieu;
    UPDATE public.phieuphanloai
    SET ma_nguoi_xac_nhan = p_ma_nhan_vien, thoi_diem_xac_nhan = clock_timestamp()
    WHERE ma_phieu = p_ma_phieu;
END;
$$;

-- Đối chiếu gợi ý của app với kết quả bác sĩ chốt.
CREATE VIEW public.v_doi_chieu_phan_loai AS
SELECT p.ma_phieu,
       p.ma_ho_so,
       p.ma_benh_nhan,
       m.ma_code AS ma_code_mau,
       m.phien_ban AS phien_ban_mau,
       k.phien_ban_quy_tac,
       k.ket_qua_goi_y,
       h.loai_benh_an AS ket_qua_bac_si_chot,
       (k.ket_qua_goi_y = h.loai_benh_an) AS khop,
       k.ma_nguoi_xac_nhan,
       k.thoi_diem_xac_nhan
FROM public.phieuphanloai k
JOIN public.phieutraloi p ON p.ma_phieu = k.ma_phieu
JOIN public.maubieu m ON m.ma_mau = p.ma_mau
JOIN public.hosobenhan h ON h.ma_ho_so = p.ma_ho_so
WHERE k.ma_nguoi_xac_nhan IS NOT NULL;

COMMENT ON TABLE public.makhoiphuc IS 'Mã khôi phục mật khẩu (OTP); chỉ lưu HMAC-SHA256 32 byte, có hạn dùng, giới hạn nhập sai và giới hạn gửi.';
COMMENT ON COLUMN public.makhoiphuc.ma_hash IS 'HMAC-SHA256(khóa bí mật của server, OTP). Không dùng SHA-256 trần vì OTP ít chữ số dò ra ngay.';
COMMENT ON COLUMN public.makhoiphuc.kenh_gui IS 'SMS hoặc EMAIL. Hàm hiện chỉ hỗ trợ SMS vì bảng nguoi chưa có email.';
COMMENT ON COLUMN public.makhoiphuc.dia_chi_nhan IS 'Số điện thoại/email đã nhận mã tại thời điểm gửi (lưu lại để truy vết).';
COMMENT ON COLUMN public.makhoiphuc.so_lan_nhap_sai IS 'Đến 5 lần thì mã bị vô hiệu (NHAP_SAI_QUA_SO_LAN).';
COMMENT ON TABLE public.danhmucloaimau IS 'Danh mục loại mẫu phiếu; team khác thêm loại của mình bằng một dòng dữ liệu.';
COMMENT ON TABLE public.maubieu IS 'Mẫu phiếu dùng chung; mỗi dòng là một phiên bản. Loại PHAN_LOAI là bộ câu hỏi phân loại bệnh án.';
COMMENT ON COLUMN public.maubieu.ma_code IS 'Mã ổn định của mẫu, chung cho mọi phiên bản.';
COMMENT ON COLUMN public.maubieu.trang_thai IS 'NHAP (sửa được) -> DANG_DUNG <-> NGUNG_DUNG. Đã phát hành thì chỉ đổi trạng thái.';
COMMENT ON TABLE public.phanmau IS 'Phần (section) của mẫu.';
COMMENT ON TABLE public.cauhoi IS 'Câu hỏi của mẫu. Nội dung do bác sĩ soạn, nhập như dữ liệu.';
COMMENT ON COLUMN public.cauhoi.ma_code IS 'Khóa ổn định để backend viết quy tắc, không dùng mã số tự tăng.';
COMMENT ON COLUMN public.cauhoi.dieu_kien_hien_thi IS 'Điều kiện hiện câu này theo câu cha (JSON object, backend/app diễn giải).';
COMMENT ON TABLE public.luachon IS 'Lựa chọn của câu CHON_MOT / CHON_NHIEU.';
COMMENT ON TABLE public.phieutraloi IS 'Một lần trả lời một mẫu (mọi loại mẫu). Có thể chưa gắn bệnh nhân/hồ sơ; gắn sau, mỗi liên kết một lần.';
COMMENT ON TABLE public.phieuphanloai IS 'Bảng con của phiếu PHAN_LOAI đã nộp: kết quả app gợi ý và việc bác sĩ chốt.';
COMMENT ON COLUMN public.phieuphanloai.ket_qua_goi_y IS 'Kết quả app gợi ý (CAP/MAN), backend tính theo quy tắc của bác sĩ. Kết quả bác sĩ chốt là hosobenhan.loai_benh_an.';
COMMENT ON COLUMN public.phieuphanloai.phien_ban_quy_tac IS 'Phiên bản quy tắc phân loại ở backend đã dùng để tính gợi ý.';
COMMENT ON TABLE public.cautraloi IS 'Câu trả lời; giá trị nằm ở đúng một cột theo loại câu hỏi (CHON_NHIEU nằm ở cautraloiluachon).';
COMMENT ON TABLE public.cautraloiluachon IS 'Các lựa chọn đã chọn của câu CHON_NHIEU.';
COMMENT ON VIEW public.v_doi_chieu_phan_loai IS 'So gợi ý của app với kết quả bác sĩ chốt, để đánh giá quy tắc phân loại.';

-- ===== Hủy (xóa mềm) hồ sơ bệnh án =====
-- Bảng dùng chung: chỉ THÊM cột (cho phép NULL), không đổi FK, không thêm trigger chặn.
-- Hồ sơ không bao giờ bị xóa hẳn; "xóa" = trang_thai 'cancelled' (giá trị đã có sẵn).

ALTER TABLE public.hosobenhan
    ADD COLUMN thoi_diem_huy TIMESTAMPTZ,
    ADD COLUMN ma_nguoi_huy  BIGINT,
    ADD COLUMN ly_do_huy     TEXT;

ALTER TABLE public.hosobenhan
    ADD CONSTRAINT fk_hosobenhan_nguoi_huy FOREIGN KEY (ma_nguoi_huy)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT,
    ADD CONSTRAINT ck_hosobenhan_huy_chi_tiet CHECK (
        (ma_nguoi_huy IS NULL AND ly_do_huy IS NULL) OR thoi_diem_huy IS NOT NULL
    ),
    ADD CONSTRAINT ck_hosobenhan_ly_do_huy CHECK (btrim(ly_do_huy) <> ''),
    -- Chỉ một chiều: có thời điểm hủy thì phải đang hủy. KHÔNG bắt chiều ngược lại, vì
    -- hồ sơ đã 'cancelled' từ trước migration không có thời điểm hủy; bắt buộc thì mọi
    -- UPDATE của team khác lên các hồ sơ đó sẽ bị chặn. Trigger dưới đây tự ghi thời điểm
    -- cho mọi lần hủy về sau.
    ADD CONSTRAINT ck_hosobenhan_huy CHECK (thoi_diem_huy IS NULL OR trang_thai = 'cancelled');

CREATE INDEX idx_hosobenhan_nguoi_huy ON public.hosobenhan (ma_nguoi_huy);

-- Tự giữ thông tin hủy đồng bộ với trạng thái, KHÔNG chặn thao tác nào:
-- team khác chỉ đổi trang_thai = 'cancelled' thì thời điểm hủy vẫn được ghi;
-- khôi phục (đổi sang trạng thái khác) thì thông tin hủy được xóa.
CREATE OR REPLACE FUNCTION public.fn_hosobenhan_thong_tin_huy()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.trang_thai = 'cancelled' THEN
        IF TG_OP = 'INSERT' OR OLD.trang_thai IS DISTINCT FROM 'cancelled' THEN
            NEW.thoi_diem_huy := coalesce(NEW.thoi_diem_huy, clock_timestamp());
        END IF;
    ELSIF TG_OP = 'UPDATE' AND OLD.trang_thai = 'cancelled' THEN
        NEW.thoi_diem_huy := NULL;
        NEW.ma_nguoi_huy := NULL;
        NEW.ly_do_huy := NULL;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_hosobenhan_thong_tin_huy
    BEFORE INSERT OR UPDATE OF trang_thai ON public.hosobenhan FOR EACH ROW
    EXECUTE FUNCTION public.fn_hosobenhan_thong_tin_huy();

-- medrec14 (DELETE): hủy hồ sơ. TRUE nếu vừa hủy; FALSE nếu không có hoặc đã hủy trước đó.
-- Quyền được hủy do backend của từng team kiểm.
CREATE OR REPLACE FUNCTION public.fn_huy_ho_so(
    p_ma_ho_so      BIGINT,
    p_ma_nguoi_huy  BIGINT,
    p_ly_do         TEXT DEFAULT NULL
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_ma_nguoi_huy IS NULL THEN
        RAISE EXCEPTION 'Phải ghi nhận người hủy hồ sơ';
    END IF;
    UPDATE public.hosobenhan
    SET trang_thai    = 'cancelled',
        thoi_diem_huy = clock_timestamp(),
        ma_nguoi_huy  = p_ma_nguoi_huy,
        ly_do_huy     = nullif(btrim(p_ly_do), '')
    WHERE ma_ho_so = p_ma_ho_so AND trang_thai <> 'cancelled';
    RETURN FOUND;
END;
$$;

-- Các API danh sách nên đọc view này thay vì bảng gốc.
CREATE VIEW public.v_hosobenhan_hieu_luc AS
SELECT * FROM public.hosobenhan WHERE trang_thai <> 'cancelled';


-- ===== Thông báo & thiết bị nhận thông báo đẩy =====

INSERT INTO public.danhmucloaithongbao (ma_loai_thong_bao, ten_loai, mo_ta)
VALUES
    ('HE_THONG', 'Thông báo hệ thống', 'Thông báo chung từ hệ thống'),
    ('NHAC_TAI_KHAM', 'Nhắc lịch tái khám', 'Theo phienkham.ngay_hen_tai_kham'),
    ('NHAC_NHAT_KY', 'Nhắc ghi nhật ký', 'Nhắc ghi nhật ký UAS/AAS hằng ngày'),
    ('KET_QUA_CAN_LAM_SANG', 'Có kết quả cận lâm sàng', 'Có kết quả xét nghiệm mới'),
    ('DON_THUOC', 'Đơn thuốc', 'Đơn thuốc mới hoặc thay đổi')
ON CONFLICT (ma_loai_thong_bao) DO NOTHING;

-- Token gắn phiên nào thì phiên đó phải thuộc CÙNG tài khoản.
ALTER TABLE public.phiendangnhap
    ADD CONSTRAINT uq_phien_dang_nhap_tai_khoan UNIQUE (ma_phien_dang_nhap, ma_tai_khoan);
ALTER TABLE public.thietbinhanthongbao
    ADD CONSTRAINT fk_tbntb_phien FOREIGN KEY (ma_phien_dang_nhap, ma_tai_khoan)
        REFERENCES public.phiendangnhap (ma_phien_dang_nhap, ma_tai_khoan) ON DELETE RESTRICT;

CREATE INDEX idx_thong_bao_tai_khoan_thoi_diem ON public.thongbao (ma_tai_khoan, thoi_diem_tao DESC);
CREATE INDEX idx_thong_bao_chua_doc
    ON public.thongbao (ma_tai_khoan) WHERE thoi_diem_doc IS NULL AND thoi_diem_xoa IS NULL;
CREATE INDEX idx_thong_bao_loai ON public.thongbao (ma_loai_thong_bao);
-- Một token chỉ đăng ký còn hiệu lực ở một nơi.
CREATE UNIQUE INDEX uq_tbntb_token_hieu_luc
    ON public.thietbinhanthongbao (nha_cung_cap, token) WHERE thoi_diem_vo_hieu IS NULL;
CREATE INDEX idx_tbntb_tai_khoan ON public.thietbinhanthongbao (ma_tai_khoan);
CREATE INDEX idx_tbntb_phien ON public.thietbinhanthongbao (ma_phien_dang_nhap);

CREATE TRIGGER trg_thietbinhanthongbao_cap_nhat
    BEFORE UPDATE ON public.thietbinhanthongbao FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian('protect_tao');

-- notif02: đánh dấu đã đọc. Gọi lặp an toàn (giữ thời điểm đọc đầu tiên).
-- FALSE nếu thông báo không thuộc tài khoản hoặc đã xóa.
CREATE OR REPLACE FUNCTION public.fn_danh_dau_da_doc(p_ma_thong_bao BIGINT, p_ma_tai_khoan BIGINT)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE public.thongbao
    SET thoi_diem_doc = coalesce(thoi_diem_doc, clock_timestamp())
    WHERE ma_thong_bao = p_ma_thong_bao
      AND ma_tai_khoan = p_ma_tai_khoan
      AND thoi_diem_xoa IS NULL;
    RETURN FOUND;
END;
$$;

-- Đánh dấu tất cả đã đọc. p_ma_ung_dung NULL = mọi thông báo;
-- có giá trị = thông báo của app đó và thông báo chung (ma_ung_dung NULL).
CREATE OR REPLACE FUNCTION public.fn_danh_dau_doc_tat_ca(
    p_ma_tai_khoan BIGINT,
    p_ma_ung_dung  TEXT DEFAULT NULL
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_so INTEGER;
BEGIN
    UPDATE public.thongbao
    SET thoi_diem_doc = clock_timestamp()
    WHERE ma_tai_khoan = p_ma_tai_khoan
      AND thoi_diem_doc IS NULL
      AND thoi_diem_xoa IS NULL
      AND (p_ma_ung_dung IS NULL OR ma_ung_dung IS NULL OR ma_ung_dung = p_ma_ung_dung);
    GET DIAGNOSTICS v_so = ROW_COUNT;
    RETURN v_so;
END;
$$;

-- notif04: xóa (mềm) thông báo. FALSE nếu không thuộc tài khoản hoặc đã xóa.
CREATE OR REPLACE FUNCTION public.fn_xoa_thong_bao(p_ma_thong_bao BIGINT, p_ma_tai_khoan BIGINT)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE public.thongbao
    SET thoi_diem_xoa = clock_timestamp()
    WHERE ma_thong_bao = p_ma_thong_bao
      AND ma_tai_khoan = p_ma_tai_khoan
      AND thoi_diem_xoa IS NULL;
    RETURN FOUND;
END;
$$;

-- Job định kỳ: xóa hẳn thông báo đã xóa mềm quá p_giu_lai.
CREATE OR REPLACE FUNCTION public.fn_don_dep_thong_bao(p_giu_lai INTERVAL DEFAULT INTERVAL '90 days')
RETURNS INTEGER
LANGUAGE sql
AS $$
    WITH da_xoa AS (
        DELETE FROM public.thongbao
        WHERE thoi_diem_xoa < clock_timestamp() - p_giu_lai
        RETURNING 1
    )
    SELECT count(*)::INTEGER FROM da_xoa;
$$;

-- token01: đăng ký/cập nhật token thiết bị. Gọi lặp an toàn (cùng tài khoản + app + token
-- thì chỉ cập nhật). Token đang thuộc tài khoản/app khác (máy đổi người dùng) bị gỡ khỏi chỗ cũ.
CREATE OR REPLACE FUNCTION public.fn_dang_ky_thiet_bi(
    p_ma_tai_khoan     BIGINT,
    p_ma_ung_dung      TEXT,
    p_nha_cung_cap     TEXT,
    p_token            TEXT,
    p_nen_tang         TEXT DEFAULT NULL,
    p_ma_phien         BIGINT DEFAULT NULL,
    p_du_lieu_bo_sung  JSONB DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_thiet_bi BIGINT;
    v_bay_gio     TIMESTAMPTZ;
BEGIN
    -- Thứ tự khóa: taikhoan -> phiendangnhap -> thietbinhanthongbao.
    -- FOR SHARE: lệnh khóa tài khoản / thu hồi phiên chạy đồng thời phải chờ đăng ký này
    -- commit rồi mới vô hiệu token, nên không lọt token sống của tài khoản/phiên vừa bị chặn.
    PERFORM 1 FROM public.taikhoan
    WHERE ma_tai_khoan = p_ma_tai_khoan AND trang_thai_hoat_dong
    FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Tài khoản % không tồn tại hoặc đã bị khóa', p_ma_tai_khoan;
    END IF;

    IF p_ma_phien IS NOT NULL THEN
        PERFORM 1 FROM public.phiendangnhap
        WHERE ma_phien_dang_nhap = p_ma_phien
          AND ma_tai_khoan = p_ma_tai_khoan
          AND thoi_diem_thu_hoi IS NULL
          AND thoi_diem_het_han > clock_timestamp()
        FOR SHARE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Phiên % không thuộc tài khoản % hoặc đã hết hiệu lực', p_ma_phien, p_ma_tai_khoan;
        END IF;
    END IF;

    -- Hai lần đăng ký cùng một token được xếp hàng.
    PERFORM pg_advisory_xact_lock(hashtextextended(p_nha_cung_cap || ':' || p_token, 0));
    v_bay_gio := clock_timestamp();

    UPDATE public.thietbinhanthongbao
    SET ma_phien_dang_nhap = coalesce(p_ma_phien, ma_phien_dang_nhap),
        nen_tang           = coalesce(p_nen_tang, nen_tang),
        du_lieu_bo_sung    = coalesce(p_du_lieu_bo_sung, du_lieu_bo_sung)
    WHERE nha_cung_cap = p_nha_cung_cap
      AND token = p_token
      AND thoi_diem_vo_hieu IS NULL
      AND ma_tai_khoan = p_ma_tai_khoan
      AND ma_ung_dung = p_ma_ung_dung
    RETURNING ma_thiet_bi INTO v_ma_thiet_bi;
    IF FOUND THEN
        RETURN v_ma_thiet_bi;
    END IF;

    UPDATE public.thietbinhanthongbao
    SET thoi_diem_vo_hieu = v_bay_gio, ly_do_vo_hieu = 'CHUYEN_TAI_KHOAN'
    WHERE nha_cung_cap = p_nha_cung_cap AND token = p_token AND thoi_diem_vo_hieu IS NULL;

    INSERT INTO public.thietbinhanthongbao
        (ma_tai_khoan, ma_phien_dang_nhap, ma_ung_dung, nha_cung_cap, nen_tang, token,
         du_lieu_bo_sung, thoi_diem_tao, thoi_diem_cap_nhat)
    VALUES
        (p_ma_tai_khoan, p_ma_phien, p_ma_ung_dung, p_nha_cung_cap, p_nen_tang, p_token,
         p_du_lieu_bo_sung, v_bay_gio, v_bay_gio)
    RETURNING ma_thiet_bi INTO v_ma_thiet_bi;
    RETURN v_ma_thiet_bi;
END;
$$;

-- Gỡ token: nhà cung cấp báo token hết hiệu lực, người dùng tắt thông báo, hoặc đăng xuất
-- (team không dùng phiendangnhap). p_ma_tai_khoan để giới hạn trong tài khoản đang gọi.
CREATE OR REPLACE FUNCTION public.fn_go_thiet_bi(
    p_nha_cung_cap  TEXT,
    p_token         TEXT,
    p_ly_do         TEXT DEFAULT 'TOKEN_HET_HIEU_LUC',
    p_ma_tai_khoan  BIGINT DEFAULT NULL
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_so INTEGER;
BEGIN
    IF p_ly_do IS NULL OR p_ly_do NOT IN ('TOKEN_HET_HIEU_LUC', 'NGUOI_DUNG_TAT', 'DANG_XUAT') THEN
        RAISE EXCEPTION 'Lý do % không dùng để gỡ token thủ công', p_ly_do;
    END IF;
    UPDATE public.thietbinhanthongbao
    SET thoi_diem_vo_hieu = clock_timestamp(), ly_do_vo_hieu = p_ly_do
    WHERE nha_cung_cap = p_nha_cung_cap
      AND token = p_token
      AND thoi_diem_vo_hieu IS NULL
      AND (p_ma_tai_khoan IS NULL OR ma_tai_khoan = p_ma_tai_khoan);
    GET DIAGNOSTICS v_so = ROW_COUNT;
    RETURN v_so;
END;
$$;

-- Phiên bị thu hồi (đăng xuất, mất máy, đổi mật khẩu, tái sử dụng token) => gỡ token của phiên đó.
CREATE OR REPLACE FUNCTION public.fn_vo_hieu_thiet_bi_theo_phien()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.thoi_diem_thu_hoi IS NULL AND NEW.thoi_diem_thu_hoi IS NOT NULL THEN
        UPDATE public.thietbinhanthongbao
        SET thoi_diem_vo_hieu = clock_timestamp(), ly_do_vo_hieu = 'THU_HOI_PHIEN'
        WHERE ma_phien_dang_nhap = NEW.ma_phien_dang_nhap AND thoi_diem_vo_hieu IS NULL;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_phiendangnhap_vo_hieu_thiet_bi
    AFTER UPDATE OF thoi_diem_thu_hoi ON public.phiendangnhap FOR EACH ROW
    EXECUTE FUNCTION public.fn_vo_hieu_thiet_bi_theo_phien();

-- Khóa tài khoản => gỡ mọi token còn lại của tài khoản (kể cả token không gắn phiên).
CREATE OR REPLACE FUNCTION public.fn_vo_hieu_thiet_bi_theo_tai_khoan()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.trang_thai_hoat_dong AND NOT NEW.trang_thai_hoat_dong THEN
        UPDATE public.thietbinhanthongbao
        SET thoi_diem_vo_hieu = clock_timestamp(), ly_do_vo_hieu = 'KHOA_TAI_KHOAN'
        WHERE ma_tai_khoan = NEW.ma_tai_khoan AND thoi_diem_vo_hieu IS NULL;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_taikhoan_vo_hieu_thiet_bi
    AFTER UPDATE OF trang_thai_hoat_dong ON public.taikhoan FOR EACH ROW
    EXECUTE FUNCTION public.fn_vo_hieu_thiet_bi_theo_tai_khoan();

-- Job định kỳ: xóa hẳn token đã vô hiệu quá p_giu_lai.
CREATE OR REPLACE FUNCTION public.fn_don_dep_thiet_bi(p_giu_lai INTERVAL DEFAULT INTERVAL '90 days')
RETURNS INTEGER
LANGUAGE sql
AS $$
    WITH da_xoa AS (
        DELETE FROM public.thietbinhanthongbao
        WHERE thoi_diem_vo_hieu < clock_timestamp() - p_giu_lai
        RETURNING 1
    )
    SELECT count(*)::INTEGER FROM da_xoa;
$$;

-- Danh sách token còn gửi được: chưa vô hiệu, tài khoản còn hoạt động, và
-- (nếu gắn phiên) phiên chưa bị thu hồi, chưa quá hạn tuyệt đối.
CREATE VIEW public.v_thietbinhanthongbao_hieu_luc AS
SELECT d.ma_thiet_bi, d.ma_tai_khoan, d.ma_ung_dung, d.nha_cung_cap, d.nen_tang,
       d.token, d.du_lieu_bo_sung, d.ma_phien_dang_nhap
FROM public.thietbinhanthongbao d
JOIN public.taikhoan t ON t.ma_tai_khoan = d.ma_tai_khoan
LEFT JOIN public.phiendangnhap p ON p.ma_phien_dang_nhap = d.ma_phien_dang_nhap
WHERE d.thoi_diem_vo_hieu IS NULL
  AND t.trang_thai_hoat_dong
  AND (d.ma_phien_dang_nhap IS NULL
       OR (p.thoi_diem_thu_hoi IS NULL AND p.thoi_diem_het_han > clock_timestamp()));

COMMENT ON COLUMN public.hosobenhan.thoi_diem_huy IS 'Thời điểm hủy; trigger tự ghi cho mọi lần hủy từ migration 04. Hồ sơ hủy trước đó có thể NULL (không rõ thời điểm).';
COMMENT ON COLUMN public.hosobenhan.ma_nguoi_huy IS 'Người hủy (fn_huy_ho_so luôn ghi); NULL nếu hồ sơ bị đổi trạng thái trực tiếp.';
COMMENT ON COLUMN public.hosobenhan.ly_do_huy IS 'Lý do hủy (tùy chọn).';
COMMENT ON VIEW public.v_hosobenhan_hieu_luc IS 'Hồ sơ chưa bị hủy; các API danh sách nên đọc view này.';
COMMENT ON TABLE public.danhmucloaithongbao IS 'Danh mục loại thông báo; team khác thêm loại của mình bằng một dòng dữ liệu.';
COMMENT ON TABLE public.thongbao IS 'Hộp thông báo trong ứng dụng, mỗi dòng gửi một tài khoản. Không đưa chẩn đoán/kết quả vào tiêu đề.';
COMMENT ON COLUMN public.thongbao.ma_ung_dung IS 'App hiển thị thông báo; NULL = mọi app.';
COMMENT ON COLUMN public.thongbao.du_lieu IS 'JSON object tùy app (VD đường dẫn mở màn hình: {"ma_ho_so": 12}).';
COMMENT ON TABLE public.thietbinhanthongbao IS 'Token nhận thông báo đẩy (FCM/APNs/Web Push) của thiết bị; gắn phiên đăng nhập là tùy chọn.';
COMMENT ON COLUMN public.thietbinhanthongbao.ma_ung_dung IS 'App đã đăng ký token; chỉ dự án push của app đó gửi được tới token.';
COMMENT ON COLUMN public.thietbinhanthongbao.du_lieu_bo_sung IS 'Dữ liệu riêng theo nhà cung cấp (VD khóa p256dh/auth của Web Push).';
COMMENT ON VIEW public.v_thietbinhanthongbao_hieu_luc IS 'Token còn gửi được thông báo.';

-- ===== Chỉ định cận lâm sàng =====

-- Danh mục khởi tạo, khớp các cột kết quả đã có trong schema; team khác thêm mục bằng dữ liệu.
INSERT INTO public.danhmuccanlamsang (ma_can_lam_sang, ten, nhom, pham_vi, cot_ket_qua)
VALUES
    ('CONG_THUC_MAU', 'Tổng phân tích tế bào máu ngoại vi', 'Huyết học', 'CA_HAI',
        ARRAY['ketquacanlamsang.wbc', 'ketquacanlamsangcap.neu', 'ketquacanlamsangcap.lym',
              'ketquacanlamsangcap.plt', 'ketquacanlamsangman.eo', 'ketquacanlamsangman.ba_bach_cau']),
    ('CRP', 'Định lượng CRP', 'Sinh hóa', 'CA_HAI', ARRAY['ketquacanlamsang.crp']),
    ('IGE_TOAN_PHAN', 'Định lượng IgE toàn phần', 'Miễn dịch', 'CA_HAI', ARRAY['ketquacanlamsang.ige_toan_phan']),
    ('TRYPTASE', 'Định lượng tryptase huyết thanh', 'Miễn dịch', 'CAP',
        ARRAY['ketquacanlamsangcap.tryptase_cap', 'ketquacanlamsangcap.tryptase_nen']),
    ('CHUC_NANG_TUYEN_GIAP', 'Chức năng tuyến giáp (TSH, FT3, FT4)', 'Sinh hóa', 'MAN',
        ARRAY['ketquacanlamsangman.tsh', 'ketquacanlamsangman.ft3', 'ketquacanlamsangman.ft4']),
    ('ANTI_TPO', 'Định lượng Anti-TPO', 'Miễn dịch', 'MAN', ARRAY['ketquacanlamsangman.anti_tpo']),
    ('IGE_KHANG_TPO', 'IgE kháng TPO', 'Miễn dịch', 'MAN', ARRAY['ketquacanlamsangman.ige_khang_tpo_ket_qua']),
    ('ASST', 'Test huyết thanh tự thân (ASST)', 'Miễn dịch', 'MAN',
        ARRAY['ketquacanlamsangman.test_huyet_thanh_tu_than', 'ketquacanlamsangman.asst_duong_kinh_mm']),
    ('BAT', 'Test hoạt hóa basophil (BAT)', 'Miễn dịch', 'MAN', ARRAY['ketquacanlamsangman.bat_ket_qua']),
    ('IGE_KHANG_IL24', 'IgE kháng IL-24', 'Miễn dịch', 'MAN', ARRAY['ketquacanlamsangman.ige_khang_il24_ket_qua']),
    ('MAU_LANG', 'Tốc độ máu lắng', 'Huyết học', 'MAN',
        ARRAY['ketquacanlamsangman.mau_lang_1h', 'ketquacanlamsangman.mau_lang_2h']),
    ('ANA_HEP2', 'Kháng thể kháng nhân (ANA HEp-2)', 'Miễn dịch', 'MAN', ARRAY['ketquacanlamsangman.ana_hep2']),
    ('SIEU_AM_TUYEN_GIAP', 'Siêu âm tuyến giáp', 'Chẩn đoán hình ảnh', 'MAN',
        ARRAY['ketquacanlamsangman.sieu_am_tuyen_giap'])
ON CONFLICT (ma_can_lam_sang) DO NOTHING;

CREATE INDEX idx_cdcls_phien_kham ON public.chidinhcanlamsang (ma_phien_kham);
CREATE INDEX idx_cdcls_bac_si ON public.chidinhcanlamsang (ma_bac_si);
CREATE INDEX idx_cdcls_nguoi_huy ON public.chidinhcanlamsang (ma_nguoi_huy);
-- Danh sách việc cần làm của phòng xét nghiệm.
CREATE INDEX idx_cdcls_dang_cho
    ON public.chidinhcanlamsang (thoi_diem_chi_dinh) WHERE trang_thai IN ('CHO_KET_QUA', 'MOT_PHAN');
CREATE INDEX idx_ctcdcls_danh_muc ON public.chitietchidinhcanlamsang (ma_can_lam_sang);
CREATE INDEX idx_ctcdcls_ket_qua ON public.chitietchidinhcanlamsang (ma_ket_qua_can_lam_sang);

CREATE TRIGGER trg_chidinhcanlamsang_cap_nhat
    BEFORE UPDATE ON public.chidinhcanlamsang FOR EACH ROW
    EXECUTE FUNCTION public.fn_cap_nhat_thoi_gian();

-- Phiếu đã hủy là trạng thái cuối.
CREATE OR REPLACE FUNCTION public.fn_trg_chidinhcanlamsang()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.trang_thai = 'HUY' AND NEW.trang_thai <> 'HUY' THEN
        RAISE EXCEPTION 'Phiếu chỉ định % đã hủy, không đổi trạng thái được', OLD.ma_chi_dinh;
    END IF;
    IF ROW(NEW.ma_phien_kham, NEW.thoi_diem_chi_dinh) IS DISTINCT FROM ROW(OLD.ma_phien_kham, OLD.thoi_diem_chi_dinh) THEN
        RAISE EXCEPTION 'Không đổi phiên khám hoặc thời điểm chỉ định của phiếu %', OLD.ma_chi_dinh;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_chidinhcanlamsang_khoa
    BEFORE UPDATE ON public.chidinhcanlamsang FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_chidinhcanlamsang();

-- Kiểm tra từng mục (kể cả khi team khác ghi trực tiếp vào bảng):
-- mục phải đang dùng và đúng loại bệnh án; phiếu đã hủy thì chỉ được hủy mục;
-- mục đã có kết quả không quay về chờ / không hủy; kết quả phải cùng hồ sơ với chỉ định.
CREATE OR REPLACE FUNCTION public.fn_trg_chitietchidinhcanlamsang()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai_phieu  TEXT;
    v_ma_phien_kham     BIGINT;
    v_loai_benh_an      TEXT;
    v_ho_so_chi_dinh    BIGINT;
    v_ho_so_ket_qua     BIGINT;
    v_pham_vi           TEXT;
    v_dang_su_dung      BOOLEAN;
BEGIN
    SELECT c.trang_thai, c.ma_phien_kham, pk.loai_benh_an, pk.ma_ho_so
    INTO v_trang_thai_phieu, v_ma_phien_kham, v_loai_benh_an, v_ho_so_chi_dinh
    FROM public.chidinhcanlamsang c
    JOIN public.phienkham pk ON pk.ma_phien_kham = c.ma_phien_kham
    WHERE c.ma_chi_dinh = NEW.ma_chi_dinh;

    IF v_trang_thai_phieu = 'HUY' AND NEW.trang_thai <> 'HUY' THEN
        RAISE EXCEPTION 'Phiếu chỉ định % đã hủy', NEW.ma_chi_dinh;
    END IF;

    IF TG_OP = 'INSERT' THEN
        SELECT pham_vi, dang_su_dung INTO v_pham_vi, v_dang_su_dung
        FROM public.danhmuccanlamsang WHERE ma_can_lam_sang = NEW.ma_can_lam_sang;
        IF v_dang_su_dung IS FALSE THEN
            RAISE EXCEPTION 'Mục % đã ngừng sử dụng', NEW.ma_can_lam_sang;
        END IF;
        IF v_pham_vi IS NOT NULL AND v_pham_vi NOT IN ('CA_HAI', v_loai_benh_an) THEN
            RAISE EXCEPTION 'Mục % chỉ dùng cho bệnh án %, phiên khám là %',
                NEW.ma_can_lam_sang, v_pham_vi, v_loai_benh_an;
        END IF;
    ELSE
        IF ROW(NEW.ma_chi_dinh, NEW.ma_can_lam_sang) IS DISTINCT FROM ROW(OLD.ma_chi_dinh, OLD.ma_can_lam_sang) THEN
            RAISE EXCEPTION 'Không đổi phiếu hoặc mã mục của chi tiết %', OLD.ma_chi_tiet;
        END IF;
        IF OLD.trang_thai = 'HUY' AND NEW.trang_thai <> 'HUY' THEN
            RAISE EXCEPTION 'Mục % đã hủy', OLD.ma_can_lam_sang;
        END IF;
        IF OLD.trang_thai = 'CO_KET_QUA' AND NEW.trang_thai <> 'CO_KET_QUA' THEN
            RAISE EXCEPTION 'Mục % đã có kết quả, không đưa về chờ hoặc hủy được', OLD.ma_can_lam_sang;
        END IF;
    END IF;

    IF NEW.ma_ket_qua_can_lam_sang IS NOT NULL THEN
        SELECT pk.ma_ho_so INTO v_ho_so_ket_qua
        FROM public.ketquacanlamsang k
        JOIN public.phienkham pk ON pk.ma_phien_kham = k.ma_phien_kham
        WHERE k.ma_ket_qua_can_lam_sang = NEW.ma_ket_qua_can_lam_sang;
        IF v_ho_so_ket_qua IS DISTINCT FROM v_ho_so_chi_dinh THEN
            RAISE EXCEPTION 'Phiếu kết quả % không thuộc hồ sơ của chỉ định %',
                NEW.ma_ket_qua_can_lam_sang, NEW.ma_chi_dinh;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_chitietchidinhcanlamsang_kiem_tra
    BEFORE INSERT OR UPDATE ON public.chitietchidinhcanlamsang FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_chitietchidinhcanlamsang();

-- Tính lại trạng thái phiếu từ các mục (không đụng phiếu đã hủy).
CREATE OR REPLACE FUNCTION public.fn_tinh_trang_thai_chi_dinh(p_ma_chi_dinh BIGINT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_con_hieu_luc INTEGER;
    v_co_ket_qua   INTEGER;
    v_moi          TEXT;
BEGIN
    SELECT count(*) FILTER (WHERE trang_thai <> 'HUY'),
           count(*) FILTER (WHERE trang_thai = 'CO_KET_QUA')
    INTO v_con_hieu_luc, v_co_ket_qua
    FROM public.chitietchidinhcanlamsang
    WHERE ma_chi_dinh = p_ma_chi_dinh;
    IF v_con_hieu_luc = 0 THEN
        RETURN;
    END IF;
    v_moi := CASE
        WHEN v_co_ket_qua = 0 THEN 'CHO_KET_QUA'
        WHEN v_co_ket_qua < v_con_hieu_luc THEN 'MOT_PHAN'
        ELSE 'HOAN_THANH'
    END;
    UPDATE public.chidinhcanlamsang SET trang_thai = v_moi
    WHERE ma_chi_dinh = p_ma_chi_dinh AND trang_thai NOT IN ('HUY', v_moi);
END;
$$;

CREATE OR REPLACE FUNCTION public.fn_trg_chitietchidinhcanlamsang_trang_thai()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM public.fn_tinh_trang_thai_chi_dinh(OLD.ma_chi_dinh);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') AND (TG_OP = 'INSERT' OR NEW.ma_chi_dinh <> OLD.ma_chi_dinh) THEN
        PERFORM public.fn_tinh_trang_thai_chi_dinh(NEW.ma_chi_dinh);
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_chitietchidinhcanlamsang_trang_thai
    AFTER INSERT OR UPDATE OR DELETE ON public.chitietchidinhcanlamsang FOR EACH ROW
    EXECUTE FUNCTION public.fn_trg_chitietchidinhcanlamsang_trang_thai();

-- lab01: tạo phiếu chỉ định cùng danh sách mục (mã trùng được gộp).
CREATE OR REPLACE FUNCTION public.fn_tao_chi_dinh_can_lam_sang(
    p_ma_phien_kham   BIGINT,
    p_ma_bac_si       BIGINT,
    p_ds_ma           TEXT[],
    p_muc_do_uu_tien  TEXT DEFAULT 'THUONG',
    p_ly_do           TEXT DEFAULT NULL,
    p_ghi_chu         TEXT DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_loai_benh_an  TEXT;
    v_trang_thai_hs TEXT;
    v_khong_hop_le  TEXT;
    v_ma_chi_dinh   BIGINT;
BEGIN
    IF p_ds_ma IS NULL OR cardinality(p_ds_ma) = 0 THEN
        RAISE EXCEPTION 'Phiếu chỉ định phải có ít nhất một mục';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.nhanvien WHERE ma_nhan_vien = p_ma_bac_si) THEN
        RAISE EXCEPTION 'Người chỉ định phải là nhân viên y tế';
    END IF;

    SELECT pk.loai_benh_an, h.trang_thai INTO v_loai_benh_an, v_trang_thai_hs
    FROM public.phienkham pk
    JOIN public.hosobenhan h ON h.ma_ho_so = pk.ma_ho_so
    WHERE pk.ma_phien_kham = p_ma_phien_kham;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không có phiên khám %', p_ma_phien_kham;
    END IF;
    IF v_trang_thai_hs = 'cancelled' THEN
        RAISE EXCEPTION 'Hồ sơ của phiên khám % đã hủy, không chỉ định được', p_ma_phien_kham;
    END IF;

    SELECT string_agg(DISTINCT x.ma, ', ') INTO v_khong_hop_le
    FROM unnest(p_ds_ma) AS x(ma)
    LEFT JOIN public.danhmuccanlamsang d ON d.ma_can_lam_sang = x.ma
    WHERE d.ma_can_lam_sang IS NULL
       OR NOT d.dang_su_dung
       OR d.pham_vi NOT IN ('CA_HAI', v_loai_benh_an);
    IF v_khong_hop_le IS NOT NULL THEN
        RAISE EXCEPTION 'Mục không có, đã ngừng dùng hoặc không dùng cho bệnh án %: %', v_loai_benh_an, v_khong_hop_le;
    END IF;

    INSERT INTO public.chidinhcanlamsang (ma_phien_kham, ma_bac_si, muc_do_uu_tien, ly_do_chi_dinh, ghi_chu)
    VALUES (p_ma_phien_kham, p_ma_bac_si, p_muc_do_uu_tien,
            nullif(btrim(p_ly_do), ''), nullif(btrim(p_ghi_chu), ''))
    RETURNING ma_chi_dinh INTO v_ma_chi_dinh;

    INSERT INTO public.chitietchidinhcanlamsang (ma_chi_dinh, ma_can_lam_sang)
    SELECT DISTINCT v_ma_chi_dinh, x.ma FROM unnest(p_ds_ma) AS x(ma);

    RETURN v_ma_chi_dinh;
END;
$$;

-- Ghi nhận phiếu kết quả (ketquacanlamsang, đã nhập trước) cho các mục của chỉ định.
-- p_ds_ma NULL = mọi mục đang chờ. Gọi lại với mục đã có kết quả = sửa liên kết.
CREATE OR REPLACE FUNCTION public.fn_ghi_ket_qua_chi_dinh(
    p_ma_chi_dinh  BIGINT,
    p_ma_ket_qua   BIGINT,
    p_ds_ma        TEXT[] DEFAULT NULL
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai  TEXT;
    v_khong_co    TEXT;
    v_so          INTEGER;
BEGIN
    SELECT trang_thai INTO v_trang_thai
    FROM public.chidinhcanlamsang WHERE ma_chi_dinh = p_ma_chi_dinh FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không có phiếu chỉ định %', p_ma_chi_dinh;
    END IF;
    IF v_trang_thai = 'HUY' THEN
        RAISE EXCEPTION 'Phiếu chỉ định % đã hủy', p_ma_chi_dinh;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.ketquacanlamsang WHERE ma_ket_qua_can_lam_sang = p_ma_ket_qua) THEN
        RAISE EXCEPTION 'Không có phiếu kết quả %', p_ma_ket_qua;
    END IF;

    IF p_ds_ma IS NOT NULL THEN
        SELECT string_agg(DISTINCT x.ma, ', ') INTO v_khong_co
        FROM unnest(p_ds_ma) AS x(ma)
        WHERE NOT EXISTS (
            SELECT 1 FROM public.chitietchidinhcanlamsang i
            WHERE i.ma_chi_dinh = p_ma_chi_dinh AND i.ma_can_lam_sang = x.ma AND i.trang_thai <> 'HUY'
        );
        IF v_khong_co IS NOT NULL THEN
            RAISE EXCEPTION 'Mục không có trong phiếu % (hoặc đã hủy): %', p_ma_chi_dinh, v_khong_co;
        END IF;
    END IF;

    UPDATE public.chitietchidinhcanlamsang
    SET trang_thai = 'CO_KET_QUA',
        ma_ket_qua_can_lam_sang = p_ma_ket_qua,
        thoi_diem_co_ket_qua = clock_timestamp()
    WHERE ma_chi_dinh = p_ma_chi_dinh
      AND trang_thai <> 'HUY'
      AND ((p_ds_ma IS NULL AND trang_thai = 'CHO_KET_QUA') OR ma_can_lam_sang = ANY (p_ds_ma));
    GET DIAGNOSTICS v_so = ROW_COUNT;
    RETURN v_so;
END;
$$;

-- Hủy cả phiếu: chỉ khi CHƯA có kết quả nào (có rồi thì hủy từng mục còn chờ).
-- TRUE nếu vừa hủy; FALSE nếu không có hoặc đã hủy.
CREATE OR REPLACE FUNCTION public.fn_huy_chi_dinh(
    p_ma_chi_dinh   BIGINT,
    p_ma_nguoi_huy  BIGINT,
    p_ly_do         TEXT DEFAULT NULL
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai TEXT;
BEGIN
    IF p_ma_nguoi_huy IS NULL THEN
        RAISE EXCEPTION 'Phải ghi nhận người hủy chỉ định';
    END IF;
    SELECT trang_thai INTO v_trang_thai
    FROM public.chidinhcanlamsang WHERE ma_chi_dinh = p_ma_chi_dinh FOR UPDATE;
    IF NOT FOUND OR v_trang_thai = 'HUY' THEN
        RETURN FALSE;
    END IF;
    IF EXISTS (
        SELECT 1 FROM public.chitietchidinhcanlamsang
        WHERE ma_chi_dinh = p_ma_chi_dinh AND trang_thai = 'CO_KET_QUA'
    ) THEN
        RAISE EXCEPTION 'Phiếu % đã có kết quả; hãy hủy từng mục còn chờ bằng fn_huy_muc_chi_dinh', p_ma_chi_dinh;
    END IF;

    -- Hủy phiếu trước để tính lại trạng thái không ghi đè HUY.
    UPDATE public.chidinhcanlamsang
    SET trang_thai = 'HUY', thoi_diem_huy = clock_timestamp(),
        ma_nguoi_huy = p_ma_nguoi_huy, ly_do_huy = nullif(btrim(p_ly_do), '')
    WHERE ma_chi_dinh = p_ma_chi_dinh;
    UPDATE public.chitietchidinhcanlamsang SET trang_thai = 'HUY'
    WHERE ma_chi_dinh = p_ma_chi_dinh AND trang_thai = 'CHO_KET_QUA';
    RETURN TRUE;
END;
$$;

-- Hủy một mục còn chờ. Không cho hủy mục cuối cùng còn hiệu lực (khi đó hủy cả phiếu).
-- TRUE nếu vừa hủy; FALSE nếu mục không có, đã có kết quả hoặc đã hủy.
CREATE OR REPLACE FUNCTION public.fn_huy_muc_chi_dinh(p_ma_chi_dinh BIGINT, p_ma_can_lam_sang TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    PERFORM 1 FROM public.chidinhcanlamsang
    WHERE ma_chi_dinh = p_ma_chi_dinh AND trang_thai <> 'HUY' FOR UPDATE;
    IF NOT FOUND THEN
        RETURN FALSE;
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.chitietchidinhcanlamsang
        WHERE ma_chi_dinh = p_ma_chi_dinh AND ma_can_lam_sang = p_ma_can_lam_sang AND trang_thai = 'CHO_KET_QUA'
    ) THEN
        RETURN FALSE;
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.chitietchidinhcanlamsang
        WHERE ma_chi_dinh = p_ma_chi_dinh AND ma_can_lam_sang <> p_ma_can_lam_sang AND trang_thai <> 'HUY'
    ) THEN
        RAISE EXCEPTION 'Mục % là mục cuối cùng của phiếu %; hãy hủy cả phiếu bằng fn_huy_chi_dinh',
            p_ma_can_lam_sang, p_ma_chi_dinh;
    END IF;

    UPDATE public.chitietchidinhcanlamsang SET trang_thai = 'HUY'
    WHERE ma_chi_dinh = p_ma_chi_dinh AND ma_can_lam_sang = p_ma_can_lam_sang;
    RETURN TRUE;
END;
$$;

-- Tổng quan phiếu chỉ định (danh sách cho bác sĩ / phòng xét nghiệm).
CREATE VIEW public.v_chidinhcanlamsang_tong_quan AS
SELECT c.ma_chi_dinh,
       c.ma_phien_kham,
       pk.ma_ho_so,
       h.ma_benh_nhan,
       pk.loai_benh_an,
       c.ma_bac_si,
       c.muc_do_uu_tien,
       c.trang_thai,
       c.thoi_diem_chi_dinh,
       count(i.ma_chi_tiet) FILTER (WHERE i.trang_thai <> 'HUY') AS so_muc,
       count(i.ma_chi_tiet) FILTER (WHERE i.trang_thai = 'CO_KET_QUA') AS so_muc_co_ket_qua,
       array_agg(i.ma_can_lam_sang ORDER BY i.ma_chi_tiet)
           FILTER (WHERE i.trang_thai = 'CHO_KET_QUA') AS cac_muc_dang_cho
FROM public.chidinhcanlamsang c
JOIN public.phienkham pk ON pk.ma_phien_kham = c.ma_phien_kham
JOIN public.hosobenhan h ON h.ma_ho_so = pk.ma_ho_so
LEFT JOIN public.chitietchidinhcanlamsang i ON i.ma_chi_dinh = c.ma_chi_dinh
GROUP BY c.ma_chi_dinh, pk.ma_phien_kham, h.ma_ho_so;

COMMENT ON TABLE public.danhmuccanlamsang IS 'Danh mục cận lâm sàng (xét nghiệm, chẩn đoán hình ảnh); team khác thêm mục bằng dữ liệu.';
COMMENT ON COLUMN public.danhmuccanlamsang.pham_vi IS 'CAP, MAN hoặc CA_HAI: loại bệnh án được chỉ định mục này.';
COMMENT ON COLUMN public.danhmuccanlamsang.cot_ket_qua IS 'Cột kết quả tương ứng (bang.cot); NULL nếu mục ghi ở can_lam_sang_khac_ghi_chu.';
COMMENT ON TABLE public.chidinhcanlamsang IS 'Phiếu chỉ định cận lâm sàng (lab_requests trong đặc tả). Trạng thái tự tính từ các mục.';
COMMENT ON TABLE public.chitietchidinhcanlamsang IS 'Từng mục của phiếu chỉ định; có kết quả = trỏ tới ketquacanlamsang cùng hồ sơ.';
COMMENT ON VIEW public.v_chidinhcanlamsang_tong_quan IS 'Tổng quan phiếu chỉ định: số mục, số mục có kết quả, các mục đang chờ.';


-- 07_migration_khoa_phong.sql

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

-- 08_migration_avatar.sql

SET LOCAL lock_timeout = '5s';

-- Backend lưu file trong kho tệp. Database chỉ giữ đường dẫn tương đối, ví dụ avatars/123/a.webp.
-- Chưa có ảnh hoặc đã gỡ ảnh thì để NULL. Không lưu đường dẫn tải có chữ ký tạm thời.
ALTER TABLE public.nguoi
    ADD COLUMN duong_dan_anh_dai_dien VARCHAR(500),
    ADD CONSTRAINT ck_nguoi_anh_dai_dien CHECK (
        duong_dan_anh_dai_dien IS NULL OR (
            btrim(duong_dan_anh_dai_dien) <> ''
            AND duong_dan_anh_dai_dien !~ '(^/|://|[?#]|(^|/)[.][.](/|$)|[[:cntrl:]])'
        )
    );
COMMENT ON COLUMN public.nguoi.duong_dan_anh_dai_dien IS 'Khóa tệp avatar, không lưu URL ký tạm hay nội dung tệp.';

-- 09_migration_template_benh_an.sql

SET LOCAL search_path = public;
SET LOCAL lock_timeout = '5s';

-- 1. Mỗi dòng maubieu là một phiên bản. Chỉ mẫu BENH_AN có tác giả bắt buộc và phạm vi chia sẻ.
-- PHAN_LOAI vẫn dùng cơ chế phát hành của 14_12.
INSERT INTO public.danhmucloaimau(ma_loai_mau,ten_loai)
VALUES ('BENH_AN','Bệnh án tùy chỉnh');

ALTER TABLE public.maubieu
    ADD COLUMN pham_vi_chia_se VARCHAR(12),
    ADD CONSTRAINT ck_mau_ba_chu CHECK (
        CASE WHEN loai_mau='BENH_AN' THEN ma_nguoi_tao IS NOT NULL
            AND pham_vi_chia_se IS NOT NULL AND pham_vi_chia_se IN ('RIENG_TU','CONG_KHAI')
        ELSE pham_vi_chia_se IS NULL END
    );
CREATE UNIQUE INDEX uq_mau_ba_dang_dung ON public.maubieu(ma_code)
    WHERE loai_mau='BENH_AN' AND trang_thai='DANG_DUNG';

-- 2. Quyền tạo và sửa mẫu. Dùng ma_nguoi, không dùng ma_tai_khoan.
-- Ví dụ trong cùng transaction: SELECT set_config('mayday.ma_nguoi', '123', true);
-- Chỉ backend tin cậy đặt mayday.ma_nguoi trong transaction từ phiên đăng nhập.
-- Không dùng GUC để xác thực client SQL trực tiếp.
CREATE FUNCTION public.fn_bac_si_hien_tai() RETURNS BIGINT
LANGUAGE sql STABLE AS $$
    SELECT n.ma_nhan_vien FROM public.nhanvien n
    JOIN public.taikhoan t ON t.ma_nguoi=n.ma_nhan_vien
    JOIN public.vaitro v ON v.ma_vai_tro=t.ma_vai_tro
    WHERE t.trang_thai_hoat_dong AND v.ten_vai_tro='bac_si'
      AND n.ma_nhan_vien=NULLIF(current_setting('mayday.ma_nguoi',true),'')::bigint
$$;

-- Tác giả tạo nháp rồi tự phát hành. Không cho chuyển quyền sở hữu bằng cách sửa ma_nguoi_tao.
-- Mã mẫu dùng chung giữa các phiên bản, nên cần khóa theo mã khi tạo phiên bản mới.
CREATE FUNCTION public.fn_trg_chu_mau_benh_an() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    bs bigint;
BEGIN
    IF TG_OP='UPDATE' AND (OLD.loai_mau='BENH_AN' OR NEW.loai_mau='BENH_AN')
       AND ROW(OLD.loai_mau,OLD.ma_nguoi_tao,OLD.ma_code,OLD.phien_ban,OLD.ma_mau)
       IS DISTINCT FROM ROW(NEW.loai_mau,NEW.ma_nguoi_tao,NEW.ma_code,NEW.phien_ban,NEW.ma_mau) THEN
        RAISE EXCEPTION 'Không đổi loại, chủ, mã hoặc phiên bản mẫu bệnh án';
    END IF;
    IF TG_OP='DELETE' THEN
        IF OLD.loai_mau='BENH_AN' AND OLD.ma_nguoi_tao IS DISTINCT FROM public.fn_bac_si_hien_tai() THEN
            RAISE EXCEPTION 'Chỉ tác giả được xóa mẫu' USING ERRCODE='42501';
        END IF;
        RETURN OLD;
    END IF;
    -- fn_phat_hanh_mau của 14_12 thay phiên bản theo ma_code toàn cục.
    IF TG_OP='INSERT' OR NEW.ma_code IS DISTINCT FROM OLD.ma_code OR NEW.loai_mau IS DISTINCT FROM OLD.loai_mau THEN
        PERFORM pg_advisory_xact_lock(hashtextextended(NEW.ma_code, 1512));
        IF EXISTS (SELECT FROM public.maubieu m WHERE m.ma_code=NEW.ma_code
            AND (m.loai_mau='BENH_AN' OR NEW.loai_mau='BENH_AN')
            AND (m.loai_mau<>NEW.loai_mau OR m.ma_nguoi_tao IS DISTINCT FROM NEW.ma_nguoi_tao)) THEN
            RAISE EXCEPTION 'Mã mẫu đã thuộc loại hoặc tác giả khác';
        END IF;
    END IF;
    IF NEW.loai_mau='BENH_AN' THEN
        bs := public.fn_bac_si_hien_tai();
        IF bs IS NULL OR bs IS DISTINCT FROM NEW.ma_nguoi_tao THEN
            RAISE EXCEPTION 'Cần bác sĩ là tác giả mẫu' USING ERRCODE='42501';
        END IF;
        IF TG_OP='INSERT' AND NEW.trang_thai<>'NHAP' THEN
            RAISE EXCEPTION 'Phải tạo nháp trước khi phát hành';
        END IF;
        NEW.pham_vi_chia_se := coalesce(NEW.pham_vi_chia_se,'RIENG_TU');
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_chu_mau_benh_an BEFORE INSERT OR UPDATE OR DELETE ON public.maubieu
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_chu_mau_benh_an();

-- Các trigger cũ của phanmau, cauhoi và luachon cùng gọi hàm này.
CREATE OR REPLACE FUNCTION public.fn_kiem_tra_mau_con_nhap(p_ma_mau BIGINT)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE m public.maubieu%ROWTYPE;
BEGIN
    SELECT * INTO m FROM public.maubieu WHERE ma_mau=p_ma_mau FOR SHARE;
    IF m.trang_thai <> 'NHAP' THEN
        RAISE EXCEPTION 'Mẫu % đã phát hành, không sửa nội dung được; hãy tạo phiên bản mới', p_ma_mau;
    END IF;
    IF m.loai_mau='BENH_AN' AND m.ma_nguoi_tao IS DISTINCT FROM public.fn_bac_si_hien_tai() THEN
        RAISE EXCEPTION 'Chỉ tác giả được sửa nội dung' USING ERRCODE='42501';
    END IF;
END $$;

-- Danh sách cho bác sĩ đang đăng nhập: mẫu của mình (kể cả nháp) và mẫu công khai đang dùng.
-- Không dùng danh sách này để dựng lại bệnh án cũ đã dùng mẫu ngừng phát hành.
CREATE FUNCTION public.fn_danh_sach_mau_benh_an() RETURNS SETOF public.maubieu
LANGUAGE sql STABLE AS $$
    SELECT m.* FROM public.maubieu m
    WHERE m.loai_mau='BENH_AN' AND public.fn_bac_si_hien_tai() IS NOT NULL
      AND (m.ma_nguoi_tao=public.fn_bac_si_hien_tai()
        OR (m.trang_thai='DANG_DUNG' AND m.pham_vi_chia_se='CONG_KHAI'))
    ORDER BY m.ma_code,m.phien_ban DESC
$$;

-- 3. Sao chép cấu trúc gồm phần, câu hỏi, điều kiện và lựa chọn. Không sao chép câu trả lời.
-- Ví dụ: fn_sao_chep_mau_benh_an(12) tạo phiên bản kế tiếp, (12, 'MA_MOI') tạo mẫu khác.
-- Mã mới = bản sao độc lập. NULL = phiên bản mới của chính tác giả.
CREATE FUNCTION public.fn_sao_chep_mau_benh_an(p_nguon bigint, p_ma_moi text DEFAULT NULL)
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE
    m public.maubieu%ROWTYPE;
    bs bigint := public.fn_bac_si_hien_tai();
    dich bigint;
    pb integer := 1;
BEGIN
    SELECT * INTO m FROM public.maubieu WHERE ma_mau=p_nguon AND loai_mau='BENH_AN' FOR SHARE;
    IF NOT FOUND OR bs IS NULL OR (bs<>m.ma_nguoi_tao AND
          (p_ma_moi IS NULL OR m.trang_thai<>'DANG_DUNG' OR m.pham_vi_chia_se<>'CONG_KHAI')) THEN
        RAISE EXCEPTION 'Không có quyền sao chép mẫu' USING ERRCODE='42501';
    END IF;
    PERFORM pg_advisory_xact_lock(hashtextextended(coalesce(p_ma_moi,m.ma_code),1512));
    IF p_ma_moi IS NULL THEN
        SELECT max(phien_ban)+1 INTO pb FROM public.maubieu WHERE ma_code=m.ma_code;
    ELSIF EXISTS (SELECT FROM public.maubieu WHERE ma_code=p_ma_moi) THEN
        RAISE EXCEPTION 'Bản sao phải có mã mới';
    END IF;
    INSERT INTO public.maubieu(ma_code,phien_ban,loai_mau,ten_mau,mo_ta,ma_nguoi_tao)
    VALUES (coalesce(p_ma_moi,m.ma_code),pb,'BENH_AN',m.ten_mau,m.mo_ta,bs)
    RETURNING ma_mau INTO dich;
    INSERT INTO public.phanmau(ma_mau,tieu_de,mo_ta,thu_tu)
    SELECT dich,tieu_de,mo_ta,thu_tu FROM public.phanmau WHERE ma_mau=p_nguon;
    INSERT INTO public.cauhoi(ma_mau,ma_phan,ma_code,noi_dung,loai_cau_hoi,bat_buoc,
        thu_tu,don_vi,gia_tri_nho_nhat,gia_tri_lon_nhat)
    SELECT dich,d.ma_phan,q.ma_code,q.noi_dung,q.loai_cau_hoi,q.bat_buoc,
        q.thu_tu,q.don_vi,q.gia_tri_nho_nhat,q.gia_tri_lon_nhat
    FROM public.cauhoi q JOIN public.phanmau s ON s.ma_phan=q.ma_phan
    JOIN public.phanmau d ON d.ma_mau=dich AND d.thu_tu=s.thu_tu WHERE q.ma_mau=p_nguon;
    -- Ánh xạ lại khóa cha theo mã ổn định, không mang ID cũ sang bản sao.
    UPDATE public.cauhoi d SET ma_cau_hoi_cha=cha.ma_cau_hoi,dieu_kien_hien_thi=q.dieu_kien_hien_thi
    FROM public.cauhoi q JOIN public.cauhoi g ON g.ma_cau_hoi=q.ma_cau_hoi_cha
    JOIN public.cauhoi cha ON cha.ma_mau=dich AND cha.ma_code=g.ma_code
    WHERE d.ma_mau=dich AND q.ma_mau=p_nguon AND d.ma_code=q.ma_code;
    INSERT INTO public.luachon(ma_cau_hoi,loai_cau_hoi,ma_code,noi_dung,thu_tu)
    SELECT d.ma_cau_hoi,l.loai_cau_hoi,l.ma_code,l.noi_dung,l.thu_tu
    FROM public.luachon l JOIN public.cauhoi q ON q.ma_cau_hoi=l.ma_cau_hoi
    JOIN public.cauhoi d ON d.ma_mau=dich AND d.ma_code=q.ma_code WHERE q.ma_mau=p_nguon;
    RETURN dich;
END $$;

-- 4. Hồ sơ chờ nhận ca đã có mẫu ban đầu. Phiên đầu dùng đúng mẫu này.
-- Mỗi lần tái khám có thể chọn mẫu khác. Cả hai cột mới đều để NULL với CAP và MAN.
ALTER TABLE public.hosobenhan
    ADD COLUMN ma_mau_ban_dau bigint REFERENCES public.maubieu(ma_mau),
    DROP CONSTRAINT ck_hosobenhan_loai,
    ADD CONSTRAINT ck_hosobenhan_loai CHECK (loai_benh_an IN ('CAP','MAN','TUY_CHINH')),
    ADD CONSTRAINT ck_hoso_mau_ban_dau CHECK ((loai_benh_an='TUY_CHINH')=(ma_mau_ban_dau IS NOT NULL));
ALTER TABLE public.phienkham
    ADD COLUMN ma_mau bigint REFERENCES public.maubieu(ma_mau),
    DROP CONSTRAINT ck_phienkham_loai,
    ADD CONSTRAINT ck_phienkham_loai CHECK (loai_benh_an IN ('CAP','MAN','TUY_CHINH')),
    ADD CONSTRAINT ck_phien_mau CHECK ((loai_benh_an='TUY_CHINH')=(ma_mau IS NOT NULL)),
    ADD CONSTRAINT uq_phien_mau UNIQUE (ma_phien_kham,ma_mau);

-- Phiếu BENH_AN phải thuộc đúng hồ sơ và đúng phiên bản mẫu mà phiên khám đã chọn.
-- Dùng lại uq_phien_hoso của 14_12. Phiếu PHAN_LOAI vẫn tạo được trước khi có phiên khám.
ALTER TABLE public.phieutraloi
    ADD COLUMN ma_phien_kham bigint,
    ADD CONSTRAINT fk_tra_loi_phien_hoso FOREIGN KEY (ma_phien_kham,ma_ho_so)
        REFERENCES public.phienkham(ma_phien_kham,ma_ho_so),
    ADD CONSTRAINT fk_tra_loi_phien_mau FOREIGN KEY (ma_phien_kham,ma_mau)
        REFERENCES public.phienkham(ma_phien_kham,ma_mau),
    ADD CONSTRAINT ck_tra_loi_phien CHECK (
        CASE WHEN loai_mau='BENH_AN' THEN ma_phien_kham IS NOT NULL AND ma_ho_so IS NOT NULL
             ELSE ma_phien_kham IS NULL END);
CREATE INDEX idx_tra_loi_phien ON public.phieutraloi(ma_phien_kham) WHERE ma_phien_kham IS NOT NULL;

-- 5. Kiểm tra lúc chọn mẫu, không kiểm tra lại trạng thái phát hành mỗi khi sửa hồ sơ cũ.
-- Chỉ kiểm tra quyền khi chọn mẫu. Đổi trạng thái mẫu không làm hỏng lịch sử.
CREATE FUNCTION public.fn_trg_chon_mau_benh_an() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    m public.maubieu%ROWTYPE;
    id_mau bigint;
    bs bigint;
    ban_dau bigint;
BEGIN
    IF TG_OP='UPDATE' AND (OLD.loai_benh_an='TUY_CHINH' OR NEW.loai_benh_an='TUY_CHINH') THEN
        IF OLD.loai_benh_an<>NEW.loai_benh_an THEN
            RAISE EXCEPTION 'Không đổi loại hồ sơ hoặc phiên tùy chỉnh';
        END IF;
        IF TG_TABLE_NAME='hosobenhan' THEN
            IF OLD.ma_mau_ban_dau IS DISTINCT FROM NEW.ma_mau_ban_dau THEN
                RAISE EXCEPTION 'Không đổi mẫu ban đầu';
            END IF;
        ELSIF ROW(OLD.ma_mau,OLD.ma_ho_so,OLD.lan_kham_thu,OLD.ma_bac_si)
              IS DISTINCT FROM ROW(NEW.ma_mau,NEW.ma_ho_so,NEW.lan_kham_thu,NEW.ma_bac_si) THEN
            RAISE EXCEPTION 'Không chuyển phiên tùy chỉnh đã tạo';
        END IF;
        RETURN NEW;
    END IF;
    IF NEW.loai_benh_an<>'TUY_CHINH' THEN RETURN NEW; END IF;
    IF TG_TABLE_NAME='hosobenhan' THEN
        id_mau := NEW.ma_mau_ban_dau;
        bs := public.fn_bac_si_hien_tai();
    ELSE
        id_mau := NEW.ma_mau;
        bs := public.fn_bac_si_hien_tai();
        IF bs IS DISTINCT FROM NEW.ma_bac_si THEN
            RAISE EXCEPTION 'Cần đúng bác sĩ khám' USING ERRCODE='42501';
        END IF;
        SELECT ma_mau_ban_dau INTO ban_dau FROM public.hosobenhan
            WHERE ma_ho_so=NEW.ma_ho_so FOR UPDATE;
        IF NEW.lan_kham_thu=1 AND id_mau IS DISTINCT FROM ban_dau THEN
            RAISE EXCEPTION 'Phiên đầu phải dùng mẫu ban đầu';
        ELSIF NEW.lan_kham_thu>1 AND NOT EXISTS
            (SELECT FROM public.phienkham WHERE ma_ho_so=NEW.ma_ho_so AND lan_kham_thu=1) THEN
            RAISE EXCEPTION 'Chưa có phiên đầu';
        END IF;
        IF NEW.lan_kham_thu>1 THEN ban_dau := NULL; END IF;
    END IF;
    SELECT * INTO m FROM public.maubieu WHERE ma_mau=id_mau AND loai_mau='BENH_AN' FOR SHARE;
    -- Cho nhận ca đã đặt mẫu trước khi tác giả phát hành phiên bản thay thế.
    IF NOT FOUND OR (m.trang_thai<>'DANG_DUNG' AND id_mau IS DISTINCT FROM ban_dau) OR
        (m.pham_vi_chia_se='RIENG_TU' AND bs IS DISTINCT FROM m.ma_nguoi_tao) THEN
        RAISE EXCEPTION 'Mẫu bệnh án không khả dụng' USING ERRCODE='42501';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_chon_mau_ho_so BEFORE INSERT OR UPDATE ON public.hosobenhan
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_chon_mau_benh_an();
CREATE TRIGGER trg_chon_mau_phien BEFORE INSERT OR UPDATE ON public.phienkham
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_chon_mau_benh_an();

-- Đã gắn phiếu vào phiên khám thì không chuyển sang phiên khác, kể cả khi hai phiên dùng cùng mẫu.
CREATE FUNCTION public.fn_trg_giu_phien_tra_loi() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.loai_mau='BENH_AN' AND NOT EXISTS (
        SELECT FROM public.phienkham WHERE ma_phien_kham=OLD.ma_phien_kham
          AND ma_bac_si=public.fn_bac_si_hien_tai()
    ) THEN
        RAISE EXCEPTION 'Chỉ bác sĩ khám được sửa phiếu bệnh án' USING ERRCODE='42501';
    END IF;
    IF TG_OP='DELETE' THEN RETURN OLD; END IF;
    IF NEW.ma_phien_kham IS DISTINCT FROM OLD.ma_phien_kham THEN
        RAISE EXCEPTION 'Không chuyển phiếu sang phiên khác';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_giu_phien_tra_loi BEFORE UPDATE OR DELETE ON public.phieutraloi
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_giu_phien_tra_loi();

-- 6. Đọc mẫu và ghi câu trả lời. Kiểm tra cả trường hợp gọi thẳng hàm lấy chi tiết theo mã mẫu.
-- Giữ nguyên JSON mẫu phân loại. Không trả cấu trúc mẫu riêng qua ID đoán được.
CREATE OR REPLACE FUNCTION public.fn_cau_truc_mau(p_ma_mau BIGINT)
RETURNS JSONB
LANGUAGE sql
STABLE
AS $$
    SELECT jsonb_build_object(
        'ma_mau', m.ma_mau,
        'ma_code', m.ma_code,
        'phien_ban', m.phien_ban,
        'loai_mau', m.loai_mau,
        'ten_mau', m.ten_mau,
        'mo_ta', m.mo_ta,
        'trang_thai', m.trang_thai,
        'phan', coalesce((
            SELECT jsonb_agg(jsonb_build_object(
                'ma_phan', p.ma_phan,
                'tieu_de', p.tieu_de,
                'mo_ta', p.mo_ta,
                'cau_hoi', coalesce((
                    SELECT jsonb_agg(jsonb_build_object(
                        'ma_cau_hoi', q.ma_cau_hoi,
                        'ma_code', q.ma_code,
                        'noi_dung', q.noi_dung,
                        'loai', q.loai_cau_hoi,
                        'bat_buoc', q.bat_buoc,
                        'don_vi', q.don_vi,
                        'nho_nhat', q.gia_tri_nho_nhat,
                        'lon_nhat', q.gia_tri_lon_nhat,
                        'ma_code_cau_hoi_cha', qc.ma_code,
                        'dieu_kien_hien_thi', q.dieu_kien_hien_thi,
                        'lua_chon', coalesce((
                            SELECT jsonb_agg(jsonb_build_object(
                                'ma_code', l.ma_code, 'noi_dung', l.noi_dung
                            ) ORDER BY l.thu_tu)
                            FROM public.luachon l WHERE l.ma_cau_hoi = q.ma_cau_hoi
                        ), '[]'::JSONB)
                    ) ORDER BY q.thu_tu)
                    FROM public.cauhoi q
                    LEFT JOIN public.cauhoi qc ON qc.ma_cau_hoi = q.ma_cau_hoi_cha
                    WHERE q.ma_phan = p.ma_phan
                ), '[]'::JSONB)
            ) ORDER BY p.thu_tu)
            FROM public.phanmau p WHERE p.ma_mau = m.ma_mau
        ), '[]'::JSONB)
    )
    FROM public.maubieu m
    WHERE m.ma_mau = p_ma_mau AND (m.loai_mau <> 'BENH_AN' OR
        (public.fn_bac_si_hien_tai() IS NOT NULL AND
         (m.ma_nguoi_tao=public.fn_bac_si_hien_tai() OR
          (m.trang_thai='DANG_DUNG' AND m.pham_vi_chia_se='CONG_KHAI'))));
$$;

-- Ghi phiếu cho phiên đã chọn hợp lệ, kể cả khi bản mẫu vừa ngừng dùng.
CREATE OR REPLACE FUNCTION public.fn_trg_phieutraloi()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai_mau TEXT;
BEGIN
    IF TG_OP = 'INSERT' THEN
        SELECT trang_thai, loai_mau INTO v_trang_thai_mau, NEW.loai_mau
        FROM public.maubieu WHERE ma_mau = NEW.ma_mau;
        IF NEW.loai_mau='BENH_AN' THEN
            IF NOT EXISTS (SELECT FROM public.phienkham pk
                WHERE pk.ma_phien_kham=NEW.ma_phien_kham
                  AND pk.ma_bac_si=public.fn_bac_si_hien_tai()) THEN
                RAISE EXCEPTION 'Chỉ bác sĩ khám được tạo phiếu bệnh án' USING ERRCODE='42501';
            END IF;
        ELSIF v_trang_thai_mau IS DISTINCT FROM 'DANG_DUNG' THEN
            RAISE EXCEPTION 'Chỉ tạo phiếu cho mẫu đang dùng (DANG_DUNG)';
        END IF;
        RETURN NEW;
    END IF;

    IF TG_OP = 'DELETE' THEN
        IF OLD.trang_thai = 'DA_NOP' THEN
            RAISE EXCEPTION 'Phiếu % đã nộp, không xóa được', OLD.ma_phieu;
        END IF;
        RETURN OLD;
    END IF;

    IF ROW(NEW.ma_mau, NEW.loai_mau, NEW.thoi_diem_tao)
       IS DISTINCT FROM ROW(OLD.ma_mau, OLD.loai_mau, OLD.thoi_diem_tao) THEN
        RAISE EXCEPTION 'Không đổi mẫu hoặc thời điểm tạo của phiếu';
    END IF;
    IF OLD.ma_benh_nhan IS NOT NULL AND NEW.ma_benh_nhan IS DISTINCT FROM OLD.ma_benh_nhan THEN
        RAISE EXCEPTION 'Phiếu % đã gắn bệnh nhân, không đổi được', OLD.ma_phieu;
    END IF;
    IF OLD.ma_ho_so IS NOT NULL AND NEW.ma_ho_so IS DISTINCT FROM OLD.ma_ho_so THEN
        RAISE EXCEPTION 'Phiếu % đã gắn hồ sơ, không đổi được', OLD.ma_phieu;
    END IF;
    IF OLD.trang_thai = 'DA_NOP'
       AND ROW(NEW.trang_thai, NEW.thoi_diem_nop) IS DISTINCT FROM ROW(OLD.trang_thai, OLD.thoi_diem_nop) THEN
        RAISE EXCEPTION 'Phiếu % đã nộp, không đổi trạng thái được', OLD.ma_phieu;
    END IF;
    RETURN NEW;
END;
$$;

-- Người được dùng mẫu công khai không đương nhiên được ghi câu trả lời của ca khác.
CREATE FUNCTION public.fn_trg_quyen_ghi_cau_tra_loi() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE ids bigint[];
BEGIN
    IF TG_TABLE_NAME='cautraloi' THEN
        ids := ARRAY[OLD.ma_phieu,NEW.ma_phieu];
    ELSE
        SELECT array_agg(ma_phieu) INTO ids FROM public.cautraloi
        WHERE ma_cau_tra_loi IN (OLD.ma_cau_tra_loi,NEW.ma_cau_tra_loi);
    END IF;
    IF EXISTS (
        SELECT FROM public.phieutraloi t JOIN public.phienkham k USING (ma_phien_kham)
        WHERE t.ma_phieu=ANY(ids) AND t.loai_mau='BENH_AN'
          AND k.ma_bac_si IS DISTINCT FROM public.fn_bac_si_hien_tai()
    ) THEN
        RAISE EXCEPTION 'Không được sửa câu trả lời của ca khác' USING ERRCODE='42501';
    END IF;
    IF TG_OP='DELETE' THEN RETURN OLD; END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_quyen_ghi_tra_loi BEFORE INSERT OR UPDATE OR DELETE ON public.cautraloi
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_quyen_ghi_cau_tra_loi();
CREATE TRIGGER trg_quyen_ghi_lua_chon BEFORE INSERT OR UPDATE OR DELETE ON public.cautraloiluachon
    FOR EACH ROW EXECUTE FUNCTION public.fn_trg_quyen_ghi_cau_tra_loi();

-- 7. Khóa quyền gọi các hàm mới ngay trong transaction này. Bước 10 cấp quyền cho service_role.
-- Không cho API gọi hàm mới qua quyền EXECUTE mặc định, kể cả trước bước 10.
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
