# Tiến độ Neko Launcher iOS

## Khôi phục đường build trên nền Prisma

- Mốc xuất phát là `55b139cfa4f308c310a523af7f59e0b8d3fc26b4`, nhánh `neko-dev-20261223`. Đã đọc báo cáo audit và đối chiếu cách đóng gói trên `main`, Witch và Prisma.
- Hai tệp workflow có hậu tố `.txt` là cấu hình lưu lại. Workflow hoạt động chỉ build trên Actions, dùng gói full và lưu artifact theo run. Cổng kiểm IPA yêu cầu có cả Swift/JIT helper và bốn JRE.
- SHA-256 archive được pin theo metadata của release [Witch JDK-Java_iOS 20261108](https://github.com/Witch-Launcher/JDK-Java_iOS/releases/tag/jre-runtimes-20261108). Script kiểm SHA-256 trước khi bung, kiểm đường dẫn và kiến trúc, rồi ghi riêng hash archive và `libjvm.dylib`.
- Run macOS Intel cũ `51366610672` không có runner được gán và không có bước chạy. Run Ubuntu `51374955743` thuộc bản Amethyst thử nghiệm. Cần kết quả mới đúng commit Prisma để bàn giao.
- Đã kiểm bốn archive và JVM iPhoneOS arm64. Bản vá FFM Prisma từ chối JVM 21 và 25 của Witch vì khác binary đã pin. Workflow hiện giữ nguyên cổng này, nên chưa thể đóng gói từ bộ runtime đó.
- Còn xác minh runtime tương thích với các bản vá JVM của Prisma, renderer, chuột, bản dịch, signing và UI. Chưa xác minh trên iPhone 14 Pro.
