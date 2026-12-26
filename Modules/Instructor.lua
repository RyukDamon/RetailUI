-- Ventana del instructor (ClassTrainerFrame) con el aspecto de Retail: retrato, barra de la profesión,
-- filtros, el siguiente rango destacado arriba y la lista con icono, requisitos y coste en cada fila.
-- Vale para todos los instructores (profesiones, clase, montar, armas): en 3.3.5 es la misma ventana.
-- Es la ventana del juego vestida: elegir, aprender y el aviso al aprender una profesión siguen siendo
-- los suyos. Solo se cambia la lista, que lee los mismos datos.
-- La lista de Retail no tiene cabeceras: las que estén plegadas se abren mientras se usa la ventana y
-- se vuelven a plegar al cerrarla. Los filtros solo cambian si los cambia la persona, y al apagar el
-- módulo vuelven a como estaban.
-- Se puede quitar este archivo: vuelve la ventana clásica.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local I = {}
DF.Instructor = I

local ADDON_JUEGO = 'Blizzard_TrainerUI'
local ARTE = 'Interface\\AddOns\\RetailUI\\Textures\\Instructor\\Piezas'
local ANCHO, ALTO = 338, 424       -- como en Retail
local FILA = 47                    -- alto de cada fila
local FILAS, FILAS_RANGO = 7, 6    -- las que caben sin el rango destacado y con él
local LISTA_Y = -60                -- donde empieza el contenido
local ANCHO_LISTA = ANCHO - 10
local CON_BARRA, SIN_BARRA = ANCHO_LISTA - 30, ANCHO_LISTA - 6
-- Trozos de Piezas.blp: izquierda, derecha, arriba, abajo
local PIEZA = {
    fondo   = { 0.001953, 0.585938, 0.001953, 0.654297 },
    fila    = { 0.001953, 0.574219, 0.658203, 0.750000 },
    luz     = { 0.001953, 0.574219, 0.753906, 0.845703 },
    elegida = { 0.001953, 0.574219, 0.849609, 0.941406 },
}
local FILTROS = { { 'available', '|cff20ff20', 'AVAILABLE' }, { 'unavailable', '|cffff2020', 'UNAVAILABLE' }, { 'used', '|cff909090', 'USED' } }
local BORDE = {
    bgFile = 'Interface\\Buttons\\WHITE8X8', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
    tile = false, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 },
}

local espacio
local vestida = false
local retrato, barra, caja, lista, desplazar, destacada, vacio, menu
local filas, datos = {}, {}
local plegadas, habilidadesPlegadas = {}, {} -- cabeceras que la persona tenía cerradas, por nombre
local habilidadesLeidas = false
local ultima                                 -- lo último elegido, para saber si cambió

local function Espacio()
    -- filtros: como los tenía cada personaje antes de cambiarlos en esta ventana
    if not espacio and DF.db then
        espacio = DF.db:RegisterNamespace('Instructor', { profile = { activado = true }, char = { filtros = {} } })
    end
    return espacio
end
function I.Ajustes() local e = Espacio(); return e and e.profile end
function I.Activo() local a = I.Ajustes(); return a and a.activado and true or false end
function I.Vestida() return vestida end

-- ElvUI ya viste esta ventana (si no se le quitó en sus opciones): no se encima otro aspecto
local function VistePorElvUI()
    local E = _G.ElvUI and _G.ElvUI[1]
    local p = E and E.private and E.private.skins and E.private.skins.blizzard
    return p and p.enable and p.trainer and true or false
end

local function Pieza(padre, capa, nombre)
    local p, t = PIEZA[nombre], padre:CreateTexture(nil, capa)
    t:SetTexture(ARTE)
    t:SetTexCoord(p[1], p[2], p[3], p[4])
    return t
end

local function Mostrar(f, si) if si then f:Show() else f:Hide() end end

-- Con qué se reconoce una habilidad: su número cambia al filtrar o al abrir cabeceras
local function Clave(i)
    local nombre, rango = GetTrainerServiceInfo(i or 0)
    return nombre and nombre .. '/' .. (rango or '')
end

local function AlPrincipio()
    FauxScrollFrame_SetOffset(desplazar, 0)
    DFInstructorDesplazarScrollBar:SetValue(0)
end

-----------------------------------
-- Filtros

function I.CambiarFiltro(tipo)
    local puesto = GetTrainerServiceTypeFilter(tipo) and 1 or 0
    local e = Espacio()
    if e and e.char.filtros[tipo] == nil then e.char.filtros[tipo] = puesto end
    AlPrincipio()
    SetTrainerServiceTypeFilter(tipo, 1 - puesto)
end

-- Deja los filtros como estaban antes de tocarlos aquí
function I.DevolverFiltros()
    local e = Espacio()
    if not e then return end
    for _, d in ipairs(FILTROS) do
        local antes = e.char.filtros[d[1]]
        if antes then SetTrainerServiceTypeFilter(d[1], antes) end
        e.char.filtros[d[1]] = nil
    end
end

local function OpcionesFiltro()
    for _, d in ipairs(FILTROS) do
        local tipo = d[1]
        local info = UIDropDownMenu_CreateInfo()
        info.text = d[2] .. _G[d[3]] .. '|r'
        info.checked = GetTrainerServiceTypeFilter(tipo) and 1 or nil
        info.keepShownOnClick = 1
        info.func = function() I.CambiarFiltro(tipo) end
        UIDropDownMenu_AddButton(info)
    end
end

-----------------------------------
-- Cabeceras plegadas: sus filas no existen para el juego hasta que se abren

local function AbrirCabeceras()
    local hay
    for i = 1, GetNumTrainerServices() do
        local nombre, _, tipo, abierta = GetTrainerServiceInfo(i)
        -- Cada una se abre una sola vez: si el juego no la abre, no se insiste
        if tipo == 'header' and not abierta and nombre and not plegadas[nombre] then
            plegadas[nombre] = true
            hay = true
        end
    end
    if not hay then return end
    ExpandTrainerSkillLine(0)
    -- Al abrirlas cambian los números de fila: lo elegido tiene que seguir siendo lo mismo,
    -- que con ese número se compra
    local n = GetTrainerSelectionIndex()
    local _, _, tipo = GetTrainerServiceInfo(n or 0)
    if tipo and tipo ~= 'header' then
        ClassTrainerFrame.showSkillDetails = 1
        ClassTrainer_SetSelection(n)
    end
end

local function PlegarCabeceras()
    if next(plegadas) then
        for i = GetNumTrainerServices(), 1, -1 do
            local nombre, _, tipo, abierta = GetTrainerServiceInfo(i)
            if tipo == 'header' and abierta and plegadas[nombre] then CollapseTrainerSkillLine(i) end
        end
    end
    if next(habilidadesPlegadas) then
        for i = GetNumSkillLines(), 1, -1 do
            local nombre, cabecera, abierta = GetSkillLineInfo(i)
            if cabecera and abierta and habilidadesPlegadas[nombre] then CollapseSkillHeader(i) end
        end
    end
    plegadas, habilidadesPlegadas, habilidadesLeidas = {}, {}, false
end

-----------------------------------
-- Barra de la profesión

local function AbrirHabilidades()
    if habilidadesLeidas then return end
    habilidadesLeidas = true
    for i = 1, GetNumSkillLines() do
        local nombre, cabecera, abierta = GetSkillLineInfo(i)
        if cabecera and not abierta and nombre then habilidadesPlegadas[nombre] = true end
    end
    if next(habilidadesPlegadas) then ExpandSkillHeader(0) end
end

-- La profesión que enseña y cuánto tiene la persona: rango, lo que suman raza y objetos, máximo
local function Rango()
    if not IsTradeskillTrainer() then return end
    AbrirHabilidades()
    local suyas = {}
    for i = 1, GetNumTrainerServices() do
        local linea = GetTrainerServiceSkillLine(i)
        if linea and linea ~= '' then suyas[linea] = true end
    end
    for i = 1, GetNumSkillLines() do
        local nombre, cabecera, _, rango, temporal, mas, maximo = GetSkillLineInfo(i)
        if not cabecera and suyas[nombre] and (maximo or 0) > 1 then
            return (rango or 0) + (temporal or 0), mas or 0, maximo
        end
    end
end

local function PintarBarra()
    local rango, mas, maximo = Rango()
    if rango then
        barra:SetMinMaxValues(0, maximo)
        barra:SetValue(rango)
        barra.texto:SetText(mas > 0 and ('%d |cff20ff20+ %d|r/%d'):format(rango, mas, maximo) or ('%d/%d'):format(rango, maximo))
    end
    Mostrar(barra, rango)
end

-----------------------------------
-- Datos de cada fila

-- Puntos de talento o profesiones libres que pide, y si alcanzan
local function Puntos(i)
    local _, talento, profesion = GetTrainerServiceCost(i)
    talento, profesion = talento or 0, profesion or 0
    local libresT, libresP = UnitCharacterPoints('player')
    if profesion > 0 then return 'Una profesión principal libre', (libresP or 0) >= profesion end
    if talento > 0 then return ('%d de talento'):format(talento), (libresT or 0) >= talento end
end

-- «Nivel 78, Ingeniería (15)», con lo que falta en rojo
function I.Requisitos(i)
    local partes = {}
    local function Pon(cumple, texto, ...)
        partes[#partes + 1] = _G['TRAINER_REQ_' .. texto .. (cumple and '' or '_RED')]:format(...)
    end
    local nivel = GetTrainerServiceLevelReq(i) or 0
    if nivel > 1 then Pon(UnitLevel('player') >= nivel, 'LEVEL', nivel) end
    local habilidad, rango, llega = GetTrainerServiceSkillReq(i)
    if habilidad then Pon(llega, 'SKILL_RANK', habilidad, rango) end
    for k = 1, GetTrainerServiceNumAbilityReq(i) or 0 do
        local previa, sabida = GetTrainerServiceAbilityReq(i, k)
        if previa then Pon(sabida, 'ABILITY', previa) end
    end
    local paso, hecho = GetTrainerServiceStepReq(i)
    if paso then Pon(hecho, 'ABILITY', paso) end
    local puntos, alcanzan = Puntos(i)
    if puntos and not alcanzan then Pon(false, 'ABILITY', puntos) end
    return table.concat(partes, ', ')
end

-- El siguiente rango de la profesión (o el último, si ya se saben todos los que se ven)
local function BuscarRango()
    if not IsTradeskillTrainer() then return end
    local enRangos, sabido
    for i = 1, GetNumTrainerServices() do
        local nombre, _, tipo = GetTrainerServiceInfo(i)
        if tipo == 'header' then
            enRangos = nombre == TRADESKILL_SERVICE_STEP
        elseif enRangos or IsTrainerServiceSkillStep(i) then
            if tipo ~= 'used' then return i end
            sabido = i
        end
    end
    return sabido
end

local function PintarFila(b, i)
    local nombre, rango, tipo = GetTrainerServiceInfo(i)
    b.indice = i
    b.icono:SetTexture(GetTrainerServiceIcon(i) or 'Interface\\Icons\\INV_Misc_QuestionMark')
    b.icono:SetDesaturated(tipo == 'unavailable' and 1 or nil)
    -- Lo no disponible, icono gris y fondo rojizo; lo ya conocido, en color pero apagado y con
    -- letra gris, para que destaque lo que se puede aprender
    local sabida = tipo == 'used'
    local elegida = ClassTrainerFrame.selectedService and GetTrainerSelectionIndex() == i
    local luz = sabida and 0.5 or 1
    b.icono:SetVertexColor(luz, luz, luz)
    if sabida then b.apagada:SetTexture(0.4, 0.4, 0.4, 1) else b.apagada:SetTexture(0.65, 0.5, 0.5, 1) end
    Mostrar(b.apagada, sabida or tipo == 'unavailable')
    if sabida then
        local gris = elegida and 0.85 or 0.55 -- sobre el dorado, más claro para que se lea
        b.nombre:SetTextColor(gris, gris, gris)
        b.detalle:SetTextColor(gris, gris, gris)
    else
        b.nombre:SetTextColor(1, 0.82, 0)
        b.detalle:SetTextColor(1, 1, 1)
    end
    local coste = tipo ~= 'used' and GetTrainerServiceCost(i) or 0
    if coste > 0 then
        b.coste:SetText((GetMoney() >= coste and '' or '|cffff2020') .. GetCoinTextureString(coste))
    else
        b.coste:SetText('')
    end
    b.nombre:SetText((nombre or UNKNOWN) .. (rango and rango ~= '' and (sabida and ' (%s)' or ' |cffb0a080(%s)|r'):format(rango) or ''))
    b.nombre:SetWidth(b:GetWidth() - 60 - (coste > 0 and b.coste:GetStringWidth() + 4 or 0))
    b.detalle:SetWidth(b:GetWidth() - 56)
    if tipo == 'used' then
        b.detalle:SetText(ITEM_SPELL_KNOWN)
    else
        local pide = I.Requisitos(i)
        b.detalle:SetText(pide ~= '' and REQUIRES_LABEL .. ' ' .. pide or '')
    end
    Mostrar(b.elegida, elegida)
    b:Show()
end

-----------------------------------
-- Ayuda emergente: la del juego, y debajo la descripción y los requisitos completos

local function Ayuda(b)
    local i = b.indice
    if not i then return end
    local nombre, _, tipo = GetTrainerServiceInfo(i)
    GameTooltip:SetOwner(b, 'ANCHOR_RIGHT')
    GameTooltip:SetTrainerService(i)
    if (GameTooltip:NumLines() or 0) == 0 then GameTooltip:SetText(nombre or UNKNOWN, 1, 1, 1) end
    local texto = GetTrainerServiceDescription(i)
    if texto and texto ~= '' then
        local ya
        for k = 1, GameTooltip:NumLines() or 0 do
            local linea = _G['GameTooltipTextLeft' .. k]
            if linea and (linea:GetText() or ''):find(texto, 1, true) then ya = true end
        end
        if not ya then GameTooltip:AddLine(texto, 1, 0.82, 0, true) end
    end
    if tipo ~= 'used' then
        local pide = I.Requisitos(i)
        if pide ~= '' then GameTooltip:AddLine(REQUIRES_LABEL .. ' ' .. pide, 1, 1, 1, true) end
        local puntos, alcanzan = Puntos(i)
        if puntos and alcanzan then GameTooltip:AddLine('Usa: ' .. puntos, 1, 1, 1, true) end
    end
    GameTooltip:Show()
end

-----------------------------------
-- Pintar

local function PintarFilas()
    local caben = lista.caben
    FauxScrollFrame_Update(desplazar, #datos, caben, FILA)
    local desde = math.max(0, math.min(FauxScrollFrame_GetOffset(desplazar) or 0, #datos - caben))
    local ancho = #datos > caben and CON_BARRA or SIN_BARRA
    for k, b in ipairs(filas) do
        local i = k <= caben and datos[desde + k]
        if i then
            b:SetWidth(ancho)
            PintarFila(b, i)
        else
            b.indice = nil
            b:Hide()
        end
    end
    -- Al pasar la rueda, la ayuda abierta es la de la fila que queda bajo el ratón
    local dueno = GameTooltip:IsShown() and GameTooltip:GetOwner()
    for _, b in ipairs(filas) do
        if b == dueno then if b.indice then Ayuda(b) else GameTooltip:Hide() end end
    end
end

-- Mueve la lista lo justo para que se vea esa fila
local function Acercar(indice)
    local caben = lista.caben
    for k, i in ipairs(datos) do
        if i == indice then
            FauxScrollFrame_Update(desplazar, #datos, caben, FILA)
            local desde = FauxScrollFrame_GetOffset(desplazar) or 0
            local nuevo = k <= desde and k - 1 or k > desde + caben and k - caben or desde
            if nuevo ~= desde then
                FauxScrollFrame_SetOffset(desplazar, nuevo)
                DFInstructorDesplazarScrollBar:SetValue(nuevo * FILA)
            end
            return
        end
    end
end

-- La lista ocupa todo, o deja sitio arriba para el rango
local function Repartir(conRango)
    lista.caben = conRango and FILAS_RANGO or FILAS
    lista:ClearAllPoints()
    lista:SetPoint('TOPLEFT', 4, conRango and LISTA_Y - 50 or LISTA_Y)
    lista:SetPoint('BOTTOMRIGHT', -6, 26)
    Mostrar(caja, conRango)
end

function I.Pintar()
    if not vestida or not ClassTrainerFrame:IsShown() then return end
    AbrirCabeceras()
    if retrato then SetPortraitTexture(retrato, 'npc') end
    PintarBarra()
    local rango = BuscarRango()
    Repartir(rango)
    if rango then PintarFila(destacada, rango) else destacada.indice = nil end
    datos = {}
    for i = 1, GetNumTrainerServices() do
        local _, _, tipo = GetTrainerServiceInfo(i)
        if tipo ~= 'header' and i ~= rango then datos[#datos + 1] = i end
    end
    Mostrar(vacio, #datos == 0 and not rango)
    -- Si el juego eligió otra cosa (al abrir o al aprender), que se vea
    local elegida = GetTrainerSelectionIndex()
    if Clave(elegida) ~= ultima then
        ultima = Clave(elegida)
        Acercar(elegida)
    end
    PintarFilas()
end

-----------------------------------
-- Vestir la ventana (una vez)

local function AlElegir(self)
    local i = self.indice
    if not i then return end
    if IsModifiedClick() then
        local enlace = GetTrainerServiceItemLink(i)
        if enlace then HandleModifiedItemClick(enlace) end
        return
    end
    ultima = Clave(i)
    ClassTrainerFrame.selectedService = i
    ClassTrainerFrame.showSkillDetails = 1
    ClassTrainer_SetSelection(i)
    ClassTrainerFrame_Update()
end

local function CrearFila(padre)
    local b = CreateFrame('Button', nil, padre)
    b:SetHeight(FILA)
    b:SetWidth(SIN_BARRA)
    -- Oscurece el pergamino de lo no disponible y de lo ya conocido (PintarFila pone el color)
    b.apagada = b:CreateTexture(nil, 'BACKGROUND')
    b.apagada:SetBlendMode('MOD')
    b.apagada:SetPoint('TOPLEFT', 2, -2)
    b.apagada:SetPoint('BOTTOMRIGHT', -2, 2)
    Pieza(b, 'BORDER', 'fila'):SetAllPoints()
    b.elegida = Pieza(b, 'ARTWORK', 'elegida')
    b.elegida:SetBlendMode('ADD')
    b.elegida:SetAllPoints()
    local luz = Pieza(b, 'HIGHLIGHT', 'luz')
    luz:SetBlendMode('ADD')
    luz:SetAllPoints()
    b.icono = b:CreateTexture(nil, 'OVERLAY')
    b.icono:SetWidth(36); b.icono:SetHeight(36)
    b.icono:SetPoint('LEFT', 6, 0)
    b.coste = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    b.coste:SetPoint('TOPRIGHT', -7, -8)
    b.coste:SetJustifyH('RIGHT')
    b.nombre = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    b.nombre:SetPoint('TOPLEFT', 48, -6)
    b.nombre:SetHeight(14)
    b.nombre:SetJustifyH('LEFT')
    b.detalle = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.detalle:SetPoint('TOPLEFT', 48, -20)
    b.detalle:SetHeight(24)
    b.detalle:SetJustifyH('LEFT')
    b.detalle:SetJustifyV('MIDDLE')
    b:RegisterForClicks('LeftButtonUp')
    b:SetScript('OnClick', AlElegir)
    b:SetScript('OnEnter', Ayuda)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    return b
end

-- Lo clásico que ya no se usa. El juego lo sigue pintando, así que va dentro de un marco escondido
local function GuardarClasico(f)
    local oculto = CreateFrame('Frame', nil, f)
    oculto:Hide()
    for _, n in ipairs({ 'ListScrollFrame', 'DetailScrollFrame', 'ExpandButtonFrame', 'SkillHighlightFrame',
        'FrameFilterDropDown', 'CancelButton' }) do _G['ClassTrainer' .. n]:SetParent(oculto) end
    for i = 1, 11 do _G['ClassTrainerSkill' .. i]:SetParent(oculto) end
    for _, r in ipairs({ f:GetRegions() }) do
        if r ~= ClassTrainerNameText then r:SetAlpha(0) end
    end
end

local function CrearCabecera(f)
    -- Título y X, por encima del borde de metal
    local arriba = CreateFrame('Frame', nil, f)
    arriba:SetAllPoints()
    arriba:SetFrameLevel(f:GetFrameLevel() + 12)
    ClassTrainerNameText:SetParent(arriba)
    ClassTrainerNameText:ClearAllPoints()
    ClassTrainerNameText:SetPoint('TOPLEFT', 58, -6)
    ClassTrainerNameText:SetPoint('TOPRIGHT', -52, -6)
    ClassTrainerNameText:SetHeight(12)
    ClassTrainerFrameCloseButton:ClearAllPoints()
    ClassTrainerFrameCloseButton:SetPoint('TOPRIGHT', 4, 4)
    ClassTrainerFrameCloseButton:SetFrameLevel(f:GetFrameLevel() + 13)

    barra = CreateFrame('StatusBar', nil, f)
    barra:SetWidth(132); barra:SetHeight(14)
    barra:SetPoint('TOPLEFT', 66, -38)
    barra:SetStatusBarTexture('Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar')
    barra:SetStatusBarColor(0, 0, 1)
    local fondo = barra:CreateTexture(nil, 'BACKGROUND')
    fondo:SetTexture(0.08, 0.08, 0.3, 0.8)
    fondo:SetAllPoints()
    local borde = CreateFrame('Frame', nil, barra)
    borde:SetPoint('TOPLEFT', -3, 3)
    borde:SetPoint('BOTTOMRIGHT', 3, -3)
    borde:SetBackdrop({ edgeFile = BORDE.edgeFile, edgeSize = 10 })
    borde:SetBackdropBorderColor(0.6, 0.6, 0.6)
    barra.texto = borde:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    barra.texto:SetPoint('CENTER')

    menu = CreateFrame('Frame', 'DFInstructorFiltros', f, 'UIDropDownMenuTemplate')
    local filtro = CreateFrame('Button', nil, f)
    I.BotonFiltro = filtro
    filtro:SetWidth(100); filtro:SetHeight(20)
    filtro:SetPoint('TOPRIGHT', -11, -35)
    filtro:SetBackdrop(BORDE)
    filtro:SetBackdropColor(0.2, 0.2, 0.2, 1)
    filtro:SetBackdropBorderColor(0.6, 0.6, 0.6)
    local texto = filtro:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    texto:SetPoint('CENTER')
    texto:SetText(FILTERS)
    local flecha = filtro:CreateTexture(nil, 'OVERLAY')
    flecha:SetTexture('Interface\\ChatFrame\\ChatFrameExpandArrow')
    flecha:SetWidth(12); flecha:SetHeight(12)
    flecha:SetPoint('RIGHT', -5, 0)
    local luz = filtro:CreateTexture(nil, 'HIGHLIGHT')
    luz:SetTexture(1, 1, 1, 0.12)
    luz:SetPoint('TOPLEFT', 3, -3)
    luz:SetPoint('BOTTOMRIGHT', -3, 3)
    filtro:SetScript('OnClick', function(self)
        PlaySound('igMainMenuOptionCheckBoxOn')
        UIDropDownMenu_Initialize(menu, OpcionesFiltro, 'MENU')
        ToggleDropDownMenu(1, nil, menu, self, 0, 0)
    end)
end

local function CrearLista(f)
    -- El rango destacado, en su recuadro oscuro
    caja = CreateFrame('Frame', nil, f)
    caja:SetPoint('TOPLEFT', 4, LISTA_Y)
    caja:SetPoint('TOPRIGHT', -6, LISTA_Y)
    caja:SetHeight(49)
    local negro = caja:CreateTexture(nil, 'BACKGROUND')
    negro:SetTexture(0, 0, 0, 0.8)
    negro:SetAllPoints()
    H.Borde9(caja, 'interior')
    destacada = CrearFila(caja)
    destacada:SetPoint('TOPLEFT', 3, -1)

    lista = CreateFrame('Frame', nil, f)
    lista.caben = FILAS
    Pieza(lista, 'BACKGROUND', 'fondo'):SetAllPoints()
    H.Borde9(lista, 'interior')
    for k = 1, FILAS do
        filas[k] = CrearFila(lista)
        filas[k]:SetPoint('TOPLEFT', 3, -3 - (k - 1) * FILA)
    end
    desplazar = CreateFrame('ScrollFrame', 'DFInstructorDesplazar', lista, 'FauxScrollFrameTemplate')
    desplazar:SetPoint('TOPLEFT', 3, -3)
    desplazar:SetPoint('BOTTOMRIGHT', -27, 3)
    desplazar:SetScript('OnVerticalScroll', function(self, valor)
        FauxScrollFrame_OnVerticalScroll(self, valor, FILA, PintarFilas)
    end)
    -- La columna de la barra es oscura, no de pergamino; se va con ella
    local columna = desplazar:CreateTexture(nil, 'BACKGROUND')
    columna:SetTexture(0.03, 0.03, 0.03, 0.85)
    columna:SetPoint('TOPLEFT', lista, 'TOPRIGHT', -26, -3)
    columna:SetPoint('BOTTOMRIGHT', lista, 'BOTTOMRIGHT', -3, 3)
    vacio = lista:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    vacio:SetPoint('TOP', 0, -60)
    vacio:SetWidth(ANCHO_LISTA - 60)
    vacio:SetText('No hay nada que mostrar con estos filtros.')
end

local function CrearPie(f)
    local oro = CreateFrame('Frame', nil, f)
    oro:SetFrameLevel(f:GetFrameLevel())
    oro:SetPoint('BOTTOMLEFT', 6, 4)
    oro:SetWidth(150); oro:SetHeight(20)
    oro:SetBackdrop(BORDE)
    oro:SetBackdropColor(0, 0, 0, 0.8)
    oro:SetBackdropBorderColor(0.85, 0.65, 0.1)
    ClassTrainerMoneyFrame:ClearAllPoints()
    ClassTrainerMoneyFrame:SetPoint('RIGHT', oro, 'RIGHT', 7, 0)
    ClassTrainerTrainButton:ClearAllPoints()
    ClassTrainerTrainButton:SetPoint('BOTTOMRIGHT', -7, 3)
    if DF.Buscador and DF.Buscador.VestirRojo then DF.Buscador.VestirRojo(ClassTrainerTrainButton) end
end

local function Vestir()
    local f = ClassTrainerFrame
    GuardarClasico(f)
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetHitRectInsets(0, 0, 0, 0)
    retrato = H.Material(f, true)
    CrearCabecera(f)
    CrearLista(f)
    CrearPie(f)
    -- Antes de que el juego cierre el trato: después ya no hay lista que plegar
    local alCerrar = f:GetScript('OnHide')
    f:SetScript('OnHide', function(...)
        PlegarCabeceras()
        ultima, datos = nil, {}
        CloseDropDownMenus()
        if alCerrar then alCerrar(...) end
    end)
    f:HookScript('OnShow', AlPrincipio)
    vestida = true
    hooksecurefunc('ClassTrainerFrame_Update', I.Pintar)
end

-----------------------------------
-- Opciones (/df) y arranque

function I.Cambiar(valor)
    local a = I.Ajustes()
    if not a then return end
    a.activado = valor and true or false
    if not a.activado then I.DevolverFiltros() end
    StaticPopup_Show('RETAILUI_RECARGAR')
end

local espera = CreateFrame('Frame')
espera:RegisterEvent('PLAYER_LOGIN')
espera:RegisterEvent('ADDON_LOADED')
espera:SetScript('OnEvent', function(self, evento, nombre)
    if evento == 'PLAYER_LOGIN' then
        -- Apagado desde otro personaje: también a este se le devuelven sus filtros
        if not I.Activo() then
            I.DevolverFiltros()
            self:UnregisterAllEvents()
            return
        end
    elseif evento == 'ADDON_LOADED' then
        if nombre ~= ADDON_JUEGO then return end
    elseif evento == 'PLAYER_LOGOUT' then
        -- También al recargar la interfaz con la ventana abierta, sin que la del juego responda
        ClassTrainerFrame:UnregisterAllEvents()
        PlegarCabeceras()
        return
    else
        -- Cambió el dinero, la habilidad o llegó una descripción
        I.Pintar()
        return
    end
    -- La ventana del juego se carga la primera vez que se habla con un instructor
    if vestida or not (ClassTrainerFrame and I.Activo()) or VistePorElvUI() then return end
    Vestir()
    self:UnregisterAllEvents()
    self:RegisterEvent('PLAYER_LOGOUT')
    self:RegisterEvent('PLAYER_MONEY')
    self:RegisterEvent('SKILL_LINES_CHANGED')
    self:RegisterEvent('TRAINER_DESCRIPTION_UPDATE')
end)
I.Espera = espera
