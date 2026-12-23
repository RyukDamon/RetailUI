-- Jefes cuyo retrato de la Guía de Retail era de otra criatura: aquí el de su propio modelo.
-- Lo genera guia/retratos_propios.py. Sustituye al retrato; se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local RETRATOS = {
    [520] = { [4] = 8027098 },
    [521] = { [1] = 8010008, [4] = 8019326, [6] = 8026579, [7] = 8026581 },
    [523] = { [2] = 8027094 },
    [524] = { [4] = 8027100 },
    [526] = { [1] = 8027097 },
    [530] = { [3] = 8027099 },
    [533] = { [3] = 8027095, [4] = 8027856 },
    [534] = { [2] = 8021720, [4] = 8027096 },
    [536] = { [2] = 8027855, [5] = 8010193 },
    [609] = { [3] = 8032179 },
    [691] = { [1] = 8007138 },
    [699] = { [4] = 8013170, [16] = 8014381, [18] = 8011583 },
    [704] = { [6] = 8009329, [8] = 8009089, [15] = 8008658 },
    [721] = { [21] = 8009581, [28] = 8010115 },
    [726] = { [1] = 8017228 },
    [732] = { [4] = 8019627, [5] = 8019780 },
    [734] = { [6] = 8019561 },
    [760] = { [1] = 8007845, [2] = 8008029, [5] = 8011382 },
    [761] = { [3] = 8004644 },
    [763] = { [7] = 8007919 },
    [764] = { [9] = 8000522 },
    [765] = { [11] = 8010545 },
    [789] = { [2] = 8022965 },
    [799] = { [14] = 8017053 },
}
DF.RetratosJefes = DF.RetratosJefes or {}
for mapa, jefes in pairs(RETRATOS) do
    local t = DF.RetratosJefes[mapa] or {}
    DF.RetratosJefes[mapa] = t
    for n, v in pairs(jefes) do t[n] = v end
end
-- Grandes campeones: cada facción ve al campeón contra el que pelea
local DE_LA_HORDA, jacob = 135572, nil
function DF:CampeonSegunFaccion(faccion)
    local imagen, retrato = DF.ImagenesJefes and DF.ImagenesJefes[542], DF.RetratosJefes[542]
    if not (imagen and retrato) then return end
    jacob = jacob or { imagen[1], retrato[1] }
    local alianza = faccion == 'Alliance'
    imagen[1] = alianza and DE_LA_HORDA or jacob[1]
    retrato[1] = alianza and 8000000 + DE_LA_HORDA or jacob[2]
end
local faccion = CreateFrame('Frame')
faccion:RegisterEvent('PLAYER_LOGIN')
faccion:SetScript('OnEvent', function() DF:CampeonSegunFaccion(UnitFactionGroup('player')) end)
