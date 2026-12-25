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
