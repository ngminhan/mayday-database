-- Migration 09: mẫu bệnh án do bác sĩ tạo, chia sẻ và sử dụng theo từng lần khám.
-- Chạy SAU 08, chỉ chạy một lần. Trên Supabase chạy tiếp 10.
-- Dùng lại khung biểu mẫu của 14_12. CAP, MAN vẫn ghi như cũ.
-- Backend cần hỗ trợ TUY_CHINH trước khi cho tạo hồ sơ loại này.
BEGIN;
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
