-- Recount va dentro de Retail UI (carpeta Recount, créditos en README.md).
-- Si además está instalado el Recount suelto y ya cargó, el de adentro no se carga
-- (los dos juntos chocan) y el suelto se desactiva para la próxima vez.
RetailUI_RecountSuelto = _G.Recount ~= nil

if GetAddOnInfo and GetAddOnInfo('Recount') then
    DisableAddOn('Recount')
    if RetailUI_RecountSuelto then
        local aviso = CreateFrame('Frame')
        aviso:RegisterEvent('PLAYER_LOGIN')
        aviso:SetScript('OnEvent', function()
            DEFAULT_CHAT_FRAME:AddMessage('|cff1784d1Retail UI|r: Recount ya viene dentro de Retail UI. Desactivé el Recount suelto; escribe /reload para usar el integrado con nuestra piel.')
        end)
    end
end
