# Catalog 12.45

Trade có bốn nhóm riêng: Fruits, Skins, Perm và Premium. Picker dấu + bên bạn đọc số lượng bản đang cất trong kho; danh sách đối phương cũng hỗ trợ Permanent/Premium. Các sản phẩm lưu kho chỉ được đưa vào Trade khi có metadata giao dịch của game. Chúng dùng nhãn Special và TradeReducer của ItemConfig. Giữ giới hạn bốn vật phẩm mỗi bên và đề xuất tổ hợp chỉ dùng fruit thường.

Tách quyền dùng Permanent đã mở khóa khỏi số lượng vật phẩm Permanent trong kho. Quyền thật được đọc từ moveset và giá trị trước các thay đổi mô phỏng, thay vì suy ra từ số lượng redeemable hoặc cờ sở hữu do Catalog tự ghi. Quyền Permanent đã mở khóa mà không có bản lưu kho không tự trở thành vật phẩm đem Trade.

Permanent được xác nhận thật có nhãn Real unlocked và nút Equip real. Equip real không tự thêm bản vào kho. Nút + Add tiếp tục tăng số lượng riêng. Khi có Tool thật phù hợp, Catalog dùng nguyên Tool đó, giữ Enabled, cơ chế kích hoạt, mastery và script skill. Nếu cần đổi sang Permanent thật khác, dùng đường Fruit Shop gốc. Các bản chưa có quyền thật vẫn dùng Preview cục bộ như trước.

Trước khi chuyển qua Equip thật từ Fruit Shop hoặc bộ chuyển fruit gốc, Catalog dọn bản xem trước cùng slot và trả lại Tool/dữ liệu fruit đã tạm cất. Clear số lượng mô phỏng giữ quyền Permanent và số lượng thật ban đầu. Các thao tác giao dịch với vật phẩm mô phỏng vẫn không gửi lên server.

Bốn bộ kiểm thử Luau kiểm tra quyền thật với số lượng 0, cờ sở hữu mô phỏng, dùng nguyên Tool thật, Equip không thêm số lượng, chuyển Equip qua các đường gốc, phân nhóm Trade và đề xuất chỉ fruit. Tám kiểm thử Python đã qua. Kiểm thử trong game xác nhận thêm ba Permanent và hai Premium, picker của bạn hiện sản phẩm lưu kho, Trade cục bộ hoàn tất, Tool thật/mastery/fruit đang dùng không đổi và Clear khôi phục số lượng.

Trong phiên kiểm tra chưa xác nhận được cờ Permanent thật đã mở khóa; nhánh này được kiểm chứng bằng fixture. Không đổi fruit thật sang loại khác hoặc bấm chiêu thật để thử. Chưa kiểm tra rejoin, cảm ứng/tay cầm và map khác. Trade và quyền xem trước vẫn là mô phỏng cục bộ.
