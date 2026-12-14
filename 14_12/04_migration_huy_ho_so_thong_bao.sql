-- Migration 04: hủy (xóa mềm) hồ sơ bệnh án + hộp thông báo + thiết bị nhận thông báo đẩy.
-- Chạy SAU migration 03; chỉ chạy một lần.
-- Bảng đang dùng chung chỉ được THÊM: 3 cột cho phép NULL ở hosobenhan, 1 ràng buộc UNIQUE
-- ở phiendangnhap (luôn thỏa vì đã có khóa chính). Không đổi FK, không thêm trigger chặn thao tác.
BEGIN;

SET LOCAL search_path = public;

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

COMMIT;
