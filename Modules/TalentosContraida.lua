-- Talentos contraídos: la ventana con el ancho del libro de una página. Se ve una cosa a la
-- vez y se cambia con los botones de arriba: cada rama, los glifos y (cazador) la mascota.
--  * La rama ocupa todo el ancho, con todos sus talentos.
--  * Abajo, las especializaciones y «Más...» con importar, exportar, copiar y compartir.
--  * Mirando a otro jugador, en vez de glifos (no se pueden leer) va su JcJ.
-- Usa el botón y la medida de Contraida.lua. Se puede quitar: queda siempre en grande.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Talentos = DF.Talentos
if not (Talentos and Talentos.Enganchar) then return end

local Corta = {}
DF.TalentosContraida = Corta

local ARRIBA, ALTO_NAV = 34, 26   -- fila de botones debajo del título
local ABAJO = 50                  -- fila de las especializaciones
-- De cada ventana (la tuya y la del inspeccionado): v.elegida, la página que se pulsó (false: la
-- rama con más puntos); v.deQuien, de quién es; v.puesta, la última disposición aplicada

-- La del inspeccionado se contrae aparte de las tuyas
local function Cual() return Talentos.EsInspeccion() and 'inspeccion' or nil end

function Corta.Activa()
    return DF.Contraida and DF.Contraida.Activa(Cual()) or false
end

-- Página que se ve: 1, 2, 3, 'glifos' o la de un módulo ('mascota'). Nada si está en grande
function Corta.Pagina()
    if not Corta.Activa() then return end
    local v = Talentos.Ventana()
    local elegida = v and v.elegida
    if elegida then
        for _, p in ipairs(Corta.Paginas()) do if p.clave == elegida then return elegida end end
    end
    local mejor, puntos = 1, -1
    for n = 1, 3 do
        local p = Talentos.Puntos(n, true)
        if p > puntos then mejor, puntos = n, p end
    end
    return mejor
end

-- Las que hay ahora. Los módulos agregan la suya con «pagina» en Talentos.Enganchar
function Corta.Paginas()
    local l = {}
    for n = 1, 3 do
        local nombre, icono = Talentos.Arbol(n)
        l[n] = { clave = n, texto = nombre or '?', icono = icono, puntos = Talentos.Puntos(n, true) }
    end
    local mirando = Talentos.Inspeccionando()
    if not mirando then
        l[#l + 1] = { clave = 'glifos', texto = 'Glifos', icono = 'Interface\\Icons\\INV_Inscription_Tradeskill01' }
    elseif DF.TalentosJcJ then
        l[#l + 1] = { clave = 'glifos', texto = 'JcJ', icono = 'Interface\\Icons\\INV_Jewelry_TrinketPVP_01' }
    end
    for _, m in ipairs(Talentos.Enganches()) do
        if m.pagina and m.pagina.Visible() then
            l[#l + 1] = { clave = m.pagina.clave, texto = m.pagina.texto, icono = m.pagina.icono }
        end
    end
    return l
end

function Corta.Ver(clave)
    Talentos.Ventana().elegida = clave
    Talentos.Refrescar()
end

local function CrearBoton(v, k)
    local b = CreateFrame('Button', nil, v)
    b:SetHeight(ALTO_NAV - 2)
    b:SetBackdrop({ bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
        tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(16); b.icono:SetHeight(16)
    b.icono:SetPoint('LEFT', 5, 0)
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.puntos = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    b.puntos:SetPoint('RIGHT', -6, 0)
    b.texto = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    b.texto:SetPoint('LEFT', b.icono, 'RIGHT', 4, 0)
    b.texto:SetPoint('RIGHT', b.puntos, 'LEFT', -2, 0)
    b.texto:SetHeight(12)
    b.texto:SetJustifyH('LEFT')
    b:SetScript('OnClick', function(self)
        if PlaySound then PlaySound('igCharacterInfoTab') end
        Corta.Ver(self.clave)
    end)
    b:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_TOP')
        GameTooltip:SetText(self.completo or '', 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript('OnLeave', function() GameTooltip:Hide() end)
    v.nav[k] = b
    return b
end

-- Las opciones que no caben abajo: abren lo mismo que sus botones de la ventana grande
local function MenuMas(v)
    local function Pulsar(boton)
        -- Un momento después: si no, el menú que se cierra se lleva el que se abre
        v.mas:SetScript('OnUpdate', function(self)
            self:SetScript('OnUpdate', nil)
            boton:GetScript('OnClick')(self)
        end)
    end
    local opciones = {
        { text = 'Talentos', isTitle = true, notCheckable = true },
        { text = 'Importar / Exportar', notCheckable = true, func = function() Pulsar(v.exportar) end },
    }
    if not Talentos.Inspeccionando() then
        opciones[#opciones + 1] = { text = 'Copiar de...', notCheckable = true, func = function() Pulsar(v.copiar) end }
    end
    opciones[#opciones + 1] = { text = 'Compartir', notCheckable = true, func = function() Pulsar(v.compartir) end }
    opciones[#opciones + 1] = { text = 'Cerrar', notCheckable = true, func = function() end }
    v.menuMas = v.menuMas or CreateFrame('Frame', 'DFTalentosMas' .. (Cual() or ''), v, 'UIDropDownMenuTemplate')
    EasyMenu(opciones, v.menuMas, v.mas, 0, 0, 'MENU')
end

local function Crear(v)
    if not DF.Contraida then return end
    v.nav = {}
    v.elegida, v.deQuien, v.puesta, v.menuMas = false, false, false, false
    v.contraer = DF.Contraida.Boton(v, v.cerrar, Cual())
    v.mas = DF.Herramientas.BotonTexto(v, 'Más...', 60, function() MenuMas(v) end,
        'Importar, exportar, copiar de otro personaje o compartir')
    v.mas:SetFrameLevel(v.panel:GetFrameLevel() + 2)
    v.mas:Hide()
end

-- Tamaño de la ventana, de los árboles y del panel; solo cuando cambia
local function Medir(v)
    if not v or not rawget(v, 'contraer') then return end
    local si = Corta.Activa()
    if v.puesta == si then return end
    v.puesta = si
    local ancho, alto = Talentos.MedidaGrande()
    if si then ancho, alto = DF.Contraida.Medida() end
    DF.Contraida.Medir(v, ancho, alto)
    v.contraer:Pintar()
    if si then
        local arriba = ARRIBA + ALTO_NAV + 2
        for _, a in ipairs(v.arboles) do
            Talentos.MedirArbol(a, ancho - 24, alto - arriba - ABAJO - 4)
            a:ClearAllPoints()
            a:SetPoint('TOPLEFT', 12, -arriba)
        end
        v.panel:ClearAllPoints()
        v.panel:SetPoint('TOPLEFT', 12, -arriba)
        v.panel:SetPoint('BOTTOMRIGHT', -12, ABAJO + 4)
        for g, b in ipairs(v.esp) do
            b:SetWidth(150)
            b:SetPoint('BOTTOMLEFT', v, 'BOTTOMLEFT', 12 + (g - 1) * 154, 12)
        end
        v.activar:SetWidth(110)
    else
        for _, a in ipairs(v.arboles) do Talentos.MedirArbol(a) end
        Talentos.ColocarGrande(v)
    end
    Talentos.ColocarGlifos(v, si)
end

-- Después de dibujar: qué se ve, los botones de arriba y los de abajo
local function Refrescar(v)
    if not rawget(v, 'contraer') then return end
    -- Al mirar a otro (o volver a los tuyos) se empieza por su rama principal
    local quien = Talentos.Inspeccionando() and (Talentos.GuidInspeccionado() or '?') or 'yo'
    if quien ~= v.deQuien then v.deQuien, v.elegida = quien, false end
    local si = Corta.Activa()
    if not si then
        for _, b in ipairs(v.nav) do b:Hide() end
        v.mas:Hide()
        v.exportar:Show(); v.compartir:Show()
        return
    end
    local pagina = Corta.Pagina()
    for n, a in ipairs(v.arboles) do if n == pagina then a:Show() else a:Hide() end end
    local rama = type(pagina) == 'number'
    if rama then v.panel:Hide() else v.panel:Show() end
    if pagina == 'glifos' then v.hojaGlifos:Show() else v.hojaGlifos:Hide() end
    -- Botones de arriba, repartidos en todo el ancho
    local ancho = DF.Contraida.Medida() - 24
    local paginas = Corta.Paginas()
    local cada = math.floor((ancho - (#paginas - 1) * 3) / #paginas)
    for k, p in ipairs(paginas) do
        local b = v.nav[k] or CrearBoton(v, k)
        b.clave = p.clave
        b.completo = p.texto .. (p.puntos and (': ' .. p.puntos .. ' puntos') or '')
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT', 12 + (k - 1) * (cada + 3), -ARRIBA)
        b:SetWidth(cada)
        b.icono:SetTexture(p.icono)
        b.texto:SetText(p.texto)
        b.puntos:SetText(p.puntos or '')
        if p.clave == pagina then
            b:SetBackdropBorderColor(1, 0.8, 0.2, 1); b:SetBackdropColor(0.3, 0.22, 0.02, 0.9)
        else
            b:SetBackdropBorderColor(0.45, 0.45, 0.5, 1); b:SetBackdropColor(0.06, 0.06, 0.07, 0.9)
        end
        b:Show()
    end
    for k = #paginas + 1, #v.nav do v.nav[k]:Hide() end
    -- Título corto: la especialización y los puntos que quedan
    local libres, vista = Talentos.Restantes()
    local mirando = Talentos.Inspeccionando()
    local _, nombre = Talentos.UnidadInspeccionada()
    v.clase:SetText(mirando and (nombre .. ': ' .. Talentos.NombreEsp(Talentos.Grupo()))
        or (Talentos.NombreEsp(Talentos.Grupo()) .. (Talentos.Grupo() == 1 and ' (Principal)' or ' (Secundaria)')))
    v.info:SetText('Disponibles: |cffffffff' .. libres .. '|r')
    -- Abajo: lo que no cabe va en «Más...»; Aprender y Cancelar, solo con puntos sin aprender
    v.exportar:Hide(); v.copiar:Hide(); v.compartir:Hide()
    v.mas:Show()
    if mirando then
        v.activos:SetText('')
        Talentos.OrdenarBotones({ v.copiarAMi, v.volver, v.mas })
        return
    end
    local M = DF.TalentosMascota
    local pendientes = (vista or 0) > 0 and Talentos.EsActivo() or (M and M.Visible() and M.Vista() > 0)
    for _, b in ipairs({ v.aprender, v.cancelar }) do if pendientes then b:Show() else b:Hide() end end
    if pendientes then
        v.activar:Hide()
        v.aprender:SetWidth(82); v.cancelar:SetWidth(78)
        Talentos.OrdenarBotones({ v.aprender, v.cancelar, v.mas })
    else
        Talentos.OrdenarBotones({ v.mas })
    end
end

function Talentos.Medir(v) Medir(v) end
Talentos.Enganchar({
    AlCrear = Crear,
    AlMostrar = function(v) v.elegida = false end, -- cada vez se abre por la rama principal
    AlMedir = Medir,
    AlRefrescar = Refrescar,
})

if DF.Contraida then
    local function Disponer()
        local v = Talentos.Ventana()
        if v then Medir(v); Talentos.Refrescar() end
    end
    DF.Contraida.Enganchar(function() Talentos.EnPropia(Disponer) end)
    DF.Contraida.Enganchar(function() Talentos.EnInspeccion(Disponer) end, 'inspeccion')
end
