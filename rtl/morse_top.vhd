library ieee;
use ieee.std_logic_1164.all;
library neorv32;

entity morse_top is
  port (
    sysclk : in  std_logic;                     -- H16, 125 MHz
    btn    : in  std_logic_vector(1 downto 0);  -- BTN0 = phim Morse, BTN1 = reset
    led    : out std_logic_vector(0 downto 0);  -- LD0
    DDR_addr          : inout std_logic_vector(14 downto 0);
    DDR_ba            : inout std_logic_vector(2 downto 0);
    DDR_cas_n         : inout std_logic;
    DDR_ck_n          : inout std_logic;
    DDR_ck_p          : inout std_logic;
    DDR_cke           : inout std_logic;
    DDR_cs_n          : inout std_logic;
    DDR_dm            : inout std_logic_vector(3 downto 0);
    DDR_dq            : inout std_logic_vector(31 downto 0);
    DDR_dqs_n         : inout std_logic_vector(3 downto 0);
    DDR_dqs_p         : inout std_logic_vector(3 downto 0);
    DDR_odt           : inout std_logic;
    DDR_ras_n         : inout std_logic;
    DDR_reset_n       : inout std_logic;
    DDR_we_n          : inout std_logic;
    FIXED_IO_ddr_vrn  : inout std_logic;
    FIXED_IO_ddr_vrp  : inout std_logic;
    FIXED_IO_mio      : inout std_logic_vector(53 downto 0);
    FIXED_IO_ps_clk   : inout std_logic;
    FIXED_IO_ps_porb  : inout std_logic;
    FIXED_IO_ps_srstb : inout std_logic
  );
end entity;

architecture rtl of morse_top is

  component design_1_wrapper is
    port (
      DDR_addr          : inout std_logic_vector(14 downto 0);
      DDR_ba            : inout std_logic_vector(2 downto 0);
      DDR_cas_n         : inout std_logic;
      DDR_ck_n          : inout std_logic;
      DDR_ck_p          : inout std_logic;
      DDR_cke           : inout std_logic;
      DDR_cs_n          : inout std_logic;
      DDR_dm            : inout std_logic_vector(3 downto 0);
      DDR_dq            : inout std_logic_vector(31 downto 0);
      DDR_dqs_n         : inout std_logic_vector(3 downto 0);
      DDR_dqs_p         : inout std_logic_vector(3 downto 0);
      DDR_odt           : inout std_logic;
      DDR_ras_n         : inout std_logic;
      DDR_reset_n       : inout std_logic;
      DDR_we_n          : inout std_logic;
      FIXED_IO_ddr_vrn  : inout std_logic;
      FIXED_IO_ddr_vrp  : inout std_logic;
      FIXED_IO_mio      : inout std_logic_vector(53 downto 0);
      FIXED_IO_ps_clk   : inout std_logic;
      FIXED_IO_ps_porb  : inout std_logic;
      FIXED_IO_ps_srstb : inout std_logic;
      UART_1_0_rxd      : in    std_logic;
      UART_1_0_txd      : out   std_logic
    );
  end component;

  signal rstn, rv_tx, rv_rx : std_ulogic;
  signal ps_tx, ps_rx       : std_logic;
  signal gpio_o_s, gpio_i_s : std_ulogic_vector(31 downto 0);
  signal btn_sync           : std_ulogic_vector(1 downto 0) := "00";

begin

  -- reset: BTN1 nhan = reset (rstn tich cuc thap)
  rstn <= not std_ulogic(btn(1));

  -- dong bo nut Morse (BTN0) bang 2 flip-flop
  process(sysclk)
  begin
    if rising_edge(sysclk) then
      btn_sync <= btn_sync(0) & std_ulogic(btn(0));
    end if;
  end process;

  gpio_i_s <= (0 => btn_sync(1), others => '0');
  led(0)   <= std_logic(gpio_o_s(0));

  -- cheo TX/RX giua PS va RISC-V
  ps_rx <= std_logic(rv_tx);    -- TX RISC-V -> RX PS
  rv_rx <= std_ulogic(ps_tx);   -- TX PS     -> RX RISC-V

  ps : design_1_wrapper
    port map (
      DDR_addr => DDR_addr, DDR_ba => DDR_ba, DDR_cas_n => DDR_cas_n,
      DDR_ck_n => DDR_ck_n, DDR_ck_p => DDR_ck_p, DDR_cke => DDR_cke,
      DDR_cs_n => DDR_cs_n, DDR_dm => DDR_dm, DDR_dq => DDR_dq,
      DDR_dqs_n => DDR_dqs_n, DDR_dqs_p => DDR_dqs_p, DDR_odt => DDR_odt,
      DDR_ras_n => DDR_ras_n, DDR_reset_n => DDR_reset_n, DDR_we_n => DDR_we_n,
      FIXED_IO_ddr_vrn => FIXED_IO_ddr_vrn, FIXED_IO_ddr_vrp => FIXED_IO_ddr_vrp,
      FIXED_IO_mio => FIXED_IO_mio, FIXED_IO_ps_clk => FIXED_IO_ps_clk,
      FIXED_IO_ps_porb => FIXED_IO_ps_porb, FIXED_IO_ps_srstb => FIXED_IO_ps_srstb,
      UART_1_0_rxd => ps_rx,
      UART_1_0_txd => ps_tx
    );

  cpu : entity neorv32.neorv32_top
    generic map (
      CLOCK_FREQUENCY  => 125000000,
      BOOT_MODE_SELECT => 0,            -- bootloader
      RISCV_ISA_C      => true,
      RISCV_ISA_M      => true,
      RISCV_ISA_Zicntr => true,
      IMEM_EN          => true,
      IMEM_SIZE        => 16*1024,
      DMEM_EN          => true,
      DMEM_SIZE        => 8*1024,
      IO_GPIO_NUM      => 4,
      IO_CLINT_EN      => true,
      IO_UART0_EN      => true,
      IO_UART0_RX_FIFO => 16,
      IO_UART0_TX_FIFO => 16
    )
    port map (
      clk_i       => std_ulogic(sysclk),
      rstn_i      => rstn,
      rstn_ocd_o  => open,
      rstn_wdt_o  => open,
      gpio_dir_o  => open,
      gpio_o      => gpio_o_s,
      gpio_i      => gpio_i_s,
      uart0_txd_o => rv_tx,
      uart0_rxd_i => rv_rx,
      uart0_rtsn_o => open
    );

end architecture;