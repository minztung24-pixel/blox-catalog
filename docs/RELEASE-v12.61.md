# Catalog 12.61 — bản cục bộ

Sửa kiếm lệch khi đi/chạy bằng cách căn lại model Dark Blade cuối lượt render, sau cập nhật thân gốc và thân Apply. Không đổi hướng đeo đã căn ở 12.60. Đo trước sửa: thân gốc lệch tối đa 1,046 stud và 11,47 độ; sau sửa, sai lệch vị trí bằng 0 ở cả hai thân, sai số góc dưới 0,06 độ trong lần đi thử. Callback được gỡ khi detach hoặc attach lỗi.

M1 dùng đúng bốn animation trong WeaponData.darkblade, hệ số SpeedMult, AttackSpeedMultiplier và FruitM1Speed của Sword. Khóa thao tác theo 80% thời lượng đã điều chỉnh; trail cuối combo theo 70% clip và hệ số animation gốc. Bổ sung preset CombatBump gốc. Cú lao cuối combo tiếp tục dùng BodyMover trên thân thật, không dùng proxy quay về.

Z V1 giữ vùng chém phía trước. Z V3 dùng đường đi đầy đủ từ điểm bắt đầu tới mục tiêu; trước đó hiệu ứng bị đặt ở cuối đường rồi chỉ đi thêm 1 stud. Khi giữ Z V3, dùng trực tiếp WeaponReworks.DarkBladeDash với tween 0,3 giây gốc thay cho lực đẩy giữ quán tính. X tiếp tục dùng InitialSlash và SlashV1/SlashV3 gốc, đường chính đi thẳng; giữ X V3 kích hoạt bản special.

Đã kiểm tra đủ 16 nhịp M1 (bốn combo × V1/V3 × thân gốc/Apply), khóa M1 và tắt trail; Z/X tap, giữ Z/X V3, gỡ callback sau detach; lớp bọc, icon, che kiếm cũ; bốn lượt haki V1/V3 trước/sau Apply với tám lớp Buso mỗi lượt, không lệch vị trí, không còn lớp cũ và không sót lớp sau tắt. Bảy suite Luau và chín test build Python qua. Click chuột thật đã kích hoạt M1; log nhận Z/X khi thử trực tiếp và người dùng xác nhận cả Z/X đều dùng được.

Giới hạn: chưa có dummy khớp đeo Dark Blade thật; offset vẫn căn theo ảnh. Tầm Z/X tối đa và hồi chiêu dự phòng là cấu hình preview, chưa có dữ liệu moveset server để khẳng định trùng tuyệt đối. Không mô tả toàn bộ là giống game 100%. Preview cục bộ, không gửi hit/damage remotes. Chưa đăng GitHub; bản công khai vẫn 12.57. Bằng chứng: data/revision61-check-2026-12-05.json.
