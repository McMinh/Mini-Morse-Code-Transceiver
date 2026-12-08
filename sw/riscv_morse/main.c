#include <neorv32.h>
#include <string.h>
#include <ctype.h>

#define BAUD_RATE 19200        /* trung voi bootloader */
#define UNIT_MS   200          /* 1 don vi Morse (T); chinh 100..300 cho hop tay bam */

/* ---- 5 ham boc phan cung ---- */
static inline void uart_putc(char c)   { neorv32_uart_putc(NEORV32_UART0, c); }
/* neorv32_uart_available() chi bao UART co duoc tong hop, KHONG bao co ky tu: dung bit RX_EMPTY */
static inline int  uart_rx_ready(void) { return (NEORV32_UART0->CTRL & (1u << UART_CTRL_RX_EMPTY)) == 0; }
static inline char uart_rx_get(void)   { return neorv32_uart_getc(NEORV32_UART0); }
static inline void led_set(int on)     { neorv32_gpio_port_set(on ? 1u : 0u); }
static inline int  btn_get(void)       { return (int)(neorv32_gpio_port_get() & 1u); }

/* ---- thoi gian (ms): dung bo dem chu ky CPU (Zicntr), khong dung CLINT ---- */
static uint32_t ticks_per_ms = 125000;
static void time_init(void) {
  neorv32_cpu_csr_write(CSR_MCOUNTINHIBIT, 0);        /* cho phep bo dem chay */
  ticks_per_ms = (uint32_t)(neorv32_sysinfo_clockspeed() / 1000u);
  if (ticks_per_ms == 0) ticks_per_ms = 1;
}
static uint32_t millis(void) {
  return (uint32_t)(neorv32_cpu_get_cycle() / ticks_per_ms);
}

/* ---- bang ma Morse ---- */
static const char *LET[26] = {
  ".-","-...","-.-.","-..",".","..-.","--.","....","..",".---","-.-",".-..","--",
  "-.","---",".--.","--.-",".-.","...","-","..-","...-",".--","-..-","-.--","--.."};
static const char *DIG[10] = {
  "-----",".----","..---","...--","....-",".....","-....","--...","---..","----."};

static const char *lookup(char c) {
  c = (char)toupper((unsigned char)c);
  if (c >= 'A' && c <= 'Z') return LET[c - 'A'];
  if (c >= '0' && c <= '9') return DIG[c - '0'];
  return NULL;
}
static char decode(const char *s) {
  for (int i = 0; i < 26; i++) if (!strcmp(s, LET[i])) return (char)('A' + i);
  for (int i = 0; i < 10; i++) if (!strcmp(s, DIG[i])) return (char)('0' + i);
  return '?';
}

/* ---- PHAT: hang doi ky tu + may trang thai khong chan ---- */
static char    q[128];
static uint8_t qh, qt;
enum { IDLE, ON, GAP };
static int         st = IDLE;
static const char *p;
static uint32_t    t0, dur;

static void element_on(uint32_t now) {
  led_set(1); st = ON; t0 = now; dur = ((*p == '.') ? 1u : 3u) * UNIT_MS;
}
static void gap(uint32_t now, uint32_t units) {
  led_set(0); st = GAP; t0 = now; dur = units * UNIT_MS;
}
static void player(uint32_t now) {
  switch (st) {
  case IDLE:
    if (qh != qt) {
      char c = q[qt & 127]; qt++;
      if (c == ' ') { p = NULL; gap(now, 4); }      /* 3T cua chu truoc + 4T = 7T giua cac tu */
      else if ((p = lookup(c)) != NULL) element_on(now);
    }
    break;
  case ON:
    if (now - t0 >= dur) { p++; gap(now, (*p) ? 1u : 3u); }  /* 1T giua net, 3T giua chu */
    break;
  case GAP:
    if (now - t0 >= dur) {
      if (p && *p) element_on(now); else { p = NULL; st = IDLE; }
    }
    break;
  }
}

int main(void) {
  neorv32_rte_setup();
  neorv32_uart_setup(NEORV32_UART0, BAUD_RATE, UART_RX_IRQ_NONE, UART_TX_IRQ_NONE);
  neorv32_uart0_puts("Morse transceiver ready\r\n");
  time_init();
  led_set(0);

  char buf[8]; int n = 0;
  int last = 0; uint32_t t_edge = millis(); int word_pending = 0;

  for (;;) {
    uint32_t now = millis();

    /* UART -> hang doi -> LED */
    if (uart_rx_ready()) {
      char c = uart_rx_get();
      uart_putc(c);                                   /* echo */
      if ((uint8_t)(qh - qt) < 128) { q[qh & 127] = c; qh++; }
    }
    player(now);

    /* Nut -> chu */
    int b = btn_get();
    if (b != last && (now - t_edge) > 20) {           /* chong rung 20 ms */
      uint32_t d = now - t_edge;
      if (last == 1 && n < 7) {                       /* vua nha nut: phan loai cham/vach */
        buf[n++] = (d < 2u * UNIT_MS) ? '.' : '-';
        buf[n] = 0;
      }
      last = b; t_edge = now; word_pending = 1;
    }
    if (!last && n > 0 && (now - t_edge) > 3u * UNIT_MS) {          /* het chu */
      uart_putc(decode(buf)); n = 0;
    }
    if (!last && n == 0 && word_pending && (now - t_edge) > 7u * UNIT_MS) { /* het tu */
      uart_putc(' '); word_pending = 0;
    }
  }
}