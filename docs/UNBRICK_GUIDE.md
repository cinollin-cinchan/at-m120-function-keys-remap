# Hướng dẫn cứu máy kẹt Android Recovery (`Can't load Android system`)

Tài liệu này mô tả nguyên nhân và cách khôi phục **ALT MIVE Style Folder 1 (`AT-M120`)** khi máy bị kẹt vòng lặp Android Recovery sau khi root sai.

---

## Triệu chứng điển hình
- Khởi động hiện *Orange State* (do bootloader đã unlocked), sau đó tự vào **Android Recovery** với thông báo `Can't load Android system. Your data may be corrupt.`
- Chọn **Try again** hay **Factory data reset** đều quay lại đúng màn hình này.
- Recovery không có tùy chọn vào Fastboot mode.

## Nguyên nhân thực sự (`para` & `fstab.mt6761`)
Nếu kiểm tra nội dung phân vùng `para`, thường sẽ thấy lệnh:

```text
boot-recovery
recovery
--prompt_and_wipe_data
--reason=init_user0_failed
```

Khi `boot.img` đã bị patch sai (`KEEPFORCEENCRYPT=false`), Android không thể khởi tạo `/data/user/0` nên cứ ghi lại cờ `boot-recovery` vào `para` ở mỗi lần khởi động.

> [!NOTE]
> Trong `fstab.mt6761` của AT-M120, điểm gắn `/metadata` thực chất trỏ vào phân vùng **`md_udc`** (`0x0a688000`), không chỉ là phân vùng tên `metadata`!

---

## Điều kiện cần để cứu máy
- [`mtkclient`](https://github.com/bkerler/mtkclient) trên PC (cùng quy tắc udev/driver MediaTek).
- Bản backup sạch **từ chính máy của bạn**:
  - `boot_stock.img` (32 MB, header `ANDROID!`)
  - `vbmeta.img` (8 MB, header `AVB0`)
  - *(Tùy chọn nếu trước đó đã xóa `boot_para`):* `boot_para_before.img` (1 MB)

> [!CAUTION]
> - **Không** khóa lại bootloader (`fastboot flashing lock`) khi máy đang lỗi.
> - **Không** xóa hoặc ghi đè `nvram`, `nvdata`, `nvcfg`, `protect1`, `protect2`, `persist`, `seccfg`, `preloader`.
> - **Không** flash file `vendor_boot.img` nếu file backup bị thiếu byte (phải đúng 67,108,864 bytes).

---

## Khôi phục bằng `mtkclient`

Sử dụng script mẫu [`scripts/restore_stock_mtk.py`](../scripts/restore_stock_mtk.py):

```bash
python3 -u scripts/restore_stock_mtk.py \
  --boot /path/to/boot_stock.img \
  --vbmeta /path/to/vbmeta.img \
  --boot-para /path/to/boot_para_before.img   # tùy chọn
```

Script sẽ thực hiện đúng thứ tự sau khi bắt được cổng **Preloader (`0e8d:2000`)**:
1. Ghi lại **`boot`** ← `boot_stock.img`
2. Ghi lại **`vbmeta`** ← `vbmeta.img`
3. *(Nếu truyền `--boot-para`)* Ghi lại **`boot_para`** ← `boot_para_before.img`
4. Xóa **`para`** (gỡ cờ `boot-recovery`)
5. Xóa **`md_udc`** (`/metadata`, nếu trước đó `userdata` đã bị xóa/format để Android tạo lại khóa FBEv2 khớp nhau)
   *(Nếu bạn chỉ flash nhầm `boot.img` mà **chưa** từng xóa `userdata`, hãy thêm cờ `--keep-metadata` để giữ dữ liệu!)*
6. Xóa **`cache`**
7. Gửi lệnh **`reset`**

### Mẹo bắt cổng Preloader (`0e8d:2000`)
- Trên AT-M120, mỗi khi máy khởi động lại (hoặc chọn **Try again** trong Recovery), cổng `0e8d:2000` (`MT65xx Preloader`) chỉ mở **2–3 giây**.
- Chạy sẵn `restore_stock_mtk.py` trước (script quét nhanh mỗi `0.05s`), sau đó **giữ cáp cắm** và bấm **Try again** trên màn hình Recovery (hoặc giữ phím **Nguồn ~10 giây** để reset).
- Trên Linux, đảm bảo user có quyền truy cập USB `0e8d:2000` (qua udev rule của `mtkclient`, ví dụ `/etc/udev/rules.d/52-mtk.rules`).
- Sau khi `mtkclient` báo `Reset command was sent`, **rút cáp USB** và chờ máy boot (~2–4 phút lần đầu). Nếu màn hình Recovery hiện 1 lần nữa do header `userdata` trước đó đã bị xóa, hãy chọn **Factory data reset** 1 lần trên `boot` gốc.
