-- (Ryuk) Se carga el reloj de Blizzard antes que nada. Si se cargaba a mitad de
-- DragonflightUI, el addon arrancaba antes de leer sus ajustes guardados y nunca
-- guardaba nada (ni las opciones ni el modo edicion).
if not IsAddOnLoaded('Blizzard_TimeManager') then LoadAddOn('Blizzard_TimeManager') end
