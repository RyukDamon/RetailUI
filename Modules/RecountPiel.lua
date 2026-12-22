-- Piel de Retail UI para el Recount integrado: cada ventana de Recount
-- (principal, detalle, gráficas, reinicio, opciones) usa nuestro material
-- opaco de Blizzard en vez del borde rojo, con el título y la X en su barra.
-- Además, la ventana principal tiene un botón para el historial de batallas.
if RetailUI_RecountSuelto or not _G.Recount or not Recount.Colors then return end

local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Piel = {}
DF.RecountPiel = Piel

local function Nada() end
local vestidas = setmetatable({}, { __mode = 'k' })

-- Lo que se acomoda cuando la ventana ya tiene título y botones (un cuadro después)
local pendientes = {}
local acomodar = CreateFrame('Frame')
acomodar:Hide()

local function Acomodar(f)
    -- Título en la barra de arriba, a la izquierda (salvo los centrados de las opciones)
    if f.Title and f.Title.GetPoint then
        -- Por encima del borde de metal: su franja tapaba el título
        if not f.dfTitulo then
            f.dfTitulo = CreateFrame('Frame', nil, f)
            f.dfTitulo:SetAllPoints()
            f.dfTitulo:SetFrameLevel(f:GetFrameLevel() + 11)
            f.Title:SetParent(f.dfTitulo)
            if f.Title.SetDrawLayer then f.Title:SetDrawLayer('OVERLAY') end
        end
        local punto = f.Title:GetPoint(1)
        if punto == 'TOPLEFT' then
            f.Title:ClearAllPoints()
            f.Title:SetPoint('TOPLEFT', f, 'TOPLEFT', 10, -6)
        end
    end
    -- La X de Recount pasa a ser la del juego, en la esquina
    if f.CloseButton and not f.dfX then
        f.dfX = true
        f.CloseButton:Hide()
        local x = CreateFrame('Button', nil, f, 'UIPanelCloseButton')
        x:SetPoint('TOPRIGHT', f, 'TOPRIGHT', 2, 1)
        x:SetFrameLevel(f:GetFrameLevel() + 12)
        x:SetScript('OnClick', function() f:Hide() end)
        f.dfCerrar = x
        -- Los botones que estaban pegados a la X de Recount se pegan a la nueva
        for _, b in ipairs({ f.RightButton }) do
            if b then
                b:ClearAllPoints()
                b:SetPoint('RIGHT', x, 'LEFT', 4, 0)
            end
        end
        if f.RightButton then
            -- Los botones de Recount van en la barra del título
            local hijos = { f.RightButton, f.LeftButton, f.ResetButton, f.FileButton, f.ConfigButton, f.ReportButton }
            for _, b in ipairs(hijos) do
                if b then b:SetFrameLevel(f:GetFrameLevel() + 12) end
            end
        end
    end
    -- Agarres de tamaño por encima del borde
    for _, g in ipairs({ f.DragBottomRight, f.DragBottomLeft }) do
        if g then g:SetFrameLevel(f:GetFrameLevel() + 12) end
    end
end

acomodar:SetScript('OnUpdate', function(self)
    self:Hide()
    local lista = pendientes
    pendientes = {}
    for _, f in ipairs(lista) do Acomodar(f) end
    if Recount.MainWindow and not Recount.MainWindow.dfHistorial then Piel.BotonHistorial(); Piel.BotonModos() end
end)

-- La línea de metal izquierda cae dentro del marco: las barras, gráficas y líneas de Recount
-- se meten estos puntos más para no sobresalir (GUI_Main, GUI_Config, GUI_Realtime, GUI_Detail)
Recount.dfMargen = 4

-- Viste un marco: nuestro material y sin los colores de borde de Recount
function Piel.Vestir(f)
    if not f or vestidas[f] or not f.SetBackdrop then return end
    vestidas[f] = true
    local H = DF.Herramientas
    f.SetBackdropBorderColor, f.SetBackdropColor = nil, nil
    H.Material(f)
    -- Recount vuelve a pintar el borde al cambiar sus colores: aquí no hace nada
    f.SetBackdropBorderColor, f.SetBackdropColor = Nada, Nada
    -- Como el resto de las ventanas de Retail UI: no se puede sacar de la pantalla
    if f.SetClampedToScreen then f:SetClampedToScreen(true) end
    pendientes[#pendientes + 1] = f
    acomodar:Show()
end

-- Vuelve a poner el material (al cambiar la piel de Retail UI)
function Piel.Repintar()
    for f in pairs(vestidas) do
        f.SetBackdropBorderColor, f.SetBackdropColor = nil, nil
        DF.Herramientas.Material(f)
        f.SetBackdropBorderColor, f.SetBackdropColor = Nada, Nada
    end
end

-- Toda ventana de Recount registra su borde de título: ahí se viste
local registrar = Recount.Colors.RegisterBorder
Recount.Colors.RegisterBorder = function(self, rama, nombre, marco, ...)
    if nombre == 'Title' and marco and marco.SetBackdrop and marco.GetParent and marco:GetParent() == UIParent then
        registrar(self, rama, nombre, marco, ...)
        Piel.Vestir(marco)
        return
    end
    return registrar(self, rama, nombre, marco, ...)
end

-- Botón del historial de batallas de Retail UI en la ventana principal
function Piel.BotonHistorial()
    local v = Recount.MainWindow
    if not v or v.dfHistorial or not DF.Herramientas then return end
    -- A la izquierda del último botón de Recount (sobre otro, taparía el de elegir combate)
    local ancla = v.ReportButton or v.ResetButton or v.LeftButton
    local b = DF.Herramientas.Boton(v, 'Interface\\Buttons\\UI-GuildButton-PublicNote-Up', 'Historial de batallas (Retail UI)', function()
        if DF.Medidor and DF.Medidor.Historial then DF.Medidor.Historial() end
    end)
    b:SetWidth(16)
    b:SetHeight(16)
    if ancla then b:SetPoint('RIGHT', ancla, 'LEFT', -2, 0) else b:SetPoint('TOPRIGHT', v, 'TOPRIGHT', -90, -4) end
    b:SetFrameLevel(v:GetFrameLevel() + 12)
    v.dfHistorial = b
end

-- Flecha junto al título para elegir qué se ve (daño, DPS, sanación...); antes solo se
-- abría con clic derecho en el título, que sigue funcionando
function Piel.BotonModos()
    local v = Recount.MainWindow
    if not v or v.dfModos or not DF.Herramientas then return end
    local b = DF.Herramientas.Boton(v, 'Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up', 'Elegir qué ver: daño, DPS, sanación...', function(self)
        if RetailUI_MenuAbierto and RetailUI_MenuAbierto(_G.Recount_ModeDropDownMenu) then CloseDropDownMenus() return end
        Recount:ModeDropDownOpen(self)
        ToggleDropDownMenu(1, nil, _G.Recount_ModeDropDownMenu)
    end)
    b:SetPoint('TOPLEFT', v, 'TOPLEFT', 5, -2)
    b:SetFrameLevel(v:GetFrameLevel() + 12)
    v.dfModos = b
    Piel.AjustarBarra()
    v:HookScript('OnSizeChanged', Piel.AjustarBarra)
    if hooksecurefunc and Recount.SetupMainWindowButtons then
        hooksecurefunc(Recount, 'SetupMainWindowButtons', Piel.AjustarBarra)
    end
end

-- El título va de la flecha a los botones. En una ventana angosta se esconden los menos
-- usados (historial, informe y opciones) para que se lea qué se está viendo
function Piel.AjustarBarra()
    local v = Recount.MainWindow
    if not v or not v.dfModos or not v.Title then return end
    if v.dfCerrar and v.CloseButton then v.CloseButton:Hide() end -- la X de Recount, ya cambiada
    local ver = Recount.db and Recount.db.profile.MainWindow.Buttons or {}
    local libre = (tonumber((v:GetWidth())) or 200) - 24 - 28 -- la X y la flecha
    for _, k in ipairs({ 'RightButton', 'LeftButton', 'ResetButton', 'FileButton', 'ConfigButton', 'ReportButton', 'dfHistorial' }) do
        local b = v[k]
        if b and (k == 'dfHistorial' or ver[k] ~= false) then
            local prescindible = k == 'ConfigButton' or k == 'ReportButton' or k == 'dfHistorial'
            if prescindible and libre - 16 < 70 then
                b:Hide()
            else
                b:Show()
                libre = libre - 16
            end
        end
    end
    v.Title:ClearAllPoints()
    v.Title:SetPoint('TOPLEFT', v, 'TOPLEFT', 25, -5)
    v.Title:SetWidth(math.max(20, libre - 4))
    v.Title:SetHeight(13)
    v.Title:SetJustifyH('LEFT')
end

-- Abrir o cerrar la ventana principal (menú del minimapa, opciones)
function Piel.Alternar()
    local v = Recount.MainWindow
    if not v then return end
    if v:IsShown() then
        v:Hide()
    else
        v:Show()
        if Recount.RefreshMainWindow then Recount:RefreshMainWindow() end
    end
end
