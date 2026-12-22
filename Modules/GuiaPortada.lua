-- Portada de una mazmorra o banda, sobre el mapa: en la hoja izquierda la ilustración con su nombre
-- y «Mostrar mapa»; en la derecha la historia y los detalles. La usa MapaGuia.lua.
-- Se puede quitar junto con él.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local Guia = DF.Guia
if not Guia then return end

local Portada = {}
DF.GuiaPortada = Portada

local RUTA = 'Interface\\AddOns\\RetailUI\\Textures\\Guia\\'
local PLANO = 'Interface\\QuestFrame\\UI-QuestMap_Button'
local ALTO = 428
-- La ilustración ocupa 390 x 336 de su textura de 512; el marco pintado, unos 30 a cada lado
local ARTE_ANCHO, ARTE_ALTO, ORILLA, LADO = 390, 336, 30, 512

-- Retail no trae descripción de las bandas
local BANDAS = {
    [696] = 'En lo más hondo de las Profundidades de Roca Negra se abre un mar de lava donde reina Ragnaros, el Señor del Fuego. Los enanos Hierro Negro lo invocaron hace siglos, durante la Guerra de los Tres Martillos, y desde entonces sus siervos elementales guardan el lugar. Mayordomo Executus y sus tenientes custodian las runas que mantienen vivas las llamas. Solo quienes logren apagarlas llegarán a enfrentarse con su amo.',
    [755] = 'La cumbre de la Montaña Roca Negra esconde la guarida de Nefarian, hijo mayor de Alamuerte. Disfrazado bajo forma humana como Lord Víctor Nefarius, ha manipulado a la Horda Negra y experimenta con la sangre de los demás vuelos para crear una estirpe de dragones cromáticos. Sus laboratorios, sus crías y sus capitanes dracónicos se interponen en el camino. Al final aguarda el propio señor de la montaña.',
    [717] = 'Tras la Guerra de las Arenas Movedizas, los qiraji quedaron sellados tras la Muralla del Escarabajo. Ahora las puertas vuelven a abrirse y las ruinas del sur de Silithus hierven de insectos, colosos de obsidiana y generales qiraji. Aliados de la Horda y la Alianza deben limpiar las ruinas antes de que el enjambre se extienda. Osirio el Sinmarcas, guardián corrompido, cierra el paso.',
    [766] = 'Bajo las arenas de Silithus se alza el antiguo templo de los titanes que los qiraji convirtieron en su ciudad. En sus profundidades despierta C\'Thun, uno de los dioses antiguos, cuya voluntad guía a los emperadores gemelos y a todo el enjambre Silítido. Los héroes deberán atravesar salas repletas de abominaciones hasta llegar a la cámara donde acecha. Allí el mayor enemigo también puede ser la propia mente.',
    [697] = 'La ciudad sagrada de los trols Gurubashi, oculta en la selva de la Vega de Tuercespina. Los sacerdotes Atal\'ai y los sumos sacerdotes de los dioses animales preparan el regreso de Hakkar, el Desollador de Almas. Cada uno ha tomado la forma de su patrón: murciélago, serpiente, araña, tigre y pantera. Mientras sigan en pie, el poder de Hakkar crecerá, y solo una banda unida podrá romper el ritual.',
    [799] = 'La torre abandonada de Medivh, el último Guardián de Tirisfal, se alza en el Paso de la Muerte. Desde su muerte, el lugar está lleno de ecos: criados fantasmales que aún sirven la cena, una ópera que nunca termina y bibliotecas donde la magia se ha descontrolado. Algo más antiguo se oculta en lo alto y busca el poder que la torre aún guarda. Quien suba deberá atravesar la historia de su dueño.',
    [776] = 'En las Montañas Filospada, los ogros siguen a Gruul el Asesino de Dragones, un gronn que ha dado muerte a muchos dragones negros. Su rey, Maulgar, vigila la entrada a la guarida junto a su consejo de hechiceros y brutos. Más adentro espera Gruul, cuya fuerza crece a cada instante del combate. Acabar con él es la única forma de frenar su dominio sobre la región.',
    [779] = 'Bajo la Ciudadela del Fuego Infernal, el señor del foso Magtheridon sigue encadenado. Illidan Tempestira lo derrotó para arrebatarle Terrallende, y ahora los orcos viles usan su sangre para engendrar nuevos soldados. Cinco canalizadores mantienen las cadenas que lo retienen. Cuando queden libres sus ataduras, habrá que volver a someterlo con los cubos que forman su prisión.',
    [780] = 'En la Reserva Colmillo Torcido, Lady Vashj y sus nagas drenan las aguas de Marisma de Zangar por orden de Illidan. La caverna esconde estaciones de bombeo, gigantes marinos y criaturas que acechan bajo la superficie. Quien controle el agua controlará Terrallende. Vashj aguarda en el corazón del santuario, protegida por sus guardianes y por un escudo que solo cae con astucia.',
    [782] = 'La nave principal del Castillo de la Tempestad flota sobre la Tormenta Abisal. En ella, el príncipe Kael\'thas Caminante del Sol ha entregado a su pueblo al poder demoníaco para saciar su sed de magia. Guardianes mecánicos, elfos de sangre y criaturas capturadas protegen sus salas. Al final, el príncipe y sus consejeros ofrecen un combate en varias fases con armas legendarias.',
    [775] = 'Los dragones de Bronce abren en las Cavernas del Tiempo el recuerdo de la batalla del Monte Hyjal. Allí Jaina Valiente, Thrall y los elfos de la noche resistieron juntos a la Legión Ardiente para salvar el Árbol del Mundo, Nordrassil. Oleadas de muertos vivientes y demonios asaltan cada campamento. Archimonde encabeza el ataque, y la historia debe cumplirse tal como fue.',
    [796] = 'Antaño Templo de Karabor, santuario de los draenei, el Templo Oscuro es hoy la fortaleza de Illidan Tempestira en el Valle Sombraluna. Nagas, orcos viles, elfos de sangre y demonios lo sirven entre sus muros. Akama y sus Juramorte preparan desde dentro la caída de su amo. En la cima, el Traidor espera con las Gujas de Azzinoth y la certeza de que nadie está preparado.',
    [789] = 'El Vuelo del Sol Devastado ha tomado la Isla de Quel\'Danas e intenta traer a Kil\'jaeden a nuestro mundo a través de la Fuente del Sol. La Ofensiva del Sol Devastado reúne fuerzas para detener el ritual antes de que sea tarde. En la meseta aguardan un dragón azul torturado, señores del terror y las gemelas Eredar. La suerte de Azeroth se decide junto al pozo sagrado de los altos elfos.',
    [781] = 'La ciudad de los Amani se alza en las Tierras Fantasma, donde Zul\'jin reúne a su tribu para una nueva guerra contra elfos y sus aliados. Sus sacerdotes han atrapado el poder de los dioses animales del oso, el águila, el dracohalcón y el lince. Los guerreros deben vencer a cada avatar y rescatar a los prisioneros a contrarreloj. Después, el propio señor de la guerra los espera.',
    [532] = 'Los titanes dejaron esta cámara bajo la fortaleza de Conquista del Invierno, y solo la facción que controle la zona puede entrar. En su interior, gigantes de piedra, fuego, hielo y tormenta custodian botín de las arenas y campos de batalla. Archavon, Emalon, Koralon y Toravon aguardan cada cual en su ala. Es un asalto breve, pero muy disputado.',
    [535] = 'La necrópolis de Kel\'Thuzad flota sobre el Cementerio de Dragones, punta de lanza del Azote en Rasganorte. Cuatro alas albergan sus horrores: arácnidos, portadores de la peste, caballeros de la muerte y abominaciones de carne cosida. Cada una debe caer antes de que se abra el camino. Sobre ellas, Zafirón custodia la cámara donde el exánime archilich prepara su venganza.',
    [531] = 'Bajo el Templo del Reposo del Dragón, los dragones tienen santuarios propios para cada vuelo. En el Sagrario Obsidiana, Sartharion vigila los huevos del Vuelo Crepuscular junto a los dracos Tenebron, Shadron y Vesperon. Se puede abatir a los dracos antes o enfrentarlos a la vez con su señor, a cambio de una recompensa mayor. La lava que rodea la isla no perdona descuidos.',
    [527] = 'Malygos, Aspecto de la magia, ha declarado la guerra a todos los lanzadores de hechizos mortales y desvía las líneas ley hacia el Nexo. Si no se le detiene, la magia desgarrará el mundo. Desde lo alto de la Cresta Fría, los héroes deben combatir contra él en una plataforma que no resistirá toda la batalla. La fase final se libra a lomos de dracos rojos.',
    [529] = 'La ciudad de los titanes en las Cumbres Tormentosas era la prisión de Yogg-Saron, el dios antiguo de la muerte. Su corrupción ha alcanzado a los guardianes que debían vigilarlo, y Loken ya no responde. Máquinas de asedio, gigantes de hierro y los guardianes Mimiron, Freya, Thorim y Hodir se interponen en el camino. Algalon espera para juzgar si Azeroth merece sobrevivir.',
    [543] = 'La Cruzada Argenta ha levantado un coliseo en Corona de Hielo para elegir a quienes marcharán contra el Rey Exánime. Bestias de Rasganorte, un señor demoníaco, campeones de la facción rival y las gemelas Val\'kyr ponen a prueba cada virtud. Pero el suelo de la arena esconde algo más. Anub\'arak, el traidor nerubiano, aguarda en las cavernas de abajo.',
    [718] = 'En el Marjal Revolcafango, Onyxia, hija de Alamuerte, guarda su nidada. Bajo el nombre de Lady Katrana Prestor urdió intrigas en la corte de Ventormenta hasta ser descubierta. Ahora ha recuperado fuerzas y vuelve a su guarida. Su aliento de fuego, sus crías y sus vuelos rasantes castigan a quien no esté atento.',
    [604] = 'La Ciudadela de la Corona de Hielo es el corazón del poder del Azote. La Cruzada Argenta y la Espada de Ébano se unen en el Veredicto Cinéreo para asaltarla. Sus alas albergan colosos de hueso, las creaciones del profesor Putricidio, los príncipes de sangre y la dragona de escarcha Sindragosa. En lo alto, sobre el Trono Helado, Arthas espera el asalto final.',
    [609] = 'El Vuelo Crepuscular ataca el santuario rojo bajo el Templo del Reposo del Dragón. Baltharus, Saviana y el general Zarithrian han tomado sus salas mientras los dragones rojos resisten. Cuando caigan, Halion, el Destructor Crepuscular, descenderá para terminar el trabajo. El combate contra él se libra a la vez en el mundo físico y en el reino Crepuscular.',
}

local c                                -- las piezas

local function Textura(padre, capa, archivo, coords, ancho, alto)
    local t = padre:CreateTexture(nil, capa)
    t:SetTexture(archivo)
    if coords then t:SetTexCoord(unpack(coords)) end
    if ancho then t:SetWidth(ancho); t:SetHeight(alto) end
    return t
end

-- Lo que se cuenta de la mazmorra, para la hoja derecha
function Portada.Datos(mapa)
    local d, tipo, exp = Guia.DondeEsta(mapa)
    if not d then return end
    local p = DF.GuiaPaginas and DF.GuiaPaginas[mapa]
    local historia = p and p[2] ~= '' and p[2] or BANDAS[mapa] or ''
    local datos, detalles = DF.Jefes and DF.Jefes[mapa], {}
    detalles[#detalles + 1] = (tipo == 'bandas' and 'Banda' or 'Mazmorra') .. ' de ' .. DF.DatosGuia[exp].nombre
    if datos then
        detalles[#detalles + 1] = 'Jugadores: ' .. datos[1]
        detalles[#detalles + 1] = 'Nivel: ' .. datos[2]
    end
    local P = DF.GuiaMazmorra
    if P then detalles[#detalles + 1] = 'Jefes: ' .. #P.Jefes(mapa) end
    return d[2], historia, table.concat(detalles, '\n'), p and p[1]
end

function Portada.Crear(marco, alMostrarMapa)
    c = { marco = marco }
    c.hoja = Textura(marco, 'BACKGROUND', RUTA .. 'Libro', { 0, 0.766601562, 0, 0.830078125 })
    c.hoja:SetAllPoints()
    c.dentro = CreateFrame('Frame', nil, marco)
    c.dentro:SetPoint('TOPLEFT')
    c.dentro:SetHeight(ALTO)

    -- La ilustración en tres tiras: los dos bordes enteros y el centro recortado, sin deformar
    c.arte = {}
    for i = 1, 3 do c.arte[i] = c.dentro:CreateTexture(nil, 'ARTWORK') end
    local placa = Textura(c.dentro, 'OVERLAY', RUTA .. 'Diario', { 0.34570313, 0.84570313, 0.42871094, 0.49121094 }, 256, 64)
    c.placa = placa
    c.nombre = c.dentro:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
    if c.nombre.SetFont then c.nombre:SetFont('Fonts\\MORPHEUS.ttf', 20) end
    c.nombre:SetPoint('CENTER', placa, 'CENTER', 0, 1)

    local m = CreateFrame('Button', 'RetailUIPortadaMapa', c.dentro)
    c.boton = m
    m:SetWidth(48); m:SetHeight(32)
    local function Plano(capa, arriba, abajo)
        local t = Textura(m, capa, PLANO, { 0.125, 0.875, arriba, abajo })
        t:SetAllPoints()
        return t
    end
    m:SetNormalTexture(Plano('ARTWORK', 0, 0.5))
    m:SetPushedTexture(Plano('ARTWORK', 0.5, 1))
    local luz = Plano('HIGHLIGHT', 0, 0.5)
    luz:SetBlendMode('ADD')
    m:SetHighlightTexture(luz)
    local texto = m:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    texto:SetPoint('LEFT', m, 'RIGHT', 4, 0)
    texto:SetText('Mostrar mapa')
    m:SetScript('OnClick', alMostrarMapa)

    c.lista = CreateFrame('ScrollFrame', 'RetailUIPortadaTexto', c.dentro, 'UIPanelScrollFrameTemplate')
    c.hijo = CreateFrame('Frame', nil, c.lista)
    c.lista:SetScrollChild(c.hijo)
    local function Linea(fuente)
        local t = c.hijo:CreateFontString(nil, 'ARTWORK', fuente)
        t:SetJustifyH('LEFT'); t:SetJustifyV('TOP')
        return t
    end
    c.titulo = Linea('GameFontNormalLarge')
    c.titulo:SetPoint('TOPLEFT')
    c.rotuloHistoria = Linea('GameFontNormal')
    c.rotuloHistoria:SetPoint('TOPLEFT', c.titulo, 'BOTTOMLEFT', 0, -16)
    c.rotuloHistoria:SetText('Historia')
    c.historia = Linea('GameFontBlack')
    c.historia:SetPoint('TOPLEFT', c.rotuloHistoria, 'BOTTOMLEFT', 0, -6)
    c.rotuloDetalles = Linea('GameFontNormal')
    c.rotuloDetalles:SetPoint('TOPLEFT', c.historia, 'BOTTOMLEFT', 0, -16)
    c.rotuloDetalles:SetText('Detalles')
    c.detalles = Linea('GameFontBlack')
    c.detalles:SetPoint('TOPLEFT', c.rotuloDetalles, 'BOTTOMLEFT', 0, -6)
end

-- Reparte las dos hojas en el ancho que haya (en unidades de una página de 428 de alto)
local function Colocar(ancho)
    c.dentro:SetWidth(ancho)
    local hoja = math.floor(ancho / 2)
    local w, h = hoja - 22, ALTO - 24
    local escala = h / ARTE_ALTO
    local orilla = ORILLA * escala
    local centro = math.max(1, w - 2 * orilla)
    local fuente = math.min(ARTE_ANCHO - 2 * ORILLA, centro / escala)   -- lo que se ve del centro
    local medio = ARTE_ANCHO / 2
    local tiras = {
        { 0, ORILLA, orilla },
        { medio - fuente / 2, medio + fuente / 2, centro },
        { ARTE_ANCHO - ORILLA, ARTE_ANCHO, orilla },
    }
    local x = 12
    for i, t in ipairs(tiras) do
        local a = c.arte[i]
        a:SetTexCoord(t[1] / LADO, t[2] / LADO, 0, ARTE_ALTO / LADO)
        a:ClearAllPoints()
        a:SetPoint('TOPLEFT', c.dentro, 'TOPLEFT', x, -12)
        a:SetWidth(t[3]); a:SetHeight(h)
        x = x + t[3]
    end
    c.placa:ClearAllPoints()
    c.placa:SetPoint('TOP', c.dentro, 'TOPLEFT', 12 + w / 2, -48)
    c.placa:SetWidth(math.min(256, w - 30))
    c.nombre:SetWidth(w - 40)
    c.boton:ClearAllPoints()
    c.boton:SetPoint('BOTTOMLEFT', c.dentro, 'BOTTOMLEFT', 44, 50)

    local texto = ancho - hoja - 70
    c.lista:ClearAllPoints()
    c.lista:SetPoint('TOPLEFT', c.dentro, 'TOPLEFT', hoja + 26, -24)
    c.lista:SetWidth(texto); c.lista:SetHeight(ALTO - 48)
    c.hijo:SetWidth(texto)
    for _, t in ipairs({ c.titulo, c.historia, c.detalles }) do t:SetWidth(texto) end
end

function Portada.Mostrar(mapa)
    if not c then return end
    local nombre, historia, detalles, arte = Portada.Datos(mapa)
    if not nombre then return end
    local m = c.marco
    local arriba, abajo, izq, der = m:GetTop(), m:GetBottom(), m:GetLeft(), m:GetRight()
    local escala, ancho = 1, 640
    if arriba and abajo and izq and der then
        escala = math.max(0.5, (arriba - abajo) / ALTO)
        ancho = math.max(560, (der - izq) / escala)
    end
    c.dentro:SetScale(escala)
    for _, a in ipairs(c.arte) do
        if arte then a:SetTexture(RUTA .. 'Historia\\' .. arte); a:Show() else a:Hide() end
    end
    c.nombre:SetText(nombre)
    c.titulo:SetText(nombre)
    c.historia:SetText(historia)
    c.detalles:SetText(detalles)
    Colocar(ancho)
    c.hijo:SetHeight(math.max(1, (c.titulo:GetStringHeight() or 0) + (c.historia:GetStringHeight() or 0)
        + (c.detalles:GetStringHeight() or 0) + 90))
    if c.lista.SetVerticalScroll then c.lista:SetVerticalScroll(0) end
    if c.lista.UpdateScrollChildRect then c.lista:UpdateScrollChildRect() end
end
