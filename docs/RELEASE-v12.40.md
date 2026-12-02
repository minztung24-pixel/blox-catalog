# Catalog 12.40

Trade đề xuất tổ hợp từ một đến bốn fruit thường, trừ các ô đối phương đã dùng và tôn trọng số bản còn có thể thêm. Tìm nhóm độ hiếm thấp nhất có thể đáp ứng điều kiện trước, rồi ưu tiên tổng giá thấp nhất đủ qua giới hạn chênh lệch. Không ưu tiên offer ngang giá, không đề xuất skin và không thêm tiếp khi offer đã hợp lệ.

Mỗi thẻ đề xuất hiện tên và số lượng từng fruit, tổng giá cùng phần trăm sau khi thêm. Bấm Add để áp dụng cả tổ hợp: trái đầu xuất hiện ngay, các trái sau được thêm từng trái với nhịp 0,75 giây. Một lần cập nhật chỉ thêm tối đa một trái, kể cả khi khung hình bị trễ. Accept tạm khóa trong lúc đang thêm. Cancel, đóng Trade, sửa offer hoặc thay đổi kho sẽ dừng các trái chưa thêm; những trái đã hiện vẫn có thể Remove riêng. Đề xuất cũ được kiểm tra lại trước khi áp dụng. Không tự Accept.

Ví dụ đã kiểm tra: Gas giá 3.200.000 được đề xuất Ice + Sand + Eagle + Diamond, tổng 1.920.000, đạt đúng mức chênh lệch 40%. Cả bốn là fruit thường thuộc nhóm thấp hơn Mythical. Khoảng cách thực tế giữa các lần thêm đo được khoảng 0,83–0,88 giây; thời gian tìm kế hoạch khoảng 2 ms trên phiên kiểm tra.

Bản sao cục bộ và bản sao tại điểm chọn nay đồng bộ thêm đồ game đang gắn vào nhân vật thật nhưng nằm ngoài thân hiển thị. Các món theo đúng bộ phận gắn trên bản sao, kể cả nhiều model có cùng tên. Làm mới khi thêm, tháo hoặc thay đổi hình học; bản sao đồ không có script, âm thanh, liên kết vật lý với nhân vật thật hoặc va chạm. Nhân vật nguồn giữ nguyên.

Apply bạn 1 và bạn 2 dùng cùng chính sách rig, sáu hệ số body và hiệu chỉnh kích thước gốc của game đã dùng cho avatar chính. Giữ outfit của tài khoản được chọn. Không đổi chính sách body hiện tại của nhân vật bạn và bản sao bạn.

Đã kiểm tra trực tiếp: tổ hợp bốn trái qua callback UI và nhịp thêm thực tế; bốn model đồ mặc với 16 bộ phận được ghép vào bản sao, sai lệch điểm gắn bằng 0 trong kiểm tra; cả hai nhân vật bạn dùng R15, sai lệch sáu hệ số và kích thước root bằng 0. Kích thước body nhân vật chính giữ nguyên. Bốn bộ kiểm thử Luau cùng tám kiểm thử Python đã qua, gồm tổ hợp 1–4, số lượng, ô đã dùng, không skin, hàng đợi, hủy giữa chừng, đề xuất cũ và lifecycle của đồ mặc.

Đây vẫn là mô phỏng cục bộ; không chuyển đồ hoặc điều khiển giao dịch thật. Chưa thử rejoin hoặc thiết bị cảm ứng/tay cầm. Không bổ sung model, animation hay FX của fruit còn thiếu.
