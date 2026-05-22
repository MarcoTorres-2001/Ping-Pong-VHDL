library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

Entity rel is
	Generic	( lim : integer := 25000000);
	Port (
		clk		: in std_logic;
		clk_esc	: out std_logic
	);
End rel;

Architecture Behavioral of rel is

	signal count : integer range 0 to (lim * 2) := 0;
	
begin

	process(clk, count)
	begin
		if rising_edge(clk) then
--Multiplica el limite por 2 y cuenta hasta dicho limite
--por lo que funciona como un multiplicador del periodo, y por ende, un divisor de frecuencia
--pero con opciones de frecuencias más variadas que 50MHz/2^n
			if count < (lim * 2) then
				count <= count + 1;
				if count < lim then --La mitad del tiempo en alto
					clk_esc <= '1';
				else --La otra mitad en bajo
					clk_esc <= '0';
				end if;
			else
				count <= 0;
			end if;
		end if;
	end process;
end Behavioral;