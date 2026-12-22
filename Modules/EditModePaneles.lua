-- Modo edición de RetailUI: paneles de opciones de cada elemento.
-- Es parte de EditMode.lua (que se partió en varios archivos): lo que se comparte entre
-- archivos está en Editor.S (estado que cambia) y Editor.I (funciones y tablas).
local addon = select(2, ...)
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Editor = DF.EditMode
local S, I = Editor.S, Editor.I
local PorClave, FUENTES, Redondear, Rect, Marco, RectRegion = I.PorClave, I.FUENTES, I.Redondear, I.Rect, I.Marco, I.RectRegion
local Colocar, EscalaActual, FuenteMisiones, AplicarChat, PartesEstado, AplicarEstado = I.Colocar, I.EscalaActual, I.FuenteMisiones, I.AplicarChat, I.PartesEstado, I.AplicarEstado
local Aplicar, Guardar, AjustesAuras, ActualizarAuras, AjustesBarra, BarraActiva = I.Aplicar, I.Guardar, I.AjustesAuras, I.ActualizarAuras, I.AjustesBarra, I.BarraActiva
local ActualizarBarrasBlizzard, ActivarBarra, GARGOLAS, NOMBRE_GARGOLAS, EstiloGargolas, PonerGargolas = I.ActualizarBarrasBlizzard, I.ActivarBarra, I.GARGOLAS, I.NOMBRE_GARGOLAS, I.EstiloGargolas, I.PonerGargolas
local ActualizarTextos, CambiarEscala, Boton, Casilla, FONDO_DIALOGO, Deslizador = I.ActualizarTextos, I.CambiarEscala, I.Boton, I.Casilla, I.FONDO_DIALOGO, I.Deslizador
local AgregarAcciones = I.AgregarAcciones

-- Panel para los elementos sin opciones propias: solo las acciones
local function CrearPanelGeneral()
    local p = CreateFrame('Frame', 'DFEditModeGeneral', S.barra)
    p:SetWidth(760)
    p:SetHeight(44)
    p:SetPoint('TOP', S.barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('LEFT', 16, 0)
    AgregarAcciones(p)
    p.restablecer:ClearAllPoints()
    p.restablecer:SetPoint('RIGHT', -14, 0)
    p.raton = Casilla('DFEditModeGeneralRaton', p, 'Mostrar solo al pasar el ratón', function(v)
        local e = p.elemento
        if not e then return end
        S.db.barras[e.clave] = S.db.barras[e.clave] or {}
        S.db.barras[e.clave].raton = v or nil
        if not next(S.db.barras[e.clave]) then S.db.barras[e.clave] = nil end
    end)
    p.raton:SetPoint('LEFT', 330, 0)
    -- Solo para las bolsas: el número de huecos libres sobre la mochila
    p.huecos = Casilla('DFEditModeGeneralHuecos', p, 'Mostrar los huecos libres', function(v)
        if DF.Mochila and DF.Mochila.Cambiar then DF.Mochila.Cambiar('huecos', v) end
    end)
    p.huecos:SetPoint('TOPLEFT', 330, -36)
    -- Solo para los poderes de combate: elegir los de su barra
    p.elegir = Boton(p, 'Elegir poderes', 140, function()
        if DF.Combate and DF.Combate.Elegir then DF.Combate.Elegir() end
    end)
    p.elegir:SetPoint('LEFT', 330, 0)
    function p:Cargar(e)
        self.elemento = e
        self.titulo:SetText(e.nombre)
        if e.clave == 'combate_poderes' and DF.Combate and DF.Combate.Elegir then self.elegir:Show() else self.elegir:Hide() end
        if e.soloRaton then
            self.raton:SetChecked(AjustesBarra(e).raton)
            self.raton:Show()
        else
            self.raton:Hide()
        end
        local ajustes = e.clave == 'bags' and DF.Mochila and DF.Mochila.Ajustes and DF.Mochila.Ajustes()
        self.raton:ClearAllPoints()
        if ajustes then
            self:SetHeight(68)
            self.raton:SetPoint('TOPLEFT', 330, -10)
            self.huecos:SetChecked(ajustes.huecos ~= false)
            self.huecos:Show()
        else
            self:SetHeight(44)
            self.raton:SetPoint('LEFT', 330, 0)
            self.huecos:Hide()
        end
        self:RefrescarAcciones()
        self:Show()
    end
    p:Hide()
    S.panelGeneral = p
end

local function CrearPanelAuras()
    local p = CreateFrame('Frame', 'DFEditModeAuras', S.barra)
    p:SetWidth(760)
    p:SetHeight(104)
    p:SetPoint('TOP', S.barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)

    p.deslizadores = {
        Deslizador('DFEditModeAurasPorFila', p, 'Iconos por fila', 1, 20, 'porFila'),
        Deslizador('DFEditModeAurasFilas', p, 'Filas', 1, 6, 'filas'),
        Deslizador('DFEditModeAurasTamano', p, 'Tamaño', 16, 60, 'tamano'),
        Deslizador('DFEditModeAurasEspacio', p, 'Separación', 0, 20, 'espacio'),
    }
    for i, s in ipairs(p.deslizadores) do s:SetPoint('TOPLEFT', 20 + (i - 1) * 160, -44) end

    local function Opcion(nombre, texto, campo)
        return Casilla(nombre, p, texto, function(v)
            AjustesAuras(p.tipo)[campo] = v
            ActualizarAuras()
        end)
    end
    p.derecha = Opcion('DFEditModeAurasDerecha', 'Crecer hacia la derecha', 'derecha')
    p.derecha:SetPoint('TOPLEFT', 16, -72)
    p.arriba = Opcion('DFEditModeAurasArriba', 'Crecer hacia arriba', 'arriba')
    p.arriba:SetPoint('LEFT', p.derecha, 'RIGHT', 150, 0)
    -- Opción del juego: agrupa los beneficios de banda (como Palabra de poder: entereza) en un solo icono
    p.consolidar = Casilla('DFEditModeAurasConsolidar', p, 'Agrupar beneficios de banda (consolidados)', function(v)
        SetCVar('consolidateBuffs', v and '1' or '0')
        ActualizarAuras()
    end)
    p.consolidar:SetPoint('LEFT', p.arriba, 'RIGHT', 130, 0)
    AgregarAcciones(p)

    function p:Cargar(e)
        local a = AjustesAuras(e.auras)
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre)
        for _, s in ipairs(self.deslizadores) do
            s:SetValue(a[s.campo])
            s:Mostrar(a[s.campo])
        end
        self.derecha:SetChecked(a.derecha)
        self.arriba:SetChecked(a.arriba)
        if e.auras == 'buffs' then
            self.consolidar:SetChecked(GetCVar('consolidateBuffs') == '1')
            self.consolidar:Show()
        else
            self.consolidar:Hide()
        end
        self.cargando = false
        self.tipo = e.auras
        self:Show()
    end
    p:Hide()
    S.panelAuras = p
end

local FUENTE_NORMAL = 'Fonts\\FRIZQT__.TTF'
local listaAbierta

-- Lista desplegable: opciones = { { nombre, valor, ruta } }; ruta = letra con que se escribe el nombre
local function ListaOpciones(padre, ancho, prefijo, opciones, alElegir)
    local b = Boton(padre, '', ancho, nil)
    local lista = CreateFrame('Frame', nil, b)
    lista:SetFrameStrata('FULLSCREEN_DIALOG')
    lista:SetBackdrop(FONDO_DIALOGO)
    lista:SetWidth(ancho)
    lista:SetHeight(#opciones * 22 + 20)
    lista:SetPoint('TOP', b, 'BOTTOM', 0, 2)
    lista:EnableMouse(true)
    lista:Hide()
    b.lista = lista
    b.opciones = {}
    for i, op in ipairs(opciones) do
        local o = CreateFrame('Button', nil, lista)
        o:SetWidth(ancho - 24)
        o:SetHeight(22)
        o:SetPoint('TOPLEFT', 12, -10 - (i - 1) * 22)
        o:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        o.marca = o:CreateTexture(nil, 'OVERLAY')
        o.marca:SetTexture('Interface\\Buttons\\UI-CheckBox-Check')
        o.marca:SetWidth(16)
        o.marca:SetHeight(16)
        o.marca:SetPoint('LEFT', 0, 0)
        o.texto = o:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        o.texto:SetPoint('LEFT', 20, 0)
        if op.ruta ~= false then o.texto:SetFont(op.ruta or FUENTE_NORMAL, 14) end
        o.texto:SetText(op.nombre)
        o:SetScript('OnClick', function()
            lista:Hide()
            alElegir(op.valor)
        end)
        b.opciones[i] = o
    end
    b:SetScript('OnClick', function()
        if lista:IsShown() then
            lista:Hide()
        else
            if listaAbierta then listaAbierta:Hide() end
            lista:Show()
            listaAbierta = lista
        end
    end)
    function b:Poner(valor)
        local elegida = opciones[1]
        for i, op in ipairs(opciones) do
            if op.valor == valor then elegida = op end
        end
        for i, o in ipairs(self.opciones) do
            if opciones[i] == elegida then o.marca:Show() else o.marca:Hide() end
        end
        self:SetText(prefijo .. elegida.nombre .. '  v')
        local texto = self:GetFontString()
        if texto and elegida.ruta ~= false then
            local _, tam, banderas = texto:GetFont()
            texto:SetFont(elegida.ruta or FUENTE_NORMAL, tam or 12, banderas)
        end
    end
    b:SetScript('OnHide', function() lista:Hide() end)
    return b
end

-- Lista de tipos de letra: cada nombre se ve con su propia letra
local function ListaFuentes(padre, alElegir)
    local opciones = {}
    for i, f in ipairs(FUENTES) do
        opciones[i] = { nombre = f.nombre, valor = i > 1 and f.nombre or nil, ruta = f.ruta }
    end
    return ListaOpciones(padre, 210, 'Letra: ', opciones, alElegir)
end

-- Panel de las barras de experiencia y reputación
local function CrearPanelEstado()
    local p = CreateFrame('Frame', 'DFEditModeEstado', S.barra)
    p:SetWidth(760)
    p:SetHeight(108)
    p:SetPoint('TOP', S.barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)

    local function Ajuste(e)
        local c = S.db.estado[e.clave]
        if not c then
            local barras, texto = PartesEstado(e)
            local b = barras[#barras]
            local _, tam = texto and texto:GetFont()
            c = { ancho = Redondear(b:GetWidth()), alto = Redondear(b:GetHeight()), letra = Redondear(tam or 12) }
            S.db.estado[e.clave] = c
        end
        return c
    end
    local function Cambiar(campo)
        return function(v)
            local e = p.elemento
            if not e then return end
            Ajuste(e)[campo] = v
            AplicarEstado(e)
            Aplicar(e)
            -- Mientras el panel carga los deslizadores no se toca la otra barra
            if not p.cargando then
                Editor.IgualarEstado(e)
                Editor.JuntarEstado(e)
            end
            ActualizarTextos()
        end
    end
    p.ancho = Deslizador('DFEditModeEstadoAncho', p, 'Largo', 150, 1200, Cambiar('ancho'))
    p.ancho:SetPoint('TOPLEFT', 20, -44)
    p.alto = Deslizador('DFEditModeEstadoAlto', p, 'Alto', 4, 40, Cambiar('alto'))
    p.alto:SetPoint('TOPLEFT', 180, -44)
    p.letra = Deslizador('DFEditModeEstadoLetra', p, 'Tamaño de letra', 6, 24, Cambiar('letra'))
    p.letra:SetPoint('TOPLEFT', 340, -44)
    p.texto = ListaOpciones(p, 220, 'Texto: ', {
        { nombre = 'Al pasar el ratón', valor = 'raton', ruta = false },
        { nombre = 'Siempre visible', valor = 'siempre', ruta = false },
    }, function(valor)
        local e = p.elemento
        local c = Ajuste(e)
        c.texto = valor
        local _, texto = PartesEstado(e)
        if texto then
            if valor == 'siempre' then texto:Show() else texto:Hide() end
        end
        Editor.IgualarEstado(e)
        p:Cargar(e)
    end)
    p.texto:SetPoint('TOPLEFT', 500, -42)
    p.raton = Casilla('DFEditModeEstadoRaton', p, 'Mostrar solo al pasar el ratón', function(v)
        local e = p.elemento
        if not e then return end
        S.db.barras[e.clave] = v and { raton = true } or nil
        Editor.IgualarEstado(e)
    end)
    p.raton:SetPoint('TOPLEFT', 16, -76)
    AgregarAcciones(p)

    function p:Cargar(e)
        local barras, texto = PartesEstado(e)
        local b = barras[#barras]
        local c = S.db.estado[e.clave] or {}
        local _, tam = texto and texto:GetFont()
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre .. ': largo, alto y texto'
            .. (e.estado == 'rep' and ' (el nombre de la reputación)' or ''))
        local ancho = Redondear(c.ancho or (b and b:GetWidth()) or 500)
        local alto = Redondear(c.alto or (b and b:GetHeight()) or 10)
        local letra = Redondear(c.letra or tam or 12)
        self.ancho:SetValue(ancho)
        self.ancho:Mostrar(ancho)
        self.alto:SetValue(alto)
        self.alto:Mostrar(alto)
        self.letra:SetValue(letra)
        self.letra:Mostrar(letra)
        self.texto:Poner(c.texto or 'raton')
        self.raton:SetChecked(AjustesBarra(e).raton)
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    S.panelEstado = p
end

-- Panel de los marcos de unidad: qué texto se ve en la vida y en el poder
local function CrearPanelUnidad()
    local p = CreateFrame('Frame', 'DFEditModeUnidad', S.barra)
    p:SetWidth(760)
    p:SetHeight(80)
    p:SetPoint('TOP', S.barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)
    local opciones = {}
    for i, m in ipairs(DF.Textos and DF.Textos.MODOS or {}) do
        opciones[i] = { nombre = m.nombre, valor = m.valor, ruta = false }
    end
    local function Elegir(tipo)
        return function(valor)
            local e = p.elemento
            if not e or not DF.Textos then return end
            DF.Textos.Poner(e.clave, tipo, valor)
            p:Cargar(e)
        end
    end
    p.vida = ListaOpciones(p, 230, 'Vida: ', opciones, Elegir('vida'))
    p.vida:SetPoint('TOPLEFT', 20, -42)
    p.poder = ListaOpciones(p, 230, 'Poder: ', opciones, Elegir('poder'))
    p.poder:SetPoint('TOPLEFT', 260, -42)
    p.abreviar = Casilla('DFEditModeUnidadAbreviar', p, 'Abreviar números (24,5 K)', function(si)
        if not DF.Textos then return end
        DF.Textos.Ajustes().abreviar = si
        DF.Textos.ActualizarTodo()
    end)
    p.abreviar:SetPoint('TOPLEFT', 505, -41)
    p.copiar = Boton(p, 'Copiar a los demás marcos', 200, function()
        local e = p.elemento
        if not e or not DF.Textos then return end
        DF.Textos.CopiarATodos(e.clave)
        print('|cff1784d1Retail UI|r: el texto de ' .. e.nombre .. ' se copió a los demás marcos. Cada uno se puede seguir cambiando por separado.')
    end)
    p.copiar:SetPoint('TOPLEFT', 20, -72)
    p:SetHeight(104)
    AgregarAcciones(p)

    function p:Cargar(e)
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre .. ': texto de las barras de vida y de poder (maná, energía, ira o poder rúnico)')
        if DF.Textos then
            self.vida:Poner(DF.Textos.Modo(e.clave, 'vida'))
            self.poder:Poner(DF.Textos.Modo(e.clave, 'poder'))
            self.abreviar:SetChecked(DF.Textos.Ajustes().abreviar)
        end
        self:Show()
    end
    p:Hide()
    S.panelUnidad = p
end

-- Panel de los marcos de grupo y banda: tamaño de la ventana, de los cuadros y todas sus opciones
local function CrearPanelGrupos()
    local p = CreateFrame('Frame', 'DFEditModeGrupos', S.barra)
    p:SetWidth(760)
    p:SetHeight(238)
    p:SetPoint('TOP', S.barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -14)
    AgregarAcciones(p)

    local function Modo() return p.elemento and p.elemento.grupos end
    local function Cambiar(campo)
        return function(v)
            local m = Modo()
            if not m or not DF.Grupos or p.cargando then return end
            DF.Grupos.Cambiar(m, campo, v)
            ActualizarTextos()
        end
    end
    local function Medida(campo)
        return function(v)
            local m = Modo()
            if not m or not DF.Grupos then return end
            local c = DF.Grupos.Ajustes(m)
            local ancho, alto = c.ancho, c.alto
            if campo == 'ancho' then ancho = v else alto = v end
            local l, b, _, h = RectRegion(p.elemento)
            DF.Grupos.Medir(m, ancho, alto)
            if l then Colocar(p.elemento, l, b + h - Marco(p.elemento):GetHeight()) end
            Guardar(p.elemento)
            ActualizarTextos()
        end
    end

    p.activado = Casilla('DFEditModeGruposActivado', p, 'Activado', Cambiar('activado'))
    p.activado:SetPoint('TOPLEFT', 16, -34)

    -- Fila 1: tamaño de la ventana y de los cuadros
    p.ancho = Deslizador('DFEditModeGruposAncho', p, 'Ancho', 40, 1200, Medida('ancho'))
    p.ancho:SetPoint('TOPLEFT', 20, -84)
    p.alto = Deslizador('DFEditModeGruposAlto', p, 'Alto', 30, 1000, Medida('alto'))
    p.alto:SetPoint('TOPLEFT', 200, -84)
    p.cuadroAncho = Deslizador('DFEditModeGruposCuadroAncho', p, 'Ancho cuadro', 40, 200, Cambiar('cuadroAncho'))
    p.cuadroAncho:SetPoint('TOPLEFT', 380, -84)
    p.cuadroAlto = Deslizador('DFEditModeGruposCuadroAlto', p, 'Alto cuadro', 20, 120, Cambiar('cuadroAlto'))
    p.cuadroAlto:SetPoint('TOPLEFT', 560, -84)
    local nota = p:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
    nota:SetPoint('TOPLEFT', 20, -62)
    nota:SetText('Ventana: espacio que ocupa el marco (también con la esquina del recuadro) · Cuadro: tamaño de cada jugador')

    -- Listas
    p.orden = ListaOpciones(p, 200, 'Orden: ', {
        { nombre = 'Por grupo', valor = 'group', ruta = false },
        { nombre = 'Por rol', valor = 'role', ruta = false },
        { nombre = 'Alfabético', valor = 'alphabetical', ruta = false },
    }, function(v) Cambiar('orden')(v); p:Cargar(p.elemento) end)
    p.orden:SetPoint('TOPLEFT', 130, -32)
    p.textoVida = ListaOpciones(p, 220, 'Vida: ', {
        { nombre = 'Porcentaje', valor = 'perc', ruta = false },
        { nombre = 'Vida actual', valor = 'health', ruta = false },
        { nombre = 'Vida perdida', valor = 'losthealth', ruta = false },
        { nombre = 'Nada', valor = 'none', ruta = false },
    }, function(v) Cambiar('textoVida')(v); p:Cargar(p.elemento) end)
    p.textoVida:SetPoint('LEFT', p.orden, 'RIGHT', 8, 0)

    -- Casillas, en tres columnas
    local CASILLAS = {
        { 'horizontal', 'Grupos en horizontal' }, { 'juntos', 'Mantener los grupos juntos', 'banda' },
        { 'mascotas', 'Mostrar mascotas' }, { 'tanques', 'Tanques y asistentes principales', 'banda' },
        { 'poder', 'Barra de poder' }, { 'colorClase', 'Colores de clase' },
        { 'bordes', 'Bordes' }, { 'perjuicios', 'Perjuicios (no solo de jefes)' },
        { 'soloDisipables', 'Solo perjuicios que puedes quitar' }, { 'prediccion', 'Sanación entrante' },
        { 'amenaza', 'Resaltar a quien tiene la amenaza' },
        { 'raton', 'Mostrar solo al pasar el ratón', 'banda' },
    }
    p.casillas = {}
    for i, c in ipairs(CASILLAS) do
        local caja = Casilla('DFEditModeGrupos_' .. c[1], p, c[2], Cambiar(c[1]))
        caja.campo, caja.solo = c[1], c[3]
        p.casillas[#p.casillas + 1] = caja
    end
    local function Ordenar()
        local n = 0
        for _, caja in ipairs(p.casillas) do
            caja:ClearAllPoints()
            if not caja.solo or caja.solo == Modo() then
                local col, fila = n % 3, math.floor(n / 3)
                caja:SetPoint('TOPLEFT', 16 + col * 250, -128 - fila * 24)
                caja:Show()
                n = n + 1
            else
                caja:Hide()
            end
        end
    end

    function p:Cargar(e)
        self.elemento = e
        self.tipo = nil
        self.cargando = true
        self:RefrescarAcciones()
        local c = DF.Grupos and DF.Grupos.Ajustes(e.grupos)
        if e.grupos == 'grupo' then
            self.titulo:SetText('Marco de grupo (hasta 5 jugadores)')
        else
            self.titulo:SetText('Marco de banda')
        end
        if c then
            self.activado:SetChecked(c.activado)
            for _, d in ipairs({ 'ancho', 'alto', 'cuadroAncho', 'cuadroAlto' }) do
                self[d]:SetValue(c[d])
                self[d]:Mostrar(Redondear(c[d]))
            end
            self.orden:Poner(c.orden)
            self.textoVida:Poner(c.textoVida)
            for _, caja in ipairs(self.casillas) do caja:SetChecked(c[caja.campo]) end
        end
        Ordenar()
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    S.panelGrupos = p
end

local function CrearPanelMisiones()
    local p = CreateFrame('Frame', 'DFEditModeMisiones', S.barra)
    p:SetWidth(760)
    p:SetHeight(80)
    p:SetPoint('TOP', S.barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)
    p.titulo:SetText('Misiones: espacio que ocupan, tamaño y tipo de letra')

    local function Medida(campo)
        return function(v)
            local e = PorClave.quests
            if not S.db.misiones.ancho then
                local _, _, w, h = Rect(Marco(e)) -- el marco, sin el margen de las barras
                S.db.misiones.ancho, S.db.misiones.alto = Redondear(w), Redondear(h)
            end
            S.db.misiones[campo] = v
            if not S.db.marcos.quests then Guardar(e) end
            Aplicar(e)
            ActualizarTextos()
        end
    end
    p.ancho = Deslizador('DFEditModeMisionesAncho', p, 'Ancho', 150, 450, Medida('ancho'))
    p.ancho:SetPoint('TOPLEFT', 20, -44)
    p.alto = Deslizador('DFEditModeMisionesAlto', p, 'Alto', 100, 800, Medida('alto'))
    p.alto:SetPoint('TOPLEFT', 180, -44)
    p.letra = Deslizador('DFEditModeMisionesLetra', p, 'Letra %', 70, 160, function(v)
        local e = PorClave.quests
        -- Se agranda la letra sin cambiar el espacio que ocupan
        if not S.db.misiones.ancho then
            local _, _, w, h = Rect(Marco(e))
            S.db.misiones.ancho, S.db.misiones.alto = Redondear(w), Redondear(h)
        end
        if not S.db.marcos.quests then Guardar(e) end
        S.db.marcos.quests.escala = v / 100
        Aplicar(e)
        ActualizarTextos()
    end)
    p.letra:SetPoint('TOPLEFT', 340, -44)
    p.fuente = ListaFuentes(p, function(nombre)
        S.db.misiones.fuente = nombre
        FuenteMisiones()
        if WatchFrame_Update then WatchFrame_Update() end
        p:Cargar(p.elemento)
    end)
    p.fuente:SetPoint('TOPLEFT', 500, -42)
    p.raton = Casilla('DFEditModeMisionesRaton', p, 'Mostrar solo al pasar el ratón', function(v)
        S.db.misiones.raton = v or nil
    end)
    p.raton:SetPoint('TOPLEFT', 16, -72)
    p:SetHeight(104)
    AgregarAcciones(p)

    function p:Cargar(e)
        self.raton:SetChecked(S.db.misiones.raton)
        local _, _, w, h = Rect(Marco(e))
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        local ancho = Redondear(S.db.misiones.ancho or w or 200)
        local alto = Redondear(S.db.misiones.alto or h or 300)
        local letra = Redondear(EscalaActual(e) * 100)
        self.ancho:SetValue(ancho)
        self.ancho:Mostrar(ancho)
        self.alto:SetValue(alto)
        self.alto:Mostrar(alto)
        self.letra:SetValue(letra)
        self.letra:Mostrar(letra)
        self.fuente:Poner(S.db.misiones.fuente)
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    S.panelMisiones = p
end

local function CrearPanelChat()
    local p = CreateFrame('Frame', 'DFEditModeChat', S.barra)
    p:SetWidth(760)
    p:SetHeight(80)
    p:SetPoint('TOP', S.barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)

    local function Ajuste(e)
        local c = S.db.chats[e.clave]
        if not c then
            local f = Marco(e)
            local _, tam = f:GetFont()
            c = { ancho = Redondear(f:GetWidth()), alto = Redondear(f:GetHeight()), letra = Redondear(tam or 14) }
            S.db.chats[e.clave] = c
        end
        return c
    end
    local function Cambiar(campo)
        return function(v)
            local e = p.elemento
            if not e then return end
            Ajuste(e)[campo] = v
            AplicarChat(e)
            Aplicar(e)
            ActualizarTextos()
        end
    end
    p.ancho = Deslizador('DFEditModeChatAncho', p, 'Ancho', 200, 900, Cambiar('ancho'))
    p.ancho:SetPoint('TOPLEFT', 20, -44)
    p.alto = Deslizador('DFEditModeChatAlto', p, 'Alto', 80, 600, Cambiar('alto'))
    p.alto:SetPoint('TOPLEFT', 180, -44)
    p.letra = Deslizador('DFEditModeChatLetra', p, 'Tamaño de letra', 8, 24, Cambiar('letra'))
    p.letra:SetPoint('TOPLEFT', 340, -44)
    p.fuente = ListaFuentes(p, function(nombre)
        local e = p.elemento
        local c = Ajuste(e)
        c.fuente = nombre
        AplicarChat(e)
        p:Cargar(e)
    end)
    p.fuente:SetPoint('TOPLEFT', 500, -42)
    p.raton = Casilla('DFEditModeChatRaton', p, 'Mostrar solo al pasar el ratón', function(v)
        local e = p.elemento
        if e then Ajuste(e).raton = v or nil end
    end)
    p.raton:SetPoint('TOPLEFT', 16, -72)
    p:SetHeight(104)
    AgregarAcciones(p)

    function p:Cargar(e)
        self.raton:SetChecked(S.db.chats[e.clave] and S.db.chats[e.clave].raton)
        local f = Marco(e)
        local c = S.db.chats[e.clave] or {}
        local _, tam = f:GetFont()
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre .. ': tamaño de la ventana y de la letra')
        local ancho = Redondear(c.ancho or f:GetWidth())
        local alto = Redondear(c.alto or f:GetHeight())
        local letra = Redondear(c.letra or tam or 14)
        self.ancho:SetValue(ancho)
        self.ancho:Mostrar(ancho)
        self.alto:SetValue(alto)
        self.alto:Mostrar(alto)
        self.letra:SetValue(letra)
        self.letra:Mostrar(letra)
        self.fuente:Poner(c.fuente)
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    S.panelChat = p
end

local function CrearPanelBarras()
    local p = CreateFrame('Frame', 'DFEditModeBarras', S.barra)
    p:SetWidth(760)
    p:SetHeight(104)
    p:SetPoint('TOP', S.barra, 'BOTTOM', 0, 2)
    p:SetBackdrop(FONDO_DIALOGO)
    p:EnableMouse(true)
    p.titulo = p:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    p.titulo:SetPoint('TOPLEFT', 16, -12)

    local function Cambiar(campo)
        return function(v)
            local e = p.elemento
            S.db.barras[e.clave] = S.db.barras[e.clave] or {}
            S.db.barras[e.clave][campo] = v
            Editor.OrdenarBotones(e)
            ActualizarTextos()
        end
    end
    p.lineas = Deslizador('DFEditModeBarrasLineas', p, 'Filas', 1, 12, Cambiar('lineas'))
    p.lineas:SetPoint('TOPLEFT', 20, -44)
    p.espacio = Deslizador('DFEditModeBarrasEspacio', p, 'Separación', 0, 20, Cambiar('espacio'))
    p.espacio:SetPoint('TOPLEFT', 180, -44)
    p.tamano = Deslizador('DFEditModeBarrasTamano', p, 'Tamaño %', 50, 200, function(v)
        CambiarEscala(p.elemento, v / 100)
    end)
    p.tamano:SetPoint('TOPLEFT', 340, -44)

    p.raton = Casilla('DFEditModeBarrasRaton', p, 'Mostrar solo al pasar el mouse', function(v)
        Cambiar('raton')(v)
    end)
    p.raton:SetPoint('TOPLEFT', 16, -72)
    p.activa = Casilla('DFEditModeBarrasActiva', p, 'Barra activada', function(v)
        ActivarBarra(p.elemento.barra, v)
        ActualizarTextos()
    end)
    p.activa:SetPoint('LEFT', p.raton, 'RIGHT', 200, 0)
    p.vacias = Casilla('DFEditModeBarrasVacias', p, 'Mostrar casillas vacías', function(v)
        ALWAYS_SHOW_MULTIBARS = v and '1' or nil
        ActualizarBarrasBlizzard()
    end)
    p.vacias:SetPoint('LEFT', p.activa, 'RIGHT', 120, 0)
    p.gargolas = Boton(p, '', 150, function()
        if RetailUI_Apagada and RetailUI_Apagada('Barras') then
            -- Con la barra del juego solo hay dos opciones: fondo visible u oculto
            S.db.gargolas = EstiloGargolas() == 'none' and 'new' or 'none'
            PonerGargolas()
            if S.db.gargolas == 'none' then
                Editor.EstadoSobreBarra()
            else
                Editor.VolverAlFondo()
            end
        else
            local actual = 1
            for i, g in ipairs(GARGOLAS) do
                if g == EstiloGargolas() then actual = i end
            end
            S.db.gargolas = GARGOLAS[actual % #GARGOLAS + 1]
        end
        PonerGargolas()
        p:Cargar(p.elemento)
    end)
    p.gargolas:SetPoint('TOPLEFT', 500, -68)
    p.orientacion = Boton(p, '', 150, function()
        local a = AjustesBarra(p.elemento)
        Cambiar('orientacion')(a.orientacion == 'v' and 'h' or 'v')
        p:Cargar(p.elemento)
    end)
    p.orientacion:SetPoint('TOPLEFT', 500, -40)
    AgregarAcciones(p)

    function p:Cargar(e)
        local a = AjustesBarra(e)
        self.tipo = nil
        self.cargando = true
        self.elemento = e
        self:RefrescarAcciones()
        self.titulo:SetText(e.nombre)
        -- Con orientación vertical el deslizador cuenta columnas
        self.lineas.texto = a.orientacion == 'v' and 'Columnas' or 'Filas'
        self.lineas:SetValue(a.lineas)
        self.lineas:Mostrar(a.lineas)
        self.orientacion:SetText(a.orientacion == 'v' and 'Orientación: vertical' or 'Orientación: horizontal')
        self.espacio:SetValue(a.espacio)
        self.espacio:Mostrar(a.espacio)
        local tam = Redondear(EscalaActual(e) * 100)
        self.tamano:SetValue(tam)
        self.tamano:Mostrar(tam)
        self.raton:SetChecked(a.raton)
        self.vacias:SetChecked(ALWAYS_SHOW_MULTIBARS and true or false)
        if e.barra then
            self.activa:SetChecked(BarraActiva(e.barra))
            self.activa:Show()
        else
            self.activa:Hide()
        end
        if e.clave == 'mainbar' then
            if RetailUI_Apagada and RetailUI_Apagada('Barras') then
                self.gargolas:SetText('Fondo de la barra: ' .. (EstiloGargolas() == 'none' and 'oculto' or 'visible'))
            else
                self.gargolas:SetText('Gárgolas: ' .. NOMBRE_GARGOLAS[EstiloGargolas()])
            end
            self.gargolas:Show()
        else
            self.gargolas:Hide()
        end
        self.cargando = false
        self.tipo = e.clave
        self:Show()
    end
    p:Hide()
    S.panelBarras = p
end

-- Para los otros archivos del modo edición
I.CrearPanelGeneral = CrearPanelGeneral
I.CrearPanelAuras = CrearPanelAuras
I.CrearPanelEstado = CrearPanelEstado
I.CrearPanelUnidad = CrearPanelUnidad
I.CrearPanelGrupos = CrearPanelGrupos
I.CrearPanelMisiones = CrearPanelMisiones
I.CrearPanelChat = CrearPanelChat
I.CrearPanelBarras = CrearPanelBarras
