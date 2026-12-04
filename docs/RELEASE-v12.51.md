# Catalog 12.51

Sửa hiển thị Kitsune, chân sau Apply và camera khi cầm physical Buddha/Kitsune. Chỉ chạy cục bộ; chưa push GitHub.

## Chân và đuôi Kitsune

- Thân Apply đang chạm sàn được căn theo đáy bàn chân của tư thế hiện tại, thay cho chiều cao tính ở tư thế nghỉ. Không áp bước căn sàn này khi Humanoid đang ở trên không.
- Rig cáo có khoảng cách từ root xuống đáy hình học riêng, bù với chiều cao nhân vật thật. Dùng cùng phép căn cho V, idle và các skill dạng cáo.
- Giữ cấu hình đuôi và chuyển động SmartBone gốc. Đuôi preview gắn vào LowerTorso của thân đang hiển thị trong lúc ra chiêu và sau Apply; kết thúc chiêu chuyển lại đúng thân. Không thay hướng hay tự tạo dáng đuôi mới.
- Giữ đủ ba đuôi và ba quả lửa dạng người, hồi chiêu và cách giữ/thả skill từ bản trước.
- Khi V thành cáo, ẩn cả thân gốc, thân Apply, các Tool/trang bị và model vũ khí preview đang hiển thị, gồm ánh sáng/trail/particle của chúng. V về người hoặc tắt preview trả lại đúng giá trị hiển thị trước đó; không hủy item hay tắt VFX skill của cáo.

## Buddha/Kitsune cầm tay

Nguyên nhân camera là tên Tool physical trùng tên model biến hình mà `TransformationCameraHelper` tìm trên Character. Camera tăng 5 stud với `Buddha`, 3 stud với `Kitsune`; Galaxy không trùng tên. Hai Tool physical cục bộ nay dùng tên `Buddha Fruit` / `Kitsune Fruit`. Bỏ phần bù Grip 0,85 stud trước đây và khôi phục Grip nguồn, có xử lý nâng cấp Tool preview cũ. Không sửa Tool thật hoặc camera bằng vòng lặp cưỡng ép.

## Tộc: phần đã sửa và phần chưa đủ

Mẫu anatomy đã quét được giữ trong `BloxCatalogRaceTemplates` của phiên game qua lần đóng/chạy lại Catalog. Mẫu lấy khi nhân vật có `RaceTransformed` được ghi phiên bản 4 và không bị thay bằng mẫu thường ít chi tiết hơn.

**Chưa có đủ bộ model V4 gốc cho bảy tộc**, và cache không khôi phục được mẫu đã mất trước khi cài bản này. Kho client có bộ cánh Draco và các nhóm VFX RaceAwakenings/RaceTransformation, nhưng chưa đủ anatomy V4 cho từng tộc. Đã kiểm tra tài nguyên hiện tại, nguồn khảo sát cũ, các instance rời và Creator Store. Gói community Mink V4 được kiểm tra trong place tạm rồi gỡ, không đưa geometry/code của gói vào Catalog. Không gọi mẫu tộc thường hoặc model fanmade là V4 đầy đủ. Các mẫu cache chỉ tồn tại trong phiên game này, không được đóng gói/chia sẻ hoặc lưu qua lần thoát game.

## Kiểm chứng

Sáu suite Luau liên quan và chín test Python đạt. Lượt runtime gọi trực tiếp bộ điều khiển cục bộ: đứng trước/sau Apply, M1/Z/X/C/F dạng người, V, idle và M1/Z/X/C/F dạng cáo, rồi V về người. Đo đáy bàn chân dạng người và đáy hình học rig cáo so với mặt đất của nhân vật thật; kiểm tra đuôi có mẫu đo và gắn đúng LowerTorso. Cả hai fruit sửa và Galaxy đối chiếu đều giữ `CameraOffset` bằng 0 trong lượt thử, so với 5/3/0 trước sửa.

Kết quả: `data/revision51-check-2026-12-04.json`. Đây là mô phỏng animation/VFX; không gây sát thương, cấp Permanent hay đổi tộc thật. Chưa xác minh mọi bề mặt dốc, tỷ lệ avatar, nhánh trúng mục tiêu hoặc phím bấm thật bằng công cụ.

## Chạy

```lua
return assert(loadstring(readfile("catalog51.lua")))()
```

Script: `dist/catalog-v12.51.lua`; nguồn: `dist/catalog-v12.51.zip`. Link online vẫn ở 12.45.
