-- Migration 08: ảnh đại diện người dùng.
-- Chạy SAU 07, chỉ chạy một lần. Sau đó chạy 09.
-- Chỉ thêm một cột cho phép NULL vào nguoi. Không sửa tepdinhkem hay ảnh bệnh án.
BEGIN;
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
COMMIT;
