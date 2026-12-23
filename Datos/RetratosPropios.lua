-- Jefes cuyo retrato de la Guía de Retail era de otra criatura: aquí el de su propio modelo.
-- Lo genera guia/retratos_propios.py. Sustituye al retrato; se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local RETRATOS = {
    [520] = { [4] = 8027098 },
    [523] = { [2] = 8027094 },
    [536] = { [2] = 8027855 },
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
