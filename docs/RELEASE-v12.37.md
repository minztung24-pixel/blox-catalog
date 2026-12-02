# Catalog 12.37

Thêm tab **Trade** và bản xem trước Treasure Trade theo bố cục UI đang có trong game. Nhập username đối phương rồi bấm **Open Treasure Trade**. Phía mình dùng dấu **+**, Search, nút quay lại, chọn/bỏ fruit, Accept và Cancel trong khung Trade. Nhấn **T** để mở Catalog; phía đối phương có **Choose opponent fruit**, **Opponent · Accept** và **Opponent · Cancel**.

Dấu **+** phía mình đọc số lượng hiện có trong cache Items, bao gồm lượng đã Add bằng Catalog. Không cộng lại lượng mô phỏng vốn đã đồng bộ vào cache. Fruit đang cầm ngoài kho không được tính là đồ đang lưu. Danh sách trừ số bản đã đưa vào offer, không hiện Permanent như fruit vật lý. Mỗi loại hiện tối đa số bản còn có thể đưa vào bốn ô trao đổi; mọi loại fruit còn trong kho đều có thể chọn.

Mỗi bên tối đa bốn ô. Giá lấy từ cấu hình hiện tại, giới hạn chênh lệch là 40%, có xét hệ số của fruit đặc biệt. Đổi offer hoặc tên đối phương sẽ hủy sẵn sàng. Khi cả hai sẵn sàng, khung Trade đếm ngược 10 giây. Cancel hoặc thay đổi số lượng trong kho sẽ dừng đếm ngược. Hoàn tất bản xem trước không chuyển vật phẩm và không sửa kho.

Khung Trade là bản sao UI có callback riêng, được loại bỏ script; giao diện Trade gốc giữ nguyên. Lớp chặn chuột và bảo vệ lựa chọn tay cầm giữ thao tác trong giao diện mô phỏng. Không gọi remote thêm/bỏ món, Accept hoặc Cancel thật. Đồ và trạng thái của đối phương là mô phỏng, không phải dữ liệu kho của người chơi đó.

Đã kiểm tra trực tiếp: đủ 11 loại fruit đang có so với danh sách Trade gốc; Search, quay lại, hai bên thêm món, Accept, Cancel; Add rồi Clear trong Catalog cập nhật đúng danh sách. Thao tác kiểm tra gọi callback riêng của giao diện mô phỏng. Hai bộ kiểm thử Luau cho Trade và NativeItems cùng tám kiểm thử Python đã qua. Chưa thử lại bằng rejoin hoặc thiết bị cảm ứng/tay cầm thật.

Không sửa cơ sở dữ liệu hoặc đường nạp model/animation/FX của 12.36. Bản này bổ sung Trade, không bổ sung asset còn thiếu.
