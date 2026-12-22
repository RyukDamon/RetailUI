-- Ventana "Elegir poderes" del panel de combate (Modules\Combate.lua): qué sale en la barra
-- de poderes, en qué orden, de cada especialización. Se puede quitar sin romper nada.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Combate = DF.Combate
if not Combate then return end

local FILAS, COLUMNAS, FILAS_REJILLA = 10, 12, 3
local RANURAS = { [13] = 'Abalorio 1', [14] = 'Abalorio 2', [10] = 'Guantes', [6] = 'Cinturón', [8] = 'Botas', [15] = 'Capa' }
local ORDEN_RANURAS = { 13, 14, 10, 6, 8, 15 }
local SIN_ICONO = 'Interface\\Icons\\INV_Misc_QuestionMark'

local ventana
local desplazado = 0

local function Nombre(e)
    if e.tipo == 'ranura' then
        local enlace = GetInventoryItemLink('player', e.ranura)
        local objeto = enlace and enlace:match('%[(.-)%]')
        return (RANURAS[e.ranura] or ('Ranura ' .. e.ranura)) .. (objeto and (': ' .. objeto) or ' (vacía)')
    elseif e.tipo == 'objeto' then
        return GetItemInfo(e.id) or ('Objeto ' .. e.id)
    elseif e.tipo == 'efecto' then
        return e.nombre .. ' |cff888888(efecto)|r'
    end
    return e.nombre
end

local function Textura(e)
    if e.tipo == 'hechizo' then return select(3, GetSpellInfo(e.nombre)) or SIN_ICONO end
    if e.tipo == 'ranura' then return GetInventoryItemTexture('player', e.ranura) or SIN_ICONO end
    if e.tipo == 'objeto' then return GetItemIcon(e.id) or SIN_ICONO end
    return Combate.Vistos()[e.nombre] or e.textura or SIN_ICONO
end

-- Lo que se puede agregar y todavía no está en la barra
local function Disponibles()
    local puestos, lista = {}, {}
    for _, e in ipairs(Combate.Lista()) do puestos[Combate.Clave(e)] = true end
    local function Sumar(e)
        if not puestos[Combate.Clave(e)] then lista[#lista + 1] = e end
    end
    for _, ranura in ipairs(ORDEN_RANURAS) do
        if GetInventoryItemTexture('player', ranura) then Sumar({ tipo = 'ranura', ranura = ranura }) end
    end
    for _, p in ipairs(Combate.Conocidos()) do Sumar({ tipo = 'hechizo', nombre = p.nombre }) end
    local vistos = {}
    for nombre, textura in pairs(Combate.Vistos()) do vistos[#vistos + 1] = { tipo = 'efecto', nombre = nombre, textura = textura } end
    table.sort(vistos, function(a, b) return a.nombre < b.nombre end)
    for _, e in ipairs(vistos) do Sumar(e) end
    return lista
end
Combate.Disponibles = Disponibles

local Refrescar

-- Lo que se arrastra con el ratón: un hechizo del libro o un objeto puesto o de las bolsas
function Combate.Soltar()
    local tipo, a, b = GetCursorInfo()
    local entrada
    if tipo == 'spell' then
        local nombre = GetSpellName(a, b)
        if nombre then
            -- Un pasivo no se "lanza": se sigue como efecto, por si salta con su nombre
            if IsPassiveSpell and IsPassiveSpell(a, b) then
                entrada = { tipo = 'efecto', nombre = nombre, textura = GetSpellTexture and GetSpellTexture(a, b) }
            else
                entrada = { tipo = 'hechizo', nombre = nombre }
            end
        end
    elseif tipo == 'item' then
        for ranura = 1, 19 do
            local enlace = GetInventoryItemLink('player', ranura)
            if enlace and tonumber(enlace:match('item:(%d+)')) == a then entrada = { tipo = 'ranura', ranura = ranura } end
        end
        entrada = entrada or { tipo = 'objeto', id = a }
    end
    if not entrada then return end
    ClearCursor()
    Combate.Agregar(entrada)
    if ventana then Refrescar() end
end

local function Ayuda(marco, texto)
    marco:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        GameTooltip:SetText(self.ayuda or texto, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    marco:SetScript('OnLeave', function() GameTooltip:Hide() end)
end

local function Arrastrable(marco)
    marco:EnableMouse(true)
    marco:SetScript('OnReceiveDrag', Combate.Soltar)
    marco:SetScript('OnMouseUp', Combate.Soltar)
end

local function Texto(padre, plantilla, x, y, texto)
    local t = padre:CreateFontString(nil, 'OVERLAY', plantilla)
    t:SetPoint('TOPLEFT', x, y)
    t:SetText(texto or '')
    return t
end

local function Caja(padre, nombre, ancho)
    local c = CreateFrame('EditBox', nombre, padre, 'InputBoxTemplate')
    c:SetWidth(ancho)
    c:SetHeight(20)
    c:SetAutoFocus(false)
    c:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
    return c
end

local function CrearFila(i)
    local f = CreateFrame('Frame', nil, ventana)
    f:SetWidth(408)
    f:SetHeight(22)
    f:SetPoint('TOPLEFT', 16, -100 - (i - 1) * 23)
    Arrastrable(f)
    f.icono = f:CreateTexture(nil, 'ARTWORK')
    f.icono:SetWidth(20)
    f.icono:SetHeight(20)
    f.icono:SetPoint('LEFT', 0, 0)
    f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.nombre:SetPoint('LEFT', 26, 0)
    f.nombre:SetWidth(240)
    f.nombre:SetHeight(12)
    f.nombre:SetJustifyH('LEFT')
    local function Flecha(x, dibujo, ayuda, alClic)
        local b = DF.Herramientas.Boton(f, dibujo, ayuda, alClic)
        b:SetPoint('RIGHT', x, 0)
        return b
    end
    f.quitar = Flecha(0, 'Interface\\Buttons\\UI-Panel-MinimizeButton-Up', 'Quitar', function() Combate.Quitar(f.indice); Refrescar() end)
    f.bajar = Flecha(-24, 'Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up', 'Mover a la derecha', function() Combate.Mover(f.indice, 1); Refrescar() end)
    f.subir = Flecha(-44, 'Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up', 'Mover a la izquierda', function() Combate.Mover(f.indice, -1); Refrescar() end)
    -- Reutilización interna de un efecto que salta solo (el juego no la dice)
    f.icd = Caja(f, 'DFPoderesInterna' .. i, 36)
    f.icd:SetPoint('RIGHT', -70, 0)
    f.icd:SetNumeric(true)
    f.icd.ayuda = 'Reutilización interna en segundos (por ejemplo 45). Vacío: sin contador.'
    Ayuda(f.icd)
    f.icd:SetScript('OnEnterPressed', function(self)
        Combate.Interna(f.indice, tonumber(self:GetText()))
        self:ClearFocus()
    end)
    return f
end

local function CrearIcono(i)
    local b = CreateFrame('Button', nil, ventana)
    b:SetWidth(30)
    b:SetHeight(30)
    local col, fil = (i - 1) % COLUMNAS, math.floor((i - 1) / COLUMNAS)
    b:SetPoint('TOPLEFT', 17 + col * 34, -356 - fil * 34)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetAllPoints()
    b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    b:SetScript('OnClick', function(self)
        if GetCursorInfo() then Combate.Soltar(); return end
        if self.entrada then Combate.Agregar(self.entrada); Refrescar() end
    end)
    b:SetScript('OnReceiveDrag', Combate.Soltar)
    Ayuda(b, '')
    return b
end

function Refrescar()
    if not ventana then return end
    local lista = Combate.Lista()
    desplazado = math.max(0, math.min(desplazado, #lista - FILAS))
    for i = 1, FILAS do
        local f, n = ventana.filas[i], i + desplazado
        local e = lista[n]
        if e then
            f.indice = n
            f.icono:SetTexture(Textura(e))
            f.nombre:SetText(Nombre(e))
            if e.tipo == 'efecto' then
                f.icd:SetText(e.icd and tostring(e.icd) or '')
                f.icd:Show()
            else
                f.icd:Hide()
            end
            f:Show()
        else
            f:Hide()
        end
    end
    ventana.enBarra:SetText('En la barra: ' .. #lista .. (#lista > FILAS and '  (rueda del ratón para ver el resto)' or ''))
    local libres = Disponibles()
    for i = 1, COLUMNAS * FILAS_REJILLA do
        local b, e = ventana.iconos[i], libres[i]
        if e then
            b.entrada = e
            b.icono:SetTexture(Textura(e))
            b.ayuda = Nombre(e) .. '\nClic para agregar'
            b:Show()
        else
            b.entrada = nil
            b:Hide()
        end
    end
end
Combate.RefrescarVentana = Refrescar

local function Crear()
    ventana = CreateFrame('Frame', 'DFPoderes', UIParent)
    ventana:SetWidth(440)
    ventana:SetHeight(528)
    ventana:SetPoint('CENTER', 0, 60)
    ventana:SetFrameStrata('FULLSCREEN_DIALOG')
    ventana:SetToplevel(true)
    ventana:SetMovable(true)
    ventana:RegisterForDrag('LeftButton')
    ventana:SetScript('OnDragStart', ventana.StartMoving)
    ventana:SetScript('OnDragStop', ventana.StopMovingOrSizing)
    Arrastrable(ventana)
    DF.Herramientas.Material(ventana)
    local cerrar = CreateFrame('Button', nil, ventana, 'UIPanelCloseButton')
    cerrar:SetPoint('TOPRIGHT', 0, 0)
    cerrar:SetFrameLevel(ventana:GetFrameLevel() + 10)
    ventana.titulo = ventana:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    ventana.titulo:SetPoint('TOP', 0, -7)
    ventana.titulo:SetText('Elegir poderes')
    local guia = Texto(ventana, 'GameFontHighlightSmall', 18, -36,
        'Arrastra aquí un hechizo del libro, una pieza puesta o un objeto de las bolsas. Cada especialización guarda su propia barra.')
    guia:SetWidth(404)
    guia:SetJustifyH('LEFT')
    ventana.enBarra = Texto(ventana, 'GameFontNormalSmall', 18, -82)
    ventana.filas, ventana.iconos = {}, {}
    for i = 1, FILAS do ventana.filas[i] = CrearFila(i) end
    Texto(ventana, 'GameFontNormalSmall', 18, -338, 'Para agregar (poderes, piezas puestas y efectos que ya te saltaron)')
    for i = 1, COLUMNAS * FILAS_REJILLA do ventana.iconos[i] = CrearIcono(i) end

    -- Un efecto que todavía no te ha saltado se puede escribir a mano
    Texto(ventana, 'GameFontHighlightSmall', 18, -468, 'Efecto por nombre:')
    local caja = Caja(ventana, 'DFPoderesNombre', 200)
    caja:SetPoint('TOPLEFT', 140, -462)
    local function Escrito()
        local nombre = strtrim(caja:GetText() or '')
        if nombre ~= '' then Combate.Agregar({ tipo = 'efecto', nombre = nombre }) end
        caja:SetText('')
        caja:ClearFocus()
        Refrescar()
    end
    caja:SetScript('OnEnterPressed', Escrito)
    local agregar = DF.Herramientas.BotonTexto(ventana, 'Agregar', 80, Escrito)
    agregar:SetPoint('TOPLEFT', 346, -461)
    local restablecer = DF.Herramientas.BotonTexto(ventana, 'Restablecer', 110, function() Combate.Restablecer(); Refrescar() end,
        'Vuelve a la lista de tu clase y los abalorios de clic (solo en esta especialización).')
    restablecer:SetPoint('BOTTOMRIGHT', -14, 12)

    ventana:EnableMouseWheel(true)
    ventana:SetScript('OnMouseWheel', function(_, d)
        desplazado = desplazado - d
        Refrescar()
    end)
    ventana:RegisterEvent('ACTIVE_TALENT_GROUP_CHANGED')
    ventana:RegisterEvent('PLAYER_EQUIPMENT_CHANGED')
    ventana:SetScript('OnEvent', function() if ventana:IsShown() then Refrescar() end end)
    ventana:Hide()
    table.insert(UISpecialFrames, 'DFPoderes')
end

function Combate.Elegir()
    if not ventana then Crear() end
    if ventana:IsShown() then ventana:Hide(); return end
    desplazado = 0
    ventana:Show()
    Refrescar()
end
