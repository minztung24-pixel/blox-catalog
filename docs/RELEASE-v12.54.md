# Catalog 12.54 — bản cục bộ

Arcsteel Magnet có nút **Skin**, liên kết với Permanent Magnet đã Add. Nút Equip vẫn cầm trái physical. Hotbar và thẻ Permanent dùng sprite trang bị Arcsteel từ ItemConfig 1538: ảnh `78342233451690`, vùng `(305, 305)`, kích thước `150 × 150`. Base hoặc Clear skin khôi phục trạng thái trước đó.

Preview dùng tay máy, palette, animation và VFX gốc của Arcsteel: M1 bốn nhịp, Z/X/C/F và V đổi dạng robot. Chiêu giữ theo hướng chuột trước khi thả; hồi chiêu hiển thị trên bảng skill. Các chuyển động chiêu chạy trên model riêng. Không sửa vị trí, tốc độ hoặc quyền sở hữu của nhân vật thật.

Sửa hướng chuột trong bộ điều khiển chung: M1 cập nhật hướng trong nhịp ra đòn; chiêu giữ cập nhật hướng khi ngắm và chốt lại lúc thả. Giữ nguyên trạng thái Kitsune ba đuôi và ba quả lửa.

Robot được căn theo rig Arcsteel gốc đã tiếp đất và đang chạy idle. Pivot gốc thấp hơn mặt đất khoảng 1,576 stud; căn theo khung bao mesh trước đó làm robot cao hơn khoảng 1,6 stud. Bản này dùng khoảng cách pivot −1,58 stud, không sửa animation chân. Điểm xương bàn chân sau sửa lệch khoảng 0,02 stud so với mẫu gốc.

Kiểm chứng: bốn suite Luau, chín test Python; thử M1 bốn nhịp và Z/X/C/F ở cả hai dạng, V bật/tắt, khôi phục rig từ file, ngắm bằng chuột và hồi chiêu. Nhân vật thật không bị neo hoặc đẩy đi bởi skill. Báo cáo: `data/revision54-check-2026-12-04.json`.

Chạy cục bộ:

```lua
return assert(loadstring(readfile("catalog54.lua")))()
```

Rig robot được lưu riêng trong workspace executor ở `blox-catalog-arcsteel-robot54.rbxm`; bản sao dự phòng nằm trong `.reference`. Model này và mẫu Draco đã lưu không được đóng gói hoặc đưa lên GitHub. Preview V cần file riêng đó hoặc mẫu đã tải trong phiên game.

Giới hạn: đây là mô phỏng animation/VFX cục bộ. Chưa triển khai các biến thể chiêu giữ riêng và bay liên tục của Magnet. Chưa tìm thấy trái physical Magnet mặc định trong cây asset đã tải hoặc các file model cục bộ. Bản GitHub vẫn là 12.53.
