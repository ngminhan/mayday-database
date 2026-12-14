-- Migration 03: quên mật khẩu + khung biểu mẫu / bộ câu hỏi phân loại bệnh án.
-- Chạy trên database ĐANG Ở bản 30_11_ver2; chỉ chạy một lần. Sau đó chạy 04.
-- Database mới: chỉ cần New_restructured.sql (đã gồm toàn bộ).
-- Chỉ TẠO MỚI bảng, hàm, trigger, view; không sửa hay xóa bảng/dữ liệu đang có.
BEGIN;

SET LOCAL search_path = public;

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

COMMIT;
