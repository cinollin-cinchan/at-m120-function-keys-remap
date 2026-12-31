# Hướng dẫn Remap phím cứng F1 / F2 trên ALT MIVE Style Folder 1 (AT-M120)

## 1. Có nhất thiết phải sửa ROM để remap không?

**Không.** Bạn có 4 hướng khác nhau tùy mức độ can thiệp mong muốn:

| Phương án | Cần root? | Có sửa `/system`? | Ưu điểm | Nhược điểm |
|---|---|---|---|---|
| **Magisk module `f12_remap` (`services.jar`)** *(dùng trong repo này)* | Có (Magisk) | Không (systemless overlay) | Nhẹ nhất (0 MB RAM nền), chặn triệt để F1/F2 trước khi app gốc mở, đổi nóng qua `Settings.Global` không cần reboot | Gắn với đúng bản build `services.jar` (`SP1A.210812.016/20241200`), cần tắt module trước khi OTA |
| **LSPosed (Zygisk) + Xposed Edge** | Có (Magisk + LSPosed) | Không | Hook trực tiếp key event ở tầng framework, thường không phải rebuild theo từng bản `services.jar`, hỗ trợ nhiều cử chỉ (nhấn giữ, nhấn đúp...) | Tốn thêm RAM nền trên máy 2 GB RAM; cài thêm Zygisk/LSPosed |
| **Key Mapper** (mã nguồn mở) | Không bắt buộc (hỗ trợ Accessibility / Shizuku / Root) | Không | Không cần root/patch framework, dễ cấu hình trên giao diện GUI | Trên một số máy hardcode phím ở framework, app không root đôi khi không chặn triệt để app gốc hoặc dễ bị hệ thống kill nền (Android Go 2 GB RAM) |
| **Button Mapper** | Không bắt buộc (cần ADB cho tính năng nâng cao) | Không | Giao diện đơn giản, phổ biến trên Play Store | Bản miễn phí giới hạn phím tùy chỉnh; dễ bị giới hạn tương tự Accessibility |
| **Magisk module sửa file `.kl` (keylayout)** | Có | Không | Không đụng tới Java/JAR, rất gọn nhẹ | Chỉ đổi được mã phím sang phím chuẩn Android (`CAMERA`, `CONTACTS`, `MESSAGE`...), không chọn tùy ý tên package |

### Các ứng dụng có sẵn nên biết
- **[Key Mapper](https://github.com/keymapperorg/KeyMapper)** (GitHub / F-Droid) — lựa chọn **không root** tốt nhất để thử trước.
- **Button Mapper** — app phổ biến trên Play Store (cần ADB cho một số quyền nâng cao).
- **Xposed Edge** (chạy trên **LSPosed**) — lựa chọn **có root nhưng không patch `services.jar`** mạnh nhất nếu bạn muốn remap linh hoạt nhiều phím/cử chỉ.

---

## 2. Cách sử dụng `f12_remap` (khi đã cài module trong Magisk)

Module `f12_remap` đọc 2 giá trị trong `Settings.Global`:
- `f1_pkg` → cho phím **F1 (`keyCode 131`)** (mặc định nếu chưa đặt: `org.fossify.contacts`)
- `f2_pkg` → cho phím **F2 (`keyCode 132`)** (mặc định nếu chưa đặt: `org.fossify.messages`)
- Phím **F3 (`keyCode 133`)** giữ nguyên cài đặt gốc của máy.

Thay đổi **có hiệu lực ngay lập tức, không cần khởi động lại**.

### Cách A: Dùng script [`scripts/f12_ctl.sh`](../scripts/f12_ctl.sh)
```bash
# Xem cấu hình hiện tại
./scripts/f12_ctl.sh list

# Đặt F1 mở Fossify Phone, F2 mở Firefox
./scripts/f12_ctl.sh f1 phone
./scripts/f12_ctl.sh f2 firefox

# Đặt trực tiếp theo tên package bất kỳ
./scripts/f12_ctl.sh f1 com.example.myapp

# Tắt hẳn 1 phím
./scripts/f12_ctl.sh f2 none

# Reset về mặc định (F1=org.fossify.contacts, F2=org.fossify.messages)
./scripts/f12_ctl.sh reset
```
*(Nếu cắm nhiều thiết bị ADB cùng lúc, truyền biến môi trường `ANDROID_SERIAL=<serial>`.)*

### Cách B: Dùng trực tiếp `adb shell` (hoặc Termux có quyền `su`)
```bash
adb shell settings put global f1_pkg org.fossify.phone
adb shell settings put global f2_pkg org.fossify.messages
adb shell settings get global f1_pkg
adb shell settings get global f2_pkg
adb shell settings delete global f1_pkg
adb shell settings delete global f2_pkg
```

### Cách C: Tắt / gỡ module
Vào **Magisk → tab Modules → F1/F2 Custom Shortcut** → gạt tắt (hoặc xóa) rồi khởi động lại máy.

---

## 3. Lưu ý khi build module `f12_remap` cho bản build khác
Thư mục [`magisk_module_template/`](../magisk_module_template/) chỉ chứa `module.prop` và `customize.sh` (không chứa file OEM `services.jar`).

- **Bắt buộc** lấy `services.jar` từ **đúng máy/build của bạn** (`/system/framework/services.jar`), sau khi patch xong hãy chạy **`dex2oat` ngay trên máy** để sinh `oat/arm/services.odex` và `services.vdex` khớp CRC.
- Giữ dòng `REMOVE="/system/framework/oat/arm/services.art"` trong `customize.sh` để Magisk tạo overlay whiteout che file `services.art` cũ (nếu không máy có thể crash framework / bootloop).
- **Trước khi cập nhật OTA**, luôn tắt module `f12_remap` trước.
