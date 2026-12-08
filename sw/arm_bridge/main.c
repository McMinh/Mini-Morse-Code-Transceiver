#include "xparameters.h"
#include "xuartps.h"

#define BAUD    19200                     /* phai trung voi bootloader NEORV32 va Tera Term */
#define PC_BASE XPAR_XUARTPS_0_BASEADDR   /* UART0 (MIO 14..15) -> USB -> PC */
#define RV_BASE XPAR_XUARTPS_1_BASEADDR   /* UART1 (EMIO) -> RISC-V */

static void uart_init(XUartPs *u, UINTPTR base) {
  XUartPs_Config *c = XUartPs_LookupConfig(base);
  if (c == NULL) for (;;) {}              /* khong tim thay UART: dung lai */
  XUartPs_CfgInitialize(u, c, c->BaseAddress);
  XUartPs_SetOperMode(u, XUARTPS_OPER_MODE_NORMAL);
  XUartPs_SetBaudRate(u, BAUD);
}

int main(void) {
  XUartPs pc, rv;
  uart_init(&pc, PC_BASE);
  uart_init(&rv, RV_BASE);
  for (;;) {
    if (XUartPs_IsReceiveData(PC_BASE))
      XUartPs_SendByte(RV_BASE, XUartPs_RecvByte(PC_BASE));
    if (XUartPs_IsReceiveData(RV_BASE))
      XUartPs_SendByte(PC_BASE, XUartPs_RecvByte(RV_BASE));
  }
}