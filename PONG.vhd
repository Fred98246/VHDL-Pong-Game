library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity PONG is
port(

MAX10: in std_logic;
VGA_HS : out std_logic; 
VGA_VS : out std_logic; 
UART_RX_PIN: in std_logic;
UART_TX_PIN: out std_logic;
HEX0 : out std_logic_vector(6 downto 0);
HEX2 : out std_logic_vector(6 downto 0);
VGA_R : out std_logic_vector(3 downto 0);
VGA_G : out std_logic_vector(3 downto 0);
VGA_B : out std_logic_vector(3 downto 0)

);
end PONG;

architecture RTX of PONG is

signal w_RX_DV: std_logic;
signal w_RX_Byte: std_logic_vector (7 downto 0);
signal score_P1 : std_logic_vector (3 downto 0);
signal score_P2 : std_logic_vector (3 downto 0);

begin

UART_RX_Inst : entity work.UART_R
	port map(
	i_clk => MAX10,
	i_RX_serial => UART_RX_PIN,
	o_RX_DV => w_RX_DV,
	o_RX_Byte => w_RX_Byte
	);
	
UART_TX_Inst :entity work.UART_T
	port map(
	i_clk => MAX10,
	i_TX_start  => w_RX_DV,
   i_TX_byte   => w_RX_Byte,
	o_TX_serial => UART_TX_PIN,
	o_TX_done   => open,
	o_TX_active => open
	);
	
VGA1 : entity work.VGA
	port map(
	
		MAX10_clk => MAX10,
		rx_data => w_RX_Byte,
		rx_done => w_RX_DV,
		score1 => score_P1,
		score2 => score_P2,

		VGA_HS => VGA_HS,
		VGA_VS => VGA_VS,

		VGA_R => VGA_R,
		VGA_G => VGA_G,
		VGA_B => VGA_B
	);
	
HEX_DISPLAY0: entity work.HEX_TO_7SEG
	port map(
	
	i_Hex => score_P2,
	o_Seg => HEX0
	
	);
	
HEX_DISPLAY2: entity work.HEX_TO_7SEG
	port map(
	
	i_Hex => score_P1,
	o_Seg => HEX2
	
	);

end RTX;