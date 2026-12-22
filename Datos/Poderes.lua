-- Poderes con tiempo de reutilización que muestra el panel de combate (Modules\Combate.lua).
-- Basta un número de hechizo cualquiera de cada poder: el juego da el nombre y solo se
-- muestran los que tu personaje conoce (según clase, talentos y raza).
local addon = select(2, ...)

addon.PODERES = {
    DEATHKNIGHT = { 49206, 49028, 49016, 51271, 47568, 46584, 42650, 49184, 43265, 57330, 47528 },
    DRUID = { 48505, 33831, 50334, 5217, 33878, 18562, 48438, 17116, 29166, 50516, 22812 },
    HUNTER = { 3045, 19574, 23989, 53209, 53301, 3674, 19434, 53351, 34026, 34490 },
    MAGE = { 12042, 12472, 11129, 12043, 55342, 31687, 44572, 44425, 2136, 31661, 12051 },
    PALADIN = { 31884, 35395, 53385, 20271, 53408, 879, 24275, 26573, 20473, 53595, 53600, 20925, 20216, 31842, 54428 },
    PRIEST = { 8092, 32379, 34433, 47585, 10060, 14751, 47540, 33076, 34861, 33206, 47788, 64843, 64901 },
    ROGUE = { 13750, 13877, 51690, 51713, 14177, 36554, 14185, 57934, 1766 },
    SHAMAN = { 16166, 51533, 30823, 2894, 17364, 60103, 51505, 8050, 421, 61295, 16188, 51490, 16190, 2825, 32182, 57994 },
    WARLOCK = { 47241, 47193, 48181, 50796, 17962, 17877, 47897, 1122, 29858 },
    WARRIOR = { 1719, 12292, 46924, 12328, 12294, 23881, 1680, 7384, 23922, 6572, 46968, 2687, 64382 },
}

-- Raciales ofensivas (Rabiar, Furia sangrienta y Torrente Arcano en sus variantes)
addon.PODERES_RAZA = { 26297, 20572, 33697, 33702, 28730, 25046, 50613 }
