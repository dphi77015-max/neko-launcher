# Tiến độ Neko Launcher iOS

## Khôi phục đường build trên nền Prisma

- Mốc xuất phát là `55b139cfa4f308c310a523af7f59e0b8d3fc26b4`, nhánh `neko-dev-20261223`. Đã đọc báo cáo audit và đối chiếu cách đóng gói trên `main`, Witch và Prisma.
- Hai tệp workflow có hậu tố `.txt` là cấu hình lưu lại. Workflow hoạt động chỉ build trên Actions, dùng gói full và lưu artifact theo run. Cổng kiểm IPA yêu cầu có cả Swift/JIT helper và bốn JRE.
- SHA-256 archive được pin theo metadata của release [Witch JDK-Java_iOS 20261108](https://github.com/Witch-Launcher/JDK-Java_iOS/releases/tag/jre-runtimes-20261108). Script kiểm SHA-256 trước khi bung, kiểm đường dẫn và kiến trúc, rồi ghi riêng hash archive và `libjvm.dylib`.
- Run macOS Intel cũ `51366610672` không có runner được gán và không có bước chạy. Run Ubuntu `51374955743` thuộc bản Amethyst thử nghiệm. Cần kết quả mới đúng commit Prisma để bàn giao.
- Đã kiểm bốn archive và JVM iPhoneOS arm64. Bản vá FFM Prisma từ chối JVM 21 và 25 của Witch vì khác binary đã pin. Workflow hiện giữ nguyên cổng này, nên chưa thể đóng gói từ bộ runtime đó.
- Còn xác minh runtime tương thích với các bản vá JVM của Prisma, renderer, chuột, bản dịch, signing và UI. Chưa xác minh trên iPhone 14 Pro.

## Kiểm tra tích hợp

- Cả bốn archive Witch có SHA-256 khớp metadata. Witch thay đổi `libjvm.dylib` của Java 21 và 25 nên cổng FFM từ chối chúng. Đối chiếu hai release Witch, JRE25 từ catsruledogs và CDN AngelAura. Hai JVM CDN khớp đúng hash Prisma đã pin từ commit nền. Các tệp thường cùng tên khác trong hai bản CDN và Witch tương ứng trùng byte. CI dùng phần còn lại từ archive Witch đã kiểm SHA-256 và chỉ lấy hai JVM từ CDN sau khi so với hash Prisma có sẵn.
- Java 17 Witch có SHA-256 của `libjvm.dylib` là `bf0f3fcdbf111e884add84d30695b55bd5aaeb431b2dd47afb690c6e3a860f40`. Giá trị này khác các profile Amethyst cũ. Chưa tìm được log của lần lỗi Java 17 ban đầu.
- Renderer dùng danh mục trong bundle để kiểm ID, đường dẫn, dung lượng và SHA-256. Cả ba ZIP đã qua kiểm CRC và checksum. Dịch tên/mô tả mới và thông báo quyền thêm ảnh.
- Trình nhập Java dùng staging riêng, chặn đường dẫn thoát thư mục và kiểm symlink, đọc metadata chịu lỗi, công bố sau khi giải nén. Chưa chạy UI import trên thiết bị.
- Đối chiếu HynisJE theo audit và Neko main. Áp dụng phần dọn callback nút chuột khi ngắt kết nối từ main, bổ sung dọn callback cuộn, sửa tên preference và đăng ký chuột đã kết nối. Chưa kiểm chuột OTG thực tế.
- Metadata chính thức Mojang yêu cầu Java 25 cho Minecraft 26.2. Fabric trả profile `fabric-loader-0.20.1-26.2` kế thừa `26.2` và dùng `KnotClient`. Đây là kiểm metadata, chưa chạy game.
- UI smoke đã đổi runner từ macOS 13 sang macOS 26. Nguồn launcher và submodule được đóng gói cùng artifact khi build thành công.

## Bảo vệ pairing và chuẩn bị PR

- Tệp pairing mới lưu trong Application Support. Dùng iOS Data Protection, quyền file 0600 và đánh dấu loại khỏi backup. Duy trì đọc tệp cũ trong Documents. Xuất theo yêu cầu qua bản sao tạm có dọn sau khi đóng bảng chia sẻ. Giao diện JIT đã cập nhật tiếng Việt.
- Giữ thông báo giấy phép JRE khi đóng gói và đưa LICENSE launcher vào bundle. Vẫn cần đối chiếu Corresponding Source của từng binary phân phối.
- GitHub báo `neko-dev-20261223` và `main` không chung lịch sử. Commit nối lịch sử chỉ dùng để mở PR review, giữ nguyên cây Prisma và không thay đổi ref `main`.
- Job thử Swift Ubuntu kiểm tra khả năng nạp thư viện chuẩn của target iOS 26. Run Linux slim trước đây chỉ xác minh launcher Amethyst không Swift, nên không dùng làm bản bàn giao.
