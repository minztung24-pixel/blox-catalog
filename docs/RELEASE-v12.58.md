# Catalog 12.58 — bản thử cục bộ, chưa phát hành

Dark Blade có M1 bốn nhịp, Z/X, ngắm bằng chuột và hồi chiêu trong preview cục bộ. M1 dùng animation và cặp Trail/TrailTop từ mẫu View Dark Blade; bỏ hiệu ứng SwordSlash chung. Nhịp thứ tư dùng thời điểm và lực lao trong WeaponData, camera theo thân hiển thị rồi khôi phục đối tượng cũ. Trail được dọn trước khi proxy trở về vị trí nhân vật để tránh vệt dài nối qua màn hình.

Z dùng cụm chém ở phía trước; X dùng nhát chém bay xa. V3 giữ vệt trắng. Haki gọi bộ tạo hiệu ứng gốc trên model preview, đọc HasBuso để theo đúng trạng thái bật/tắt; không chiếm phím J. Hotbar V3 dùng ImageUtil gốc với skin Slayer 1438, không dùng ảnh cắt từ người dùng.

Kiếm và hiệu ứng trang bị cũ được ẩn trong thời gian preview. Sau Apply, bộ đồng bộ không làm chúng hiện lại. Bản sao combat được thay khi nguồn avatar đổi và giữ ẩn phụ kiện tộc đã bị thay thế. Draco nhập lại mẫu sừng/cánh đã lưu, phục hồi khớp từ metadata và palette Black gốc cho khung tối, màng vàng.

**Phần chưa hoàn tất:** client có mẫu View nhưng chưa có WeaponDummy hoặc khớp cầm/đeo Dark Blade thật. Bản thử dùng RightGripAttachment của thân để cầm tạm; chưa xác nhận khớp đúng tư thế Dark Blade trong game. Đã bỏ offset lấy từ kiếm khác và bỏ vị trí đeo tự căn. Phần đeo trên lưng chỉ hiện khi có khớp Dark Blade gốc trong cache; hiện chưa khả dụng trong phiên đo. Ảnh tham khảo không được coi là dữ liệu khớp 3D chính xác. Không khẳng định M1/VFX đã khớp hoàn toàn gameplay thật khi tư thế cầm còn thiếu.

Kiểm tra: bảy suite Luau, chín test build Python, M1/Z/X trước và sau Apply, camera nhịp M1 thứ tư, dọn trail, icon Slayer, màu Draco và ẩn phụ kiện Shark cũ. Thử bật/tắt haki qua lệnh Buso gốc đã khớp V1/V3; chưa xác minh riêng thao tác phím J bằng người dùng. Chi tiết và giới hạn nằm trong data/revision58-check-2026-12-04.json.

Không kèm model riêng hoặc mã decompile trong gói. GitHub công khai vẫn là 12.57. Bản 12.58 này chưa đáp ứng đầy đủ yêu cầu đối chiếu tư thế cầm/đeo chính xác nên chưa sẵn sàng phát hành.
