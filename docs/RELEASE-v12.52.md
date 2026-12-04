# Catalog 12.52

Galaxy dùng được cùng bộ điều khiển Permanent Kitsune cục bộ. Bản Kitsune thường giữ hành vi của 12.51. Chưa push GitHub.

## Dùng Galaxy

1. Add **Permanent Kitsune** và **Galaxy <Empyrean (Kitsune)>**.
2. Mở **Added**, bấm **Skin** trên thẻ Galaxy. Equip trên thẻ này vẫn dùng để cầm trái physical.
3. Hotbar hiện icon Galaxy và nhãn **Galaxy Kitsune**. Thẻ Permanent đổi thành **Permanent Galaxy Kitsune** khi skin hoạt động.
4. Dùng M1, Z/X/C/V/F như preview Kitsune; giữ đủ ba đuôi và ba quả lửa dạng người. V đổi sang model cáo Galaxy.
5. Bấm **Base** trên thẻ Permanent để về Kitsune thường. Clear Galaxy gỡ cả skin đang dùng, giữ số lượng Permanent.

## Tài nguyên và phạm vi

Model cáo dùng rig `FX.RedKitsune.Kitsune`, vật liệu và thuộc tính Galaxy từ `Assets.SkinnedRigs.Transformations`, đuôi dùng SurfaceAppearance Galaxy gốc. Màu VFX lấy từ palette native của skin 1046, trong một owner cục bộ riêng; không thay palette người chơi khác hay metadata sở hữu thật.

Tái sử dụng bộ điều khiển local đã kiểm chứng của Kitsune, gồm hồi chiêu, thanh đuôi, giữ/thả chiêu, căn sàn và ẩn trang bị khi biến hình. M1 dùng nhánh native RedM1Combo; rig cáo dùng các clip RedKitsune tương ứng. Z/X/C/F tiếp tục dùng mô phỏng Kitsune với palette Galaxy, không công bố đây là toàn bộ moveset Empyrean phía server. Chỉ animation/VFX, không gây sát thương hoặc mở khóa Permanent thật.

Tên và icon hotbar chỉ sửa trên ô của Tool preview cục bộ. Đổi về Base hoặc xóa skin trả lại hiển thị gốc. Không đổi tên nội bộ của moveset nên HUD và skill đang hoạt động vẫn đọc đúng dữ liệu Kitsune.

## Kiểm chứng

Bốn suite Luau liên quan và chín test Python đạt. Kiểm thử runtime trực tiếp bộ điều khiển: M1 đủ năm nhịp, Z/X/C/F sau Apply avatar và ở dạng cáo, V về người, rồi đổi về Kitsune thường. Kiểm tra icon/crop Galaxy trên hotbar, ba đuôi có vật liệu skin, đuôi gắn đúng thân Apply, ba quả lửa dạng người và không lộ thân người ở dạng cáo. Kiểm thử callback UI Skin → Clear → Skin và đối chiếu vị trí các nút.

Kết quả cuối được lưu trong `data/revision52-check-2026-12-04.json`. Chưa đối chiếu mọi nhánh trúng mục tiêu, góc dốc, tỷ lệ avatar hoặc toàn bộ phím bấm vật lý. Các yêu cầu model/tộc cũ ngoài Galaxy không được mở rộng trong bản này.

## Chạy cục bộ

```lua
return assert(loadstring(readfile("catalog52.lua")))()
```

Script: `dist/catalog-v12.52.lua`. Mã nguồn và báo cáo: `dist/catalog-v12.52.zip`. Link online vẫn ở 12.45.
