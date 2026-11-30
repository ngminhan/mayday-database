# Quản lý phiên và refresh token

## Áp dụng database

- Database mới: chạy `New_restructured.sql`; file đã bao gồm hai bảng này.
- Database đã tồn tại: sao lưu và thử migration `01_migration_phien_refresh_token.sql` trên môi trường kiểm thử trước khi triển khai. Migration yêu cầu đã có bảng `public.taikhoan`, chưa có hai bảng mới, và chỉ chạy một lần; không chạy lại toàn bộ script tạo mới.
- `New_restructured.sql` ghi là file được sinh từ các module nguồn. Các module và công cụ sinh không có trong thư mục này; nếu sau này build lại, cần đưa cùng thay đổi vào nguồn để tránh mất cấu trúc đã thêm.

Ví dụ chạy migration bằng `psql` từ thư mục gốc repository (thay các giá trị mẫu):

```powershell
psql -h "TEN_HOST" -p 5432 -U "TEN_USER" -d "TEN_DATABASE" -v ON_ERROR_STOP=1 -f "29_10/01_migration_phien_refresh_token.sql"
```

Nhập mật khẩu khi được yêu cầu; không đưa mật khẩu vào lệnh. Migration chạy trong transaction và chỉ tạo cấu trúc, không chuyển đổi hay thu hồi các phiên/token cũ. Cần phối hợp với backend về việc yêu cầu đăng nhập lại khi chuyển sang cơ chế mới.

## Hợp đồng với backend

- Khi đăng nhập, tạo phiên mới và một refresh token ngẫu nhiên đủ mạnh. Lưu SHA-256 dưới dạng 32 byte (`BYTEA`) của token được truyền; không lưu hoặc ghi log token gốc. Thống nhất biểu diễn token trước khi hash giữa các ứng dụng.
- Mỗi lần refresh, trong một transaction: khóa tài khoản và phiên theo thứ tự thống nhất với các luồng thu hồi; tìm token theo hash; kiểm tra tài khoản hoạt động, phiên chưa bị thu hồi và chưa hết hạn, token chưa hết hạn. Nếu token chưa dùng, cập nhật thời điểm sử dụng rồi thêm hash token mới trong cùng phiên. Chỉ trả token mới sau khi commit thành công.
- Nếu tìm thấy token đã dùng của phiên đang hoạt động, thu hồi phiên và commit việc thu hồi trước khi trả lỗi. Không rollback việc thu hồi khi trả lỗi. Từ chối cả các refresh token khác của phiên đó. Client cần tránh refresh đồng thời; retry sau khi mất phản hồi có thể gây phát hiện dùng lại và yêu cầu đăng nhập lại.
- Đăng xuất, khóa tài khoản hoặc đổi mật khẩu: backend thu hồi phiên tương ứng theo chính sách; đồng bộ với transaction refresh bằng cùng thứ tự khóa. Kiểm tra trạng thái phiên ở mọi lần refresh. Thu hồi phiên không tự vô hiệu access token đã cấp: muốn chặn ngay, API phải kiểm tra trạng thái phiên hoặc có cơ chế thu hồi access token riêng.
- Index duy nhất chỉ cho phép một token chưa được đánh dấu sử dụng trong mỗi phiên, kể cả token đã hết hạn hoặc phiên đã bị thu hồi. Token hết hạn không được tự động chuyển thành đã sử dụng; khi cần xác thực lại, tạo phiên mới.
- `thoi_diem_hoat_dong_cuoi` chỉ phản ánh hoạt động mà backend thực sự cập nhật; thống nhất cách tính thời gian không hoạt động. Chính sách thời hạn và thời gian lưu token cũ cần được bệnh viện quyết định. Giữ lịch sử token đã dùng ít nhất khi phiên còn có thể hoạt động để phát hiện dùng lại; dọn theo chính sách sau đó. FK `RESTRICT` yêu cầu xử lý token trước khi xóa phiên, và phiên trước khi xóa tài khoản.

SQL chỉ tạo cấu trúc và ràng buộc; không tự triển khai xác thực, rotation, phát hiện dùng lại hoặc thu hồi access token.
