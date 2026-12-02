# Catalog 12.35

Fruits và Fruit Skins physical có nút **Equip** ngay trong Inventory, cùng View và + Add. Equip tạo bản cục bộ đầu tiên khi cần; bấm lại không tăng số lượng. + Add tiếp tục tăng số lượng riêng. Mục không có nguồn model khớp hiển thị No model; mục chỉ có hotbar giữ trạng thái Hotbar.

Eat phát animation **FruitEat** từ thư viện animation native, chờ kết thúc rồi mới chuyển bản cục bộ sang Permanent. Hủy khi đổi nhân vật, chết, cất Tool hoặc đóng Catalog; hủy không tiêu thụ số lượng. Luồng thành công dùng chung thông báo kích hoạt native với Equip Permanent. Thao tác kho sau khi Catalog đóng bị từ chối để callback đến muộn không ghi lại đồ đã dọn.

Permanent xem trước hiện **Mastery 600 (MAX)**, kể cả Equip trực tiếp. Mức 600 lấy theo giới hạn UI gốc, thay cho mốc mở chiêu cuối. Mục chỉ có biểu tượng, thiếu dữ liệu combat không được gán kỹ năng giả.

Khi có Tool thật khớp fruit đã sở hữu, Equip ưu tiên Tool đó để giữ nguyên các script, điều khiển và kỹ năng gốc. Không thay đổi Mastery, thuộc tính hoặc quyền sở hữu của Tool thật. Mastery thật và khả năng dùng chiêu vẫn theo server. Các Permanent mô phỏng chỉ có phần xem trước; bản này **chưa làm tất cả Z/X/C/V/F chạy thật**. Hệ thống chạy chiêu gốc cần Tool và Remote được server cấp, không chỉ bảng kỹ năng sáng nút.

Đã kiểm tra callback UI trong game với model nạp sẵn: Equip fruit/skin, Add riêng, không tăng bản sao khi Equip lại, animation Eat thực sự đổi pose và kết thúc trước chuyển đổi, thông báo kích hoạt, Mastery MAX và dọn trạng thái kho. Bộ chọn Eat trong phép kiểm tra được điều khiển để gọi đúng callback Catalog; chưa thử bấm chọn Eat native hoặc rejoin thật. Sáu bộ kiểm thử Client Play và tám kiểm thử Python đã qua. Chi tiết ở [báo cáo](../data/revision35-check-2026-12-02.json).

Không bổ sung nguồn model, clip hoặc FX trong bản này. Giữ Control đã được xác nhận đúng. Danh sách mới nhất vẫn còn Dragon/Dragon West/Tiger/Werewolf/Ember thiếu chuyển động; Kitsune/Dough thiếu FX; Magnet/Dragon East/Venom/Oni/Celestial và các skin chưa có nguồn đúng vẫn thiếu model. Galaxy Empyrean, Startling Gravity và Arcsteel Magnet là các mẫu được người dùng ghi nhận đầy đủ. Việc nạp được cấu trúc model trong kiểm kê trước không xác nhận mọi mục đã đầy đủ hình ảnh hoặc FX.
