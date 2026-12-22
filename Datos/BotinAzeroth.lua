-- Botín y habilidades de los jefes que no los tenían, de la base de datos de AzerothCore (GPL v2).
-- Lo genera RetailUI_pruebas/generadores/azerothcore/sacar.py. Solo rellena huecos; se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local BOTIN = {
    [687] = {
        [7] = { { "Normal", { 10801,10802 } } },
    },
    [691] = {
        [2] = { { "Normal", { 1206,1210,5500 } } },
    },
    [704] = {
        [24] = { { "Normal", { 14486 } } },
    },
    [756] = {
        [2] = { { "Normal", { 5444,5443 } } },
    },
    [760] = {
        [5] = { { "Normal", { 10758,10767,10768 } } },
    },
    [762] = {
        [2] = { { "Normal", { 49121,49123,49124 } } },
    },
    [764] = {
        [4] = { { "Normal", { 51804,51805,51806,51807,51808 } } },
        [5] = { { "Normal", { 6341 } } },
        [10] = { { "Normal", { 6641,6642 } } },
    },
    [799] = {
        [14] = { { "Normal", { 29434,28581,28582,28583,28584,28589,28590,28591,28592,28593,28594,28585,28586,28587,28588,28572,28573,28578 } } },
    },
}
local HABILIDADES = { -- [npc] = hechizos
    [3678] = { 5232, 6270, 6271 },
    [3864] = { 7139 },
    [3872] = { 40505, 2457, 9080, 7165, 15496 },
    [4425] = { 12553 },
    [5708] = { 12280 },
    [6228] = { 9053, 184, 12544, 10870 },
    [7274] = { 7160, 15496, 7366 },
    [7604] = { 11972, 12170 },
    [7605] = { 7159, 12540, 29651 },
    [7606] = { 9613, 11990, 11962, 12741 },
    [7607] = { 8858, 6660 },
    [7608] = { 10577, 25058, 9734, 11974, 11640, 11642 },
    [9026] = { 12470, 13341 },
    [9217] = { 16170, 13323, 8365, 15230, 6742 },
    [9596] = { 6466 },
    [10080] = { 14516, 15615, 13730 },
    [10082] = { 12551, 15547, 6533 },
    [10376] = { 16103 },
    [10917] = { 14517, 17149, 13952, 13874 },
    [11120] = { 17445 },
    [11467] = { 12540, 14873, 21060, 37685, 15581 },
    [12129] = { 20203, 18958, 15284, 12097 },
    [12902] = { 12550, 12167 },
    [13738] = { 40082, 36980, 14443 },
    [13739] = { 15667, 6533, 22887 },
    [16179] = { 29901 },
    [16181] = { 29906 },
    [17893] = { 34906 },
    [19671] = { 14514, 13901, 22938, 33839 },
    [22928] = { 34427 },
    [23410] = { 40536 },
    [23411] = { 40536 },
}
DF.BotinJefes = DF.BotinJefes or {}
for mapa, jefes in pairs(BOTIN) do
    local t = DF.BotinJefes[mapa] or {}
    DF.BotinJefes[mapa] = t
    for n, v in pairs(jefes) do t[n] = t[n] or v end
end
local H = DF.HabilidadesJefes
if H then
    for npc, hechizos in pairs(HABILIDADES) do
        if not H.por[npc] then
            local jefe = { 0 }
            for i, id in ipairs(hechizos) do jefe[i + 1] = { id, 'habilidad' } end
            H.lista[#H.lista + 1] = jefe
            H.por[npc] = #H.lista
        end
    end
end
