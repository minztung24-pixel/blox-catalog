# Catalog 12.42

Catalog mở mặc định ở giao diện nhỏ gọn và tab Trade, kể cả chưa Open Trade. Nút Full/Mini đặt cạnh Tools chuyển qua giao diện đầy đủ rồi trở lại bảng Trade nhỏ. Cả hai chế độ đều kéo được bằng thanh tiêu đề. Open Trade không đổi kích thước hay tự chuyển vị trí Catalog; bảng Trade gốc giữ nguyên kích thước, vị trí và ràng buộc. Phím ẩn/hiện đổi sang P, gồm nhãn nút và hướng dẫn; không kích hoạt khi đang nhập vào ô chữ.

Cancel chỉ bỏ Ready của phía bấm, dừng đếm ngược và giữ các vật phẩm, bảng Trade, nhạc cùng clone đang ngồi. Khi hủy trong lúc đang thêm tổ hợp, các trái đã thêm vẫn còn và các trái chưa thêm dừng lại. Nút Hủy Trade riêng mới kết thúc toàn bộ phiên mô phỏng. Nhảy, rời ghế hoặc đổi nhân vật cũng kết thúc phiên. Các luồng đóng giao diện và phục hồi HUD/nhạc được giữ riêng với Cancel.

Clone Spawn tải ngoại hình của username được nhập, dùng Display Name tương ứng và cùng quy tắc body của game đã có. Chỉ các model trang bị game gắn trên nhân vật bạn được đồng bộ, không trộn phụ kiện avatar Roblox của bạn vào avatar đối phương. Ngoại hình được đối chiếu cả mô tả cơ thể, áo/quần và danh sách phụ kiện gồm layered accessories.

Bảng thông tin trên đầu clone dùng mẫu của game: cấp bậc, Honor, danh hiệu ngẫu nhiên hợp lý và Display Name. Bỏ thiết lập ẩn bảng tên khỏi người chơi nguồn để clone hiện được trên client; khung và dòng thông tin được bật, màu danh hiệu đi theo nhóm đã chọn. Thông số này là dữ liệu mô phỏng, không phải số liệu thật của tài khoản được nhập.

Sau Trade thành công, clone không bị xóa. Clone nhảy/rời ghế, đi thêm một đoạn theo đường đã kiểm tra rồi đứng lại. Hủy Trade cũng cho clone rời ghế. Nút Xóa clone vẫn là thao tác xóa hẳn clone, kể cả đang chạy, ngồi hoặc đã rời bàn. Đổi tài khoản/khởi tạo clone mới dọn clone cũ để tránh chồng bản sao.

Đã kiểm thử các luồng Cancel/Ready/countdown, Hủy Trade, nhảy/rời ghế, bố cục và vị trí kéo, tải avatar, bảng thông tin, lọc trang bị, body và tổ hợp fruit. Bảy bộ Luau và tám kiểm thử Python đã qua. Kiểm tra trên phiên game đang mở xác nhận avatar và phụ kiện đúng username, bốn nhóm trang bị, Cancel không xóa clone, chuỗi Walking → Sitting → Seated → Jumping → Leaving → Idle, clone vẫn tồn tại sau khi rời bàn và nút Xóa clone hoạt động.

Trade và chỉ số clone vẫn là mô phỏng cục bộ; không cấp quyền sở hữu hoặc chuyển vật phẩm thật. Chưa kiểm tra rejoin, cảm ứng/tay cầm và các bàn ở map khác. Model/animation/FX fruit còn thiếu không được bổ sung trong bản này.
