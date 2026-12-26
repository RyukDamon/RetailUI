-- Ventana de profesiones al estilo del juego moderno: lista de recetas a la izquierda,
-- detalle con materiales a la derecha, barra de nivel, búsqueda y filtros arriba,
-- y Crear todo / cantidad / Crear / Salir abajo. Reemplaza la ventana del juego.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')

local Profesiones = {}
DF.Profesiones = Profesiones

local PREDETERMINADO = { profile = { activado = true, escala = 1, posicion = nil } }
local db

local ANCHO, ALTO = 700, 500
local ANCHO_LISTA = 290
local ALTO_FILA = 16
local LISTA_ARRIBA, LISTA_ABAJO, BORDE = 82, 40, 6 -- el recuadro de la lista y su borde
-- Las filas que caben enteras dentro del recuadro
local FILAS = math.floor((ALTO - LISTA_ARRIBA - LISTA_ABAJO - 2 * BORDE) / ALTO_FILA)
local MAX_MATERIALES = 8

-- Colores de dificultad del juego, más claros para leerse bien sobre el fondo negro
local COLOR = {
    optimal = { 1, 0.6, 0.35 }, medium = { 1, 1, 0.3 }, easy = { 0.45, 0.95, 0.45 },
    trivial = { 0.82, 0.82, 0.82 }, header = { 1, 0.82, 0 },
}

local FONDO = {
    bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local HUNDIDO = {
    bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local v -- la ventana
local soloCreables = false

local function Seleccion() return GetTradeSkillSelectionIndex and GetTradeSkillSelectionIndex() or 0 end

local function Enlazar(enlace)
    if enlace and ChatEdit_InsertLink then ChatEdit_InsertLink(enlace) end
end

-----------------------------------
-- Lista de recetas

local function RefrescarLista()
    local total = GetNumTradeSkills() or 0
    FauxScrollFrame_Update(v.desplazar, total, FILAS, ALTO_FILA)
    local desde = FauxScrollFrame_GetOffset(v.desplazar)
    local elegida = Seleccion()
    for i, f in ipairs(v.filas) do
        local indice = desde + i
        local nombre, tipo, disponibles, abierto = GetTradeSkillInfo(indice)
        if indice <= total and nombre then
            f.indice = indice
            local c = COLOR[tipo] or COLOR.trivial
            if tipo == 'header' then
                f.signo:SetTexture(abierto and 'Interface\\Buttons\\UI-MinusButton-Up' or 'Interface\\Buttons\\UI-PlusButton-Up')
                f.signo:Show()
                f.texto:SetPoint('LEFT', 18, 0)
                f.texto:SetText(nombre)
            else
                f.signo:Hide()
                f.texto:SetPoint('LEFT', 22, 0)
                f.texto:SetText(nombre .. ((disponibles or 0) > 0 and ('  |cffffffff[' .. disponibles .. ']|r') or ''))
            end
            f.texto:SetTextColor(c[1], c[2], c[3])
            if indice == elegida and tipo ~= 'header' then
                f.marca:Show()
                f.texto:SetTextColor(1, 1, 1)
            else
                f.marca:Hide()
            end
            f:Show()
        else
            f:Hide()
        end
    end
end

-----------------------------------
-- Detalle de la receta elegida

local function RefrescarDetalle()
    local id = Seleccion()
    local nombre, tipo, disponibles, _, verbo = GetTradeSkillInfo(id)
    local d = v.detalle
    if not nombre or tipo == 'header' then
        d:Hide()
        v.crear:Disable(); v.crearTodo:Disable()
        return
    end
    d:Show()
    d.id = id
    d.icono:SetNormalTexture(GetTradeSkillIcon(id))
    local minimo, maximo = GetTradeSkillNumMade(id)
    if (maximo or 1) > 1 then
        d.cuantos:SetText(minimo == maximo and minimo or (minimo .. '-' .. maximo))
    else
        d.cuantos:SetText('')
    end
    local c = COLOR[tipo] or COLOR.trivial
    d.nombre:SetText(nombre)
    d.nombre:SetTextColor(c[1], c[2], c[3])
    local espera = GetTradeSkillCooldown(id)
    d.espera:SetText(espera and ('|cffff4040Tiempo de espera: ' .. SecondsToTime(espera) .. '|r') or '')
    d.descripcion:SetText(GetTradeSkillDescription(id) or '')
    local herramientas = BuildColoredListString and BuildColoredListString(GetTradeSkillTools(id))
    d.requiere:SetText(herramientas and ('Requiere: ' .. herramientas) or '')

    local creable = true
    local num = GetTradeSkillNumReagents(id) or 0
    for r = 1, MAX_MATERIALES do
        local b = d.materiales[r]
        local mNombre, mTextura, necesita, tiene = GetTradeSkillReagentInfo(id, r)
        if r <= num and mNombre then
            b.icono:SetTexture(mTextura)
            b.nombre:SetText(mNombre)
            b.cuenta:SetText((tiene or 0) .. '/' .. (necesita or 0))
            if (tiene or 0) < (necesita or 0) then
                creable = false
                b.icono:SetVertexColor(0.5, 0.5, 0.5)
                b.nombre:SetTextColor(0.5, 0.5, 0.5)
                b.cuenta:SetTextColor(1, 0.25, 0.25)
            else
                b.icono:SetVertexColor(1, 1, 1)
                b.nombre:SetTextColor(1, 1, 1)
                b.cuenta:SetTextColor(1, 1, 1)
            end
            b:Show()
        else
            b:Hide()
        end
    end
    d.etiqueta:SetShown(num > 0)

    -- Botones de abajo
    local ajena = IsTradeSkillLinked and IsTradeSkillLinked()
    v.crear:SetText(verbo or 'Crear')
    for _, b in ipairs({ v.crear, v.crearTodo, v.menos, v.mas, v.cantidad }) do
        if ajena then b:Hide() else b:Show() end
    end
    if verbo then -- encantar y similares: no se crean en cantidad
        v.crearTodo:Hide(); v.menos:Hide(); v.mas:Hide(); v.cantidad:Hide()
    end
    if creable and (disponibles or 0) > 0 then
        v.crear:Enable(); v.crearTodo:Enable()
    else
        v.crear:Disable(); v.crearTodo:Disable()
    end
    v.disponibles = disponibles or 0
end

local function Refrescar()
    if not v or not v:IsShown() then return end
    local nombre, rango, maximo = GetTradeSkillLine()
    v.titulo:SetText(nombre or '')
    local icono = nombre and select(3, GetSpellInfo(nombre))
    icono = icono or 'Interface\\Icons\\INV_Misc_Book_09'
    if SetPortraitToTexture then SetPortraitToTexture(v.icono, icono) else v.icono:SetTexture(icono) end
    v.barra:SetMinMaxValues(0, math.max(1, maximo or 1))
    v.barra:SetValue(rango or 0)
    v.barra.texto:SetText((rango or 0) .. '/' .. (maximo or 0))
    if GetTradeSkillListLink and GetTradeSkillListLink() then v.enlace:Show() else v.enlace:Hide() end
    -- Elegir una receta si no hay
    local sel = Seleccion()
    local _, tipo = GetTradeSkillInfo(sel)
    if sel == 0 or sel > (GetNumTradeSkills() or 0) or tipo == 'header' then
        local primera = GetFirstTradeSkill and GetFirstTradeSkill() or 0
        if primera > 0 then SelectTradeSkill(primera) end
    end
    RefrescarLista()
    RefrescarDetalle()
end
Profesiones.Refrescar = Refrescar

-----------------------------------
-- Filtros

local function MenuFiltro(ancla)
    local opciones = { { text = 'Filtros', isTitle = true, notCheckable = true } }
    opciones[#opciones + 1] = {
        text = 'Solo lo que puedo crear', checked = soloCreables, keepShownOnClick = true,
        func = function()
            soloCreables = not soloCreables
            TradeSkillOnlyShowMakeable(soloCreables)
            Profesiones.MarcarPestana(soloCreables and 2 or 1)
        end,
    }
    local function Lista(titulo, ...)
        local sub = { { text = 'Todas', notCheckable = true, func = function() Profesiones.Filtrar(titulo, 0) end } }
        for i = 1, select('#', ...) do
            local nombre = select(i, ...)
            sub[#sub + 1] = { text = nombre, notCheckable = true, func = function() Profesiones.Filtrar(titulo, i) end }
        end
        return sub
    end
    if GetTradeSkillSubClasses then
        opciones[#opciones + 1] = { text = 'Tipo de objeto', notCheckable = true, hasArrow = true, menuList = Lista('tipo', GetTradeSkillSubClasses()) }
    end
    if GetTradeSkillInvSlots then
        opciones[#opciones + 1] = { text = 'Ranura', notCheckable = true, hasArrow = true, menuList = Lista('ranura', GetTradeSkillInvSlots()) }
    end
    opciones[#opciones + 1] = { text = 'Quitar filtros', notCheckable = true, func = function() Profesiones.Filtrar() end }
    v.menu = v.menu or CreateFrame('Frame', 'DFProfesionesMenu', v, 'UIDropDownMenuTemplate')
    EasyMenu(opciones, v.menu, ancla, 0, 0, 'MENU')
end

function Profesiones.Filtrar(cual, indice)
    if cual == 'tipo' then
        SetTradeSkillSubClassFilter(indice, 1, 1)
    elseif cual == 'ranura' then
        SetTradeSkillInvSlotFilter(indice, 1, 1)
    else
        SetTradeSkillSubClassFilter(0, 1, 1)
        SetTradeSkillInvSlotFilter(0, 1, 1)
        if v and v.buscar then v.buscar:SetText('') end
    end
    FauxScrollFrame_SetOffset(v.desplazar, 0)
end

function Profesiones.MarcarPestana(n)
    for i, p in ipairs(v.pestana) do
        if i == n then p:LockHighlight(); p.texto:SetTextColor(1, 1, 1) else p:UnlockHighlight(); p.texto:SetTextColor(1, 0.82, 0) end
    end
end

-----------------------------------
-- Construcción

local function Hundido(padre)
    local f = CreateFrame('Frame', nil, padre)
    -- Fondo negro en las listas y el detalle de profesiones
    DF.Herramientas.Interior(f, true)
    return f
end

local function CrearMaterial(padre, r)
    local b = CreateFrame('Button', nil, padre)
    b:SetHeight(40)
    b:SetBackdrop(HUNDIDO)
    -- Recuadro oscuro sobre el pergamino, como los huecos del libro de hechizos
    b:SetBackdropColor(0.06, 0.04, 0.02, 0.8)
    b:SetBackdropBorderColor(0.5, 0.42, 0.3, 1)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(32)
    b.icono:SetHeight(32)
    b.icono:SetPoint('LEFT', 4, 0)
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.cuenta = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    b.cuenta:SetPoint('BOTTOMRIGHT', b.icono, 'BOTTOMRIGHT', 2, -1)
    b.nombre = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.nombre:SetPoint('LEFT', b.icono, 'RIGHT', 6, 0)
    b.nombre:SetPoint('RIGHT', -4, 0)
    b.nombre:SetJustifyH('LEFT')
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOPLEFT')
        GameTooltip:SetTradeSkillItem(v.detalle.id, r)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    b:SetScript('OnClick', function()
        if IsModifiedClick and IsModifiedClick('CHATLINK') then Enlazar(GetTradeSkillReagentItemLink(v.detalle.id, r)) end
    end)
    return b
end

local function BotonAbajo(texto, ancho)
    return DF.Herramientas.BotonTexto(v, texto, ancho)
end

local function Crear()
    v = CreateFrame('Frame', 'DFProfesiones', UIParent)
    v.menu = false
    v:SetWidth(ANCHO)
    v:SetHeight(ALTO)
    v:SetScale(db.escala or 1)
    v:SetFrameStrata('HIGH')
    v:SetToplevel(true)
    v:SetClampedToScreen(true)
    v:EnableMouse(true)
    v:SetMovable(true)
    v:RegisterForDrag('LeftButton')
    local retrato = DF.Herramientas.Material(v, true)
    v:SetScript('OnDragStart', v.StartMoving)
    v:SetScript('OnDragStop', function(self)
        self:StopMovingOrSizing()
        local punto, _, relativo, x, y = self:GetPoint(1)
        db.posicion = { punto, relativo, x, y }
    end)
    tinsert(UISpecialFrames, 'DFProfesiones')

    -- Retrato redondo de la profesión (como el de la imagen)
    v.icono = v:CreateTexture(nil, 'ARTWORK')
    v.icono:SetWidth(52)
    v.icono:SetHeight(52)
    v.icono:SetPoint('TOPLEFT', -8, 10)
    -- Aro dorado de los botones redondos del juego (el icono ocupa 20 de sus 53 píxeles)
    local aro = v:CreateTexture(nil, 'OVERLAY')
    aro:SetWidth(138)
    aro:SetHeight(138)
    aro:SetPoint('TOPLEFT', v.icono, 'TOPLEFT', -18, 13)
    aro:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder')
    -- Con el marco del parche se usa su retrato redondo
    if retrato then
        v.icono:Hide()
        aro:Hide()
        v.icono = retrato
    end

    -- Título y barra de nivel
    local cabeza = v:CreateTexture(nil, 'ARTWORK')
    cabeza:SetTexture(0, 0, 0, 0.45)
    cabeza:SetPoint('TOPLEFT', 5, -5)
    cabeza:SetPoint('TOPRIGHT', -5, -5)
    cabeza:SetHeight(22)
    if retrato then cabeza:Hide() end
    v.titulo = v:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    v.titulo:SetPoint('TOP', 0, retrato and -6 or -10)
    local cerrar = CreateFrame('Button', nil, v, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', 0, 0)
    v.cerrar = cerrar

    v.barra = CreateFrame('StatusBar', nil, v)
    v.barra:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar')
    v.barra:SetStatusBarColor(0.15, 0.3, 0.9)
    v.barra:SetHeight(16)
    v.barra:SetPoint('TOPLEFT', 60, -32)
    v.barra:SetPoint('TOPRIGHT', -44, -32)
    local fondoBarra = v.barra:CreateTexture(nil, 'BACKGROUND')
    fondoBarra:SetAllPoints()
    fondoBarra:SetTexture(0, 0, 0, 0.6)
    local bordeBarra = CreateFrame('Frame', nil, v.barra)
    bordeBarra:SetPoint('TOPLEFT', -4, 4)
    bordeBarra:SetPoint('BOTTOMRIGHT', 4, -4)
    bordeBarra:SetBackdrop({ edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border', edgeSize = 12 })
    bordeBarra:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    v.barra.texto = v.barra:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    v.barra.texto:SetPoint('CENTER')

    -- Enlace de la profesión al chat
    v.enlace = CreateFrame('Button', nil, v)
    v.enlace:SetWidth(26)
    v.enlace:SetHeight(26)
    v.enlace:SetPoint('LEFT', v.barra, 'RIGHT', 8, 0)
    v.enlace:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIcon-Chat-Up')
    v.enlace:SetPushedTexture('Interface\\ChatFrame\\UI-ChatIcon-Chat-Down')
    v.enlace:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    v.enlace:SetScript('OnClick', function()
        local enlace = GetTradeSkillListLink()
        if not enlace then return end
        if ChatFrameEditBox and not ChatFrameEditBox:IsShown() then ChatFrame_OpenChat('') end
        Enlazar(enlace)
    end)
    v.enlace:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText('Enlazar esta profesión en el chat', 1, 1, 1)
        GameTooltip:Show()
    end)
    v.enlace:SetScript('OnLeave', function() GameTooltip:Hide() end)

    -- Pestañas «Todas» / «Puedo crear»
    v.pestana = {}
    for i, texto in ipairs({ 'Todas', 'Puedo crear' }) do
        local p = CreateFrame('Button', nil, v)
        p:SetWidth(90)
        p:SetHeight(22)
        p:SetPoint('TOPLEFT', 12 + (i - 1) * 94, -56)
        p:SetBackdrop(HUNDIDO)
        p:SetBackdropColor(0.06, 0.06, 0.07, 1)
        p:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
        p:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        p.texto:SetPoint('CENTER')
        p.texto:SetText(texto)
        p:SetScript('OnClick', function()
            soloCreables = i == 2
            TradeSkillOnlyShowMakeable(soloCreables)
            FauxScrollFrame_SetOffset(v.desplazar, 0)
            Profesiones.MarcarPestana(i)
        end)
        v.pestana[i] = p
    end

    -- Búsqueda
    v.buscar = CreateFrame('EditBox', 'DFProfesionesBuscar', v, 'InputBoxTemplate')
    v.buscar:SetAutoFocus(false)
    v.buscar:SetHeight(20)
    v.buscar:SetWidth(200)
    v.buscar:SetPoint('TOPLEFT', 220, -57)
    local lupa = v.buscar:CreateTexture(nil, 'OVERLAY')
    lupa:SetTexture('Interface\\Common\\UI-Searchbox-Icon')
    lupa:SetWidth(14)
    lupa:SetHeight(14)
    lupa:SetPoint('RIGHT', -4, -1)
    lupa:SetVertexColor(0.6, 0.6, 0.6)
    v.buscar.ayuda = v.buscar:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    v.buscar.ayuda:SetPoint('LEFT', 2, 0)
    v.buscar.ayuda:SetText('Buscar')
    v.buscar:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    v.buscar:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    v.buscar:SetScript('OnTextChanged', function(self)
        local t = self:GetText() or ''
        if t == '' then self.ayuda:Show() else self.ayuda:Hide() end
        SetTradeSkillItemNameFilter(t)
        FauxScrollFrame_SetOffset(v.desplazar, 0)
    end)
    if DF.Herramientas.Borrador then DF.Herramientas.Borrador(v.buscar, { pista = v.buscar.ayuda, tapa = lupa }) end

    -- Filtro
    local filtro = CreateFrame('Button', nil, v, 'UIPanelButtonTemplate')
    filtro:SetWidth(80)
    filtro:SetHeight(22)
    filtro:SetPoint('TOPRIGHT', -12, -56)
    filtro:SetText('Filtro')
    filtro:SetScript('OnClick', function(self) MenuFiltro(self) end)

    -- Panel de la lista
    local lista = Hundido(v)
    lista:SetPoint('TOPLEFT', 10, -LISTA_ARRIBA)
    lista:SetPoint('BOTTOMLEFT', 10, LISTA_ABAJO)
    lista:SetWidth(ANCHO_LISTA)
    v.desplazar = CreateFrame('ScrollFrame', 'DFProfesionesDesplazar', lista, 'FauxScrollFrameTemplate')
    v.desplazar:SetPoint('TOPLEFT', 4, -6)
    v.desplazar:SetPoint('BOTTOMRIGHT', -26, 6)
    v.desplazar:SetScript('OnVerticalScroll', function(self, x)
        FauxScrollFrame_OnVerticalScroll(self, x, ALTO_FILA, RefrescarLista)
    end)
    if DF.Herramientas and DF.Herramientas.FondoBarra then DF.Herramientas.FondoBarra(v.desplazar) end
    lista:EnableMouseWheel(true)
    lista:SetScript('OnMouseWheel', function(_, d)
        local barra = _G['DFProfesionesDesplazarScrollBar']
        if barra then barra:SetValue(barra:GetValue() - d * ALTO_FILA * 3) end
    end)
    v.filas = {}
    for i = 1, FILAS do
        local f = CreateFrame('Button', nil, lista)
        f:SetHeight(ALTO_FILA)
        f:SetPoint('TOPLEFT', BORDE, -BORDE - (i - 1) * ALTO_FILA)
        f:SetPoint('RIGHT', lista, 'RIGHT', -28, 0)
        f:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        f.marca = f:CreateTexture(nil, 'BACKGROUND')
        f.marca:SetAllPoints()
        f.marca:SetTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight')
        f.marca:SetVertexColor(1, 0.82, 0, 0.6)
        f.signo = f:CreateTexture(nil, 'ARTWORK')
        f.signo:SetWidth(14)
        f.signo:SetHeight(14)
        f.signo:SetPoint('LEFT', 2, 0)
        f.texto = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        f.texto:SetShadowColor(0, 0, 0, 1)
        f.texto:SetShadowOffset(1, -1)
        f.texto:SetPoint('LEFT', 22, 0)
        f.texto:SetPoint('RIGHT', -2, 0)
        f.texto:SetHeight(ALTO_FILA) -- una sola línea: un nombre largo se corta en vez de pisar la fila de abajo
        f.texto:SetJustifyH('LEFT')
        f:SetScript('OnClick', function(self)
            local _, tipo, _, abierto = GetTradeSkillInfo(self.indice)
            if tipo == 'header' then
                if abierto then CollapseTradeSkillSubClass(self.indice) else ExpandTradeSkillSubClass(self.indice) end
            else
                if IsModifiedClick and IsModifiedClick('CHATLINK') then
                    Enlazar(GetTradeSkillRecipeLink and GetTradeSkillRecipeLink(self.indice) or GetTradeSkillItemLink(self.indice))
                    return
                end
                SelectTradeSkill(self.indice)
                v.cantidad:SetNumber(1)
                Refrescar()
            end
        end)
        v.filas[i] = f
    end

    -- Panel del detalle
    local fondoDetalle = Hundido(v)
    fondoDetalle:SetPoint('TOPLEFT', lista, 'TOPRIGHT', 6, 0)
    fondoDetalle:SetPoint('BOTTOMRIGHT', -10, 40)
    local d = CreateFrame('Frame', nil, fondoDetalle)
    d:SetAllPoints()
    v.detalle = d
    d.icono = CreateFrame('Button', nil, d)
    d.icono:SetWidth(40)
    d.icono:SetHeight(40)
    d.icono:SetPoint('TOPLEFT', 14, -14)
    d.icono:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetTradeSkillItem(d.id)
        GameTooltip:Show()
    end)
    d.icono:SetScript('OnLeave', function() GameTooltip:Hide() end)
    d.icono:SetScript('OnClick', function()
        if IsModifiedClick and IsModifiedClick('CHATLINK') then Enlazar(GetTradeSkillItemLink(d.id)) end
    end)
    local marco = d.icono:CreateTexture(nil, 'OVERLAY')
    marco:SetTexture('Interface\\Buttons\\UI-Quickslot2')
    marco:SetWidth(66)
    marco:SetHeight(66)
    marco:SetPoint('CENTER')
    d.cuantos = d.icono:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
    d.cuantos:SetPoint('BOTTOMRIGHT', -2, 2)
    d.nombre = d:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    d.nombre:SetPoint('TOPLEFT', d.icono, 'TOPRIGHT', 10, -2)
    d.nombre:SetPoint('RIGHT', -14, 0)
    d.nombre:SetJustifyH('LEFT')
    d.espera = d:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    d.espera:SetPoint('TOPLEFT', d.nombre, 'BOTTOMLEFT', 0, -4)
    d.requiere = d:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    d.requiere:SetPoint('TOPLEFT', d.icono, 'BOTTOMLEFT', 0, -10)
    d.requiere:SetPoint('RIGHT', -14, 0)
    d.requiere:SetJustifyH('LEFT')
    d.descripcion = d:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    d.descripcion:SetPoint('TOPLEFT', d.requiere, 'BOTTOMLEFT', 0, -6)
    d.descripcion:SetPoint('RIGHT', -14, 0)
    d.descripcion:SetJustifyH('LEFT')
    d.etiqueta = d:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    d.etiqueta:SetPoint('TOPLEFT', d.descripcion, 'BOTTOMLEFT', 0, -14)
    d.etiqueta:SetText('Materiales:')
    d.etiqueta.SetShown = function(self, si) if si then self:Show() else self:Hide() end end
    d.materiales = {}
    for r = 1, MAX_MATERIALES do
        local b = CrearMaterial(d, r)
        local col, fila = (r - 1) % 2, math.floor((r - 1) / 2)
        b:SetPoint('TOPLEFT', d.etiqueta, 'BOTTOMLEFT', col * 181, -6 - fila * 44)
        b:SetWidth(177)
        d.materiales[r] = b
    end

    -- Abajo: Crear todo, -, cantidad, +, Crear, Salir
    v.salir = BotonAbajo('Salir', 80)
    v.salir:SetPoint('BOTTOMRIGHT', -12, 12)
    v.salir:SetScript('OnClick', function() v:Hide() end)
    v.crear = BotonAbajo('Crear', 90)
    v.crear:SetPoint('RIGHT', v.salir, 'LEFT', -4, 0)
    v.crear:SetScript('OnClick', function()
        DoTradeSkill(Seleccion(), v.cantidad:GetNumber() > 0 and v.cantidad:GetNumber() or 1)
        v.cantidad:ClearFocus()
    end)
    v.mas = CreateFrame('Button', nil, v)
    v.mas:SetWidth(23)
    v.mas:SetHeight(22)
    v.mas:SetPoint('RIGHT', v.crear, 'LEFT', -6, 0)
    v.mas:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up')
    v.mas:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down')
    v.mas:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    v.cantidad = CreateFrame('EditBox', 'DFProfesionesCantidad', v, 'InputBoxTemplate')
    v.cantidad:SetWidth(32)
    v.cantidad:SetHeight(20)
    v.cantidad:SetNumeric(true)
    v.cantidad:SetMaxLetters(3)
    v.cantidad:SetAutoFocus(false)
    v.cantidad:SetJustifyH('CENTER')
    v.cantidad:SetPoint('RIGHT', v.mas, 'LEFT', -4, 0)
    v.cantidad:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    v.cantidad:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    v.menos = CreateFrame('Button', nil, v)
    v.menos:SetWidth(23)
    v.menos:SetHeight(22)
    v.menos:SetPoint('RIGHT', v.cantidad, 'LEFT', -8, 0)
    v.menos:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up')
    v.menos:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down')
    v.menos:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
    v.mas:SetScript('OnClick', function() v.cantidad:SetNumber(math.min(999, (v.cantidad:GetNumber() or 0) + 1)) end)
    v.menos:SetScript('OnClick', function() v.cantidad:SetNumber(math.max(1, (v.cantidad:GetNumber() or 1) - 1)) end)
    v.crearTodo = BotonAbajo('Crear todo', 90)
    v.crearTodo:SetPoint('RIGHT', v.menos, 'LEFT', -6, 0)
    v.crearTodo:SetScript('OnClick', function()
        v.cantidad:SetNumber(v.disponibles or 1)
        DoTradeSkill(Seleccion(), v.disponibles or 1)
        v.cantidad:ClearFocus()
    end)

    v:ClearAllPoints()
    local p = db.posicion
    if p then v:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else v:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 40, -110) end
    -- Se oculta ANTES de poner OnHide: si no, cerraría la sesión de profesión al crearse
    v:Hide()
    v:SetScript('OnShow', function()
        PlaySound('igCharacterInfoOpen')
        v.cantidad:SetNumber(1)
        Profesiones.MarcarPestana(soloCreables and 2 or 1)
    end)
    v:SetScript('OnHide', function()
        PlaySound('igCharacterInfoClose')
        -- Cerrar la ventana termina la sesión de profesión, como la del juego
        if CloseTradeSkill then CloseTradeSkill() end
    end)
end

-----------------------------------
-- Reemplazo de la ventana del juego

local mostrarOriginal, ocultarOriginal

function Profesiones.Mostrar()
    if not v then Crear() end
    if v:IsShown() then Refrescar() else v:Show(); Refrescar() end
end

local function Enganchar()
    if mostrarOriginal or not TradeSkillFrame_Show then return end
    mostrarOriginal, ocultarOriginal = TradeSkillFrame_Show, TradeSkillFrame_Hide
    TradeSkillFrame_Show = function(...)
        if db and db.activado then
            if TradeSkillFrame and TradeSkillFrame:IsShown() then HideUIPanel(TradeSkillFrame) end
            -- La del juego cuida estos filtros al abrir; aquí también
            TradeSkillOnlyShowMakeable(soloCreables)
            return Profesiones.Mostrar()
        end
        return mostrarOriginal(...)
    end
    TradeSkillFrame_Hide = function(...)
        if v and v:IsShown() then v:Hide() end
        return ocultarOriginal(...)
    end
end

-----------------------------------
-- Arranque

local function Iniciar()
    if db or not DF.db then return db end
    db = DF.db:RegisterNamespace('Profesiones', PREDETERMINADO).profile
    return db
end

function Profesiones.Ajustes() return Iniciar() end

function Profesiones.Cambiar(campo, valor)
    if not Iniciar() then return end
    db[campo] = valor
    if campo == 'escala' and v then v:SetScale(valor) end
    if campo == 'activado' and not valor and v and v:IsShown() then v:Hide() end
end

local eventos = CreateFrame('Frame')
for _, e in ipairs({ 'PLAYER_LOGIN', 'ADDON_LOADED', 'TRADE_SKILL_UPDATE', 'TRADE_SKILL_FILTER_UPDATE',
    'UPDATE_TRADESKILL_RECAST', 'BAG_UPDATE', 'SKILL_LINES_CHANGED' }) do
    eventos:RegisterEvent(e)
end
eventos:SetScript('OnEvent', function(_, evento, nombre)
    if evento == 'ADDON_LOADED' then
        if nombre == 'Blizzard_TradeSkillUI' then Iniciar(); Enganchar() end
        return
    end
    if evento == 'PLAYER_LOGIN' then
        Iniciar()
        if IsAddOnLoaded and IsAddOnLoaded('Blizzard_TradeSkillUI') then Enganchar() end
        return
    end
    if not v or not v:IsShown() then return end
    if evento == 'UPDATE_TRADESKILL_RECAST' then
        v.cantidad:SetNumber(GetTradeskillRepeatCount())
        return
    end
    Refrescar()
end)
