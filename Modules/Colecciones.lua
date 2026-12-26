-- Ventana de monturas y mascotas de compañía, como el diario de Retail: lista con buscador a la
-- izquierda, el modelo a la derecha y abajo el botón para invocar o despedir. Se abre con su botón
-- del micromenú, con /monturas y /mascotas o con Mayús+P (también con mascota de combate fuera: a
-- ella se llega con el botón de abajo, su pestaña de Personaje o el menú de su retrato).
-- Se puede quitar este archivo: las monturas vuelven a la ventana clásica del juego.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = DF.Herramientas

local Col = {}
DF.Colecciones = Col

BINDING_HEADER_RETAILUI = 'Retail UI'
BINDING_NAME_RETAILUI_COLECCIONES = 'Monturas y mascotas'

local ANCHO, ALTO = 700, 540
local ANCHO_LISTA = 272
local FILAS, FILA_ALTO = 10, 41
local GIRO = 0.4                       -- el modelo, un poco de lado
local TIPOS = {
    { 'MOUNT', 'Monturas', ver = 'Montar', quitar = 'Desmontar', icono = 'Interface\\Icons\\Ability_Mount_RidingHorse',
        vacio = 'Aún no tienes monturas.' },
    { 'CRITTER', 'Mascotas', ver = 'Invocar', quitar = 'Despedir', icono = 'Interface\\Icons\\INV_Box_PetCarrier_01',
        vacio = 'Aún no tienes mascotas de compañía.' },
}

local f
local tipo = 'MOUNT'
local elegida = {}                     -- hechizo elegido de cada tipo (el número cambia al aprender otra)
local lista = {}                       -- lo que pasa el buscador
local buscado = ''

local function Datos(t)
    for _, d in ipairs(TIPOS) do
        if d[1] == (t or tipo) then return d end
    end
end

local function Combate() return InCombatLockdown and InCombatLockdown() end
local function Sonido(s) if PlaySound then PlaySound(s) end end

-- Sin mayúsculas ni tildes, para buscar
local TILDES = { ['á'] = 'a', ['é'] = 'e', ['í'] = 'i', ['ó'] = 'o', ['ú'] = 'u', ['ü'] = 'u', ['ñ'] = 'n',
    ['Á'] = 'a', ['É'] = 'e', ['Í'] = 'i', ['Ó'] = 'o', ['Ú'] = 'u', ['Ü'] = 'u', ['Ñ'] = 'n' }
local function Llano(t)
    return (tostring(t or ''):lower():gsub('\195[\128-\191]', TILDES))
end

-----------------------------------
-- Datos del juego

local function Companero(i)
    local criatura, nombre, hechizo, icono, fuera = GetCompanionInfo(tipo, i)
    if not nombre then return end
    return { indice = i, criatura = criatura, nombre = nombre, hechizo = hechizo, icono = icono, fuera = fuera and true }
end

local function Leer()
    lista = {}
    local total = GetNumCompanions(tipo) or 0
    local quiero = Llano(buscado)
    for i = 1, total do
        local c = Companero(i)
        if c and (quiero == '' or Llano(c.nombre):find(quiero, 1, true)) then lista[#lista + 1] = c end
    end
    return total
end

-- El elegido; si no está en la lista, el que está fuera o el primero
local function Elegido()
    local fuera
    for _, c in ipairs(lista) do
        if c.hechizo == elegida[tipo] then return c end
        if c.fuera then fuera = fuera or c end
    end
    local c = fuera or lista[1]
    if c then elegida[tipo] = c.hechizo end
    return c
end

-- Invoca, o despide el que ya está fuera
function Col.Usar(c)
    if not c then return end
    if c.fuera then
        DismissCompanion(tipo)
    elseif tipo == 'MOUNT' and Combate() then
        H.Aviso('No puedes montar en combate.')
    else
        CallCompanion(tipo, c.indice)
    end
end

-- La mascota de combate: su pestaña de Personaje; sin ese archivo, la ventana del juego
local function MascotaCombate()
    if DF.PersonajeMascota and DF.Personaje.Activo() then
        DF.PersonajeMascota.Abrir()
    elseif DF.Personaje and DF.Personaje.Activo() then
        DF.Personaje.Clasica('PetPaperDollFrame')
    else
        ToggleCharacter('PetPaperDollFrame')
    end
end

-----------------------------------
-- Pintar

local function Ayuda(self)
    if not self.hechizo then return end
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    GameTooltip:SetHyperlink('spell:' .. self.hechizo)
    GameTooltip:Show()
end

local function SinAyuda() GameTooltip:Hide() end

local function PintarFilas()
    local barra = f.desplazar
    FauxScrollFrame_Update(barra, #lista, FILAS, FILA_ALTO)
    local desde = FauxScrollFrame_GetOffset(barra) or 0
    for i, b in ipairs(f.filas) do
        local c = lista[desde + i]
        b.dato = c
        b.hechizo = c and c.hechizo
        if c then
            b.icono:SetTexture(c.icono)
            b.nombre:SetText(c.nombre)
            if c.hechizo == elegida[tipo] then b.marca:Show() else b.marca:Hide() end
            if c.fuera then
                b.fuera:Show()
                b.nombre:SetTextColor(0.25, 1, 0.25)
            else
                b.fuera:Hide()
                b.nombre:SetTextColor(1, 0.82, 0)
            end
            b:Show()
        else
            b:Hide()
        end
    end
end

-- A qué escala y altura se pone de entrada el modelo, por criatura (Datos\ColeccionesEncuadre.lua):
-- solo las mascotas sin cámara propia. Las demás y las monturas, como las pone el juego
local function Propio(criatura, t)
    return t == 'CRITTER' and DF.ColeccionesEncuadre and DF.ColeccionesEncuadre[criatura] or nil
end

function Col.Encuadre(criatura, t)
    local e = Propio(criatura, t)
    if e then return e[1], e[2] end
    return 1, 0
end

-- Algunas piden acercarse o subirse más de lo que se deja en el personaje
function Col.Limites(m)
    m.maxZoom, m.maxMover = 10, 5
end

-----------------------------------
-- El modelo, para la ventana y la vista previa. Un marco por criatura, que se reutiliza, y siempre el
-- mismo camino: posición a cero, cargar y, ya cargado, el encuadre. El juego encuadra al cargar contando
-- la posición que tenga el marco: con un solo marco, cada mascota heredaba la de la anterior
local PACIENCIA = 2 -- sin archivo pasado este tiempo, se encuadra igual
-- La primera vez que un marco carga su modelo, el archivo aún no está y el juego puede no hacer caso
-- del encuadre: las que lo llevan se cargan una segunda vez, ya en memoria, este rato después
local REPASO = 0.3

local function ACero(m)
    if m.SetModelScale then m:SetModelScale(1) end
    local P = DF.PersonajeModelo
    if P then
        P.Reiniciar(m) -- también su estado, para que no reponga lo de antes
    else
        m:SetPosition(0, 0, 0)
        m:SetFacing(0)
        m.rotation = 0
    end
end

-- Lo que se haya movido con la rueda o arrastrando mientras cargaba se suma al encuadre
-- («antes»: lo movido durante la primera carga, si hubo dos)
local function Encuadrar(m, criatura, t, antes)
    local escala, alto = Col.Encuadre(criatura, t)
    local giro = GIRO + (tonumber(m.rotation) or 0) + antes.giro
    if m.SetModelScale then m:SetModelScale(escala) end
    local P = DF.PersonajeModelo
    if P then
        local z, lado, h = P.Estado(m)
        lado = lado + antes.lado
        P.Reiniciar(m, z + antes.acercar, alto + h + antes.alto)
        if lado ~= 0 then P.Mover(m, lado, 0) end
    else
        m:SetPosition(0, 0, alto)
    end
    m.rotation = giro
    m:SetFacing(giro)
end

-- ¿Conoce el cliente la criatura? Con SetCreature solo dibuja las que tiene en su caché, y GetModel no
-- sirve para saberlo. Un tooltip oculto de la unidad sí: si queda visible, la conoce (idea de _NPCScan).
-- Al preguntar por una que no conoce puede que la pida al servidor: solo para la que se abre
local sonda
function Col.Conoce(criatura)
    if not sonda then
        sonda = CreateFrame('GameTooltip', 'DFColeccionesSonda')
        sonda.nombre = sonda:CreateFontString()
        sonda:AddFontStrings(sonda.nombre, sonda:CreateFontString())
    end
    sonda:SetOwner(WorldFrame, 'ANCHOR_NONE')
    sonda:SetHyperlink(string.format('unit:0xF5300%05X000000', criatura))
    local si = sonda:IsShown() and true or false
    local nombre = si and sonda.nombre:GetText() or nil
    sonda:Hide()
    return si, nombre
end

local CADA, LIMITE = 0.5, 5 -- cada cuánto se vuelve a preguntar y hasta cuándo

-- El icono grande y el aviso, mientras no hay modelo
local function SinModelo(padre)
    local s = CreateFrame('Frame', nil, padre)
    s:SetAllPoints()
    s:SetFrameLevel(padre:GetFrameLevel() + 3) -- por encima de los fondos
    s.icono = s:CreateTexture(nil, 'ARTWORK')
    s.icono:SetWidth(96); s.icono:SetHeight(96)
    s.icono:SetPoint('CENTER', 0, 20)
    s.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    s.aviso = s:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    s.aviso:SetPoint('TOP', s.icono, 'BOTTOM', 0, -14)
    s.aviso:SetWidth(240)
    s:Hide()
    return s
end

-- «padre» es el recuadro y «preparar» coloca en él cada marco nuevo
function Col.Visor(padre, preparar)
    local v = { marcos = {}, sinModelo = SinModelo(padre) }
    local sin = v.sinModelo
    local conductor = CreateFrame('Frame', nil, padre) -- el que espera a que cargue
    v.conductor = conductor

    -- Deja sin hacer lo pendiente; la próxima vez se carga de nuevo
    function v:Olvidar()
        conductor:SetScript('OnUpdate', nil)
        self.criatura = nil
    end
    function v:Ocultar()
        self:Olvidar()
        sin:Hide()
        if self.modelo then self.modelo:Hide() end
    end
    conductor:SetScript('OnHide', function() v:Olvidar() end)

    function v:Mostrar(criatura, t, icono)
        self:Olvidar()
        local m = self.marcos[criatura]
        if not m then
            -- DressUpModel, el mismo tipo que usa el juego para las monturas y mascotas
            m = CreateFrame('DressUpModel', nil, padre)
            preparar(m)
            m:SetFrameLevel(sin:GetFrameLevel() + 2)
            Col.Limites(m)
            if DF.PersonajeModelo then DF.PersonajeModelo.Enganchar(m) end
            self.marcos[criatura] = m
        end
        if self.modelo and self.modelo ~= m then self.modelo:Hide() end
        self.modelo, self.criatura, m.criatura = m, criatura, criatura
        m:SetAlpha(0) -- para que no se vea el salto
        m:Show()
        ACero(m)
        sin.icono:SetTexture(icono or 'Interface\\Icons\\INV_Misc_QuestionMark')
        local cargado, pasado, turno = false, 0, 0
        local antes = { acercar = 0, lado = 0, alto = 0, giro = 0 }
        local segunda = false
        local repasar = Propio(criatura, t) and not m.repasado
        local function Cargar()
            sin:Hide()
            ACero(m)
            m:SetCreature(criatura) -- como la ventana del juego, sin ClearModel antes
            cargado, pasado = false, 0
            conductor:SetScript('OnUpdate', function(_, tiempo)
                pasado = pasado + (tiempo or 0)
                if cargado then -- un fotograma después de tener archivo
                    if repasar and not segunda then
                        if pasado < REPASO then return end
                        segunda = true
                        -- Se guarda lo que se haya movido: ACero lo borra
                        local P = DF.PersonajeModelo
                        if P then antes.acercar, antes.lado, antes.alto = P.Estado(m) end
                        antes.giro = tonumber(m.rotation) or 0
                        Cargar()
                        return
                    end
                    Encuadrar(m, criatura, t, antes)
                    if segunda then m.repasado = true end
                    m:SetAlpha(1)
                    conductor:SetScript('OnUpdate', nil)
                    return
                end
                local ruta = m.GetModel and m:GetModel()
                -- GetModel no siempre lo dice: pasado un tiempo se encuadra igual
                cargado = (ruta and ruta ~= '') or pasado >= (segunda and REPASO or PACIENCIA)
                if cargado and repasar and not segunda then pasado = 0 end
            end)
        end
        if Col.Conoce(criatura) then
            Cargar()
        else
            sin.aviso:SetText('Buscando el modelo...')
            sin:Show()
            conductor:SetScript('OnUpdate', function(_, tiempo)
                pasado, turno = pasado + (tiempo or 0), turno + (tiempo or 0)
                if turno < CADA then return end
                turno = 0
                if Col.Conoce(criatura) then
                    Cargar()
                elseif pasado >= LIMITE then
                    sin.aviso:SetText('Tu cliente aún no conoce este modelo.')
                    conductor:SetScript('OnUpdate', nil)
                end
            end)
        end
        return m
    end
    return v
end

-- El modelo solo se vuelve a cargar si cambia (así no se reinicia su animación a cada aviso)
local function PintarModelo(c)
    if not c then
        f.visor:Ocultar()
    elseif f.visor.criatura ~= c.criatura then
        f.modelo = f.visor:Mostrar(c.criatura, tipo, c.icono)
    end
end

local function PintarDetalle(c)
    local d = Datos()
    f.ficha.hechizo = c and c.hechizo
    if c then
        f.ficha:Show()
        f.ficha.icono:SetTexture(c.icono)
        f.nombre:SetText(c.nombre)
        f.usar:SetText(c.fuera and d.quitar or d.ver)
        if not c.fuera and tipo == 'MOUNT' and Combate() then f.usar:Disable() else f.usar:Enable() end
    else
        f.ficha:Hide()
        f.nombre:SetText('')
        f.usar:SetText(d.ver)
        f.usar:Disable()
    end
    PintarModelo(c)
end

local function PintarPestanas()
    local pintar = DF.Guia and DF.Guia.PintarPestana
    for i, p in ipairs(f.pestanas) do
        local activa = TIPOS[i][1] == tipo
        if pintar and p.texto then
            pintar(p, activa)
        elseif activa then
            p:LockHighlight()
        else
            p:UnlockHighlight()
        end
    end
end

function Col.Actualizar()
    if not (f and f:IsShown()) then return end
    local d = Datos()
    local total = Leer()
    local c = Elegido()
    f.titulo:SetText(d[2])
    f.cuenta:SetText(d[2] .. ': |cffffffff' .. total .. '|r')
    if #lista == 0 then
        f.vacio:SetText(total == 0 and d.vacio or 'Nada coincide con la búsqueda.')
        f.vacio:Show()
    else
        f.vacio:Hide()
    end
    if f.retrato then SetPortraitToTexture(f.retrato, d.icono) end
    if HasPetUI and HasPetUI() then f.combate:Show() else f.combate:Hide() end
    PintarFilas()
    PintarDetalle(c)
    PintarPestanas()
end

function Col.Elegir(otroTipo)
    if otroTipo and otroTipo ~= tipo then
        tipo = otroTipo
        if f then
            FauxScrollFrame_SetOffset(f.desplazar, 0)
            local barra = _G[f.desplazar:GetName() .. 'ScrollBar']
            if barra then barra:SetValue(0) end
        end
    end
    Col.Actualizar()
end

-----------------------------------
-- La ventana

local function Fila(i)
    local b = CreateFrame('Button', nil, f.izquierda)
    b:SetWidth(ANCHO_LISTA - 34); b:SetHeight(FILA_ALTO - 2)
    b:SetPoint('TOPLEFT', 6, -6 - (i - 1) * FILA_ALTO)
    b:SetFrameLevel(f.izquierda:GetFrameLevel() + 2)
    H.MaterialFino(b)
    b.icono = b:CreateTexture(nil, 'ARTWORK')
    b.icono:SetWidth(31); b.icono:SetHeight(31)
    b.icono:SetPoint('LEFT', 4, 0)
    b.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.fuera = b:CreateTexture(nil, 'OVERLAY')
    b.fuera:SetTexture('Interface\\Buttons\\UI-CheckBox-Check')
    b.fuera:SetWidth(22); b.fuera:SetHeight(22)
    b.fuera:SetPoint('BOTTOMRIGHT', b.icono, 'BOTTOMRIGHT', 6, -5)
    b.nombre = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    b.nombre:SetPoint('LEFT', b.icono, 'RIGHT', 8, 0)
    b.nombre:SetPoint('RIGHT', -6, 0)
    b.nombre:SetJustifyH('LEFT')
    b.marca = b:CreateTexture(nil, 'ARTWORK')
    b.marca:SetTexture('Interface\\QuestFrame\\UI-QuestLogTitleHighlight')
    b.marca:SetBlendMode('ADD')
    b.marca:SetVertexColor(0.3, 0.55, 1)
    b.marca:SetPoint('TOPLEFT', 3, -3)
    b.marca:SetPoint('BOTTOMRIGHT', -3, 3)
    b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
    b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    b:RegisterForDrag('LeftButton')
    b:SetScript('OnClick', function(self, boton)
        if not self.dato then return end
        elegida[tipo] = self.dato.hechizo
        if boton == 'RightButton' then Col.Usar(self.dato) else Sonido('igMainMenuOptionCheckBoxOn') end
        Col.Actualizar()
    end)
    b:SetScript('OnDoubleClick', function(self) Col.Usar(self.dato) end)
    -- A la barra de acción, como desde la ventana del juego
    b:SetScript('OnDragStart', function(self)
        if self.dato and PickupCompanion and not Combate() then PickupCompanion(tipo, self.dato.indice) end
    end)
    b:SetScript('OnEnter', Ayuda)
    b:SetScript('OnLeave', SinAyuda)
    return b
end

local function Pestana(i)
    local nombre, texto = 'DFColeccionesPestana' .. i, TIPOS[i][2]
    local p
    if DF.Guia and DF.Guia.PintarPestana then
        -- Las mismas pestañas de abajo que la guía de aventuras
        p = CreateFrame('Button', nombre, f)
        p:SetFrameLevel(math.max(1, f:GetFrameLevel() - 1))
        p.texto = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        p.texto:SetText(texto)
        p:SetWidth(100)
        p.i = p:CreateTexture(nil, 'BACKGROUND'); p.i:SetPoint('BOTTOMLEFT'); p.i:SetWidth(35)
        p.d = p:CreateTexture(nil, 'BACKGROUND'); p.d:SetPoint('BOTTOMRIGHT'); p.d:SetWidth(37)
        p.c = p:CreateTexture(nil, 'BACKGROUND')
        p.c:SetPoint('BOTTOMLEFT', p.i, 'BOTTOMRIGHT'); p.c:SetPoint('BOTTOMRIGHT', p.d, 'BOTTOMLEFT')
    else
        p = H.BotonTexto(f, texto, 100)
    end
    if i == 1 then
        p:SetPoint('TOPLEFT', f, 'BOTTOMLEFT', 19, 2)
    else
        p:SetPoint('TOPLEFT', f.pestanas[i - 1], 'TOPRIGHT', p.texto and -16 or 2, 0)
    end
    p:SetScript('OnClick', function()
        Sonido('igCharacterInfoTab')
        Col.Elegir(TIPOS[i][1])
    end)
    return p
end

local function Buscador()
    local e = CreateFrame('EditBox', 'DFColeccionesBuscar', f, 'InputBoxTemplate')
    e:SetAutoFocus(false)
    e:SetHeight(20); e:SetWidth(ANCHO_LISTA - 8)
    e:SetPoint('TOPLEFT', 16, -60)
    e.pista = e:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
    e.pista:SetPoint('LEFT', 2, 0)
    e.pista:SetText('Buscar')
    e:SetScript('OnTextChanged', function(self)
        buscado = self:GetText() or ''
        if buscado == '' then self.pista:Show() else self.pista:Hide() end
        FauxScrollFrame_SetOffset(f.desplazar, 0)
        Col.Actualizar()
    end)
    e:SetScript('OnEscapePressed', function(self) self:SetText(''); self:ClearFocus() end)
    e:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    if DF.Herramientas.Borrador then DF.Herramientas.Borrador(e, { pista = e.pista }) end
    return e
end

local function BotonAccion(texto, ancho, alClic)
    local B = DF.Buscador
    if B and B.BotonRojo then return B.BotonRojo(f, texto, ancho, alClic) end
    return H.BotonTexto(f, texto, ancho, alClic)
end

local function Crear()
    if f then return f end
    f = CreateFrame('Frame', 'DFColecciones', UIParent)
    f:SetWidth(ANCHO); f:SetHeight(ALTO)
    f:SetFrameStrata('HIGH')
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart', function(self) self:StartMoving() end)
    f:SetScript('OnDragStop', function(self) self:StopMovingOrSizing() end)
    f:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 16, -104)
    f.retrato = H.Material(f, true)
    tinsert(UISpecialFrames, 'DFColecciones')

    f.cuenta = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    f.cuenta:SetPoint('TOPLEFT', 70, -34)

    f.izquierda = CreateFrame('Frame', nil, f)
    f.izquierda:SetPoint('TOPLEFT', 8, -86)
    f.izquierda:SetPoint('BOTTOMLEFT', 8, 34)
    f.izquierda:SetWidth(ANCHO_LISTA)
    H.Interior(f.izquierda)
    f.desplazar = CreateFrame('ScrollFrame', 'DFColeccionesDesplazar', f.izquierda, 'FauxScrollFrameTemplate')
    f.desplazar:SetPoint('TOPLEFT', 4, -5)
    f.desplazar:SetPoint('BOTTOMRIGHT', -26, 5)
    f.desplazar:SetScript('OnVerticalScroll', function(self, valor)
        FauxScrollFrame_OnVerticalScroll(self, valor, FILA_ALTO, PintarFilas)
    end)
    H.FondoBarra(f.desplazar)
    f.filas = {}
    for i = 1, FILAS do f.filas[i] = Fila(i) end
    f.vacio = f.izquierda:CreateFontString(nil, 'OVERLAY', 'GameFontDisable')
    f.vacio:SetPoint('TOP', 0, -40)
    f.vacio:SetWidth(ANCHO_LISTA - 40)

    f.derecha = CreateFrame('Frame', nil, f)
    f.derecha:SetPoint('TOPLEFT', ANCHO_LISTA + 14, -60)
    f.derecha:SetPoint('BOTTOMRIGHT', -8, 34)
    H.Interior(f.derecha, true)

    f.visor = Col.Visor(f.derecha, function(m)
        m:SetPoint('TOPLEFT', 6, -60)
        m:SetPoint('BOTTOMRIGHT', -6, 6)
    end)

    f.ficha = CreateFrame('Button', nil, f.derecha)
    f.ficha:SetWidth(40); f.ficha:SetHeight(40)
    f.ficha:SetPoint('TOPLEFT', 12, -12)
    f.ficha.icono = f.ficha:CreateTexture(nil, 'ARTWORK')
    f.ficha.icono:SetAllPoints()
    f.ficha.icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.ficha:SetScript('OnEnter', Ayuda)
    f.ficha:SetScript('OnLeave', SinAyuda)
    f.nombre = f.derecha:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    f.nombre:SetPoint('LEFT', f.ficha, 'RIGHT', 10, 0)
    f.nombre:SetPoint('RIGHT', f.derecha, 'RIGHT', -12, 0)
    f.nombre:SetJustifyH('LEFT')

    f.usar = BotonAccion('Montar', 150, function()
        Col.Usar(Elegido())
    end)
    f.usar:SetPoint('BOTTOM', f.derecha, 'BOTTOM', 0, -28)
    -- La mascota de combate (cazador, brujo...) está en Personaje
    f.combate = BotonAccion('Mascota de combate', 160, function()
        f:Hide()
        MascotaCombate()
    end)
    f.combate:SetPoint('BOTTOMRIGHT', f, 'BOTTOMRIGHT', -8, 6)

    -- Título y X por encima del borde de metal
    f.arriba = CreateFrame('Frame', nil, f)
    f.arriba:SetAllPoints()
    f.arriba:SetFrameLevel(f:GetFrameLevel() + 12)
    f.titulo = f.arriba:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    f.titulo:SetPoint('TOPLEFT', 58, -6)
    f.titulo:SetPoint('TOPRIGHT', -24, -6)
    f.cerrar = CreateFrame('Button', nil, f.arriba, 'UIPanelCloseButton')
    f.cerrar:SetPoint('TOPRIGHT', 4, 4)
    f.cerrar:SetScript('OnClick', function() f:Hide() end)

    f.pestanas = {}
    for i = 1, #TIPOS do f.pestanas[i] = Pestana(i) end
    f.buscar = Buscador()

    f:SetScript('OnShow', function()
        Sonido('igCharacterInfoOpen')
        f.visor:Olvidar() -- el juego suelta el modelo al ocultarlo
        Col.Actualizar()
    end)
    f:SetScript('OnHide', function() Sonido('igCharacterInfoClose') end)
    for _, e in ipairs({ 'COMPANION_UPDATE', 'COMPANION_LEARNED', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED' }) do
        f:RegisterEvent(e)
    end
    f:SetScript('OnEvent', function(_, evento)
        if evento == 'PLAYER_REGEN_DISABLED' and f:IsShown() and tipo == 'MOUNT' then
            -- Todavía no cuenta como combate al llegar el aviso
            local c = Elegido()
            if c and not c.fuera then f.usar:Disable() end
            return
        end
        Col.Actualizar()
    end)
    f:Hide()
    return f
end

Col.Ventana = function() return f end

-- Sin tipo, abre o cierra; con tipo ('MOUNT' o 'CRITTER'), abre en esa pestaña y la cierra si ya
-- estaba en ella
function Col.Alternar(otroTipo)
    Crear()
    if f:IsShown() and (not otroTipo or otroTipo == tipo) then f:Hide() return end
    if otroTipo then Col.Elegir(otroTipo) end
    f:Show()
end

-- La usa la tecla de Bindings.xml
RetailUIColecciones = function() Col.Alternar() end

SLASH_DFMONTURAS1 = '/monturas'
SLASH_DFMONTURAS2 = '/colecciones'
SlashCmdList['DFMONTURAS'] = function() Col.Alternar('MOUNT') end
SLASH_DFMASCOTAS1 = '/mascotas'
SlashCmdList['DFMASCOTAS'] = function() Col.Alternar('CRITTER') end

-----------------------------------
-- Mayús+P del juego (la pestaña de mascota) abre siempre esta ventana, con o sin mascota de combate
if DF.Personaje and DF.Personaje.Teclas then
    local porTecla
    DF.Personaje.Teclas.PetPaperDollFrame = function()
        porTecla = GetTime()
        Col.Alternar()
    end
    -- «Mascota» en el menú del retrato pasa por el mismo camino que la tecla: se deshace lo que
    -- acaba de abrir o cerrar, y queda solo la mascota de combate
    if hooksecurefunc and UnitPopup_OnClick then
        hooksecurefunc('UnitPopup_OnClick', function(self)
            if not (self and self.value == 'PET_PAPERDOLL' and porTecla == GetTime()) then return end
            porTecla = nil
            Col.Alternar()
            -- Con PersonajeMascota.lua, su enganche ya abrió la pestaña
            if not DF.PersonajeMascota then DF.Personaje.Clasica('PetPaperDollFrame') end
        end)
    end
end

-- Si Mayús+P está libre, se pone una vez por sesión (no quita ninguna tecla)
local espera = CreateFrame('Frame')
Col.Espera = espera
espera:RegisterEvent('PLAYER_ENTERING_WORLD')
espera:RegisterEvent('PLAYER_REGEN_ENABLED')
espera:SetScript('OnEvent', function(self)
    if Combate() then return end
    local juego = GetCurrentBindingSet and GetCurrentBindingSet()
    if juego ~= 1 and juego ~= 2 then return end
    local otra = GetBindingAction('SHIFT-P')
    if (not otra or otra == '') and not GetBindingKey('RETAILUI_COLECCIONES')
        and SetBinding('SHIFT-P', 'RETAILUI_COLECCIONES') then
        SaveBindings(juego)
    end
    self:UnregisterAllEvents()
end)

-----------------------------------
-- Botón del micromenú: Modules\micromenu.lua lo coloca entre el buscador de grupo y JcJ (el sitio
-- del botón de colecciones de Retail). Sin las barras de Retail no se ve.
local boton = CreateFrame('Button', 'RetailUIColeccionesMicroButton', UIParent)
boton.atlasMicro = 'collections'
boton:SetWidth(28); boton:SetHeight(36)
boton:SetNormalTexture('Interface\\Buttons\\UI-MicroButton-Abilities-Up')
boton:SetPushedTexture('Interface\\Buttons\\UI-MicroButton-Abilities-Down')
boton:SetDisabledTexture('Interface\\Buttons\\UI-MicroButton-Abilities-Disabled')
boton:SetHighlightTexture('Interface\\Buttons\\UI-MicroButton-Hilight')
boton:SetScript('OnClick', function() Col.Alternar() end)
boton:SetScript('OnEnter', function(self)
    GameTooltip:SetOwner(self, 'ANCHOR_TOPLEFT')
    GameTooltip:SetText('Monturas y mascotas', 1, 1, 1)
    GameTooltip:AddLine('Tus monturas y mascotas de compañía.', 1, 0.82, 0, true)
    GameTooltip:Show()
end)
boton:SetScript('OnLeave', SinAyuda)
boton:Hide()
Col.Boton = boton
