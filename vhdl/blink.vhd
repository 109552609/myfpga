-- LED blinker in VHDL: same design as src/blink.v, side by side for comparison.
-- VHDL 版 LED 闪烁器，与 src/blink.v 功能完全相同，方便对照两种语言的写法。
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity blink is
    generic (
        CLK_HZ   : integer := 12_000_000;   -- Board clock in Hz. 板载时钟频率（Hz）。
        BLINK_HZ : integer := 1             -- Blink rate in Hz. 闪烁频率（Hz）。
    );
    port (
        clk   : in  std_logic;              -- Clock. 时钟。
        rst_n : in  std_logic;              -- Reset, active low. 复位，低电平有效。
        led   : out std_logic               -- LED output. LED 输出。
    );
end entity blink;

architecture rtl of blink is
    -- Toggle every HALF clocks, so one full on/off period is 2*HALF clocks.
    -- 每 HALF 个时钟翻转一次，因此完整的亮灭周期是 2*HALF 个时钟。
    constant HALF  : integer := CLK_HZ / (2 * BLINK_HZ);
    signal   count : integer range 0 to HALF - 1 := 0;
    signal   state : std_logic := '0';
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if rst_n = '0' then
                count <= 0;
                state <= '0';
            elsif count = HALF - 1 then
                count <= 0;
                state <= not state;
            else
                count <= count + 1;
            end if;
        end if;
    end process;

    led <= state;
end architecture rtl;
