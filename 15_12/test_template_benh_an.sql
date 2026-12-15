-- Kiểm thử: quyền của hai bác sĩ, phiên bản mẫu và tái khám.
-- Chỉ chạy trên database thử nghiệm có schema 15_12. Không dùng dữ liệu thật.
-- Cuối file ROLLBACK rồi in PASS. Nếu có lỗi, dừng ở câu gây lỗi. Sequence có thể tăng.
BEGIN;
DO $$
DECLARE
    cn bigint; a bigint; b bigint; bn bigint; m bigint; ban_sao bigint; v2 bigint;
    ph bigint; cha bigint; hs bigint; pk bigint; pk2 bigint; pt bigint;
BEGIN
    INSERT INTO public.chinhanh(ten_chi_nhanh,dia_chi) VALUES ('CN test','A') RETURNING ma_chi_nhanh INTO cn;
    INSERT INTO public.nguoi(ho_ten,so_dien_thoai) VALUES ('BS A','0900151201') RETURNING ma_nguoi INTO a;
    INSERT INTO public.nguoi(ho_ten,so_dien_thoai) VALUES ('BS B','0900151202') RETURNING ma_nguoi INTO b;
    INSERT INTO public.nguoi(ho_ten,so_dien_thoai) VALUES ('BN','0900151203') RETURNING ma_nguoi INTO bn;
    INSERT INTO public.benhnhan(ma_benh_nhan) VALUES (bn);
    INSERT INTO public.nhanvien(ma_nhan_vien,ma_chi_nhanh) VALUES (a,cn),(b,cn);
    INSERT INTO public.taikhoan(ma_nguoi,ma_vai_tro,ten_dang_nhap,mat_khau_ma_hoa)
    SELECT n,ma_vai_tro,'test15_'||n,'test' FROM unnest(ARRAY[a,b,bn]) n JOIN public.vaitro
        ON ten_vai_tro=CASE WHEN n=bn THEN 'benh_nhan' ELSE 'bac_si' END;
    PERFORM set_config('mayday.ma_nguoi',bn::text,true);

    -- Bệnh nhân không được tạo mẫu thay bác sĩ A.
    BEGIN
        INSERT INTO public.maubieu(ma_code,ten_mau,loai_mau,ma_nguoi_tao) VALUES ('TEST15','Test','BENH_AN',a);
        RAISE EXCEPTION 'Bệnh nhân giả mạo bác sĩ';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
    PERFORM set_config('mayday.ma_nguoi',a::text,true);
    INSERT INTO public.maubieu(ma_code,ten_mau,loai_mau,ma_nguoi_tao) VALUES ('TEST15','Test','BENH_AN',a)
        RETURNING ma_mau INTO m;
    INSERT INTO public.phanmau(ma_mau,tieu_de,thu_tu) VALUES (m,'Phần A',1) RETURNING ma_phan INTO ph;
    INSERT INTO public.cauhoi(ma_phan,ma_code,noi_dung,loai_cau_hoi,thu_tu)
        VALUES (ph,'Q1','Chọn','CHON_MOT',1) RETURNING ma_cau_hoi INTO cha;
    INSERT INTO public.luachon(ma_cau_hoi,ma_code,noi_dung,thu_tu) VALUES (cha,'CO','Có',1);
    INSERT INTO public.cauhoi(ma_phan,ma_code,noi_dung,loai_cau_hoi,thu_tu,ma_cau_hoi_cha,dieu_kien_hien_thi)
        VALUES (ph,'Q2','Mô tả','CHU',2,cha,'{"eq":"CO"}');
    PERFORM set_config('mayday.ma_nguoi',b::text,true);

    -- Bác sĩ B không được sửa hoặc phát hành bản nháp của A.
    BEGIN
        UPDATE public.phanmau SET tieu_de='Sai' WHERE ma_phan=ph;
        RAISE EXCEPTION 'Sửa nháp người khác';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
    BEGIN
        PERFORM public.fn_phat_hanh_mau(m);
        RAISE EXCEPTION 'Phát hành thay tác giả';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
    PERFORM set_config('mayday.ma_nguoi',a::text,true);
    PERFORM public.fn_phat_hanh_mau(m);
    PERFORM set_config('mayday.ma_nguoi',b::text,true);
    IF public.fn_cau_truc_mau(m) IS NOT NULL OR EXISTS (SELECT FROM public.fn_danh_sach_mau_benh_an() WHERE ma_mau=m)
        THEN RAISE EXCEPTION 'Lộ mẫu riêng'; END IF;

    -- Mẫu riêng tư đã phát hành vẫn chỉ có tác giả sử dụng được.
    BEGIN
        PERFORM public.fn_sao_chep_mau_benh_an(m,'TEST15B');
        RAISE EXCEPTION 'Sao chép mẫu riêng';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
    BEGIN
        INSERT INTO public.hosobenhan(ma_benh_nhan,loai_benh_an,ma_mau_ban_dau) VALUES (bn,'TUY_CHINH',m);
        RAISE EXCEPTION 'Dùng mẫu riêng người khác';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
    PERFORM set_config('mayday.ma_nguoi',a::text,true);
    UPDATE public.maubieu SET pham_vi_chia_se='CONG_KHAI' WHERE ma_mau=m;
    PERFORM set_config('mayday.ma_nguoi',b::text,true);
    IF public.fn_cau_truc_mau(m) IS NULL THEN RAISE EXCEPTION 'Không thấy mẫu công khai'; END IF;
    ban_sao := public.fn_sao_chep_mau_benh_an(m,'TEST15B');
    IF NOT EXISTS (SELECT FROM public.cauhoi q JOIN public.cauhoi g ON q.ma_cau_hoi_cha=g.ma_cau_hoi
        JOIN public.luachon l ON g.ma_cau_hoi=l.ma_cau_hoi
        WHERE q.ma_mau=ban_sao AND g.ma_mau=ban_sao AND q.ma_code='Q2' AND l.ma_code='CO')
        THEN RAISE EXCEPTION 'Mất quan hệ câu hỏi cha hoặc lựa chọn'; END IF;
    PERFORM public.fn_phat_hanh_mau(ban_sao);

    -- Giữ luồng CAP như cũ, không gắn mẫu BENH_AN.
    BEGIN
        INSERT INTO public.hosobenhan(ma_benh_nhan,loai_benh_an,ma_mau_ban_dau) VALUES (bn,'CAP',m);
        RAISE EXCEPTION 'Gắn mẫu vào CAP';
    EXCEPTION WHEN check_violation THEN NULL; END;
    INSERT INTO public.hosobenhan(ma_benh_nhan,loai_benh_an,ma_mau_ban_dau,trang_thai)
        VALUES (bn,'TUY_CHINH',m,'pending') RETURNING ma_ho_so INTO hs;

    -- Bác sĩ B dùng mẫu của A lần đầu và bản sao của mình khi tái khám.
    BEGIN
        INSERT INTO public.phienkham(ma_ho_so,ma_bac_si,loai_benh_an,ngay_kham,lan_kham_thu,ma_mau)
            VALUES(hs,b,'TUY_CHINH',current_date,1,ban_sao);
        RAISE EXCEPTION 'Test thiếu chặn mẫu sai' USING ERRCODE='XX000';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE 'Phiên đầu%' THEN RAISE; END IF;
    END;
    INSERT INTO public.phienkham(ma_ho_so,ma_bac_si,loai_benh_an,ngay_kham,lan_kham_thu,ma_mau)
        VALUES(hs,b,'TUY_CHINH',current_date,1,m) RETURNING ma_phien_kham INTO pk;
    INSERT INTO public.phienkham(ma_ho_so,ma_bac_si,loai_benh_an,ngay_kham,lan_kham_thu,ma_mau)
        VALUES(hs,b,'TUY_CHINH',current_date,2,ban_sao) RETURNING ma_phien_kham INTO pk2;

    -- Không dùng mẫu phiên đầu để ghi phiếu cho lần tái khám.
    BEGIN
        INSERT INTO public.phieutraloi(ma_mau,ma_benh_nhan,ma_ho_so,ma_phien_kham)
            VALUES (m,bn,hs,pk2);
        RAISE EXCEPTION 'Phiếu sai phiên bản';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;
    INSERT INTO public.phieutraloi(ma_mau,ma_benh_nhan,ma_ho_so,ma_phien_kham,ma_nguoi_tra_loi)
        VALUES(m,bn,hs,pk,b) RETURNING ma_phieu INTO pt;
    PERFORM set_config('mayday.ma_nguoi',a::text,true);

    -- Tác giả mẫu không có quyền sửa phiếu do bác sĩ khác khám.
    BEGIN
        UPDATE public.phieutraloi SET ma_nguoi_tra_loi=a WHERE ma_phieu=pt;
        RAISE EXCEPTION 'Nộp thay bác sĩ khác';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
    PERFORM set_config('mayday.ma_nguoi',b::text,true);
    PERFORM public.fn_luu_cau_tra_loi(pt,'{"Q1":"CO","Q2":"abc"}');
    PERFORM set_config('mayday.ma_nguoi',a::text,true);
    BEGIN
        PERFORM public.fn_luu_cau_tra_loi(pt,'{"Q2":"sai"}');
        RAISE EXCEPTION 'Sửa câu trả lời ca khác';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
    PERFORM set_config('mayday.ma_nguoi',b::text,true);
    PERFORM public.fn_nop_phieu(pt);
    PERFORM set_config('mayday.ma_nguoi',a::text,true);
    v2 := public.fn_sao_chep_mau_benh_an(m);
    PERFORM public.fn_phat_hanh_mau(v2);
    IF NOT EXISTS (SELECT FROM public.phieutraloi t JOIN public.maubieu mb USING (ma_mau)
        WHERE t.ma_phieu=pt AND t.trang_thai='DA_NOP' AND mb.ma_mau=m AND mb.trang_thai='NGUNG_DUNG')
        THEN RAISE EXCEPTION 'Sai lịch sử phiên đầu'; END IF;

    -- Phiên bản cũ vẫn có trong lịch sử nhưng không chọn được cho hồ sơ mới.
    BEGIN
        INSERT INTO public.hosobenhan(ma_benh_nhan,loai_benh_an,ma_mau_ban_dau) VALUES(bn,'TUY_CHINH',m);
        RAISE EXCEPTION 'Tạo hồ sơ bằng mẫu cũ';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
SELECT 'PASS mẫu bệnh án, quyền, phiên bản và tái khám';
