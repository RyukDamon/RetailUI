-- (Ryuk) Se carga el reloj de Blizzard antes que nada. Si se cargaba a mitad de
-- RetailUI, el addon arrancaba antes de leer sus ajustes guardados y nunca
-- guardaba nada (ni las opciones ni el modo edicion).
if not IsAddOnLoaded('Blizzard_TimeManager') then LoadAddOn('Blizzard_TimeManager') end

-- Partes estilo Retail que se apagan desde el menú (minimapa y barras de acción).
-- El dato vive en el addon RetailUI_Partes, que carga antes que Retail UI: así se sabe
-- al cargar cada archivo, sin cambiar el orden de nada. Sin ese addon, todo va encendido.
function RetailUI_Apagada(parte)
    local t = _G.RetailUIPartesDB
    return type(t) == 'table' and t[parte] == false
end
