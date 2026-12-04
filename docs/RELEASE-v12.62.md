# Catalog 12.62 — bản cục bộ

Sửa chồng cánh Draco: trước đó game có một WingV2 bên trong UpperTorso, còn preview có một model riêng. Bộ đồng bộ trang bị giờ nhận cả cánh lồng trong thân. Khi chọn tộc, cánh/tộc gốc được che kể cả khi game tạo model hoặc thêm part sau thời điểm chọn; bản sao trên thân Apply cũng nhận trạng thái che đó. Khôi phục trả lại trạng thái hiển thị đã lưu, giữ nguyên model gốc và chỉ xóa phần preview.

Trong Avatar → Tộc / Ô thêm hai nút Vàng · viền đen (Black) và Vàng · viền xanh (Green). Cả hai dùng palette gốc DracoWings. Đổi màu trên cùng model đang có; bộ đồng bộ sao chép cả SurfaceAppearance.Color để thân Apply cập nhật ngay. Không tạo model thứ hai và không sửa palette của model thật. Lựa chọn đang dùng được tô tím.

Kiểm tra trực tiếp qua nút UI: đổi Black/Green sáu lượt trên thân Apply luôn chỉ có một bộ cánh nhìn thấy, màu nguồn và màu bản sao đúng palette. Cánh native thêm muộn được che; Khôi phục tộc gốc trả Race về Fishman (Shark) ban đầu, không còn cánh preview; Khôi phục avatar trả thân gốc nhìn thấy; Gỡ các ô và tộc đã thêm đưa số visual về 0, không còn trạng thái che. Các cánh thật tồn tại trước lúc chọn được giữ.

Đã kiểm tra thêm Galaxy Kitsune idle/M1, đổi Green, Dark Blade M1 và V3 cùng Galaxy: mỗi lượt chỉ hiện một bộ cánh. Giao diện đã xem trực tiếp, cả hai nút màu hiển thị đầy đủ. Bảy suite Luau và chín test build Python qua. Bằng chứng: data/revision62-check-2026-12-05.json.

Chưa thử respawn hoặc chuyển server thực tế. Đây là hiển thị cục bộ; bản công khai GitHub vẫn 12.57. Mẫu riêng và mã decompile không được đóng gói.
