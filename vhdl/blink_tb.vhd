-- Self-checking testbench for blink.vhd.
-- 自检测试平台：跑 40 个时钟，数 LED 翻转次数，和期望值比对。
library ieee;
use ieee.std_logic_1164.all;
use std.env.all;

entity blink_tb is
end entity blink_tb;

architecture sim of blink_tb is
    constant TCLK   : time    := 10 ns;   -- One clock period. 一个时钟周期。
    constant CLOCKS : integer := 40;      -- Measured window. 测量窗口（时钟数）。

    signal clk     : std_logic := '0';
    signal rst_n   : std_logic := '0';
    signal led     : std_logic;
    signal toggles : integer := 0;
begin
    -- HALF = 4 / (2*1) = 2, so the LED flips every 2 clocks -> 20 toggles in 40.
    -- HALF = 4 / (2*1) = 2，即每 2 个时钟翻转一次，40 个时钟里应翻转 20 次。
    dut : entity work.blink
        generic map (CLK_HZ => 4, BLINK_HZ => 1)
        port map (clk => clk, rst_n => rst_n, led => led);

    clk <= not clk after TCLK / 2;

    stimulus : process
    begin
        wait for 3 * TCLK;          -- Hold reset for 3 clocks. 复位保持 3 个时钟。
        rst_n <= '1';
        wait for CLOCKS * TCLK;     -- Measure. 开始测量。
        assert toggles = CLOCKS / 2
            report "FAIL: " & integer'image(toggles) & " toggles, expected "
                   & integer'image(CLOCKS / 2)
            severity failure;
        report "PASS: " & integer'image(toggles) & " toggles in "
               & integer'image(CLOCKS) & " clocks";
        stop;
    end process;

    counter : process (led)
    begin
        if now > 0 ns then          -- Skip the initial 'U' -> '0' at time 0.
            toggles <= toggles + 1;
        end if;
    end process;
end architecture sim;
