-- Entradas de Datos\Jefes.lua que no son jefes (objetos, lugares y personajes): se ven como
-- señales, sin número y debajo de los jefes. [mapa][n] = { icono, nota }. El icono es de
-- Interface\Icons, una ruta completa o un tipo de punto del mapa. Se puede quitar.
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
DF.Senales = {
    [520] = {
        [1] = { 'INV_Misc_Note_01', 'Objeto de misión' }, -- Investigación de Berinand
        [4] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Ancestro Igasho (Festival lunar)
    },
    [521] = {
        [1] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Cromi
        [2] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Cromi
    },
    [522] = {
        [6] = { 'INV_Torch_Thrown', 'Blandón' }, -- Blandón Ahn'kahet
    },
    [523] = {
        [2] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Ancestro Jarten (Festival lunar, Abajo)
    },
    [524] = {
        [4] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Ancestro Chogan'gada (Festival lunar)
    },
    [526] = {
        [1] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Ancestro Yurauk (Festival lunar)
        [4] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje de la historia' }, -- Brann Barbabronce
    },
    [528] = {
        [5] = { 'INV_Box_01', 'Cofre' }, -- Alijo de Eregos
    },
    [529] = {
        [6] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Prospector Doren
    },
    [530] = {
        [3] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Ancestro Ohanzee (Festival lunar)
    },
    [533] = {
        [3] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Ancestro Nurgen (Festival lunar)
    },
    [534] = {
        [2] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Kurzel
        [4] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Ancestro Kilias (Festival lunar)
        [7] = { 'INV_Torch_Thrown', 'Blandón de misión' }, -- El blandón de Drakuru
    },
    [601] = {
        [1] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Lady Jaina Valiente (Alianza)
    },
    [602] = {
        [1] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Lady Jaina Valiente (Alianza)
    },
    [603] = {
        [1] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Lady Jaina Valiente (Alianza)
    },
    [687] = {
        [8] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Ancestro Cantoestelar (Festival lunar)
    },
    [688] = {
        [2] = { 'INV_Scroll_03', 'Objeto de misión' }, -- Manuscrito de Lorgalis
        [4] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Guardia Argenta Thaelrid <El Alba Argenta>
        [7] = { 'INV_Misc_Orb_03', 'Objeto de misión' }, -- Núcleo de las profundidades
    },
    [691] = {
        [1] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje: inicia un evento' }, -- Maestro Destructor Emi Plomocorto
        [2] = { 'INV_Misc_Map_01', 'Lugar' }, -- Habitación limpia
        [3] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Escolta de misión' }, -- Kernobee
    },
    [692] = {
        [2] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Objeto de misión' }, -- Restos de un paladín
        [6] = { 'Interface\\GossipFrame\\VendorGossipIcon', 'Instructora de encantamiento' }, -- Annora <Maestro encantador>
        [11] = { 'INV_Misc_PlatnumDisks', 'Objeto de misión' }, -- Los Discos de Norgannon (Abajo)
    },
    [699] = {
        [4] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje: abre el paso' }, -- Viejo Cortezaférrea
        [6] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Anciano Shen'dralar
        [16] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje amistoso' }, -- Knot Thimblejack
    },
    [704] = {
        [2] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Kharan Martillazo
        [3] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión (Horda)' }, -- Comandante Gor'shak <Fuerza Expedicionaria de Kargath>
        [4] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión (Alianza)' }, -- Alguacil Windsor
        [7] = { 'INV_Misc_Idol_02', 'Monumento de misión' }, -- Monumento a Franclorn Forjador
        [8] = { 'INV_Misc_Map_01', 'Lugar' }, -- Cámara Negra
        [10] = { 'Trade_BlackSmithing', 'Yunque' }, -- El Yunquenegro
        [12] = { 'INV_Misc_Key_03', 'Cerradura' }, -- El candado de Forjatiniebla
        [15] = { 'INV_Drink_05', 'Taberna' }, -- Tragapenas
        [19] = { 'INV_Misc_Map_01', 'Lugar' }, -- El Liceo
        [22] = { 'Trade_BlackSmithing', 'Lugar' }, -- La Forjanegra
        [23] = { 'portalInst', 'Entrada al Núcleo de Magma' }, -- Molten Core
        [25] = { 'INV_Scroll_05', 'Planos de herrería' }, -- Planos de herrero
    },
    [710] = {
        [1] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Alianza, solo en heroico' }, -- Randy Whizzlesprocket (Alianza, Heroico)
    },
    [718] = {
        [2] = { 'INV_Egg_03', 'Huevos' }, -- Huevos de crías
    },
    [721] = {
        [1] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Vaelan (Arriba)
        [2] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Warosh <El Maldito> (Rondando)
        [3] = { 'INV_Spear_05', 'Objeto de invocación' }, -- Pica férrea
        [8] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Bijou
        [10] = { 'INV_Misc_Bag_07', 'Objeto de misión' }, -- Pertenencias de Bijou
        [11] = { 'INV_Misc_Bone_HumanSkull_01', 'Objeto de misión' }, -- Restos humanos (Abajo)
        [22] = { 'INV_Misc_StoneTablet_05', 'Objeto de misión' }, -- Tablilla de Rocanegra
        [26] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Awbee
        [29] = { 'portalInst', 'Entrada a la Guarida de Alanegra' }, -- Blackwing Lair
    },
    [724] = {
        [1] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Espía To'gun
        [6] = { 'INV_Box_02', 'Contenedor (misión de la llave de Arcatraz)' }, -- Contenedor Arcano
    },
    [726] = {
        [3] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Lingaterra Rayge
    },
    [727] = {
        [2] = { 'INV_Box_02', 'Contenedor (misión de la llave de Arcatraz)' }, -- Contenedor Arcano
    },
    [728] = {
        [3] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Desherbador Pulgaverde
        [4] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión, solo en heroico' }, -- Skar'this el Herético (Heroico)
        [6] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Naturalista Mordisco
    },
    [731] = {
        [2] = { 'INV_Box_02', 'Contenedor (misión de la llave de Arcatraz)' }, -- Contenedor Arcano
        [5] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Udalo
    },
    [732] = {
        [4] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Crioingeniero Sha'heen
    },
    [734] = {
        [2] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje de la historia (escolta)' }, -- Thrall (Abajo)
        [4] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje de la historia (escolta)' }, -- Thrall (Tercera parada)
    },
    [749] = {
        [1] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje: inicia la escolta' }, -- Discípulo de Naralex
    },
    [750] = {
        [12] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Ancestro Parterroca (Festival lunar)
    },
    [755] = {
        [5] = { 'INV_Misc_Book_09', 'Libro de misión' }, -- Dracónico para torpes (Capítulo VII)
    },
    [756] = {
        [5] = { 'INV_Misc_Ammo_Gunpowder_01', 'Pólvora para el cañón' }, -- Pólvora Defias
    },
    [760] = {
        [2] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje amistoso' }, -- Henry Stern
    },
    [761] = {
        [8] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Escolta de misión' }, -- Willix el Importador
    },
    [763] = {
        [4] = { 'INV_Scroll_03', 'Objeto de misión' }, -- Las escrituras de Molino Tarren
    },
    [764] = {
        [2] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Solo en Amor en el aire' }, -- Investigador Fezzen Arreolatón (Amor en el aire)
        [3] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje de la historia' }, -- Mortacechador Vincent
    },
    [765] = {
        [5] = { 'Interface\\AddOns\\RetailUI\\Textures\\Mapa\\Senales\\lunar', 'Solo en el Festival lunar' }, -- Elder Farwhisper (Festival lunar)
        [13] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Aurius
    },
    [781] = {
        [5] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Prisionero' }, -- Zungam
    },
    [796] = {
        [1] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Espíritu de Olum
        [5] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Espíritu de Udalo
    },
    [798] = {
        [2] = { 'Interface\\GossipFrame\\AvailableQuestIcon', 'Personaje de misión' }, -- Tyrith
        [4] = { 'INV_Misc_Orb_05', 'Orbe' }, -- Orbe de visión
    },
    [799] = {
        [1] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Hastings <El Custodio>
        [3] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Berthold <El Portero>
        [4] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Calliard <El Hombre de la noche>
        [6] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Koren <El Herrero>
        [8] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Bennett <El Sargento de Armas>
        [9] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Cerranegro <El Noble>
        [10] = { 'INV_Misc_Note_01', 'Objeto de misión' }, -- Apuntes de Keanna
        [12] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Sebastian <El Organista>
        [13] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Personaje: inicia la ópera' }, -- Barnes <El Director de escena>
        [15] = { 'INV_Misc_Map_01', 'Lugar' }, -- El Bancal del Maestro
        [17] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Wravien <El Mago>
        [18] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Gradav <El Brujo>
        [19] = { 'Interface\\GossipFrame\\GossipGossipIcon', 'Sirviente amistoso' }, -- Kamsis <La Conjuradora>
        [23] = { 'Interface\\GossipFrame\\VendorGossipIcon', 'Reparaciones y recompensas' }, -- Ythyar (Reparar, Recompensas)
    },
}
