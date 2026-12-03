library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity VGA is
port(

MAX10_clk : in std_logic; --50 MHz clock
rx_data : in std_logic_vector(7 downto 0); --UART data value in 
rx_done : in std_logic; --UART finnished

VGA_HS : out std_logic; 
VGA_VS : out std_logic; 
score1 : out std_logic_vector(3 downto 0);
score2 : out std_logic_vector(3 downto 0);

VGA_R : out std_logic_vector(3 downto 0);
VGA_G : out std_logic_vector(3 downto 0);
VGA_B : out std_logic_vector(3 downto 0)

);
end VGA;

architecture RLX of VGA is

--Screen dimentions

constant H_active : integer := 640;
constant H_FP     : integer := 16;
constant H_sync   : integer := 96;
constant H_BP     : integer := 48;
constant H_Total  : integer := 800;

constant V_active : integer := 480;
constant V_FP     : integer := 10;
constant V_sync   : integer := 2;   
constant V_BP     : integer := 33;
constant V_Total  : integer := 525;

--Object dimentions

constant ball_size : integer := 10;
constant paddle_step : integer := 4;
constant h_paddle : integer := 80; --420/80 = 6 
constant w_paddle : integer := 12;
constant px1_paddle : integer := 2;
constant px2_paddle : integer := H_active-w_paddle-2;
constant hold_frames : integer := 15;

signal py1_paddle : integer range 0 to V_active - h_paddle := 200;
signal py2_paddle : integer range 0 to V_active - h_paddle := 200;
signal px_ball : integer range -20 to H_active +20 := 315;
signal py_ball : integer range -20 to V_active +20 := 235;

signal w_score1 : integer range 0 to 7 := 0;
signal w_score2 : integer range 0 to 7 := 0;

--VGA signals

signal i_clk: std_logic := '0'; --25MHz clock
signal h_count : integer range 0 to H_Total-1 := 0;
signal v_count : integer range 0 to V_Total-1 := 0;
signal ActiveReg : std_logic := '0';
signal pixel_rate : std_logic := '0';
signal winner1 : std_logic := '0';
signal winner2 : std_logic := '0';
signal timer1 : integer range 0 to 600 := 0;
signal timer2 : integer range 0 to 300 := 0;
signal p1_dir   : integer range -1 to 1 := 0; -- -1 = down, 0 = stop, 1 = up
signal p2_dir   : integer range -1 to 1 := 0;
signal p1_timer : integer range 0 to hold_frames := 0;
signal p2_timer : integer range 0 to hold_frames := 0;
signal ball_speed : integer range 3 to 7 := 3;
signal dir_x  : integer range -1 to 1 := 1; -- 1 = derecha, -1 = izquierda
signal dir_y  : integer range -1 to 1 := 1; -- 1 = abajo, -1 = arriba

type game_state is (SERVE, PLAYING, GAME_OVER);
signal current_state : game_state := SERVE; 

begin

-- 25MHz clock: Divisor de frequencia (contador)

process(MAX10_clk)
begin
	if rising_edge(MAX10_clk) then
		i_clk <= not i_clk;
	end if;
end process;

--Write the screen

process(i_clk)
begin
	if rising_edge (i_clk) then
		if(h_count < H_Total-1) then
			h_count <= h_count + 1;
		else
			h_count <= 0;
			if(v_count < V_Total-1) then
				v_count <= v_count + 1;
			else
				v_count <= 0;
			end if;
		end if;
	end if;
end process;

--VGA signals

VGA_HS <= '0' when (h_count >= (H_active + H_FP) and h_count < (H_active + H_FP + H_sync)) else '1'; --Los porches apagan todo para poder leer bien la señal de VGA_HS la cual cuando baja a 0 le dice al monitor que debe pasar a la siguiente linea esto pasa durante un periodo sync
VGA_VS <= '0' when (v_count >= (V_active + V_FP) and v_count < (V_active + V_FP + V_sync)) else '1';
ActiveReg <= '1' when (h_count < H_active and v_count < V_active) else '0';
pixel_rate <= '1' when (h_count = 0 and v_count = V_active and i_clk = '1') else '0'; -- 1 at 60FPS

--State machine


process(MAX10_clk)

begin

	if rising_edge(MAX10_clk) then
	
		case current_state is
		
			when SERVE =>
			
			p1_timer <= 0;
			p2_timer <= 0;
			timer1 <= 0;
			timer2 <= 0;
			winner1 <= '0';
			winner2 <= '0';
			p1_dir <= 0;
			p2_dir <= 0;
			px_ball <= 320;
			py_ball <= 230;
			py1_paddle <= 200;
			py2_paddle <= 200;
			ball_speed <= 3;
			
				if rx_done = '1' then
				
					if rx_data = x"20" then
						current_state <= PLAYING;
					else 
						current_state <= SERVE;
					end if;
			
				else 
					current_state <= SERVE;
				
				end if;
				
			when PLAYING => 
			
				if rx_done = '1' then
			
					case rx_data is
			
						when x"53"|x"73" => --S
						
							p1_dir <= -1;
							p1_timer <= hold_frames;
				
						when x"57"|x"77" => --W
					
							p1_dir <= 1;
							p1_timer <= hold_frames;
					
						when x"49" | x"69" => --I
					
							p2_dir <= 1;
							p2_timer <= hold_frames;
				
						when x"4B" | x"6B"=> --K
				
							p2_dir <= -1;
							p2_timer <= hold_frames;
				
						when others =>	null;
					
					end case;
			
				end if;
				
			if pixel_rate = '1' then
			
				if p1_timer > 0  then
				
				p1_timer <= p1_timer - 1;
					
					case p1_dir is
						
						when -1 =>
							
							if py1_paddle < V_active - h_paddle - paddle_step then
								py1_paddle <= py1_paddle + paddle_step;
							else
								py1_paddle <= V_active - h_paddle;
							end if;
								
						when 1 =>
						
							if py1_paddle > paddle_step then
								py1_paddle <= py1_paddle - paddle_step;
							else
								py1_paddle <= 0;
							end if;
						
						when 0 => 
						
							py1_paddle <= py1_paddle;
							
						when others => null;
					
					end case;
					
				else
				
				p1_dir <= 0;
					
				end if;
				
				if p2_timer > 0  then
					
					p2_timer <= p2_timer - 1;
					
					case p2_dir is
						
						when -1 =>
							
							if py2_paddle < V_active - h_paddle - paddle_step then
								py2_paddle <= py2_paddle + paddle_step;
							else
								py2_paddle <= V_active - h_paddle;
							end if;
								
						when 1 =>
						
							if py2_paddle > paddle_step then
								py2_paddle <= py2_paddle - paddle_step;
							else
								py2_paddle <= 0;
							end if;
						
						when 0 => 
						
							py2_paddle <= py2_paddle;
							
						when others => null;
					
					end case;
				
				else 
				
				p2_dir <= 0;
			
				end if;
				
			end if;
			
			if pixel_rate = '1' then
			
				if timer2 < 300 then
				
					timer2 <= timer2 + 1;
				
				else
				
					timer2 <= 0;
				
					if ball_speed < 7 then
						ball_speed <= ball_speed + 1;
					else 
						ball_speed <= 7;
					end if;
				
				end if;
			
			px_ball <= px_ball + (dir_x * ball_speed);
			py_ball <= py_ball + (dir_y * (ball_speed-1));
			
				if py_ball <= 0 then
					dir_y <= 1;
				elsif py_ball >= V_active - ball_size then
					dir_y <= -1;
				end if;

				if (px_ball <= px1_paddle + w_paddle) and (px_ball + ball_size >= px1_paddle) and
				(py_ball + ball_size >= py1_paddle) and (py_ball <= py1_paddle + h_paddle) then
					dir_x <= 1;
				elsif (px_ball + ball_size >= px2_paddle) and (px_ball <= px2_paddle + w_paddle) and
				(py_ball + ball_size >= py2_paddle) and (py_ball <= py2_paddle + h_paddle) then
					dir_x <= -1;
				end if;

			end if;	
			
			if px_ball < 0 then
				if w_score2 < 6 then
					w_score2 <= w_score2 + 1;
					current_state <= SERVE;
				else 
					winner2 <= '1';
					w_score1 <= 0;
					w_score2 <= 0;
					current_state <= GAME_OVER;
				end if;
				
			elsif px_ball > H_active then
				
				if w_score1 < 6 then 
					w_score1 <= w_score1 +1;
					current_state <= SERVE;
					
				else 
				
					winner1 <= '1';
					w_score1 <= 0;
					w_score2 <= 0;
					current_state <= GAME_OVER;
					
				end if;
			else 
			
				current_state <= PLAYING;
				
			end if;
			
			when GAME_OVER =>
			
				if pixel_rate='1' then
				
					if timer1 < 600 then
						timer1 <= timer1 + 1;
					else
					
					current_state <= SERVE;
					
					end if;
					
				end if;
				
			when others =>
				
				current_state <= SERVE;
				
		end case;
		
	score1 <= std_logic_vector(to_unsigned(w_score1, 4));
	score2 <= std_logic_vector(to_unsigned(w_score2, 4));
	
	end if;
end process;


process(i_clk)

variable draw_paddle1 : boolean; --True or false
variable draw_paddle2 : boolean;
variable draw_ball : boolean;

begin

    if rising_edge(i_clk) then
	 
        if ActiveReg = '0' then
            VGA_R <= "0000";
            VGA_G <= "0000";
            VGA_B <= "0000";
				
			else
			
			draw_paddle1 := (H_count >= px1_paddle) and (H_count <= px1_paddle + w_paddle) and (V_count >= py1_paddle) and (V_count <= py1_paddle + h_paddle);
			 
			draw_paddle2 := (H_count >= px2_paddle) and (H_count <= px2_paddle + w_paddle) and (V_count >= py2_paddle) and (V_count <= py2_paddle + h_paddle);
			
			draw_ball := (H_count >= px_ball) and (H_count <= px_ball + ball_size) and (V_count >= py_ball) and (V_count <= py_ball + ball_size);
			
			if current_state = SERVE or current_state = PLAYING then
			
				if(draw_paddle1 or draw_paddle2) then
				
					VGA_R <= "0000";
					VGA_G <= "0000";
					VGA_B <= "0000";
				
				elsif (draw_ball) then
					case ball_speed is
						when 3 => VGA_R <= "1111"; VGA_G <= "1111"; VGA_B <= "1111"; -- Blanco
						when 4 => VGA_R <= "1111"; VGA_G <= "1111"; VGA_B <= "0000"; -- Amarillo
						when 5 => VGA_R <= "1111"; VGA_G <= "1000"; VGA_B <= "0000"; -- Naranja
						when 6 => VGA_R <= "1111"; VGA_G <= "0100"; VGA_B <= "0000"; -- Naranja rojizo
						when 7 => VGA_R <= "1111"; VGA_G <= "0000"; VGA_B <= "0000"; -- Rojo máximo
						when others => VGA_R <= "1111"; VGA_G <= "1111"; VGA_B <= "1111";
					end case;
				
				else --backround court
			
					if h_count < 160 then
                    VGA_R <= "0010"; VGA_G <= "1011"; VGA_B <= "0001"; 
                elsif h_count < 320 then
                    VGA_R <= "0001"; VGA_G <= "1000"; VGA_B <= "0001"; 
                elsif h_count < 480 then
                     VGA_R <= "0010"; VGA_G <= "1011"; VGA_B <= "0001"; 
                else
                    VGA_R <= "0001"; VGA_G <= "1000"; VGA_B <= "0001"; 
                end if;
				
				end if;
				
				elsif current_state = GAME_OVER then 

				if winner1 = '1' then
					-- Un "1" gigante en blanco sobre fondo azul
					if (h_count >= 305 and h_count <= 335 and v_count >= 140 and v_count <= 340) then
						VGA_R <= "1111"; VGA_G <= "1111"; VGA_B <= "1111"; -- Blanco
					else
						VGA_R <= "0000"; VGA_G <= "0010"; VGA_B <= "1000"; -- Azul
					end if;

				elsif winner2 = '1' then
					-- Un "2" gigante en blanco sobre fondo rojo
					if (h_count >= 260 and h_count <= 380 and v_count >= 140 and v_count <= 170) or
						(h_count >= 350 and h_count <= 380 and v_count >= 140 and v_count <= 255) or
						(h_count >= 260 and h_count <= 380 and v_count >= 225 and v_count <= 255) or
						(h_count >= 260 and h_count <= 290 and v_count >= 225 and v_count <= 340) or
						(h_count >= 260 and h_count <= 380 and v_count >= 310 and v_count <= 340) then
						VGA_R <= "1111"; VGA_G <= "1111"; VGA_B <= "1111"; -- Blanco
					else
						VGA_R <= "1000"; VGA_G <= "0000"; VGA_B <= "0010"; -- Rojo
					end if;

				else 
					VGA_R <= "0000"; VGA_G <= "0000"; VGA_B <= "0000";
				end if;
		  
			end if;
		
		end if;
	
	end if;
	
end process;
end RLX;