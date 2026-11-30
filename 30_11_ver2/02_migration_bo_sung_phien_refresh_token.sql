-- Migration 02: bổ sung cho database ĐÃ chạy 01_migration_phien_refresh_token.sql.
-- Chỉ chạy một lần. Database mới: chỉ cần New_restructured.sql (đã gồm toàn bộ).
-- Database bản 29/10 gốc: chạy 01 rồi 02.
-- Chỉ thêm cột/ràng buộc/đối tượng; không xóa dữ liệu phiên hay token đã có.
BEGIN;

SET LOCAL search_path = public;

-- Thời hạn phiên theo vai trò
ALTER TABLE public.vaitro
    ADD COLUMN thoi_han_refresh_token INTERVAL NOT NULL DEFAULT INTERVAL '30 days',
    ADD COLUMN han_tuyet_doi_phien    INTERVAL NOT NULL DEFAULT INTERVAL '90 days';

ALTER TABLE public.vaitro
    ADD CONSTRAINT ck_vai_tro_thoi_han_phien CHECK (
        thoi_han_refresh_token > INTERVAL '0 seconds'
        AND thoi_han_refresh_token <= han_tuyet_doi_phien
    );

UPDATE public.vaitro v
SET thoi_han_refresh_token = x.thoi_han,
    han_tuyet_doi_phien    = x.tuyet_doi
FROM (VALUES
    ('admin',      INTERVAL '2 hours',  INTERVAL '8 hours'),
    ('bac_si',     INTERVAL '8 hours',  INTERVAL '12 hours'),
    ('dieu_duong', INTERVAL '8 hours',  INTERVAL '12 hours'),
    ('benh_nhan',  INTERVAL '30 days',  INTERVAL '90 days')
) AS x(ten_vai_tro, thoi_han, tuyet_doi)
WHERE v.ten_vai_tro = x.ten_vai_tro;

-- Thông tin thiết bị và người thu hồi
ALTER TABLE public.phiendangnhap
    ADD COLUMN nen_tang         VARCHAR(10),
    ADD COLUMN ten_thiet_bi     VARCHAR(150),
    ADD COLUMN dia_chi_ip_cuoi  INET,
    ADD COLUMN ma_nguoi_thu_hoi BIGINT;

ALTER TABLE public.phiendangnhap
    ADD CONSTRAINT fk_phien_dang_nhap_nguoi_thu_hoi FOREIGN KEY (ma_nguoi_thu_hoi)
        REFERENCES public.nguoi (ma_nguoi) ON DELETE RESTRICT,
    ADD CONSTRAINT ck_phien_dang_nhap_nen_tang CHECK (nen_tang IN ('ANDROID', 'IOS', 'WEB')),
    ADD CONSTRAINT ck_phien_dang_nhap_thiet_bi CHECK (btrim(ten_thiet_bi) <> '');

ALTER TABLE public.phiendangnhap DROP CONSTRAINT ck_phien_dang_nhap_thu_hoi;

ALTER TABLE public.phiendangnhap
    ADD CONSTRAINT ck_phien_dang_nhap_thu_hoi CHECK (
        (thoi_diem_thu_hoi IS NULL AND ly_do_thu_hoi IS NULL AND ma_nguoi_thu_hoi IS NULL)
        OR (thoi_diem_thu_hoi IS NOT NULL AND thoi_diem_thu_hoi >= thoi_diem_tao
            AND ly_do_thu_hoi IS NOT NULL)
    );

-- Lý do thu hồi chuyển từ chữ tự do sang danh sách cố định. NOT VALID để không chặn
-- migration nếu đã có dòng cũ ghi tự do; cuối file tự VALIDATE khi dữ liệu sạch.
ALTER TABLE public.phiendangnhap
    ADD CONSTRAINT ck_phien_dang_nhap_ly_do CHECK (ly_do_thu_hoi IN (
        'DANG_XUAT', 'MAT_THIET_BI', 'TAI_SU_DUNG',
        'DOI_MAT_KHAU', 'KHOA_TAI_KHOAN', 'QUAN_TRI'
    )) NOT VALID;

-- Chuỗi xoay vòng (phục vụ ân hạn)
ALTER TABLE public.refreshtoken
    ADD COLUMN ma_token_truoc BIGINT;

ALTER TABLE public.refreshtoken
    ADD CONSTRAINT uq_refresh_token_truoc UNIQUE (ma_token_truoc),
    ADD CONSTRAINT fk_refresh_token_truoc FOREIGN KEY (ma_token_truoc)
        REFERENCES public.refreshtoken (ma_refresh_token) ON DELETE SET NULL,
    ADD CONSTRAINT ck_refresh_token_khac_truoc CHECK (ma_token_truoc <> ma_refresh_token);

CREATE INDEX idx_phien_dang_nhap_nguoi_thu_hoi ON public.phiendangnhap (ma_nguoi_thu_hoi);
CREATE INDEX idx_phien_dang_nhap_het_han ON public.phiendangnhap (thoi_diem_het_han);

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

-- Tự VALIDATE ràng buộc lý do thu hồi nếu không còn dòng cũ ghi tự do.
DO $$
DECLARE
    v_so_dong INTEGER;
BEGIN
    SELECT count(*) INTO v_so_dong
    FROM public.phiendangnhap
    WHERE ly_do_thu_hoi NOT IN ('DANG_XUAT', 'MAT_THIET_BI', 'TAI_SU_DUNG',
                                'DOI_MAT_KHAU', 'KHOA_TAI_KHOAN', 'QUAN_TRI');
    IF v_so_dong = 0 THEN
        ALTER TABLE public.phiendangnhap VALIDATE CONSTRAINT ck_phien_dang_nhap_ly_do;
    ELSE
        RAISE NOTICE 'Còn % phiên có ly_do_thu_hoi ngoài danh sách. Chuẩn hóa rồi chạy: ALTER TABLE public.phiendangnhap VALIDATE CONSTRAINT ck_phien_dang_nhap_ly_do;', v_so_dong;
    END IF;
END;
$$;

COMMIT;
