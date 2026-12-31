# Hướng dẫn Root an toàn cho ALT MIVE Style Folder 1 (AT-M120)

Thiết bị: **ALT MIVE Style Folder 1 (`AT-M120`)** — MediaTek MT6761 (Helio A22), ARM32 (`armeabi-v7a`), Android 12 Go (`ro.crypto.state=encrypted`).

---

## Cạm bẫy quan trọng nhất: `KEEPFORCEENCRYPT=false`

Trong script `boot_patch.sh` của Magisk, nếu chạy trực tiếp qua shell **mà không truyền biến môi trường**, mặc định nó sẽ tự đặt:

```sh
[ -z $KEEPVERITY ] && KEEPVERITY=false
[ -z $KEEPFORCEENCRYPT ] && KEEPFORCEENCRYPT=false
```

Trên AT-M120 (Android 12 Go sử dụng FBEv2), `KEEPFORCEENCRYPT=false` làm Magisk xóa mất `,fileencryption=aes-256-xts:aes-256-cts:v2` trong `fstab.mt6761`, nhưng **vẫn để sót** `inlinecrypt` và `keydirectory=/metadata/vold/metadata_encryption`. Hệ quả là Android lỗi `init_user0_failed` và rơi thẳng vào vòng lặp **Android Recovery (`Can't load Android system`)** dù có Factory Reset.

> [!IMPORTANT]
> Luôn giữ **`KEEPVERITY=true`** và **`KEEPFORCEENCRYPT=true`** (hoặc patch trực tiếp qua giao diện app Magisk trên máy đã mã hóa).

---

## Các bước thực hiện

### 1. Backup phân vùng gốc trước khi sửa bất cứ thứ gì
Tối thiểu phải có bản dump **từ chính máy của bạn** (qua `mtkclient`):
- `boot.img` (32 MB, header `ANDROID!`)
- `vbmeta.img` (8 MB, header `AVB0`)
- Nên lưu thêm: `vbmeta_system.img`, `vbmeta_vendor.img`, `dtbo.img`, `lk.img`, `boot_para.img`.

Kiểm tra kích thước & header trước khi tiếp tục (nếu `mtkclient` dừng giữa chừng do lỗi USB, file có thể bị thiếu byte — **không** bao giờ flash file thiếu byte!).

### 2. Mở khóa Bootloader (chỉ cần làm 1 lần, **sẽ xóa sạch dữ liệu**)
1. Vào **Settings → About phone** → chạm **Build number** 7 lần.
2. Vào **Developer options** → bật **OEM unlocking** và **USB debugging**.
3. Chạy:
   ```bash
   adb reboot bootloader
   fastboot flashing unlock
   ```
   Xác nhận trên màn hình điện thoại theo hướng dẫn.

### 3. Patch `boot.img` đúng cách
Có 2 cách an toàn:
- **Cách A (đơn giản nhất):** Cài Magisk APK lên điện thoại, chép `boot_stock.img` vào máy → **Install → Select and Patch a File**.
- **Cách B (dùng script dòng lệnh kiểm soát rõ log):** Giải nén thư mục binary ARM32 từ Magisk APK + `busybox`, rồi chạy [`scripts/patch_boot_safe.sh`](../scripts/patch_boot_safe.sh):
  ```bash
  ./scripts/patch_boot_safe.sh /path/to/magisk_patch_arm32 /path/to/boot_stock.img ./magisk_patched_safe.img
  ```
  Script sẽ chạy `boot_patch.sh` với:
  ```sh
  BOOTMODE=true KEEPVERITY=true KEEPFORCEENCRYPT=true PATCHVBMETAFLAG=false RECOVERYMODE=false
  ```
  và tự động **kiểm tra `fstab.mt6761` trong ramdisk** vẫn còn nguyên `fileencryption=` và `avb=`.

*(Ghi chú: 3 dòng `Failed to patch` ở bước `magiskboot dtb dtb patch` chỉ báo không có node `fstab` trong DTB để patch — hoàn toàn vô hại.)*

### 4. Flash **chỉ phân vùng `boot`** qua Fastboot
Không cần đụng tới `vbmeta`, `md_udc`, `userdata`, `vendor_boot`, `lk` hay `dtbo`!

```bash
adb reboot bootloader
fastboot getvar unlocked   # phải trả về: unlocked: yes
fastboot flash boot magisk_patched_safe.img
fastboot reboot
```

### 5. Kiểm tra & hoàn tất trong app Magisk
1. Khi máy boot xong (~30–60 giây), mở app **Magisk**.
2. Nếu app yêu cầu *Additional Setup*, bấm đồng ý để hoàn tất và tự khởi động lại.
3. Kiểm tra qua ADB:
   ```bash
   adb shell "ps -A | grep magiskd"
   adb shell "/debug_ramdisk/magisk -v"
   adb shell "/debug_ramdisk/su -v"
   ```
   *(Cấp quyền cho `Shell` trong tab **Superuser** của Magisk nếu muốn chạy `su` qua `adb shell`.)*
