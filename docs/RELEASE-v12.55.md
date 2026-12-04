# Catalog 12.55 — bản cục bộ

Sửa Arcsteel Magnet sau phản hồi về chiêu V, chân đứng lệch và robot không đổi dáng khi di chuyển.

Giữ tên `RootPart` của rig gốc. Các clip robot có cây pose bắt đầu từ tên này; đổi thành `HumanoidRootPart` làm clip mất điểm gắn. Đi/chạy dùng cả thay đổi vị trí theo CFrame, vận tốc và hướng di chuyển của Humanoid. Khi ngừng di chuyển, trả về đúng idle và tốc độ phát clip đi theo tốc độ di chuyển.

V dùng proxy riêng cho hoạt cảnh gốc: nhân vật bay lên, lắp ráp robot, rơi xuống và chạy clip đáp đất chống tay. Vòng bám vị trí thường không ghi đè proxy đang bay. Tắt tự co giãn Humanoid trên proxy để điểm đáp không đổi trong lúc biến hình. Camera theo proxy hiển thị và được khôi phục khi đổi dạng hoặc ngắt hoạt cảnh. Nhân vật thật không bị kéo lên.

Q và nhảy khi **chưa biến hình** kích hoạt `EnableBoost` gốc của tay máy; nhảy đồng thời phát animation tay máy tương ứng. Khi ở dạng robot, dùng clip nhảy, rơi, đáp, Q theo hướng và VFX gắn vào các điểm ống xả thật. Các listener quan sát phím Q/Space và trạng thái Humanoid, không chặn bộ điều khiển di chuyển của game.

Ngắt V sẽ ẩn và giữ rig trong bộ nhớ một thời gian ngắn để callback VFX gốc kết thúc, sau đó tự xóa. Không để lại model hiển thị hoặc camera đang bám proxy.

Kiểm chứng trong client: boost dạng người bật 78 emitter ở mỗi lần thử Q/nhảy; V bay khoảng 100 stud và chạy clip landing gốc; clip Walk/Run làm xương chân chuyển động, idle ổn định và độ chênh hai chân khoảng 0,02 stud; thử Q/nhảy/đáp ở dạng robot; ngắt V giữa chừng trả lại camera và không còn lỗi callback. Nhân vật thật giữ nguyên vị trí trong sai số vật lý nhỏ. Bốn suite Luau liên quan và chín test Python đã qua; suite Arcsteel/Kitsune được chạy lại sau sửa cuối. Báo cáo: `data/revision55-check-2026-12-04.json`.

```lua
return assert(loadstring(readfile("catalog55.lua")))()
```

Vẫn dùng file rig Arcsteel riêng đã lưu từ bản 12.54. Chưa phát hành GitHub. Chưa kiểm tra mọi avatar, địa hình dốc và toàn bộ cách phối hợp phím; giới hạn biến thể giữ chiêu/bay liên tục trong 12.54 vẫn còn.
