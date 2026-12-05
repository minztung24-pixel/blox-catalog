# Catalog 12.65

Draco, Skull Guitar và Dark Blade có model gốc đi cùng gói tải. Không cần file lưu từ máy trước hoặc người chơi đứng cạnh. Gói chỉ chứa hình học, texture, xương, animation của model; đã loại script, remote và dữ liệu nhận dạng người chơi. Model Dark Blade được chia dữ liệu để tương thích giới hạn độ dài ModuleScript.

Preview tộc giữ riêng trạng thái được chọn và không ghi Data.Race. Khôi phục trả lại phụ kiện gốc, dọn phụ kiện sai tộc sinh muộn trong lúc preview. Giữ hai màu cánh Draco từ palette gốc.

Dark Blade preview dùng mastery 50 theo yêu cầu skill cao nhất, không ép MAX; Tool thật giữ mastery thật. Add hotbar tải được model từ gói khi Shop chưa tải. Nút Equip cho phép chọn lại Tool đang cất; giữ cùng Tool và cooldown khi chọn lại thay vì dựng mới. Module native được require có timeout, không đòi đã từng equip vũ khí thật trước đó.

Giữ hệ animation đã chạy ở 12.64; không thay bằng idle của vũ khí khác. Blend preview driver dùng 0,1 giây như lời gọi animation native đã đối chiếu. Sau Apply, rig preview chờ nguồn avatar mới sẵn sàng và đòn đang phát kết thúc rồi cập nhật; giữ cooldown.

Godhuman M1 dùng bốn animation native, tốc độ và thời gian khóa theo animation cùng modifier của nhân vật, sound và CombatBump gốc. Z/C di chuyển thân điều khiển để camera đi theo thay vì chỉ kéo bản sao rồi giật về. X tap khởi tạo projectile tại vị trí nhân vật thay vì gốc thế giới; X giữ dùng nhánh VFX native tương ứng.

## Kiểm chứng và giới hạn

Kết quả trong [revision65-check](../data/revision65-check-2026-12-05.json). Đã chạy test Luau trong Studio, test build Python và kiểm tra local trong client. Kiểm tra animation phải đo cả khớp và vị trí tay; việc có track phát hoặc không báo lỗi chưa đủ để kết luận pose đúng.

Chưa thử trên máy vật lý thứ hai; model đã được tải trực tiếp từ dữ liệu gói, tách khỏi file capture riêng. Đây là mô phỏng cục bộ. Chưa có đối chiếu Godhuman thật từng khung hình; không khẳng định khoảng cách, timing server hay sát thương giống hoàn toàn game. Mốc hồi chiêu fallback giữ giới hạn đã nêu ở bản 12.64.
