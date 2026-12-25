<div align="center">

# 🐱 Neko Launcher

**A Minecraft: Java Edition Launcher for iOS & iPadOS**

![Platform](https://img.shields.io/badge/Platform-iOS%20%7C%20iPadOS-000000?style=flat-square&logo=apple&logoColor=white)
![License](https://img.shields.io/badge/License-GPL--3.0-blue?style=flat-square)
![Base](https://img.shields.io/badge/Base-Amethyst--iOS--25-purple?style=flat-square)
![Status](https://img.shields.io/badge/Status-Beta%200.1-orange?style=flat-square)

Được phát triển từ mã nguồn `Amethyst-iOS-25`, mang đến trải nghiệm Minecraft Java quen thuộc trên iOS với nhận diện thương hiệu Neko.

</div>

---

## 📌 Giới thiệu | Introduction

**Neko Launcher** là trình khởi chạy độc lập dành cho **Minecraft: Java Edition** trên các thiết bị iOS / iPadOS.

Dự án được phát triển dựa trên mã nguồn `Amethyst-iOS-25`, hướng đến một launcher gọn nhẹ, ổn định, dễ bảo trì và có khả năng mở rộng trong tương lai. Neko Launcher kế thừa nền tảng của Amethyst và PojavLauncher, đồng thời bổ sung các cải tiến riêng về giao diện, điều khiển và môi trường chạy Java.

> **⚠️ Lưu ý:** *Beta 0.1* là phiên bản thử nghiệm ban đầu. Hiện tại, Neko Launcher chưa có quá nhiều khác biệt so với các launcher cùng nền tảng như Witch Launcher hay Amethyst.

---

## ✨ Thay đổi trong Beta 0.1 | What’s New

### 🚀 Cải tiến
- 🐱 Giữ nguyên nhận diện thương hiệu và logo Neko.
- 🖱️ Cải thiện thao tác chuột OTG: ẩn con trỏ khi đang kéo và chỉ gửi chuyển động chuột khi đã bắt chuột.
- ⚡ Cho phép đặt thời lượng nhấn tối thiểu xuống **1 ms**.

### 🐛 Sửa lỗi
- ⌨️ Sửa lỗi gửi ký tự bàn phím lặp.
- 🎮 Cải thiện xử lý sự kiện chuột và bàn phím.

### ⚙️ Hệ thống
- 📦 Cập nhật quy trình đóng gói ứng dụng `.ipa`.
- ☕ Điều chỉnh cấu hình Java Runtime.
- 🤖 Chuẩn hóa quy trình build trên GitHub Actions.

---

## 📥 Tải xuống | Download

Bạn có thể tải phiên bản thử nghiệm mới nhất thông qua **GitHub Actions**:

1. Truy cập trang **Actions** của repository.
2. Chọn workflow **Build iOS beta IPA**.
3. Mở lần chạy build mới nhất có trạng thái thành công (**✅ Success**).
4. Cuộn xuống mục **Artifacts**.
5. Tải artifact **`neko-launcher-beta-0.1`**.

> **⚠️ Lưu ý — Đừng tải nhầm:**
> - **Không** tải từ các link reup, trang web không rõ nguồn gốc ngoài GitHub chính thức của dự án.
> - **Không** tải nhầm file **Source code (zip / tar.gz)** hoặc các gói Linux nếu bạn chỉ muốn cài game lên iOS/iPadOS — hãy chọn đúng artifact chứa file **`.ipa`** (`neko-launcher-beta-0.1`).

---

## 📲 Cài đặt | Installation

Các tệp IPA từ GitHub Actions là bản build chưa được ký chứng chỉ App Store. Bạn cần sử dụng một trong các công cụ sau để ký và cài đặt:

- 🔹 **AltStore**
- 🔹 **SideStore**
- 🪶 **Feather**
- 🧌 **TrollStore** *(dành cho thiết bị và phiên bản iOS tương thích)*

> *💡 Lưu ý: Khả năng cài đặt phụ thuộc vào phương thức ký ứng dụng, chứng chỉ và độ tương thích của thiết bị.*

---

## 🛠️ Build từ mã nguồn | Building from Source

### 💻 Yêu cầu môi trường
- macOS & Xcode
- iOS SDK
- Java 8
- GNU Make (`gmake`)
- `wget` & `ldid`

### ▶️ Thực hiện build
Tại thư mục gốc của repository, chạy lệnh:

```bash
gmake dsym package PLATFORM=2
Dưới đây là bản README.md đầy đủ nhất (full) để bạn copy 1 phát dán thẳng lên GitHub — đã bao gồm tất cả các mục từ đầu đến cuối, có icon, badges, cảnh báo đừng tải nhầm, link Discord mới, và 2 kênh TikTok (@hiiromc và @hiiro_mc13):
<div align="center">

# 🐱 Neko Launcher

**A Minecraft: Java Edition Launcher for iOS & iPadOS**

![Platform](https://img.shields.io/badge/Platform-iOS%20%7C%20iPadOS-000000?style=flat-square&logo=apple&logoColor=white)
![License](https://img.shields.io/badge/License-GPL--3.0-blue?style=flat-square)
![Base](https://img.shields.io/badge/Base-Amethyst--iOS--25-purple?style=flat-square)
![Status](https://img.shields.io/badge/Status-Beta%200.1-orange?style=flat-square)

Được phát triển từ mã nguồn `Amethyst-iOS-25`, mang đến trải nghiệm Minecraft Java quen thuộc trên iOS với nhận diện thương hiệu Neko.

</div>

---

## 📌 Giới thiệu | Introduction

**Neko Launcher** là trình khởi chạy độc lập dành cho **Minecraft: Java Edition** trên các thiết bị iOS / iPadOS.

Dự án được phát triển dựa trên mã nguồn `Amethyst-iOS-25`, hướng đến một launcher gọn nhẹ, ổn định, dễ bảo trì và có khả năng mở rộng trong tương lai. Neko Launcher kế thừa nền tảng của Amethyst và PojavLauncher, đồng thời bổ sung các cải tiến riêng về giao diện, điều khiển và môi trường chạy Java.

> **⚠️ Lưu ý:** *Beta 0.1* là phiên bản thử nghiệm ban đầu. Hiện tại, Neko Launcher chưa có quá nhiều khác biệt so với các launcher cùng nền tảng như Witch Launcher hay Amethyst.

---

## ✨ Thay đổi trong Beta 0.1 | What’s New

### 🚀 Cải tiến
- 🐱 Giữ nguyên nhận diện thương hiệu và logo Neko.
- 🖱️ Cải thiện thao tác chuột OTG: ẩn con trỏ khi đang kéo và chỉ gửi chuyển động chuột khi đã bắt chuột.
- ⚡ Cho phép đặt thời lượng nhấn tối thiểu xuống **1 ms**.

### 🐛 Sửa lỗi
- ⌨️ Sửa lỗi gửi ký tự bàn phím lặp.
- 🎮 Cải thiện xử lý sự kiện chuột và bàn phím.

### ⚙️ Hệ thống
- 📦 Cập nhật quy trình đóng gói ứng dụng `.ipa`.
- ☕ Điều chỉnh cấu hình Java Runtime.
- 🤖 Chuẩn hóa quy trình build trên GitHub Actions.

---

## 📥 Tải xuống | Download

Bạn có thể tải phiên bản thử nghiệm mới nhất thông qua **GitHub Actions**:

1. Truy cập trang **Actions** của repository.
2. Chọn workflow **Build iOS beta IPA**.
3. Mở lần chạy build mới nhất có trạng thái thành công (**✅ Success**).
4. Cuộn xuống mục **Artifacts**.
5. Tải artifact **`neko-launcher-beta-0.1`**.

> **⚠️ Lưu ý — Đừng tải nhầm:**
> - **Không** tải từ các link reup, trang web không rõ nguồn gốc ngoài GitHub chính thức của dự án.
> - **Không** tải nhầm file **Source code (zip / tar.gz)** hoặc các gói Linux nếu bạn chỉ muốn cài game lên iOS/iPadOS — hãy chọn đúng artifact chứa file **`.ipa`** (`neko-launcher-beta-0.1`).

---

## 📲 Cài đặt | Installation

Các tệp IPA từ GitHub Actions là bản build chưa được ký chứng chỉ App Store. Bạn cần sử dụng một trong các công cụ sau để ký và cài đặt:

- 🔹 **AltStore**
- 🔹 **SideStore**
- 🪶 **Feather**
- 🧌 **TrollStore** *(dành cho thiết bị và phiên bản iOS tương thích)*

> *💡 Lưu ý: Khả năng cài đặt phụ thuộc vào phương thức ký ứng dụng, chứng chỉ và độ tương thích của thiết bị.*

---

## 🛠️ Build từ mã nguồn | Building from Source

### 💻 Yêu cầu môi trường
- macOS & Xcode
- iOS SDK
- Java 8
- GNU Make (`gmake`)
- `wget` & `ldid`

### ▶️ Thực hiện build
Tại thư mục gốc của repository, chạy lệnh:

```bash
gmake dsym package PLATFORM=2

📋 Thông tin build
| Thành phần | Thông tin |
|---|---|
| Project | Neko Launcher |
| Platform | iOS / iPadOS |
| Bundle Identifier | io.github.dphi77015max.neko |
| Base project | Amethyst-iOS-25 |
| Build system | GitHub Actions |
| Distribution | IPA / tIPA |
| Signing | Unsigned sideload builds |
| License | GPL-3.0 |
☕ LWJGL Compatibility
Dự án sử dụng tệp lwjgl.jar tùy chỉnh tại thư mục gốc (LWJGL 3.3.3 đã được điều chỉnh để tương thích với các lời gọi API của LWJGL 3.4.1). Không nên tự ý thay thế bằng bản LWJGL thông thường nếu chưa kiểm tra tương thích.
🗺️ Lộ trình phát triển | Roadmap
 * 🛡️ Giai đoạn 1 — Stability: Đồng bộ bản vá ổn định, tối ưu OTG, cải thiện tương thích bàn phím/chuột, chuẩn hóa build & release, khắc phục lỗi từ bản Beta.
 * 🔧 Giai đoạn 2 — Improvements: Cải thiện quản lý Java Runtime, nâng cấp hệ thống Profile, phát triển giao diện riêng của Neko, hoàn thiện trải nghiệm người dùng và bổ sung tài liệu hướng dẫn.
 * 🚀 Giai đoạn 3 — Expansion: Cập nhật nền tảng từ upstream khi phù hợp, tách biệt các module đặc thù của Neko, tối ưu hiệu suất và phát triển các tính năng độc lập.
🤝 Báo lỗi & Đóng góp | Issues & Contributions
Neko Launcher là dự án cộng đồng độc lập. Mọi báo cáo lỗi và đóng góp vui lòng gửi trực tiếp tại mục Issues hoặc Pull Requests của repository.
Khi báo lỗi, hãy cung cấp kèm:
 * 📱 Dòng máy & phiên bản iOS / iPadOS.
 * 🔐 Phương thức ký và cài đặt ứng dụng.
 * 🧱 Phiên bản Minecraft & Java Runtime đang dùng.
 * 📝 Log hoặc hình ảnh lỗi (nếu có).
Đối với Pull Request, vui lòng mô tả rõ thay đổi, phạm vi chỉnh sửa và kết quả kiểm tra thực tế.
🌐 Cộng đồng | Community
Tham gia cộng đồng để theo dõi thông báo, cập nhật phiên bản và trao đổi về Neko Launcher:
 * 🔗 Bio: https://beacons.ai/hiiro_mc/home
 * 💬 Discord: https://discord.gg/NtbvFpeJGy
 * 🎵 TikTok (@hiiromc): https://www.tiktok.com/@hiiromc
 * 🎵 TikTok (@hiiro_mc13): https://www.tiktok.com/@hiiro_mc13
 * 🐙 GitHub: https://github.com/hiiromc/Neko-Launcher-iOS
❤️ Credits & Acknowledgements
Neko Launcher được xây dựng dựa trên nhiều dự án mã nguồn mở từ cộng đồng:
 * Amethyst-iOS-25 — Mã nguồn nền tảng ban đầu.
 * PojavLauncher — Nền tảng chạy Minecraft Java.
 * vibecodest — Đóng góp mã nguồn.
 * MCHeads — Cung cấp Minecraft avatars.
📦 Third-party Components & Licenses
| Component | License |
|---|---|
| Caciocavallo | GNU GPLv2 |
| jsr305 | BSD 3-Clause |
| Boardwalk | Apache 2.0 |
| GL4ES | MIT |
| Mesa 3D | MIT |
| MetalANGLE | BSD 2.0 |
| MoltenVK | Apache 2.0 |
| OpenAL Soft | LGPLv2 |
| Azul Zulu JDK | GPLv2 + Classpath Exception |
| LWJGL3 | BSD 3-Clause |
| LWJGLX | See upstream |
| DBNumberedSlider | Apache 2.0 |
| fishhook | BSD 3-Clause |
| shaderc | Apache 2.0 |
| NRFileManager | MPL-2.0 |
| AltKit | See upstream |
| UnzipKit | BSD 2-Clause |
| DyldDeNeuralyzer | See upstream |
| LTW Render | LGPL-3.0 |
Vui lòng tham khảo giấy phép gốc của từng thành phần để biết đầy đủ điều khoản sử dụng và phân phối.
📄 License & Disclaimer
Dự án được phân phối theo giấy phép GNU General Public License v3.0 (GPL-3.0), tuân thủ các điều khoản áp dụng từ mã nguồn nền tảng. Một số thành phần bên thứ ba có giấy phép riêng (xem tệp LICENSE).
Neko Launcher không được phát triển, tài trợ hoặc chứng thực bởi Mojang Studios hay Microsoft. Minecraft là thương hiệu thuộc quyền sở hữu của Mojang Studios và Microsoft.
<div align="center">
🐱 NEKO LAUNCHER
Made for Minecraft. Built for iOS.
Thank you for supporting Neko Launcher! ✨
</div>

