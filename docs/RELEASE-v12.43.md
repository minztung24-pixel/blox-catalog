# Catalog 12.43

Clone Spawn chạy và nhảy trên đường tới ghế đối diện, giữ thời gian tới bàn khoảng 5–6 giây rồi ngồi trong 1 giây trước khi mở Trade. Sau Trade, clone nhảy khỏi ghế, đi vài bước, dừng một lúc rồi tiếp tục đi lòng vòng. Các đoạn đi dùng đường tìm được trên mặt sàn, có khoảng nghỉ và tốc độ thay đổi; Xóa clone dừng cả đường đi đang tính.

Thông tin trên đầu clone có hai phe ngẫu nhiên: Marines với cấp bậc và Honor, Pirates với tên nhóm mô phỏng và Crew Bounty. Logo, màu chỉ số, danh hiệu và màu Display Name theo phe. Các thông số được tạo cục bộ, không phải dữ liệu thật của username. Avatar vẫn tải từ username được nhập và chỉ đồng bộ trang bị trong game của bạn.

Trong tab Trade, nút Chat cạnh Xóa clone mở trang chat gọn bên trong Catalog. Gửi dùng để hiện một bong bóng chat thủ công trên clone. Danh sách lưu nhận mỗi dòng một câu, tối đa 100 dòng, mỗi dòng 200 ký tự. Lưu danh sách mới bắt đầu lại từ dòng đầu.

Mỗi Trade thành công chỉ hiện đúng một câu tự động. Lần Trade tiếp theo lấy câu kế tiếp; dùng hết danh sách thì quay lại câu đầu. Cancel, Hủy Trade và chat thủ công không tiêu thụ câu tự động. Danh sách cùng vị trí câu kế tiếp được lưu trên máy theo place khi môi trường có readfile/writefile; lỗi lưu được báo trên giao diện.

Chat chỉ hiển thị cục bộ bằng bong bóng của nhân vật mô phỏng. Không gửi vào kênh chat thật hoặc nhắn cho tài khoản khác. Giao dịch và vật phẩm vẫn là mô phỏng cục bộ.

Tám bộ Luau và tám kiểm thử Python đã qua. Kiểm thử trong game xác nhận hai lần trade dùng lần lượt câu 1 và câu 2, Cancel không gửi chat, dòng kế tiếp được lưu lại, clone nhảy hai lần khi tới bàn và tiếp tục đi lòng vòng nhiều lượt sau trade. Đã quan sát bảng tên cả hai phe và bong bóng chat; nút Lưu nằm trọn trong cửa sổ game nhỏ.

Giữ bố cục Full/Mini, kéo bảng, phím P và kích thước/vị trí bảng Trade gốc của 12.42. Bản này không bổ sung model/animation/FX fruit còn thiếu. Chưa kiểm tra rejoin sau khi tải 12.43, điều khiển cảm ứng/tay cầm và các map khác.
