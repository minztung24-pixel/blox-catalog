# Catalog 12.59 — bản cục bộ

Bật haki khi dùng kiếm và sau Apply không còn hiện lớp phủ tay của thân cũ. Bộ đồng bộ đọc các lớp Buso của đúng nhân vật, kể cả lớp được game chuyển ra WorldOrigin, rồi đặt chúng theo tay/thân hiển thị. Nó giữ màu gốc, ẩn lớp cũ và dọn bản sao khi tắt haki. Bản thân combat chỉ tạo bộ đồng bộ haki khi cần; các avatar đã Apply dùng bộ đồng bộ trang bị sẵn có.

Rút kiếm giữ tư thế hiện tại. Cất kiếm bật model bọc riêng và chuỗi animation Unequip gốc của Dark Blade. Vị trí đeo dùng khớp Shark Saw đã được người dùng cho phép, căn lại tâm và trục theo hai model thay vì chép offset tay. Nếu khớp Dark Blade thật đã tải thì ưu tiên khớp đó. Đây là mẫu vị trí Shark Saw, không được mô tả là dữ liệu khớp Dark Blade thật.

Sửa việc Apply lưu nhầm trạng thái thân đang bị combat che thành trạng thái gốc. Khôi phục avatar hoặc cất kiếm trả lại thân nhìn thấy được. Hiệu ứng Z/X được phép chạy xong bước dọn dẹp gốc khi đổi avatar, tránh lỗi coroutine sau khi phần chém đã bị hủy.

Đã kiểm tra bảy suite Luau, chín test build Python, client trực tiếp với M1/Z/X, đổi avatar và cất/rút kiếm. Haki có tám lớp phủ được đồng bộ, sai số vị trí đo được bằng 0 ở cả thân gốc và sau Apply; không còn lớp cũ nhìn thấy hoặc bản sao sót khi tắt. Đã xem trực tiếp trạng thái đeo có lớp bọc và lưỡi xuống hông. Bằng chứng ở data/revision59-check-2026-12-05.json.

Bản này là preview animation/VFX cục bộ. Chưa thử mọi loại avatar và chưa đối chiếu khớp đeo với Dark Blade thật. Chưa đăng GitHub; model riêng và mã decompile không được đóng gói.
