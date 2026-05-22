library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

Entity pong is
	Port (
		--Reloj
		clk	: in std_logic;
		--Botones
		bds	: in std_logic;
		bdb	: in std_logic;
		bis	: in std_logic;
		bib	: in std_logic;
		--Switch de inicio
		start	: in std_logic;
		--VGA
		hs		: out std_logic;
		vs		: out std_logic;
		red	: out std_logic_vector(3 downto 0);
		green	: out std_logic_vector(3 downto 0);
		blue	: out std_logic_vector(3 downto 0);
		--Display
		disp1	: out std_logic_vector(7 downto 0);
		disp2	: out std_logic_vector(7 downto 0);
		disp3	: out std_logic_vector(7 downto 0);
		disp4	: out std_logic_vector(7 downto 0);
		disp5	: out std_logic_vector(7 downto 0);
		disp6	: out std_logic_vector(7 downto 0)
	);
End pong;

Architecture Behavioral of pong is
--Componentes
	component div is --Genera pulsos de reloj de 25Mhz
	port(
		clk50MHz: in std_logic;
		clk25MHz: out std_logic
	);
	end component;

	component rel is --Genera pulsos de reloj a razón de 50M / (2 * lim)Hz
		Generic	( lim : integer := 25000000);
		Port (
			clk		: in std_logic;
			clk_esc	: out std_logic
		);
	end component;
	
	component cod7seg is --Codificador de Decimal a 7 Segmentos
		Port (
			num	: in integer range 0 to 9;
			cod	: out std_logic_vector (7 downto 0)
		);
	end component;
	
	component vga is --Sincronizador de VGA
		generic(
			constant h_pulse	: integer := 96;
			constant h_bp		: integer := 48;
			constant h_pixels	: integer := 640;
			constant h_fp		: integer := 16;
			constant v_pulse	: integer := 2;
			constant v_bp		: integer := 33;
			constant v_pixels	: integer := 480;
			constant v_fp		: integer := 10
		);

		port(
			reloj_pixel	: in std_logic;
			display_ena	: out std_logic;
			column		: out integer range 0 to 96 + 48 + 640 + 16 - 1;
			row			: out integer range 0 to 2 + 33 + 480 + 10 - 1;
			h_sync		: out std_logic;
			v_sync		: out std_logic
		);
	end component;

--Señales
	signal clk_vga	: std_logic := '0';
	signal de		: std_logic := '0';
	signal col		: integer range 0 to (96 + 48 + 640 + 16 - 1);
	signal row		: integer range 0 to (2 + 33 + 480 + 10 - 1);
	
	signal mid, miu, mdd, mdu		: integer range 0 to 9;
	
	--Limites de las barras (centrados verticalmente), cada barra mide 60 bits
	signal bils: integer range 0 to 420 := 210;
	signal bili: integer range 60 to 480 := 270;
	signal bdls: integer range 0 to 420 := 210;
	signal bdli: integer range 60 to 480 := 270;
	
	--Limites de la pelota (mide 10x10)
	--Pegada hasta arriba
	signal pls: integer range 0 to 470 := 0;
	signal plb: integer range 10 to 480 := 10;
	--Centrada horizontalmente
	signal pli: integer range 20 to 610 := 315;
	signal pld: integer range 30 to 620 := 325;

	signal tim_bot	: std_logic := '0';
	signal tim_bal	: std_logic := '0';
	signal tim_rel	: std_logic := '0';
	
	signal duclk, ddclk : integer range 0 to 9;

--Tipo para estados
	type state is (bd, bi, sd, si, ei, ed, pi, pd); --(BajaDerecha, BajaIzquierda, SubeDerecha, SubeIzquierda, EmpiezaIzquierdo, EmpiezaDerecho, PierdeIzquierdo, PierdeDerecho)
	signal ballst : state := ED;
	
begin
	
	R1: div port map(clk, clk_vga);
	R2: rel generic map(100000) port map(clk, tim_bot); -- Frecuancia de salida: 50M / (2 * 100k) = 250Hz
	R3: rel generic map(90000) port map(clk, tim_bal); -- Frecuancia de salida: 50M / (2 * 90k) = 277Hz (Aprox. 280)
	R4: rel generic map(25000000) port map(clk, tim_rel); -- Frecuancia de salida: 50M / (2 * 25M) = 1 Hz
	--Marcador Izquierdo
	C1: cod7seg port map(mid, disp6);--Decenas
	C2: cod7seg port map(miu, disp5);--Unidades
	--Marcador Derecho
	C3: cod7seg port map(mdd, disp2);--Decenas
	C4: cod7seg port map(mdu, disp1);--Unidades
	--Digitos del reloj segundero
	C5: cod7seg port map(ddclk, disp4);
	C6: cod7seg port map(duclk, disp3);
	--Sincronizador VGA
	V1: vga port map(clk_vga, de, col, row, hs, vs);
	
	process(tim_rel, ballst) --Control del reloj
	begin
		if rising_edge(tim_rel) then --Cada segundo se incrementa
			if start = '0' then --Condición de reinicio (El reloj se mantiene en 0)
				duclk <= 0;
				ddclk <= 0;
			else --Corre tiempo
				case ballst is
					when ed =>
						duclk <= 0;
						ddclk <= 0;
					when ei =>
						duclk <= 0;
						ddclk <= 0;
					when others =>
						if duclk < 9 then
							duclk <= duclk + 1;
						else
							duclk <= 0;
							if ddclk < 9 then
								ddclk <= ddclk + 1;
							else
								ddclk <= 0;
							end if;
						end if;
				end case;
			end if;
		end if;
	end process;

	--NOTA:	Mientras menor sea la posición vertical se encuentra más arriba en la pantalla
	--			Mientras menor sea la posición horizontal se encuentra más a la izquierda en la pantalla
	
	process(tim_bot, start, bds, bdb, bis, bib) --Control de las barras
	begin
		if rising_edge(tim_bot) then --Velocidad de desplazamiento de las barras (250 bits por segundo)
			if start = '0' then --Condición de reinicio (No se mueven las barras, se mantienen en su posición inicial)
				bdls <= 210;
				bdli <= 270;
				bdls <= 210;
				bdli <= 270;
			else
				--Desplazamiento de la barra derecha
				if bds = '0' and bdls > 0 then --Sube
					bdls <= bdls - 1;
					bdli <= bdli - 1;
				elsif bdb = '0' and bdli < 480 then --Baja
					bdls <= bdls + 1;
					bdli <= bdli + 1;
				else
					bdls <= bdls;
					bdli <= bdli;
				end if;
				
				--Desplazamiento de la barra izquierda
				if bis = '0' and bils > 0 then --Sube
					bils <= bils - 1;
					bili <= bili - 1;
				elsif bib = '0' and bili < 480 then --Baja
					bils <= bils + 1;
					bili <= bili + 1;
				else
					bils <= bils;
					bili <= bili;
				end if;
			end if;
		end if;
	end process;
	
	process (tim_bal, start, ballst) --Control de la pelota (Cambio de posición en función del estado)
	begin
		if rising_edge(tim_bal) then --Velocidad de aprox 280 bits por segundo
			if start = '0' then --Reinicio (no se mueve la pelota, se mantiene en su posición inicial)
				pls <= 0;
				plb <= 10;
				pli <= 315;
				pld <= 325;
			else
				case ballst is
					when bd => --Baja derecha
						pls <= pls + 1;
						plb <= plb + 1;
						pli <= pli + 1;
						pld <= pld + 1;
					when bi =>--Baja izquierda
						pls <= pls + 1;
						plb <= plb + 1;
						pli <= pli - 1;
						pld <= pld - 1;
					when sd =>--Sube Derecha
						pls <= pls - 1;
						plb <= plb - 1;
						pli <= pli + 1;
						pld <= pld + 1;
					when si =>--Sube Izquierda
						pls <= pls - 1;
						plb <= plb - 1;
						pli <= pli - 1;
						pld <= pld - 1;
					when others =>--Vuelve a la posición inicial (Arriba y al centro horizontal)
						pls <= 0;
						plb <= 10;
						pli <= 315;
						pld <= 325;
				end case;
			end if;
		end if;
	end process;
	
	process (tim_bal, start, ballst, pls, plb, pli, pld, bils, bili, bdls, bdli)--Maquina de estados de la pelota
	begin
		if rising_edge(tim_bal) then
			if start = '0' then --Reinicio (En condición de reinicio se mantiene el estado de Empieza Derecho)
				ballst <= ed;
			else
				case ballst is
					when ed =>
						if duclk = 0 and ddclk = 0 then
							ballst <= bd;
						else
							ballst <= ed;
						end if;
					when ei =>
						if duclk = 0 and ddclk = 0 then
							ballst <= bi;
						else
							ballst <= ei;
						end if;
					when pd =>
						ballst <= ei; --Cuando Piere el Derecho debe Empezar el Izquierdo
					when pi =>
						ballst <= ed; --Cuando Pierde el Izquierdo debe empezar el Derecho
					when sd => --Casos para cuando va Subiendo a la Derecha (Todas las trayectorias tienen la misma estructura)
						if pld >= 620 and pls <= 0 and bdls <= 10 then --Rebote en angulo (Con el limite superior y con la barra derecha)
							ballst <= bi; --Al rebotar baja hacia la izquierda (Se refleja la trayectoria)
						elsif pld >= 620 and plb >= bdls and pls <= bdli then --Rebote sólo con la barra derecha
							ballst <= si; --Sigue subiendo, pero hacia el otro lado (hacia la izquierda)
						elsif pld >= 620 then --Alcanza la posición de la barra derecha pero esta no se encuentra para generar un rebote
							ballst <= pd; --Pierde el jugador derecho
						elsif pls <= 0 then --Rebota con el limite superior de la pantalla
							ballst <= bd; --Empieza a bajar, pero se mantiene hacia la derecha
						else --No alcanza ningún limite, por tanto, no hay rebotes y mantiene su trayectoria
							ballst <= sd;
						end if;
					when bd =>
						if pld >= 620 and plb >= 480 and bdli >= 470 then
							ballst <= si;
						elsif pld >= 620 and plb >= bdls and pls <= bdli then
							ballst <= bi;
						elsif pld >= 620 then
							ballst <= pd;
						elsif plb >= 480 then
							ballst <= sd;
						else --Mantiene su trayectoria
							ballst <= bd;
						end if;
					when si =>
						if pli <= 20 and pls <= 0 and bils <= 10 then
							ballst <= bd;
						elsif pli <= 20 and plb >= bils and pls <= bili then
							ballst <= sd;
						elsif pli <= 20 then
							ballst <= pi;
						elsif pls <= 0 then
							ballst <= bi;
						else
							ballst <= si;
						end if;
					when bi =>
						if pli <= 20 and plb >= 480 and bili >= 470 then
							ballst <= sd;
						elsif pli <= 20 and plb >= bils and pls <= bili then
							ballst <= bd;
						elsif pli <= 20 then
							ballst <= pi;
						elsif plb >= 480 then
							ballst <= si;
						else
							ballst <= bi;
						end if;
				end case;
			end if;
		end if;
	end process;
	
	process (tim_bal, start, ballst) --Control de los marcadores
	begin
		if rising_edge(tim_bal) then
			if start = '0' then --Reinicio (Marcadores en 0)
				mid <= 0;
				miu <= 0;
				mdd <= 0;
				mdu <= 0;
			else
				case ballst is
					when pd => --Pierde derecho (Sumar un punto al izquierdo)
						if miu < 9 then
							miu <= miu + 1;
						else
							miu <= 0;
							if mid < 9 then
								mid <= mid + 1;
							else
								mid <= 0;
							end if;
						end if;
					when pi => --Pierde Izquierdo (Sumar un punto al derecho)
						if mdu < 9 then
							mdu <= mdu + 1;
						else
							mdu <= 0;
							if mdd < 9 then
								mdd <= mdd + 1;
							else
								mdd <= 0;
							end if;
						end if;
					when others => --No ha perdido nadie aún (mantener los marcadores)
						mid <= mid;
						miu <= miu;
						mdd <= mdd;
						mdu <= mdu;
				end case;
			end if;
		end if;
	end process;
	
	process (de, col, row, pls, plb, pli, pld, bils, bili, bdls, bdli, start)
	begin
		if de = '1' then
			if start = '0' then
				if row > 0 and row < 10 and col > 315 and col < 325 then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				elsif row > 210 and row < 270 and col > 10 and col < 20 then
					red <= (others => '0');
					green <= (others => '0');
					blue <= (others => '1');
				elsif row > 210 and row < 270 and col > 620 and col < 630 then
					red <= (others => '1');
					green <= (others => '0');
					blue <= (others => '0');
				elsif (col >= 319 and col <= 321) or (col >= 0 and col <= 2) or (col >= 638  and col <= 640) then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				elsif (row >= 59 and row <= 61) or (row >= 419 and row <= 421) or (row >= 0 and row <= 2) or (row >= 478 and row <= 480) then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				elsif (col >= 148 and col <= 492) and (row >= 239 and row <= 241) then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				elsif ((col >= 148 and col <= 150) or (col >= 490 and col <= 492)) and (row >= 59 and row <= 421) then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				else
					red <= (others => '0');
					green <= (others => '1');
					blue <= (others => '0');
				end if;
			else
				if row > pls and row < plb and col > pli and col < pld then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				elsif row > bils and row < bili and col > 10 and col < 20 then
					red <= (others => '0');
					green <= (others => '0');
					blue <= (others => '1');
				elsif row > bdls and row < bdli and col > 620 and col < 630 then
					red <= (others => '1');
					green <= (others => '0');
					blue <= (others => '0');
				elsif (col >= 319 and col <= 321) or (col >= 0 and col <= 2) or (col >= 638  and col <= 640) then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				elsif (row >= 59 and row <= 61) or (row >= 419 and row <= 421) or (row >= 0 and row <= 2) or (row >= 478 and row <= 480) then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				elsif (col >= 148 and col <= 492) and (row >= 239 and row <= 241) then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				elsif ((col >= 148 and col <= 150) or (col >= 490 and col <= 492)) and (row >= 59 and row <= 421) then
					red <= (others => '1');
					green <= (others => '1');
					blue <= (others => '1');
				else
					red <= (others => '0');
					green <= (others => '1');
					blue <= (others => '0');
				end if;
			end if;
		else
			red <= (others => '0');
			green <= (others => '0');
			blue <= (others => '0');
		end if;
	end process;
	
end Behavioral;