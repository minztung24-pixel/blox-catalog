# Catalog 12.53

Sửa icon Permanent Galaxy Kitsune theo ảnh mẫu đầu cáo. Bản 12.52 dùng nhầm `Display.Sprite` của trái physical.

Hotbar và thẻ Permanent đang bật Galaxy nay dùng `ItemConfig[1046].Skin.EquippedAdorneeSprite`: ảnh `78342233451690`, vùng `(609, 1)`, kích thước `150 × 150`. Bỏ chữ chèn trên hotbar. Thẻ Galaxy physical giữ nguyên ảnh trái cầm tay; tên Permanent Galaxy Kitsune vẫn được giữ.

Đổi về Base hoặc Clear skin khôi phục icon gốc. Chỉ sửa hiển thị icon, dùng bộ điều khiển skill của 12.52.

Kiểm chứng: hai suite Luau liên quan và chín test Python; thử UI Skin → Clear → Skin, đối chiếu icon hotbar/thẻ Permanent với sprite trang bị gốc và bảo đảm icon physical giữ nguyên. Kết quả: `data/revision53-check-2026-12-04.json`.

Chạy cục bộ:

```lua
return assert(loadstring(readfile("catalog53.lua")))()
```

Phát hành trên GitHub qua link `load.lua` chung. Không chạy lại toàn bộ animation/VFX vì phần này không thay đổi.
