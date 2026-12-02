# Catalog 12.39

Trade không còn dùng nút vô hình phủ toàn màn hình. Lớp trong suốt ngoài khung không nhận input, các nút Trade không bật Modal, và camera giữ nguyên chế độ của game. Vùng khung Trade vẫn nhận thao tác riêng. Khi mở bản xem trước, Catalog dùng cơ chế ẩn HUD của game; khi đóng chỉ khôi phục HUD nếu Catalog đã ẩn nó và không còn Trade thật đang mở.

Accept vẫn bấm được khi offer chưa hợp lệ để hiện thông báo gốc: đỏ với `Trade must have at least 1 item.` khi chưa có món, hoặc `The value difference between the two offers is too high.` khi vượt giới hạn. Khi hoàn tất đếm ngược, hiện xanh `Trade completed (n/5).` cùng `Check your Inventory.` Bộ đếm của bản mô phỏng chạy 1/5 đến 5/5 rồi trở lại 1/5; Cancel không tăng lượt. Bộ đếm thuộc phiên Catalog, không sửa số lượt hoặc giới hạn giao dịch thật.

Giao diện điều khiển chia rõ hai phần: tên đối phương, Accept/Cancel, giá hai bên, chênh lệch phần trăm và các món đối phương đang offer ở bên trái; bộ chọn món ở bên phải. Mỗi món đã offer có nút **Remove** riêng. Remove hủy sẵn sàng của cả hai; trong lúc đếm ngược phải Cancel trước khi sửa. Đóng hoặc hoàn tất Trade xóa offer khỏi bảng điều khiển.

Hai mục **Fruits** và **Skins** tách riêng. **Suggested** chỉ hoạt động cho fruit thường. Khi bạn thêm hoặc bỏ món trong khung Trade, danh sách đề xuất tự cập nhật. Mỗi đề xuất là một fruit mà khi thêm vào offer hiện tại sẽ đưa chênh lệch về mức cho phép; xếp theo độ chênh lệch nhỏ nhất. Không gợi ý skin, không tự chọn, không tự Accept. Tắt Suggested để xem toàn bộ fruit có thể chọn. Skin vẫn được chọn thủ công trong mục riêng.

Đã kiểm tra trong game bằng callback của bản mô phỏng: 45 fruit và 34 skin tách riêng, đề xuất hợp lệ chỉ có fruit, Remove cả khi đối phương đã sẵn sàng, cập nhật khi bỏ món phía mình, hai lỗi đỏ và thông báo hoàn tất xanh, thanh chênh lệch, HUD và giao diện Trade gốc được giữ đúng sau khi đóng. Kiểm thử Luau kiểm tra thêm vòng bộ đếm 1→5→1, giá, tồn kho, giới hạn bốn ô, đếm ngược và âm thanh; tám kiểm thử Python đã qua.

Việc bỏ chặn input ngoài khung được kiểm tra bằng thuộc tính GUI và kiểm tra vùng nhận input; chưa xác nhận bằng kéo chuột phải thật. Chưa kiểm tra rejoin hoặc thiết bị cảm ứng/tay cầm thật. Mọi offer phía đối phương, thông báo và bộ đếm mới là mô phỏng cục bộ, không chuyển đồ hay sửa dữ liệu giao dịch thật. Model/animation/FX của fruit giữ nguyên.
