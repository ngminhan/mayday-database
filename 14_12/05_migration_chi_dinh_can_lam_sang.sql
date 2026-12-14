-- Migration 05: chỉ định cận lâm sàng (lab01 / lab_requests).
-- Chạy SAU migration 04; chỉ chạy một lần.
-- Chỉ TẠO MỚI 3 bảng (danh mục, phiếu chỉ định, chi tiết) cùng hàm/trigger/view;
-- KHÔNG sửa bảng nào đang có, kể cả ketquacanlamsang.
BEGIN;

SET LOCAL search_path = public;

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

COMMIT;
