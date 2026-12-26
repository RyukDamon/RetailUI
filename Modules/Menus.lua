-- Menús desplegables que se cierran al instante al hacer clic fuera, también sobre el mundo, como en
-- Retail. Pieza común: H.AbrirMenu(marco, opciones, ancla) en lugar de EasyMenu, sin «Cancelar».
-- No pone ninguna capa que se coma clics (vigila los botones del ratón mientras el menú está
-- abierto, así que el clic llega igual a donde va) y no toca los menús del juego.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local BOTONES = { 'LeftButton', 'RightButton', 'MiddleButton' }
local abierto                          -- marco del menú que se vigila
local cerrado                          -- { marco, foco } cerrado con la pulsación en curso
local pulsados = {}
local vigia = CreateFrame('Frame')
H.VigiaMenus = vigia
vigia:Hide()

local function EnMenu()
    for i = 1, UIDROPDOWNMENU_MAXLEVELS or 2 do
        local l = _G['DropDownList' .. i]
        if l and l:IsShown() and l:IsMouseOver() then return true end
    end
end

-- Anota los botones pulsados. Devuelve si hay alguno y si alguno es nuevo
local function Mirar()
    local alguno, nuevo
    for _, b in ipairs(BOTONES) do
        local si = IsMouseButtonDown(b) and true or false
        alguno = alguno or si
        nuevo = nuevo or (si and not pulsados[b])
        pulsados[b] = si
    end
    return alguno, nuevo
end

-- ¿Sigue abierto este menú?
function H.MenuAbierto(marco)
    return abierto == marco and DropDownList1:IsShown() and UIDROPDOWNMENU_OPEN_MENU == marco and true or false
end

vigia:SetScript('OnUpdate', function(self)
    local alguno, nuevo = Mirar()
    if abierto and not H.MenuAbierto(abierto) then
        abierto = nil
    elseif abierto and nuevo and not EnMenu() then
        cerrado = { abierto, GetMouseFocus() }
        abierto = nil
        CloseDropDownMenus()
    end
    if not abierto and not alguno then
        cerrado = nil
        self:Hide()
    end
end)

function H.AbrirMenu(marco, opciones, ancla)
    -- La misma pulsación que lo cerró no lo vuelve a abrir: el botón del menú lo abre y lo cierra
    if cerrado and cerrado[1] == marco and cerrado[2] == GetMouseFocus() then
        cerrado = nil
        return
    end
    CloseDropDownMenus()
    EasyMenu(opciones, marco, ancla or 'cursor', 0, 0, 'MENU')
    abierto, cerrado = marco, nil
    Mirar()
    vigia:Show()
end
