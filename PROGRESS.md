# Neko Launcher trên nền Amethyst

- Tách nhánh `neko-amethyst-20261224` từ main Amethyst `3f7b23c1`. Bản Prisma cùng công việc dịch được lưu riêng trong stash cục bộ của worktree cũ.
- Port cách ẩn con trỏ khi gameplay grab từ HynisJE `b10e2ee9` và `e4a8110e`. Xóa callback cuộn khi mất kết nối, sửa khóa tùy chọn và đăng ký chuột đã kết nối. Chưa kiểm chuột OTG trên iPhone.
- Áp dụng nguyên tắc đóng gói từ HynisJE `be499673`: chỉ một bản LWJGL, nằm ngoài wildcard classpath và được JVM chỉ định rõ. Vẫn dùng jar được build cùng lõi Amethyst.
- Đổi URL scheme app sang `neko-launcher`, giữ Bundle ID Neko hiện có và gỡ hai bảng locale zh của launcher. Giữ LICENSE.
- Bước launch kiểm renderer được đăng ký và có file trong bundle. Cấu hình GL4ES hay ANGLE trên phiên bản yêu cầu Java 25 được chuyển sang Auto theo giới hạn đường khởi chạy hiện có.

- Cập nhật màu nhấn cho giao diện sáng/tối, đồng bộ thanh điều hướng và giới hạn độ rộng sidebar trên iPad. Đặt tiêu đề sidebar thành Neko Launcher. Giữ giấy phép trong app cũng như thông báo pháp lý đi kèm các JRE.
- Nếu nạp renderer hoặc khởi tạo bridge thất bại, luồng tạo context trả lỗi thay vì gọi callback khi chưa khởi tạo. Đây là bảo vệ cho lỗi khởi tạo, chưa có xác nhận chuyển đổi renderer trên thiết bị.
- [Build Amethyst đầu tiên](https://github.com/dphi77015-max/neko-launcher/actions/runs/51538080810) đã nhận runner macOS. Các bản build của nhánh Prisma không đại diện cho nhánh này.
