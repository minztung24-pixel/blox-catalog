# Catalog 12.38

Sửa phần nền ngoài Treasure Trade: lớp chặn thao tác nay trong suốt, giữ cảnh game sáng như giao diện gốc. Viền vàng không còn bị giới hạn độ dày; mỗi khung hình dùng công thức của Trade đang chạy: `2 + PlaybackLoudness / 1000 * 88`.

Dùng đúng bài nhạc Trade, lặp lại ở âm lượng gốc và nhóm HighPriority nếu có. Khi Trade thật đang mở và đã phát bài này, bản xem trước dùng chung nguồn nhạc để đọc nhịp viền, không phát thêm một bản chồng lên. Nếu không có nhạc Trade đang phát, bản xem trước tạo nguồn riêng; Cancel, hoàn tất đếm ngược, đóng hoặc hủy GUI đều dừng và giải phóng nguồn riêng. Nhạc của giao dịch thật vẫn thuộc giao diện gốc và tiếp tục khi giao dịch thật còn mở.

Tab **Trade** hiện danh sách fruit kèm Search và nút **+ Add** để chọn offer của phía đối phương ngay trong Catalog. Phía mình vẫn dùng dấu **+** trong khung Trade để xem fruit đang có trong kho. Accept chỉ bật khi có offer hợp lệ theo chênh lệch giá. Giữ giới hạn bốn ô và hủy sẵn sàng khi thay đổi offer.

Đã kiểm tra trong game qua callback riêng của giao diện mô phỏng: nền ngoài trong suốt; viền thay đổi từ 7 đến 50 px theo nhạc; 79 mục có thể chọn trong danh sách đối phương; 11 loại đang có trong kho phía mình; Add hai bên rồi Accept vào đếm ngược; nguồn nhạc riêng tải được, phát được và dừng khi Cancel. Nguồn nhạc và giao diện giao dịch thật giữ nguyên. Kiểm thử Luau bao phủ cả hoàn tất, Cancel, đóng Catalog, hủy GUI và dùng chung nhạc gốc. Tám kiểm thử Python đã qua.

Đồ và thao tác của đối phương vẫn là mô phỏng cục bộ. Chưa kiểm tra bằng rejoin hoặc thiết bị cảm ứng/tay cầm thật. Không thay đổi model, animation hoặc FX của fruit.
