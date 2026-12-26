-- Ventana "Elegir poderes" del panel de combate (Modules\Combate.lua): qué sale en la barra
-- de poderes, en qué orden, de cada especialización. Se puede quitar sin romper nada.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Combate = DF.Combate
if not Combate then return end

local FILAS, COLUMNAS, FILAS_REJILLA = 10, 12, 3
local RANURAS = { [13] = 'Abalorio 1', [14] = 'Abalorio 2', [10] = 'Guantes', [6] = 'Cinturón', [8] = 'Botas', [15] = 'Capa',
    [16] = 'Arma', [17] = 'Mano izquierda', [18] = 'A distancia o reliquia', [11] = 'Anillo 1', [12] = 'Anillo 2' }
local ORDEN_RANURAS = { 13, 14, 10, 6, 8, 15, 16, 17, 18, 11, 12 }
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

-- ¿La pieza de esa ranura se activa con clic? También vale un encantamiento de profesión,
-- que el juego no cuenta como hechizo del objeto pero sí lo escribe en su descripción
local escaner
local function SeUsa(ranura)
    local enlace = GetInventoryItemLink('player', ranura)
    if not enlace then return false end
    if GetItemSpell(enlace) then return true end
    if not ITEM_SPELL_TRIGGER_ONUSE then return false end
    if not escaner then
        escaner = CreateFrame('GameTooltip', 'DFPoderesEscaner', nil, 'GameTooltipTemplate')
    end
    escaner:SetOwner(UIParent, 'ANCHOR_NONE')
    escaner:ClearLines()
    escaner:SetInventoryItem('player', ranura)
    for i = 1, escaner:NumLines() or 0 do
        local linea = _G['DFPoderesEscanerTextLeft' .. i]
        local texto = linea and linea:GetText()
        if texto and texto:find(ITEM_SPELL_TRIGGER_ONUSE, 1, true) then return true end
    end
    return false
end

-- Lo que se puede agregar y todavía no está en la barra
local function Disponibles()
    local puestos, lista = {}, {}
    for _, e in ipairs(Combate.Lista()) do puestos[Combate.Clave(e)] = true end
    local function Sumar(e)
        if not puestos[Combate.Clave(e)] then lista[#lista + 1] = e end
    end
    for _, ranura in ipairs(ORDEN_RANURAS) do
        -- Los abalorios siempre; las demás piezas solo si se activan o saltan solas
        if GetInventoryItemTexture('player', ranura)
            and (ranura == 13 or ranura == 14 or SeUsa(ranura) or Combate.TieneProc(ranura)) then Sumar({ tipo = 'ranura', ranura = ranura }) end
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

-----------------------------------
-- Buscador: todo lo que tienes que coincida con lo escrito

local MAX_RESULTADOS = 8
local ACENTOS = { ['á'] = 'a', ['é'] = 'e', ['í'] = 'i', ['ó'] = 'o', ['ú'] = 'u', ['ü'] = 'u', ['ñ'] = 'n',
    ['Á'] = 'a', ['É'] = 'e', ['Í'] = 'i', ['Ó'] = 'o', ['Ú'] = 'u', ['Ü'] = 'u', ['Ñ'] = 'n' }

-- Sin mayúsculas ni acentos, para que "vampirico" encuentre "vampírico"
local function Simple(t)
    return (t:gsub('\195[\128-\191]', ACENTOS):lower())
end

-- Libro de hechizos, talentos, piezas puestas, objetos de las bolsas con uso y efectos vistos
local function TodoLoTuyo()
    local lista, nombres = {}, {}
    local function Sumar(nombre, clase, textura, entrada)
        if nombre and not nombres[nombre] then
            nombres[nombre] = true
            lista[#lista + 1] = { nombre = nombre, clase = clase, textura = textura or SIN_ICONO, entrada = entrada }
        end
    end
    for t = 1, GetNumSpellTabs and GetNumSpellTabs() or 0 do
        local _, _, desde, cuantos = GetSpellTabInfo(t)
        for i = desde + 1, desde + cuantos do
            local nombre = GetSpellName(i, 'spell')
            if nombre then
                local textura = GetSpellTexture(i, 'spell')
                if IsPassiveSpell(i, 'spell') then
                    Sumar(nombre, 'Pasivo', textura, { tipo = 'efecto', nombre = nombre, textura = textura })
                else
                    Sumar(nombre, 'Poder', textura, { tipo = 'hechizo', nombre = nombre })
                end
            end
        end
    end
    for t = 1, GetNumTalentTabs and GetNumTalentTabs() or 0 do
        for i = 1, GetNumTalents(t) do
            local nombre, textura, _, _, rango = GetTalentInfo(t, i)
            if rango and rango > 0 then
                Sumar(nombre, 'Talento', textura, { tipo = 'efecto', nombre = nombre, textura = textura })
            end
        end
    end
    for ranura = 1, 19 do
        local enlace = GetInventoryItemLink('player', ranura)
        if enlace then
            Sumar(enlace:match('%[(.-)%]'), RANURAS[ranura] or 'Equipo', GetInventoryItemTexture('player', ranura),
                { tipo = 'ranura', ranura = ranura })
        end
    end
    for bolsa = 0, 4 do
        for hueco = 1, GetContainerNumSlots and GetContainerNumSlots(bolsa) or 0 do
            local enlace = GetContainerItemLink(bolsa, hueco)
            local id = enlace and tonumber(enlace:match('item:(%d+)'))
            if id and GetItemSpell(enlace) then
                Sumar(enlace:match('%[(.-)%]'), 'Objeto', GetItemIcon(id), { tipo = 'objeto', id = id })
            end
        end
    end
    for nombre, textura in pairs(Combate.Vistos()) do
        Sumar(nombre, 'Efecto', textura, { tipo = 'efecto', nombre = nombre, textura = textura })
    end
    return lista
end

-- Los que empiezan por lo escrito van primero; el resto, por orden alfabético
function Combate.Buscar(texto)
    local buscado = Simple(strtrim(texto or ''))
    local salida = {}
    if buscado == '' then return salida end
    for _, r in ipairs(TodoLoTuyo()) do
        local donde = Simple(r.nombre):find(buscado, 1, true)
        if donde then
            r.primero = donde == 1
            salida[#salida + 1] = r
        end
    end
    table.sort(salida, function(a, b)
        if a.primero ~= b.primero then return a.primero end
        return a.nombre < b.nombre
    end)
    return salida
end

local encontrados, desde = {}, 0

local function PintarResultados()
    local lista = ventana.resultados
    desde = math.max(0, math.min(desde, #encontrados - MAX_RESULTADOS))
    local puestos = {}
    for _, e in ipairs(Combate.Lista()) do puestos[Combate.Clave(e)] = true end
    for i = 1, MAX_RESULTADOS do
        local f, r = lista.filas[i], encontrados[i + desde]
        if r then
            f.resultado = r
            f.icono:SetTexture(r.textura)
            f.nombre:SetText(r.nombre)
            f.clase:SetText(puestos[Combate.Clave(r.entrada)] and '|cff33ff33en la barra|r' or r.clase)
            f:Show()
        else
            f.resultado = nil
            f:Hide()
        end
    end
    if #encontrados > 0 then
        lista:SetHeight(math.min(#encontrados, MAX_RESULTADOS) * 20 + 10)
        lista:Show()
    else
        lista:Hide()
    end
end

local function Buscado()
    encontrados, desde = Combate.Buscar(ventana.caja:GetText()), 0
    PintarResultados()
end

local function Elegido(entrada)
    Combate.Agregar(entrada)
    ventana.caja:SetText('')
    ventana.caja:ClearFocus()
    encontrados = {}
    ventana.resultados:Hide()
    Refrescar()
end

-- Intro o Agregar: el primer resultado; si no hay ninguno, un efecto con ese nombre
local function Escrito()
    local nombre = strtrim(ventana.caja:GetText() or '')
    if nombre == '' then return end
    local r = Combate.Buscar(nombre)[1]
    Elegido(r and r.entrada or { tipo = 'efecto', nombre = nombre })
end

local function CrearResultados(caja)
    local lista = CreateFrame('Frame', 'DFPoderesResultados', ventana)
    lista:SetWidth(320)
    lista:SetPoint('TOPLEFT', caja, 'BOTTOMLEFT', -6, -2)
    lista:SetFrameStrata('TOOLTIP')
    lista:SetClampedToScreen(true)
    lista:SetBackdrop({ bgFile = 'Interface\\Buttons\\WHITE8X8', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    lista:SetBackdropColor(0.05, 0.05, 0.05, 1)
    lista:EnableMouse(true)
    lista:EnableMouseWheel(true)
    lista:SetScript('OnMouseWheel', function(_, d)
        desde = desde - d
        PintarResultados()
    end)
    lista.filas = {}
    for i = 1, MAX_RESULTADOS do
        local f = CreateFrame('Button', nil, lista)
        f:SetWidth(310)
        f:SetHeight(20)
        f:SetPoint('TOPLEFT', 5, -5 - (i - 1) * 20)
        f:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        f.icono = f:CreateTexture(nil, 'ARTWORK')
        f.icono:SetWidth(18)
        f.icono:SetHeight(18)
        f.icono:SetPoint('LEFT', 0, 0)
        f.clase = f:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
        f.clase:SetPoint('RIGHT', -4, 0)
        f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        f.nombre:SetPoint('LEFT', 24, 0)
        f.nombre:SetWidth(210)
        f.nombre:SetHeight(12)
        f.nombre:SetJustifyH('LEFT')
        f:SetScript('OnClick', function(self) if self.resultado then Elegido(self.resultado.entrada) end end)
        lista.filas[i] = f
    end
    lista:Hide()
    return lista
end

-----------------------------------
-- Ordenar arrastrando una fila

local arrastre   -- índice de la entrada que se está llevando

-- Puesto de la lista que está bajo el ratón (se queda en los visibles, o uno más allá
-- del borde para que la lista vaya corriendo)
local function Destino()
    local total = #Combate.Lista()
    local _, y = GetCursorPosition()
    y = y / ventana:GetEffectiveScale()
    local arriba = ventana.filas[1]:GetTop()
    if not arriba then return arrastre end
    local n = math.floor((arriba - y) / 23) + 1
    n = math.max(0, math.min(n, FILAS + 1)) + desplazado
    return math.max(1, math.min(n, total))
end

local function Marcar(n)
    local f = ventana.filas[n - desplazado]
    ventana.marca:ClearAllPoints()
    if not f then ventana.marca:Hide(); return end
    -- La línea va donde quedará: debajo si baja, encima si sube
    ventana.marca:SetPoint('CENTER', f, n > arrastre and 'BOTTOM' or 'TOP', 0, 0)
    ventana.marca:Show()
end

local espera = 0
local function Siguiendo(_, dt)
    local n = Destino()
    espera = espera + (dt or 0)
    if espera > 0.12 and (n <= desplazado or n > desplazado + FILAS) then
        espera = 0
        desplazado = n <= desplazado and n - 1 or n - FILAS
        Refrescar()
    end
    Marcar(n)
end

local function Empezar(f)
    if GetCursorInfo() then return end
    arrastre, espera = f.indice, 0
    f:SetAlpha(0.4)
    ventana.motor:SetScript('OnUpdate', Siguiendo)
end

local function Terminar(f)
    if not arrastre then return end
    local de, a = arrastre, Destino()
    arrastre = nil
    f:SetAlpha(1)
    ventana.motor:SetScript('OnUpdate', nil)
    ventana.marca:Hide()
    Combate.MoverA(de, a)
    Refrescar()
end

local function CrearFila(i)
    local f = CreateFrame('Frame', nil, ventana)
    f:SetWidth(408)
    f:SetHeight(22)
    f:SetPoint('TOPLEFT', 16, -100 - (i - 1) * 23)
    Arrastrable(f)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', Empezar)
    f:SetScript('OnDragStop', Terminar)
    f.icono = f:CreateTexture(nil, 'ARTWORK')
    f.icono:SetWidth(20)
    f.icono:SetHeight(20)
    f.icono:SetPoint('LEFT', 0, 0)
    f.nombre = f:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    f.nombre:SetPoint('LEFT', 26, 0)
    f.nombre:SetWidth(180)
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
    f.fila = DF.Herramientas.BotonTexto(f, '', 44, function()
        Combate.CambiarFila(f.indice)
        Refrescar()
    end, 'En qué fila sale: CD (la de arriba: reutilizaciones largas y abalorios) o Rot. (la de abajo: rotación). Clic para cambiar.')
    f.fila:SetPoint('RIGHT', -150, 0)
    f.duracion = CreateFrame('CheckButton', nil, f, 'UICheckButtonTemplate')
    f.duracion:SetWidth(22)
    f.duracion:SetHeight(22)
    f.duracion:SetPoint('RIGHT', -124, 0)
    f.duracion.ayuda = 'Duración: mientras está puesto (en ti o en tu objetivo) se ve en gris con el tiempo que le queda; cuando falta, a todo color.'
    Ayuda(f.duracion)
    f.duracion:SetScript('OnClick', function(self)
        Combate.ConTiempo(f.indice, self:GetChecked())
        Refrescar()
    end)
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
            f.fila:SetText(Combate.FilaDe(e) == 'cd' and 'CD' or 'Rot.')
            if e.tipo == 'hechizo' or e.tipo == 'efecto' then
                f.duracion:SetChecked(e.tiempo or e.falta)
                f.duracion:Show()
            else
                f.duracion:Hide()
            end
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
    ventana.enBarra:SetText('En la barra: ' .. #lista .. (#lista > FILAS and '  (rueda: ver más)' or ''))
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
        'Arrastra aquí un hechizo del libro, una pieza puesta o un objeto de las bolsas. Para ordenar, arrastra una fila. Cada especialización guarda su barra.')
    guia:SetWidth(404)
    guia:SetJustifyH('LEFT')
    ventana.enBarra = Texto(ventana, 'GameFontNormalSmall', 18, -82)
    local columna = Texto(ventana, 'GameFontNormalSmall', 0, -82, 'Duración')
    columna:ClearAllPoints()
    columna:SetPoint('TOP', ventana, 'TOPRIGHT', -151, -82)
    local fila = Texto(ventana, 'GameFontNormalSmall', 0, -82, 'Fila')
    fila:ClearAllPoints()
    fila:SetPoint('TOP', ventana, 'TOPRIGHT', -188, -82)
    ventana.filas, ventana.iconos = {}, {}
    for i = 1, FILAS do ventana.filas[i] = CrearFila(i) end
    ventana.motor = CreateFrame('Frame', nil, ventana)
    local capa = CreateFrame('Frame', nil, ventana)
    capa:SetAllPoints()
    capa:SetFrameLevel(ventana:GetFrameLevel() + 8)
    ventana.marca = capa:CreateTexture(nil, 'OVERLAY')
    ventana.marca:SetTexture(1, 0.82, 0, 1)
    ventana.marca:SetWidth(408)
    ventana.marca:SetHeight(2)
    ventana.marca:Hide()
    Texto(ventana, 'GameFontNormalSmall', 18, -338, 'Para agregar (tus poderes, abalorios, piezas de usar y efectos tuyos)')
    for i = 1, COLUMNAS * FILAS_REJILLA do ventana.iconos[i] = CrearIcono(i) end

    -- Buscador; lo que todavía no aparezca se agrega con su nombre exacto
    Texto(ventana, 'GameFontHighlightSmall', 18, -468, 'Buscar para agregar:')
    local caja = Caja(ventana, 'DFPoderesNombre', 190)
    caja:SetPoint('TOPLEFT', 146, -462)
    ventana.caja = caja
    ventana.resultados = CrearResultados(caja)
    caja:SetScript('OnTextChanged', Buscado)
    caja:SetScript('OnEnterPressed', Escrito)
    caja:SetScript('OnEscapePressed', function(self)
        self:SetText('')
        self:ClearFocus()
        ventana.resultados:Hide()
    end)
    if DF.Herramientas.Borrador then DF.Herramientas.Borrador(caja) end
    ventana:SetScript('OnHide', function() ventana.resultados:Hide() end)
    local agregar = DF.Herramientas.BotonTexto(ventana, 'Agregar', 80, Escrito)
    agregar:SetPoint('TOPLEFT', 346, -461)
    local combate = CreateFrame('CheckButton', nil, ventana, 'UICheckButtonTemplate')
    combate:SetWidth(24)
    combate:SetHeight(24)
    combate:SetPoint('BOTTOMLEFT', 14, 11)
    combate:SetScript('OnClick', function(self) Combate.Cambiar('soloCombate', self:GetChecked() and true or false) end)
    local rotulo = ventana:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    rotulo:SetPoint('LEFT', combate, 'RIGHT', 2, 0)
    rotulo:SetText('Visible solo en combate (desmarcado: siempre)')
    ventana:SetScript('OnShow', function() combate:SetChecked(Combate.Ajustes().soloCombate) end)
    ventana.combate = combate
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
