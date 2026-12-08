# Mini-Morse-Code Transceiver trên Arty Z7-20

Bộ thu phát mã Morse mini (Đề tài 16, đồ án môn học Thiết kế Luận lý – CO3091), chỉ dùng kit **Arty Z7-20**, không cần module UART ngoài.

- **Phát:** gõ văn bản trên máy tính → UART → mã Morse nháy trên LED `LD0`.
- **Thu:** bấm nút `BTN0` theo nhịp Morse → giải mã → ký tự hiện trên máy tính qua UART.

## Kiến trúc

Cổng USB-UART của Arty Z7-20 nối với **PS UART0 (MIO 14–15)**, không nối với PL. Vì vậy lõi ARM của PS làm cầu nối byte giữa hai UART:

```
PC <-USB-> PS UART0 (MIO14-15) <-[ARM bridge]-> PS UART1 (EMIO) <-> NEORV32 UART0 (PL)
                                                                      |-- BTN0 (vào)
                                                                      '-- LD0  (ra)
```

- Toàn bộ UART: **19200 baud, 8N1** (mặc định của bootloader NEORV32).
- Cầu nối ARM chạy từ bộ nhớ **OCM tại 0x0** (DDR chưa dùng được trên cấu hình PS7 này).
- Logic Morse nằm hoàn toàn trong firmware của lõi RISC-V NEORV32.

## Quy ước thời gian Morse

| Thành phần | Độ dài |
|---|---|
| Chấm | 1T |
| Gạch | 3T |
| Nghỉ giữa ký hiệu | 1T |
| Nghỉ giữa chữ cái | 3T |
| Nghỉ giữa từ | 7T |

`T = 200 ms` (`UNIT_MS`), chống rung nút bấm 20 ms.

## Cấu trúc thư mục

```
Morse_ArtyZ7/
├── bd/                 Tcl tái tạo block design (design_1.tcl)
├── rtl/                morse_top.vhd, design_1_wrapper.v
├── sw/
│   ├── arm_bridge/     Cầu nối ARM (Vitis, main.c)
│   └── riscv_morse/    Firmware Morse cho NEORV32 (main.c)
├── artifacts/          Tệp chạy sẵn: morse_top.bit, morse_top.xsa, ps7_init.tcl,
│                       uart_bridge.elf/.bin, neorv32_exe.bin, run_bridge.tcl
├── build.bat           Dựng bitstream từ bd/ và rtl/
└── run_bridge.bat      Nạp bitstream + cầu nối ARM vào board
```

Mọi script dùng đường dẫn tương đối, nên có thể sao chép cả thư mục sang máy khác mà không cần sửa đường dẫn.

## Yêu cầu

- Vivado và Vitis **2023.2** (xsct có trong PATH, hoặc `run_bridge.bat` tự tìm `settings64.bat`).
- Kit Arty Z7-20, jumper **JP4 ở vị trí JTAG**, cáp micro-USB.
- Tera Term (hoặc terminal tương tự): 19200, 8 bit, không parity, 1 stop bit.
- Chỉ khi muốn build lại firmware RISC-V: toolchain RISC-V GCC và NEORV32 v1.13.8.7.

## Chạy nhanh (dùng tệp có sẵn trong `artifacts/`)

1. Cắm board, chạy `run_bridge.bat`. Khi in `BRIDGE RUNNING` và đèn DONE sáng là cầu nối đã chạy; `LD0` nháy là bootloader NEORV32 đang chạy.
2. Mở Tera Term trên cổng COM của board, 19200 8N1.
3. Nhấn `BTN1` để reset, bấm một phím trong lúc bootloader đếm ngược.
4. Gõ `u`, chọn *Send file* (chế độ **Binary**), gửi `artifacts/neorv32_exe.bin`.
5. Gõ `e` để chạy chương trình. Terminal hiện `Morse transceiver ready`.

Dòng `Loading from SPI flash ... ERROR_DEVICE` của bootloader là bình thường (không dùng flash).

## Sử dụng

- **Phát Morse:** gõ chữ trong Tera Term; ký tự được echo lại và `LD0` nháy theo mã Morse.
- **Thu Morse:** bấm `BTN0` (nhấn ngắn = chấm, nhấn dài = gạch). Nghỉ hơn 3T chốt một chữ, hơn 7T thêm dấu cách; ký tự giải mã hiện trên terminal.
- Khi rảnh, `LD0` tắt.

## Build lại từ mã nguồn

1. **Bitstream:** chạy `build.bat` (tạo lại block design từ `bd/design_1.tcl`, xuất `morse_top.bit` và `morse_top.xsa` vào `artifacts/`).
2. **Cầu nối ARM:** build `sw/arm_bridge/main.c` trong Vitis; trong `lscript.ld` đổi mọi vùng nhớ từ `ps7_ddr_0` sang `ps7_ram_0` (OCM). Tạo `.bin` bằng `arm-none-eabi-objcopy -O binary uart_bridge.elf uart_bridge.bin`.
3. **Firmware RISC-V:**
   ```bash
   cd sw/riscv_morse
   make clean_all exe
   cp neorv32_exe.bin ../../artifacts/
   ```

Thứ tự trong `run_bridge.tcl` rất quan trọng: `rst -system` → `ps7_init` → nạp bitstream → `ps7_post_config` → dừng ARM → `mwr -bin` vào OCM → `rwr pc 0` → `con`. Nạp bitstream trước `ps7_init` thì đèn DONE không sáng.

## Xử lý sự cố

| Hiện tượng | Cách xử lý |
|---|---|
| `dow`/`mwr` vào DDR báo lỗi cache | Chạy cầu nối từ OCM (đã làm sẵn trong `run_bridge.tcl`) |
| Đèn DONE không sáng | Kiểm tra thứ tự `ps7_init` → bitstream |
| Terminal trống dù `LD0` nháy | PC phải dùng UART0 (MIO 14–15); UART1 đi qua EMIO sang PL |
| Chương trình treo sau biểu ngữ | Dùng bộ đếm chu kỳ (Zicntr), không dùng CLINT để hiệu chuẩn |
| Không echo, LED sáng cố định | Kiểm tra cờ `RX_EMPTY` thay vì `neorv32_uart_available()` |

## Tác giả

- Sinh viên: Lương Vĩnh Minh – 2212050
- GVHD: Phạm Kiều Nhật Anh
- Học kỳ 261, Trường Đại học Bách Khoa, ĐHQG-HCM