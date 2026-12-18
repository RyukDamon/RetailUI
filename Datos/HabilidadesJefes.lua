-- Habilidades de cada jefe, sacadas de Deadly Boss Mods (DBM): el hechizo y el tipo de aviso
-- que da DBM (provocar, disipar, interrumpir, salir del suelo...). Lo genera
-- gen/dbm_jefes.py; no editar a mano. [i] = { fases, { hechizo, tipo }..., modelo = archivo
-- de modelo con el que DBM enseña al jefe }; por[NPC] = i
local DF = LibStub('AceAddon-3.0'):GetAddon('RetailUI')
local H = {}
DF.HabilidadesJefes = H
H.lista = {
    { 1, { 25725, "habilidad" }, { 8269, "habilidad" } }, -- DBM-AQ20/Ayamiss.lua
    { 0, { 25646, "provocar" }, { 25656, "aviso" }, { 26527, "habilidad" }, { 25648, "habilidad" } }, -- DBM-AQ20/Kurinnaxx.lua
    { 0, { 25685, "habilidad" } }, -- DBM-AQ20/Moam.lua
    { 0, { 25176, "habilidad" }, { 25189, "habilidad" }, { 25177, "habilidad" }, { 25178, "habilidad" }, { 25180, "habilidad" }, { 25181, "habilidad" }, { 25183, "habilidad" } }, -- DBM-AQ20/Ossirian.lua
    { 0, { 25471, "aviso" }, { 26550, "habilidad" }, { 25599, "habilidad" } }, -- DBM-AQ20/Rajaxx.lua
    { 1, { 26029, "esquivar" }, { 26134, "aviso" }, { 26586, "habilidad" }, { 26476, "habilidad" } }, -- DBM-AQ40/CThun.lua
    { 0, { 1121, "habilidad" }, { 25646, "provocar" }, { 25831, "habilidad" }, { 518, "habilidad" }, { 25832, "habilidad" } }, -- DBM-AQ40/Fankriss.lua
    { 0, { 26180, "habilidad" }, { 26050, "provocar" }, { 26053, "habilidad" }, { 26051, "disipar" }, { 26068, "habilidad" } }, -- DBM-AQ40/Huhuran.lua
    { 0, { 26103, "habilidad" }, { 26615, "habilidad" }, { 26102, "aviso" }, { 184, "habilidad" }, { 26058, "habilidad" } }, -- DBM-AQ40/Ouro.lua
    { 0, { 8269, "habilidad" }, { 26083, "correr" } }, -- DBM-AQ40/Sartura.lua
    { 0, { 785, "habilidad" }, { 20449, "habilidad" }, { 747, "habilidad" }, { 4801, "habilidad" }, { 8195, "habilidad" } }, -- DBM-AQ40/Skeram.lua
    { 0, { 26580, "habilidad" }, { 25812, "habilidad" }, { 25807, "interrumpir" }, { 25786, "suelo" } }, -- DBM-AQ40/ThreeBugs.lua
    { 0, { 26613, "defensivo" }, { 800, "habilidad" }, { 802, "habilidad" }, { 804, "apartarse" }, { 26607, "suelo" }, { 799, "habilidad" } }, -- DBM-AQ40/TwinEmps.lua
    { 0, { 25991, "habilidad" }, { 25989, "suelo" }, { 25896, "habilidad" } }, -- DBM-AQ40/Viscidus.lua
    { 0, { 21099, "habilidad" }, { 21147, "aviso" }, { 22067, "aviso" } }, -- DBM-Azeroth/Azuregos.lua
    { 0, { 24818, "habilidad" }, { 24814, "esquivar" }, { 243451, "aviso" }, { 24813, "habilidad" } }, -- DBM-Azeroth/Emeriss.lua
    { 0, { 21056, "aviso" }, { 21341, "habilidad" } }, -- DBM-Azeroth/KazzakClassic.lua
    { 0, { 24818, "habilidad" }, { 24814, "esquivar" }, { 243468, "esquivar" }, { 24813, "habilidad" }, { 243401, "habilidad" } }, -- DBM-Azeroth/Lethon.lua
    { 0, { 24818, "habilidad" }, { 243661, "habilidad" }, { 24814, "esquivar" }, { 243401, "habilidad" }, { 24813, "habilidad" } }, -- DBM-Azeroth/Taerar.lua
    { 0, { 24818, "habilidad" }, { 24819, "habilidad" }, { 24814, "esquivar" }, { 24813, "habilidad" } }, -- DBM-Azeroth/Ysondre.lua
    { 0, { 23331, "habilidad" }, { 18670, "habilidad" }, { 24573, "habilidad" } }, -- DBM-BWL/Broodlord.lua
    { 1, { 23155, "habilidad" }, { 23169, "habilidad" }, { 23153, "habilidad" }, { 23154, "habilidad" }, { 23128, "disipar" }, { 23174, "habilidad" }, { 23170, "aviso" }, { 17087, "aviso" }, { 23308, "habilidad" }, { 23309, "habilidad" }, { 23313, "habilidad" }, { 23314, "habilidad" }, { 23187, "habilidad" }, { 23189, "habilidad" }, { 23315, "habilidad" }, { 23316, "habilidad" }, { 23310, "habilidad" }, { 23312, "habilidad" }, { 23537, "habilidad" } }, -- DBM-BWL/Chromaggus.lua
    { 0, { 23339, "habilidad" }, { 22539, "habilidad" }, { 23340, "provocar" } }, -- DBM-BWL/Ebonroc.lua
    { 0, { 23339, "habilidad" }, { 22539, "habilidad" }, { 23341, "habilidad" } }, -- DBM-BWL/Firemaw.lua
    { 0, { 23339, "habilidad" }, { 22539, "habilidad" }, { 23342, "disipar" } }, -- DBM-BWL/Flamegor.lua
    { 0, { 22539, "habilidad" }, { 22686, "habilidad" }, { 22667, "aviso" }, { 22687, "disipar" } }, -- DBM-BWL/Nefarian.lua
    { 1, { 22425, "apartarse" }, { 23023, "habilidad" }, { 19873, "habilidad" }, { 23040, "habilidad" } }, -- DBM-BWL/Razorgore.lua
    { 0, { 23461, "habilidad" }, { 18173, "apartarse" } }, -- DBM-BWL/Vaelastrasz.lua
    { 0, { 42005, "acumulaciones" }, { 40481, "habilidad" }, { 40491, "habilidad" }, { 40604, "aviso" }, { 40508, "habilidad" }, { 40594, "habilidad" } }, -- DBM-BlackTemple/Bloodboil.lua
    { 2, { 41294, "habilidad" }, { 41303, "habilidad" }, { 41305, "habilidad" }, { 41410, "habilidad" }, { 41426, "interrumpir" }, { 41545, "habilidad" }, { 41376, "aviso" }, { 41431, "disipar" }, { 160, "habilidad" }, { 41350, "habilidad" }, { 41337, "habilidad" } }, -- DBM-BlackTemple/EssenceOfSouls.lua
    { 3, { 41032, "provocar" }, { 40904, "habilidad" }, { 41917, "aviso" }, { 40832, "suelo" }, { 40585, "apartarse" }, { 40018, "habilidad" }, { 39869, "defensivo" }, { 40611, "suelo" }, { 40932, "habilidad" }, { 40506, "habilidad" }, { 41131, "habilidad" }, { 41117, "cambiar" }, { 40683, "habilidad" }, { 40695, "habilidad" }, { 39849, "habilidad" }, { 41126, "habilidad" }, { 41914, "habilidad" }, { 41083, "habilidad" } }, -- DBM-BlackTemple/Illidan.lua
    { 0, { 41485, "habilidad" }, { 41476, "habilidad" }, { 41452, "habilidad" }, { 41453, "habilidad" }, { 41475, "reflejo" }, { 41481, "apartarse" }, { 41482, "apartarse" }, { 41541, "apartarse" }, { 41455, "interrumpir" }, { 41450, "habilidad" }, { 41451, "habilidad" }, { 41479, "habilidad" } }, -- DBM-BlackTemple/IllidariCouncil.lua
    { 0, { 39872, "habilidad" }, { 39837, "provocar" } }, -- DBM-BlackTemple/Najentus.lua
    { 1, { 42035, "esbirros" } }, -- DBM-BlackTemple/ShadeOfAkama.lua
    { 0, { 41001, "apartarse" }, { 40823, "habilidad" }, { 21340, "habilidad" } }, -- DBM-BlackTemple/Shahraz.lua
    { 0, { 40265, "apartarse" }, { 41295, "correr" }, { 42052, "apartarse" } }, -- DBM-BlackTemple/Supremus.lua
    { 0, { 40243, "habilidad" }, { 40239, "habilidad" }, { 40251, "apartarse" } }, -- DBM-BlackTemple/TeronGorefiend.lua
    { 0, { 59127, "habilidad" }, { 58956, "habilidad" }, { 59128, "habilidad" }, { 120, "habilidad" }, { 139, "habilidad" }, { 199, "habilidad" }, { 56908, "habilidad" }, { 57579, "habilidad" }, { 57491, "habilidad" } }, -- DBM-ChamberOfAspects/Obsidian/Sartharion.lua
    { 0, { 59127, "habilidad" }, { 59128, "habilidad" }, { 57579, "habilidad" } }, -- DBM-ChamberOfAspects/Obsidian/Shadron.lua
    { 0, { 59127, "habilidad" }, { 59128, "habilidad" }, { 57579, "habilidad" } }, -- DBM-ChamberOfAspects/Obsidian/Tenebron.lua
    { 0, { 59127, "habilidad" }, { 59128, "habilidad" }, { 57579, "habilidad" } }, -- DBM-ChamberOfAspects/Obsidian/Vesperon.lua
    { 0, { 75125, "habilidad" }, { 74505, "aviso" }, { 74509, "aviso" } }, -- DBM-ChamberOfAspects/Ruby/Baltharus.lua
    { 2, { 74562, "correr" }, { 74648, "apartarse" }, { 74525, "habilidad" }, { 74531, "habilidad" }, { 74792, "correr" }, { 74806, "habilidad" }, { 74769, "aviso" }, { 74826, "aviso" }, { 75954, "habilidad" }, { 75955, "habilidad" }, { 75956, "habilidad" }, { 74526, "habilidad" }, { 74527, "habilidad" }, { 74528, "habilidad" } }, -- DBM-ChamberOfAspects/Ruby/Halion.lua
    { 0, { 74453, "aviso" }, { 74403, "habilidad" }, { 78722, "disipar" }, { 74456, "habilidad" }, { 74452, "habilidad" }, { 74404, "habilidad" } }, -- DBM-ChamberOfAspects/Ruby/Saviana.lua
    { 0, { 74367, "acumulaciones" }, { 74384, "aviso" }, { 10278, "habilidad" }, { 642, "habilidad" } }, -- DBM-ChamberOfAspects/Ruby/Zarithrian.lua
    { 1, { 66134, "aviso" }, { 66012, "habilidad" }, { 66013, "aviso" }, { 67574, "correr" }, { 10278, "habilidad" }, { 66118, "habilidad" }, { 67630, "habilidad" }, { 68646, "habilidad" }, { 68647, "habilidad" }, { 67700, "habilidad" }, { 68509, "habilidad" }, { 68510, "habilidad" } }, -- DBM-Coliseum/Anub'arak.lua
    { 0, { 66020, "habilidad" }, { 66017, "habilidad" }, { 66115, "disipar" }, { 66009, "disipar" }, { 66613, "habilidad" }, { 66008, "habilidad" }, { 66010, "disipar" }, { 66011, "disipar" }, { 65802, "disipar" }, { 65801, "habilidad" }, { 65793, "habilidad" }, { 65790, "habilidad" }, { 65816, "suelo" }, { 65809, "habilidad" }, { 65820, "habilidad" }, { 65947, "habilidad" }, { 65927, "habilidad" }, { 65932, "habilidad" }, { 65931, "habilidad" }, { 65983, "disipar" }, { 65980, "disipar" }, { 66063, "disipar" }, { 66054, "habilidad" }, { 65544, "habilidad" }, { 65543, "habilidad" }, { 65545, "habilidad" }, { 65542, "habilidad" }, { 65860, "habilidad" }, { 66086, "interrumpir" }, { 65857, "habilidad" }, { 65859, "habilidad" }, { 66178, "habilidad" }, { 65960, "habilidad" }, { 65961, "habilidad" }, { 65871, "habilidad" }, { 66207, "habilidad" }, { 65878, "habilidad" }, { 65880, "habilidad" }, { 65869, "habilidad" }, { 68753, "habilidad" }, { 68754, "habilidad" }, { 68755, "habilidad" }, { 68758, "habilidad" }, { 68757, "habilidad" }, { 68756, "habilidad" }, { 66007, "habilidad" }, { 68145, "habilidad" }, { 68146, "habilidad" }, { 68147, "habilidad" }, { 68141, "habilidad" }, { 68139, "habilidad" }, { 68140, "habilidad" }, { 67974, "habilidad" }, { 67975, "habilidad" }, { 67976, "habilidad" }, { 68759, "habilidad" }, { 68760, "habilidad" }, { 68761, "habilidad" }, { 65929, "habilidad" }, { 65877, "habilidad" }, { 65817, "habilidad" }, { 68142, "habilidad" }, { 68143, "habilidad" }, { 68144, "habilidad" } }, -- DBM-Coliseum/Champions.lua
    { 0, { 66269, "habilidad" }, { 66258, "habilidad" }, { 66197, "habilidad" }, { 66237, "aviso" }, { 67031, "habilidad" }, { 66877, "suelo" }, { 66334, "aviso" }, { 67009, "disipar" }, { 66496, "apartarse" }, { 66532, "disipar" }, { 66963, "habilidad" }, { 66964, "habilidad" }, { 66965, "habilidad" }, { 66228, "habilidad" }, { 67106, "habilidad" }, { 67107, "habilidad" }, { 67108, "habilidad" }, { 67901, "habilidad" }, { 67902, "habilidad" }, { 67903, "habilidad" }, { 67898, "habilidad" }, { 67899, "habilidad" }, { 67900, "habilidad" }, { 68123, "habilidad" }, { 68124, "habilidad" }, { 68125, "habilidad" }, { 67051, "habilidad" }, { 67050, "habilidad" }, { 67049, "habilidad" }, { 66528, "habilidad" }, { 67029, "habilidad" }, { 67030, "habilidad" }, { 67905, "habilidad" }, { 67906, "habilidad" }, { 67907, "habilidad" }, { 67070, "habilidad" }, { 67071, "habilidad" }, { 67072, "habilidad" }, { 68716, "habilidad" }, { 68717, "habilidad" }, { 68718, "habilidad" } }, -- DBM-Coliseum/Jaraxxus.lua
    { 0, { 150, "habilidad" }, { 66331, "acumulaciones" }, { 66317, "suelo" }, { 66636, "acumulaciones" }, { 66330, "aviso" }, { 66883, "habilidad" }, { 66823, "apartarse" }, { 66869, "aviso" }, { 68335, "habilidad" }, { 66948, "habilidad" }, { 66947, "habilidad" }, { 66794, "habilidad" }, { 66819, "habilidad" }, { 66820, "habilidad" }, { 66901, "habilidad" }, { 66902, "habilidad" }, { 66824, "habilidad" }, { 66879, "habilidad" }, { 66689, "habilidad" }, { 66759, "disipar" }, { 52311, "correr" }, { 66758, "habilidad" }, { 66683, "habilidad" }, { 66313, "habilidad" }, { 67647, "habilidad" }, { 67648, "habilidad" }, { 67649, "habilidad" }, { 67644, "habilidad" }, { 67645, "habilidad" }, { 67646, "habilidad" }, { 66821, "habilidad" }, { 66818, "habilidad" }, { 67615, "habilidad" }, { 67616, "habilidad" }, { 67617, "habilidad" }, { 67627, "habilidad" }, { 67628, "habilidad" }, { 67629, "habilidad" }, { 67641, "habilidad" }, { 67642, "habilidad" }, { 67643, "habilidad" }, { 67612, "habilidad" }, { 67613, "habilidad" }, { 67614, "habilidad" }, { 67624, "habilidad" }, { 67625, "habilidad" }, { 67626, "habilidad" }, { 67650, "habilidad" }, { 67651, "habilidad" }, { 67652, "habilidad" }, { 67477, "habilidad" }, { 67478, "habilidad" }, { 67479, "habilidad" }, { 67657, "habilidad" }, { 67658, "habilidad" }, { 67659, "habilidad" }, { 67618, "habilidad" }, { 67619, "habilidad" }, { 67620, "habilidad" }, { 66320, "habilidad" }, { 67472, "habilidad" }, { 67473, "habilidad" }, { 67475, "habilidad" }, { 66881, "habilidad" }, { 67638, "habilidad" }, { 67639, "habilidad" }, { 67640, "habilidad" } }, -- DBM-Coliseum/NorthrendBeasts.lua
    { 0, { 65916, "defensivo" }, { 65724, "aviso" }, { 65748, "aviso" }, { 65875, "habilidad" }, { 65950, "habilidad" }, { 66001, "habilidad" }, { 66046, "habilidad" }, { 67206, "habilidad" }, { 67207, "habilidad" }, { 67208, "habilidad" }, { 66058, "habilidad" }, { 67182, "habilidad" }, { 67183, "habilidad" }, { 67184, "habilidad" }, { 67303, "habilidad" }, { 67304, "habilidad" }, { 67305, "habilidad" }, { 65876, "habilidad" }, { 67306, "habilidad" }, { 67307, "habilidad" }, { 67308, "habilidad" }, { 67213, "habilidad" }, { 67214, "habilidad" }, { 67215, "habilidad" }, { 67216, "habilidad" }, { 67217, "habilidad" }, { 67218, "habilidad" }, { 67296, "habilidad" }, { 67297, "habilidad" }, { 67298, "habilidad" }, { 67281, "habilidad" }, { 67282, "habilidad" }, { 67283, "habilidad" }, { 67246, "habilidad" }, { 65879, "habilidad" }, { 67244, "habilidad" }, { 67245, "habilidad" }, { 67248, "habilidad" }, { 67249, "habilidad" }, { 67250, "habilidad" }, { 65874, "habilidad" }, { 67256, "habilidad" }, { 67257, "habilidad" }, { 67258, "habilidad" }, { 65858, "habilidad" }, { 67259, "habilidad" }, { 67260, "habilidad" }, { 67261, "habilidad" } }, -- DBM-Coliseum/Twins.lua
    { 2, { 56140, "habilidad" }, { 56105, "habilidad" }, { 56505, "aviso" }, { 60936, "defensivo" }, { 57430, "apartarse" }, { 57407, "habilidad" } }, -- DBM-EyeOfEternity/Malygos.lua
    { 0, { 36300, "habilidad" }, { 33525, "habilidad" }, { 33654, "apartarse" }, { 36297, "habilidad" }, { 36240, "suelo" } }, -- DBM-Gruul/Gruul.lua
    { 0, { 33238, "correr" }, { 33131, "habilidad" }, { 33054, "habilidad" }, { 33147, "habilidad" }, { 33152, "interrumpir" }, { 33144, "interrumpir" } }, -- DBM-Gruul/Maulgar.lua
    { 0, { 31306, "habilidad" }, { 31298, "habilidad" }, { 31299, "aviso" } }, -- DBM-Hyjal/Anetheron.lua
    { 0, { 31972, "habilidad" }, { 32014, "aviso" }, { 31970, "habilidad" } }, -- DBM-Hyjal/Archimonde.lua
    { 0, { 31344, "habilidad" }, { 31347, "aviso" }, { 31340, "apartarse" } }, -- DBM-Hyjal/Azgalor.lua
    { 0, { 31447, "habilidad" }, { 31480, "habilidad" } }, -- DBM-Hyjal/Kazrogal.lua
    { 0, { 31249, "aviso" }, { 31258, "suelo" }, modelo = "creature\\lich\\lich.m2" }, -- DBM-Hyjal/RageWinterchill.lua
    { 1, { 69766, "acumulaciones" }, { 70106, "acumulaciones" }, { 70126, "apartarse" }, { 69649, "habilidad" }, { 69762, "aviso" }, { 70123, "correr" }, { 110, "habilidad" }, { 71077, "habilidad" }, { 70128, "acumulaciones" }, { 71056, "habilidad" }, { 71057, "habilidad" }, { 71058, "habilidad" }, { 73061, "habilidad" }, { 73062, "habilidad" }, { 73063, "habilidad" }, { 73064, "habilidad" }, { 70117, "habilidad" }, { 70127, "habilidad" }, { 72528, "habilidad" }, { 72529, "habilidad" }, { 72530, "habilidad" }, { 70157, "habilidad" } }, -- DBM-Icecrown/FrostwingHalls/Sindragosa.lua
    { 0, { 70751, "habilidad" }, { 70633, "defensivo" }, { 71179, "suelo" }, { 70588, "habilidad" }, { 72483, "habilidad" }, { 69325, "aviso" }, { 70935, "aviso" }, { 70873, "habilidad" }, { 70922, "habilidad" }, { 70754, "habilidad" }, { 71748, "habilidad" }, { 72023, "habilidad" }, { 72024, "habilidad" }, { 71189, "habilidad" }, { 71741, "habilidad" }, { 71283, "habilidad" }, { 72025, "habilidad" }, { 72026, "habilidad" }, { 71738, "habilidad" }, { 72022, "habilidad" }, { 71730, "habilidad" }, { 71941, "habilidad" }, { 71086, "habilidad" }, { 71743, "habilidad" }, { 72030, "habilidad" } }, -- DBM-Icecrown/FrostwingHalls/Valithria.lua
    { 0, { 72999, "acumulaciones" }, { 72053, "aviso" }, { 72037, "apartarse" }, { 72039, "apartarse" }, { 71718, "habilidad" }, { 72040, "correr" }, { 71807, "habilidad" }, { 71943, "habilidad" }, { 73037, "habilidad" }, { 73038, "habilidad" }, { 73039, "habilidad" }, { 70952, "habilidad" }, { 70981, "habilidad" }, { 70982, "habilidad" }, { 72796, "habilidad" }, { 72797, "habilidad" }, { 72798, "habilidad" }, { 71822, "habilidad" } }, -- DBM-Icecrown/TheCrimsonHall/BPCouncil.lua
    { 0, { 71340, "aviso" }, { 71510, "habilidad" }, { 71266, "suelo" }, { 73070, "habilidad" }, { 70946, "habilidad" }, { 70877, "aviso" }, { 70867, "aviso" }, { 71772, "aviso" }, { 70923, "aviso" }, { 70838, "habilidad" }, { 71474, "habilidad" }, { 70879, "habilidad" }, { 71473, "habilidad" }, { 71525, "habilidad" }, { 71530, "habilidad" }, { 71531, "habilidad" }, { 71532, "habilidad" }, { 71533, "habilidad" }, { 71818, "habilidad" }, { 71819, "habilidad" }, { 71820, "habilidad" }, { 71821, "habilidad" }, { 71726, "habilidad" }, { 71727, "habilidad" }, { 71728, "habilidad" }, { 71729, "habilidad" }, { 71277, "habilidad" }, { 72638, "habilidad" }, { 72639, "habilidad" }, { 72640, "habilidad" }, { 72637, "habilidad" }, modelo = "creature\\bloodqueen\\bloodqueen.m2" }, -- DBM-Icecrown/TheCrimsonHall/Lanathel.lua
    { 2, { 70372, "habilidad" }, { 70358, "habilidad" }, { 72143, "aviso" }, { 70337, "apartarse" }, { 70541, "aviso" }, { 73539, "apartarse" }, { 28747, "aviso" }, { 72762, "apartarse" }, { 69409, "provocar" }, { 69037, "habilidad" }, { 70498, "habilidad" }, { 68980, "aviso" }, { 73650, "habilidad" }, { 73654, "aviso" }, { 162, "habilidad" }, { 68981, "habilidad" }, { 72262, "habilidad" }, { 69200, "aviso" }, { 69103, "apartarse" }, { 68983, "suelo" }, { 69242, "habilidad" }, { 74270, "habilidad" }, { 74271, "habilidad" }, { 74272, "habilidad" }, { 72259, "habilidad" }, { 74273, "habilidad" }, { 74274, "habilidad" }, { 74275, "habilidad" }, { 72146, "habilidad" }, { 72147, "habilidad" }, { 72148, "habilidad" }, { 73779, "habilidad" }, { 73780, "habilidad" }, { 73781, "habilidad" }, { 72350, "habilidad" }, { 73800, "habilidad" }, { 73801, "habilidad" }, { 73802, "habilidad" }, { 73912, "habilidad" }, { 73913, "habilidad" }, { 73914, "habilidad" }, { 73797, "habilidad" }, { 73798, "habilidad" }, { 73799, "habilidad" }, { 74325, "habilidad" }, { 74326, "habilidad" }, { 74327, "habilidad" }, { 74295, "habilidad" }, { 74296, "habilidad" }, { 74297, "habilidad" }, { 72754, "habilidad" }, { 73708, "habilidad" }, { 73709, "habilidad" }, { 73710, "habilidad" }, { 70338, "habilidad" }, { 73785, "habilidad" }, { 73786, "habilidad" }, { 73787, "habilidad" }, { 73655, "habilidad" }, { 73791, "habilidad" }, { 73792, "habilidad" }, { 73793, "habilidad" } }, -- DBM-Icecrown/TheFrozenThrone/LichKing.lua
    { 0, { 72737, "habilidad" }, { 72378, "habilidad" }, { 72293, "habilidad" }, { 72385, "habilidad" }, { 72410, "provocar" }, { 72444, "aviso" }, { 72173, "habilidad" }, { 72769, "aviso" }, { 73058, "habilidad" }, { 72441, "habilidad" }, { 72442, "habilidad" }, { 72443, "habilidad" }, { 72172, "habilidad" }, { 72356, "habilidad" }, { 72357, "habilidad" }, { 72358, "habilidad" } }, -- DBM-Icecrown/TheLowerSpire/Deathbringer.lua
    { 1, { 70900, "habilidad" }, { 70901, "habilidad" }, { 70674, "disipar" }, { 71236, "correr" }, { 71289, "habilidad" }, { 71001, "suelo" }, { 71426, "correr" }, { 71204, "acumulaciones" }, { 71237, "aviso" }, { 72007, "interrumpir" }, { 72905, "habilidad" }, { 71420, "habilidad" }, { 72501, "habilidad" }, { 72502, "habilidad" }, { 72499, "habilidad" }, { 72500, "habilidad" }, { 72497, "habilidad" }, { 72496, "habilidad" }, { 72906, "habilidad" }, { 72907, "habilidad" }, { 72908, "habilidad" }, { 72108, "habilidad" }, { 72109, "habilidad" }, { 72110, "habilidad" }, { 70842, "habilidad" } }, -- DBM-Icecrown/TheLowerSpire/Deathwhisper.lua
    { 0, { 69705, "habilidad" }, { 71188, "habilidad" }, { 71193, "habilidad" }, { 71195, "habilidad" }, { 69638, "habilidad" }, { 69652, "habilidad" }, { 69651, "habilidad" }, { 72306, "habilidad" } }, -- DBM-Icecrown/TheLowerSpire/GunshipBattle.lua
    { 0, { 69076, "correr" }, { 69057, "habilidad" }, { 72669, "habilidad" }, { 69146, "suelo" }, { 69065, "habilidad" }, { 70826, "habilidad" }, { 72088, "habilidad" }, { 72089, "habilidad" }, { 73144, "habilidad" }, { 73145, "habilidad" }, { 69062, "habilidad" }, { 72670, "habilidad" } }, -- DBM-Icecrown/TheLowerSpire/LordMarrowgar.lua
    { 0, { 69166, "acumulaciones" }, { 72219, "acumulaciones" }, { 69279, "aviso" }, { 69240, "aviso" }, { 69195, "aviso" }, { 72297, "esquivar" }, { 71219, "habilidad" }, { 73031, "habilidad" }, { 73032, "habilidad" }, { 69278, "habilidad" }, { 71221, "habilidad" }, { 71912, "habilidad" }, { 72551, "habilidad" }, { 72552, "habilidad" }, { 72553, "habilidad" }, { 71218, "habilidad" }, { 73019, "habilidad" }, { 73020, "habilidad" }, { 69291, "habilidad" }, { 72101, "habilidad" }, { 72102, "habilidad" }, { 72103, "habilidad" } }, -- DBM-Icecrown/ThePlagueworks/Festergut.lua
    { 2, { 70542, "habilidad" }, { 70539, "habilidad" }, { 70341, "habilidad" }, { 70351, "habilidad" }, { 70447, "apartarse" }, { 70672, "correr" }, { 70911, "aviso" }, { 72833, "apartarse" }, { 71255, "apartarse" }, { 72295, "apartarse" }, { 71279, "habilidad" }, { 72451, "habilidad" }, { 71617, "habilidad" }, { 72843, "habilidad" }, { 70352, "aviso" }, { 70353, "aviso" }, { 71621, "habilidad" }, { 71966, "habilidad" }, { 71967, "habilidad" }, { 71968, "habilidad" }, { 72842, "habilidad" }, { 72851, "habilidad" }, { 72852, "habilidad" }, { 72850, "habilidad" }, { 72455, "habilidad" }, { 72832, "habilidad" }, { 73121, "habilidad" }, { 73122, "habilidad" }, { 73120, "habilidad" }, { 71893, "habilidad" }, { 72855, "habilidad" }, { 72856, "habilidad" }, { 72615, "habilidad" }, { 74280, "habilidad" }, { 74281, "habilidad" }, { 72836, "habilidad" }, { 72837, "habilidad" }, { 72838, "habilidad" }, { 72463, "habilidad" }, { 72671, "habilidad" }, { 72672, "habilidad" }, { 72457, "habilidad" }, { 72875, "habilidad" }, { 72876, "habilidad" }, { 74118, "habilidad" }, { 74119, "habilidad" }, { 71615, "habilidad" } }, -- DBM-Icecrown/ThePlagueworks/Putricide.lua
    { 0, { 69508, "aviso" }, { 69674, "aviso" }, { 69760, "aviso" }, { 69774, "apartarse" }, { 69558, "habilidad" }, { 72272, "aviso" }, { 69839, "esquivar" }, { 71208, "habilidad" }, { 71224, "habilidad" }, { 73022, "habilidad" }, { 73023, "habilidad" }, { 72273, "habilidad" } }, -- DBM-Icecrown/ThePlagueworks/Rotface.lua
    { 1, { 29711, "habilidad" }, { 29833, "habilidad" }, { 43127, "habilidad" }, { 29714, "habilidad" }, { 29799, "habilidad" } }, -- DBM-Karazhan/Attumen.lua
    { 0, { 30752, "habilidad" }, { 30753, "correr" } }, -- DBM-Karazhan/BigBadWolf.lua
    { 0, { 37471, "habilidad" }, { 37472, "habilidad" }, { 30529, "habilidad" }, { 108, "habilidad" } }, -- DBM-Karazhan/Chess.lua
    { 0, { 30254, "habilidad" }, { 30403, "habilidad" }, { 30235, "habilidad" } }, -- DBM-Karazhan/Curator.lua
    { 0, { 29511, "habilidad" }, { 29522, "apartarse" } }, -- DBM-Karazhan/MaidenOfVirtue.lua
    { 0, { 29448, "habilidad" }, { 37066, "habilidad" }, { 29425, "habilidad" }, { 34694, "habilidad" }, { 29572, "habilidad" }, { 37023, "habilidad" }, { 29405, "habilidad" }, { 35096, "interrumpir" }, { 29562, "interrumpir" } }, -- DBM-Karazhan/Moroes.lua
    { 0, { 38523, "habilidad" }, { 37063, "habilidad" }, { 30533, "suelo" }, { 37014, "habilidad" } }, -- DBM-Karazhan/Netherspite.lua
    { 0, { 36922, "habilidad" }, { 30130, "habilidad" }, { 37098, "habilidad" }, { 30129, "suelo" }, { 30128, "aviso" } }, -- DBM-Karazhan/Nightbane.lua
    { 2, { 30852, "correr" }, { 37277, "habilidad" }, { 30859, "habilidad" }, { 30843, "aviso" }, { 39095, "habilidad" }, { 30898, "habilidad" }, { 30854, "habilidad" } }, -- DBM-Karazhan/PrinceMalchezaar.lua
    { 2, { 30878, "habilidad" }, { 30841, "habilidad" }, { 30887, "habilidad" }, { 30830, "habilidad" }, { 30822, "habilidad" } }, -- DBM-Karazhan/RomuloAndJulianne.lua
    { 0, { 30004, "habilidad" }, { 29946, "habilidad" }, { 29969, "habilidad" }, { 37053, "habilidad" }, { 29991, "habilidad" }, { 29973, "correr" }, { 29951, "suelo" }, { 29962, "habilidad" }, { 37051, "habilidad" }, { 37052, "habilidad" } }, -- DBM-Karazhan/ShadeOfAran.lua
    { 0, { 30065, "habilidad" }, { 30066, "habilidad" }, { 30115, "aviso" } }, -- DBM-Karazhan/TerestianIllhoof.lua
    { 0, { 31013, "habilidad" }, { 31046, "habilidad" }, { 32337, "habilidad" } }, -- DBM-Karazhan/WizardOfOz.lua
    { 0, { 19492, "habilidad" }, { 15732, "habilidad" } }, -- DBM-MC/Garr.lua
    { 0, { 19695, "correr" }, { 20475, "aviso" }, { 20478, "habilidad" }, { 19659, "disipar" } }, -- DBM-MC/Geddon.lua
    { 0, { 19717, "suelo" }, { 19716, "habilidad" }, { 20277, "habilidad" } }, -- DBM-MC/Gehennas.lua
    { 0, { 20553, "habilidad" } }, -- DBM-MC/Golemagg.lua
    { 0, { 19702, "habilidad" }, { 19703, "habilidad" }, { 20604, "aviso" } }, -- DBM-MC/Lucifron.lua
    { 0, { 19408, "habilidad" }, { 19451, "disipar" }, { 19428, "habilidad" } }, -- DBM-MC/Magmadar.lua
    { 0, { 20534, "habilidad" }, { 21075, "reflejo" }, { 20619, "reflejo" } }, -- DBM-MC/Majordomo.lua
    { 0, { 20566, "habilidad" }, { 21107, "habilidad" }, { 20568, "habilidad" }, { 19629, "habilidad" } }, -- DBM-MC/Ragnaros.lua
    { 0, { 19713, "habilidad" }, { 19714, "disipar" }, { 19715, "habilidad" }, { 23138, "provocar" } }, -- DBM-MC/Shazzrah.lua
    { 0, { 19779, "habilidad" }, { 19780, "habilidad" }, { 19776, "habilidad" }, { 20294, "habilidad" }, { 19775, "interrumpir" } }, -- DBM-MC/Sulfuron.lua
    { 2, { 30528, "interrumpir" }, { 30511, "habilidad" }, { 30757, "habilidad" }, { 30657, "habilidad" }, { 30616, "interrumpir" }, { 120, "habilidad" } }, -- DBM-Magtheridon/Magtheridon.lua
    { 0, { 28785, "aviso" }, { 28783, "habilidad" }, { 56090, "habilidad" }, { 54021, "habilidad" } }, -- DBM-Naxx/ArachnidQuarter/Anub'Rekhan.lua
    { 0, { 28732, "habilidad" }, { 28131, "defensivo" }, { 28794, "suelo" }, { 54098, "habilidad" }, { 28798, "habilidad" }, { 54100, "habilidad" }, { 54097, "habilidad" }, { 54099, "habilidad" }, { 28796, "habilidad" } }, -- DBM-Naxx/ArachnidQuarter/Faerlina.lua
    { 0, { 28622, "cambiar" }, { 29484, "habilidad" }, { 54125, "habilidad" } }, -- DBM-Naxx/ArachnidQuarter/Maexxna.lua
    { 0, { 19451, "disipar" }, { 28374, "habilidad" }, { 28371, "habilidad" }, { 28375, "habilidad" }, { 54426, "habilidad" } }, -- DBM-Naxx/ConstructQuarter/Gluth.lua
    { 0, { 28169, "aviso" }, { 28240, "habilidad" }, { 54364, "habilidad" }, { 28157, "habilidad" } }, -- DBM-Naxx/ConstructQuarter/Grobbulus.lua
    { 0, { 28308, "habilidad" }, { 59192, "habilidad" } }, -- DBM-Naxx/ConstructQuarter/Patchwerk.lua
    { 0, { 28089, "habilidad" }, { 28338, "habilidad" } }, -- DBM-Naxx/ConstructQuarter/Thaddius.lua
    { 2, { 27808, "aviso" }, { 27810, "apartarse" }, { 27819, "apartarse" }, { 28410, "habilidad" }, { 29897, "esbirros" }, { 228, "habilidad" }, modelo = "creature\\lich\\lich.m2" }, -- DBM-Naxx/FrostwyrmLair/Kel'Thuzad.lua
    { 0, { 28542, "habilidad" }, { 28560, "habilidad" }, { 28547, "suelo" }, { 28522, "habilidad" }, { 28524, "aviso" }, { 55665, "habilidad" }, { 55696, "habilidad" }, { 55699, "habilidad" } }, -- DBM-Naxx/FrostwyrmLair/Sapphiron.lua
    { 1, { 277, "habilidad" }, { 155, "habilidad" } }, -- DBM-Naxx/MilitaryQuarter/Gothik.lua
    { 0, { 57467, "habilidad" }, { 28863, "aviso" }, { 28883, "habilidad" }, { 29061, "habilidad" }, { 28884, "habilidad" }, { 28832, "habilidad" }, { 28833, "habilidad" }, { 28834, "habilidad" }, { 28835, "habilidad" }, { 53638, "habilidad" }, { 57466, "habilidad" }, { 32455, "habilidad" } }, -- DBM-Naxx/MilitaryQuarter/Horsemen.lua
    { 0, { 29107, "habilidad" }, { 29060, "habilidad" }, { 29061, "habilidad" }, { 605, "habilidad" }, { 55543, "habilidad" } }, -- DBM-Naxx/MilitaryQuarter/Razuvious.lua
    { 0, { 30122, "habilidad" } }, -- DBM-Naxx/PlagueQuarter/Heigan.lua
    { 0, { 32329, "habilidad" }, { 29204, "habilidad" }, { 30281, "habilidad" }, { 55593, "habilidad" }, { 29234, "habilidad" }, { 55052, "habilidad" }, { 29185, "habilidad" }, { 29194, "habilidad" }, { 29196, "habilidad" }, { 29198, "habilidad" } }, -- DBM-Naxx/PlagueQuarter/Loatheb.lua
    { 0, { 29213, "habilidad" }, { 29208, "habilidad" }, { 29247, "esbirros" } }, -- DBM-Naxx/PlagueQuarter/Noth.lua
    { 2, { 18500, "habilidad" }, { 18435, "habilidad" }, { 18392, "habilidad" }, { 17646, "habilidad" }, { 17086, "habilidad" }, { 18584, "aviso" }, { 68959, "esbirros" }, { 68958, "correr" }, { 18431, "aviso" }, { 18351, "habilidad" }, { 18564, "habilidad" }, { 18576, "habilidad" }, { 18596, "habilidad" }, { 18609, "habilidad" }, { 18617, "habilidad" }, { 68970, "habilidad" }, { 68926, "habilidad" }, { 68963, "habilidad" }, { 68867, "habilidad" }, { 69286, "habilidad" } }, -- DBM-Onyxia/Onyxia.lua
    { 0, { 32637, "habilidad" }, { 32686, "habilidad" } }, -- DBM-Outland/Doomwalker.lua
    { 0, { 32964, "habilidad" }, { 32960, "aviso" }, { 21063, "disipar" } }, -- DBM-Outland/Kazzak.lua
    { 0, { 32346, "habilidad" }, { 32424, "habilidad" } }, -- DBM-Party-BC/Auct_Crypts/Maladaar.lua
    { 0, { 32300, "esquivar" } }, -- DBM-Party-BC/Auct_Crypts/Shirrak.lua
    { 0, { 40321, "habilidad" }, { 40303, "habilidad" }, { 40184, "aviso" } }, -- DBM-Party-BC/Auct_SethekkHalls/Anzu.lua
    { 0, { 38245, "habilidad" }, { 38197, "aviso" }, { 40425, "habilidad" }, { 43309, "habilidad" } }, -- DBM-Party-BC/Auct_SethekkHalls/Ikiss.lua
    { 0, { 33537, "habilidad" }, { 33538, "habilidad" }, { 33539, "habilidad" }, { 33540, "habilidad" } }, -- DBM-Party-BC/Auct_SethekkHalls/Syth.lua
    { 0, { 33547, "habilidad" } }, -- DBM-Party-BC/Auct_ShadowLabyrinth/Hellmaw.lua
    { 0, { 33676, "habilidad" } }, -- DBM-Party-BC/Auct_ShadowLabyrinth/Inciter.lua
    { 0, { 33711, "apartarse" }, { 33923, "correr" }, { 38794, "habilidad" }, { 38796, "habilidad" } }, -- DBM-Party-BC/Auct_ShadowLabyrinth/Murmur.lua
    { 0, { 33563, "habilidad" } }, -- DBM-Party-BC/Auct_ShadowLabyrinth/Vorpil.lua
    { 0, { 32358, "reflejo" }, { 38759, "habilidad" } }, -- DBM-Party-BC/Auct_Tombs/Pandemonius.lua
    { 0, { 32371, "esbirros" } }, -- DBM-Party-BC/Auct_Tombs/Shaffar.lua
    { 0, { 32361, "habilidad" }, { 33919, "aviso" } }, -- DBM-Party-BC/Auct_Tombs/Tavarok.lua
    { 0, { 36405, "habilidad" } }, -- DBM-Party-BC/Auct_Tombs/Yor.lua
    { 0, { 37605, "habilidad" }, { 31422, "habilidad" } }, -- DBM-Party-BC/CoT_BlackMorass/Aeonus.lua
    { 0, { 38539, "habilidad" }, { 31467, "disipar" }, { 31472, "habilidad" } }, -- DBM-Party-BC/CoT_BlackMorass/Deja.lua
    { 0, { 38592, "reflejo" }, { 31458, "disipar" } }, -- DBM-Party-BC/CoT_BlackMorass/Temporus.lua
    { 0, { 33792, "habilidad" }, { 31911, "habilidad" }, { 31909, "correr" } }, -- DBM-Party-BC/CoT_OldHillsbrad/Drake.lua
    { 0, { 31914, "habilidad" }, { 33834, "habilidad" } }, -- DBM-Party-BC/CoT_OldHillsbrad/EpochHunter.lua
    { 0, { 13005, "habilidad" }, { 29427, "interrumpir" }, { 38385, "apartarse" } }, -- DBM-Party-BC/CoT_OldHillsbrad/Skarloc.lua
    { 0, { 31985, "habilidad" }, { 34980, "habilidad" }, { 31991, "apartarse" } }, -- DBM-Party-BC/Coil_Slavepens/Mennu.lua
    { 0, { 34970, "habilidad" }, { 38801, "aviso" }, { 31956, "habilidad" } }, -- DBM-Party-BC/Coil_Slavepens/Rokmar.lua
    { 0, { 31543, "habilidad" }, { 31534, "reflejo" } }, -- DBM-Party-BC/Coil_Steamvault/Kalithresh.lua
    { 0, { 35107, "habilidad" } }, -- DBM-Party-BC/Coil_Steamvault/Steamrigger.lua
    { 0, { 25033, "habilidad" }, { 31718, "habilidad" }, { 31481, "habilidad" } }, -- DBM-Party-BC/Coil_Steamvault/Thespia.lua
    { 0, { 15716, "habilidad" } }, -- DBM-Party-BC/Coil_Underbog/Ghazan.lua
    { 0, { 31673, "habilidad" } }, -- DBM-Party-BC/Coil_Underbog/Hungarfen.lua
    { 0, { 31429, "habilidad" }, { 34971, "habilidad" } }, -- DBM-Party-BC/Coil_Underbog/Muselek.lua
    { 0, { 31715, "apartarse" }, { 31704, "habilidad" } }, -- DBM-Party-BC/Coil_Underbog/Stalker.lua
    { 0, { 30923, "habilidad" } }, -- DBM-Party-BC/Hellfire_BloodFurnace/Maker.lua
    { 0, { 37566, "apartarse" } }, -- DBM-Party-BC/Hellfire_Ramp/Omor.lua
    { 0, { 30689, "aviso" } }, -- DBM-Party-BC/Hellfire_Ramp/Vazruden.lua
    { 0, { 30739, "aviso" }, { 35429, "aviso" } }, -- DBM-Party-BC/Hellfire_ShatteredHalls/Kargath.lua
    { 0, { 30496, "habilidad" } }, -- DBM-Party-BC/Hellfire_ShatteredHalls/Nethekurse.lua
    { 0, { 27621, "habilidad" }, { 46195, "habilidad" }, { 46192, "habilidad" }, { 44141, "habilidad" }, { 13323, "habilidad" }, { 17843, "interrumpir" }, { 46181, "interrumpir" }, { 44175, "disipar" }, { 44256, "habilidad" }, { 44178, "habilidad" }, { 44291, "habilidad" }, { 46193, "habilidad" }, { 44174, "habilidad" } }, -- DBM-Party-BC/MagistersTerrace/Delrissa.lua
    { 0, { 46165, "habilidad" }, { 44224, "habilidad" }, { 36819, "interrumpir" }, { 44194, "cambiar" } }, -- DBM-Party-BC/MagistersTerrace/Kael'thas.lua
    { 0, { 44320, "habilidad" } }, -- DBM-Party-BC/MagistersTerrace/Selin.lua
    { 0, { 39009, "habilidad" }, { 36175, "correr" }, { 39013, "interrumpir" }, { 36144, "habilidad" }, { 36142, "habilidad" }, { 36173, "habilidad" } }, -- DBM-Party-BC/TK_Arcatraz/Dalliah.lua
    { 0, { 39019, "habilidad" }, { 39017, "habilidad" }, { 37162, "habilidad" }, { 36924, "habilidad" }, { 36929, "habilidad" }, { 39021, "habilidad" } }, -- DBM-Party-BC/TK_Arcatraz/Skyriss.lua
    { 0, { 36512, "habilidad" }, { 35759, "disipar" }, { 39006, "habilidad" } }, -- DBM-Party-BC/TK_Arcatraz/Soccothrates.lua
    { 0, { 36119, "habilidad" }, { 39005, "aviso" }, { 39367, "disipar" }, { 36121, "suelo" }, { 36127, "habilidad" }, { 30533, "habilidad" }, { 32863, "habilidad" } }, -- DBM-Party-BC/TK_Arcatraz/Zereketh.lua
    { 0, { 34752, "disipar" }, { 34557, "esbirros" } }, -- DBM-Party-BC/TK_Botanica/Freywinn.lua
    { 0, { 34697, "habilidad" } }, -- DBM-Party-BC/TK_Botanica/Laj.lua
    { 0, { 34803, "habilidad" } }, -- DBM-Party-BC/TK_Botanica/Sarannis.lua
    { 0, { 34661, "habilidad" }, { 34670, "habilidad" }, { 34660, "suelo" } }, -- DBM-Party-BC/TK_Botanica/Thorngrin.lua
    { 0, { 34727, "habilidad" }, { 34716, "habilidad" } }, -- DBM-Party-BC/TK_Botanica/WarpSplinter.lua
    { 0, { 39096, "habilidad" }, { 35158, "habilidad" }, { 35159, "habilidad" } }, -- DBM-Party-BC/TK_Mechanar/Capacitus.lua
    { 0, { 35322, "disipar" }, { 39193, "habilidad" } }, -- DBM-Party-BC/TK_Mechanar/Gyrokill.lua
    { 0, { 35322, "disipar" }, { 39194, "correr" }, { 39193, "habilidad" }, { 35327, "habilidad" } }, -- DBM-Party-BC/TK_Mechanar/Ironhand.lua
    { 0, { 35280, "habilidad" } }, -- DBM-Party-BC/TK_Mechanar/Pathaleon.lua
    { 0, { 3815, "habilidad" }, { 3490, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/Akumai.lua
    { 0, { 6533, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/Gelihast.lua
    { 0, { 5568, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/GhamooRa.lua
    { 0, { 246, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/LadySerevess.lua
    { 0, { 8399, "habilidad" } }, -- DBM-Party-Classic/BlackfathomDeeps/TwilightLordKelris.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/AmbassadorFlamelash.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/BaelGar.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/EmperorDagranThaurissan.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/FineousDarkvire.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/GeneralAngerforge.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/Gerstahn.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/GolemLordArgelmach.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/HoundmasterGrebmar.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/HurleyBlackbreath.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/LordIncendius.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/LordRoccor.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/Magmus.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/Phalanx.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/PluggerSpazzring.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/PyromancerLoregrain.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/TheSeven.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/BlackrockDepths/WardenStilgiss.lua
    { 0, { 5208, "habilidad" } }, -- DBM-Party-Classic/Deadmines/CaptainGreenskin.lua
    { 0, { 5174, "interrumpir" } }, -- DBM-Party-Classic/Deadmines/Cookie.lua
    { 0, { 3391, "habilidad" }, { 5200, "habilidad" } }, -- DBM-Party-Classic/Deadmines/EdwinVanCleef.lua
    { 0, { 5213, "habilidad" } }, -- DBM-Party-Classic/Deadmines/Gilnid.lua
    { 0, { 12097, "habilidad" } }, -- DBM-Party-Classic/Deadmines/MinerJohnson.lua
    { 0, { 6435, "habilidad" }, { 6264, "habilidad" }, { 6432, "habilidad" } }, -- DBM-Party-Classic/Deadmines/MrSmite.lua
    { 0, { 6304, "habilidad" } }, -- DBM-Party-Classic/Deadmines/RhahkZor.lua
    { 0, { 7399, "habilidad" }, { 6713, "habilidad" }, { 5141, "habilidad" } }, -- DBM-Party-Classic/Deadmines/SneedsShredder.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/Alzzin.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/CaptainKromcrush.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/ChoRush.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/GuardFengus.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/GuardMoldar.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/GuardSlipkik.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/Hydrospawn.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/IllyannaRavenoak.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/Immolthar.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/KingGordok.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/Lethtendris.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/MagisterKelendris.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/PrinceTortheldrin.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/StomperKreeg.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/DireMaul/TendrisWarpwood.lua
    { 0, { 22651, "habilidad" } }, -- DBM-Party-Classic/DireMaul/ZevrimThornhoof.lua
    { 0, { 10887, "aviso" }, { 8374, "habilidad" } }, -- DBM-Party-Classic/Gnomeregan/CrowdPummeler.lua
    { 0, { 11084, "habilidad" }, { 11082, "interrumpir" }, { 11085, "interrumpir" } }, -- DBM-Party-Classic/Gnomeregan/Electrocutioner6000.lua
    { 0, { 10101, "habilidad" }, { 11511, "habilidad" }, { 11130, "habilidad" } }, -- DBM-Party-Classic/Gnomeregan/MekgineerThermaplugg.lua
    { 0, { 21687, "habilidad" } }, -- DBM-Party-Classic/Gnomeregan/ViscousFallout.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/Gizrul.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/Halycon.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/HighlordOmokk.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/MotherSmolderweb.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/OverlordWyrmthalak.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/QuartermasterZigris.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/ShadowHunterVoshgajin.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/UrokDoomhowl.lua
    { 0, { 32346, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/LowerBlackrockSpire/WarMasterVoone.lua
    { 0, { 12747, "habilidad" }, { 21968, "habilidad" }, { 21807, "interrumpir" } }, -- DBM-Party-Classic/Maraudon/CelebrastheCursed.lua
    { 0, { 21808, "habilidad" }, { 11130, "habilidad" }, { 5568, "habilidad" }, { 21807, "interrumpir" } }, -- DBM-Party-Classic/Maraudon/Landslide.lua
    { 0, { 7964, "habilidad" } }, -- DBM-Party-Classic/Maraudon/LordVyletongue.lua
    { 0, { 21707, "habilidad" }, { 10966, "habilidad" } }, -- DBM-Party-Classic/Maraudon/Noxxion.lua
    { 0, { 21869, "habilidad" }, { 21832, "habilidad" }, { 21909, "correr" }, { 12747, "habilidad" } }, -- DBM-Party-Classic/Maraudon/PrincessTheradras.lua
    { 0, { 16495, "habilidad" } }, -- DBM-Party-Classic/Maraudon/Rotgrip.lua
    { 0, { 21833, "habilidad" } }, -- DBM-Party-Classic/Maraudon/TinkererGizlock.lua
    { 0, { 744, "habilidad" } }, -- DBM-Party-Classic/RagefireChasm/Bazzalan.lua
    { 0, { 18267, "habilidad" }, { 20800, "habilidad" }, { 6304, "habilidad" } }, -- DBM-Party-Classic/RagefireChasm/Jergosh.lua
    { 0, { 18072, "habilidad" }, { 11970, "habilidad" } }, -- DBM-Party-Classic/RagefireChasm/Taragaman.lua
    { 0, { 13009, "habilidad" }, { 12675, "interrumpir" }, { 13322, "cambiar" }, { 12642, "habilidad" } }, -- DBM-Party-Classic/RazorfenDowns/AmnennartheColdbringer.lua
    { 0, { 12795, "habilidad" } }, -- DBM-Party-Classic/RazorfenDowns/Glutton.lua
    { 0, { 12470, "habilidad" }, { 12466, "interrumpir" } }, -- DBM-Party-Classic/RazorfenDowns/MordreshFireEye.lua
    { 0, { 11442, "habilidad" }, { 12946, "disipar" } }, -- DBM-Party-Classic/RazorfenDowns/PlaguemawtheRotting.lua
    { 0, { 7645, "habilidad" }, { 12039, "interrumpir" } }, -- DBM-Party-Classic/RazorfenDowns/Ragglesnout.lua
    { 0, { 12255, "habilidad" }, { 12252, "habilidad" } }, -- DBM-Party-Classic/RazorfenDowns/Tutenkash.lua
    { 0, { 8269, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/AgathelostheRaging.lua
    { 0, { 8286, "habilidad" }, { 14900, "interrumpir" } }, -- DBM-Party-Classic/RazorfenKraul/AggemThorncurse.lua
    { 0, { 8361, "habilidad" }, { 8358, "habilidad" }, { 8292, "interrumpir" } }, -- DBM-Party-Classic/RazorfenKraul/CharlgaRazorflank.lua
    { 0, { 14515, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/DeathSpeakerJargba.lua
    { 0, { 8270, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/EarthcallerHalmgar.lua
    { 0, { 8259, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/OverlordRamtusk.lua
    { 0, { 8270, "habilidad" } }, -- DBM-Party-Classic/RazorfenKraul/Roogug.lua
    { 0, { 13323, "habilidad" }, { 8988, "habilidad" }, { 9433, "habilidad" }, { 9435, "correr" } }, -- DBM-Party-Classic/ScarletMonastery/ArcanistDoan.lua
    { 0, { 8814, "habilidad" }, { 12470, "habilidad" } }, -- DBM-Party-Classic/ScarletMonastery/BloodmageThalnos.lua
    { 0, { 8269, "habilidad" }, { 8989, "correr" } }, -- DBM-Party-Classic/ScarletMonastery/Herod.lua
    { 0, { 8282, "habilidad" } }, -- DBM-Party-Classic/ScarletMonastery/HighInquisitorFairbanks.lua
    { 0, { 6742, "habilidad" } }, -- DBM-Party-Classic/ScarletMonastery/HoundmasterLoksey.lua
    { 0, { 9034, "habilidad" } }, -- DBM-Party-Classic/ScarletMonastery/InterrogatorVishas.lua
    { 0, { 9256, "habilidad" }, { 12039, "interrumpir" } }, -- DBM-Party-Classic/ScarletMonastery/Mograine_and_Whitemane.lua
    { 0, { 17950, "habilidad" } }, -- DBM-Party-Classic/Scholomance/DarkmasterGandling.lua
    { 0, { 17820, "habilidad" } }, -- DBM-Party-Classic/Scholomance/LordAlexeiBarov.lua
    { 0, { 7621, "habilidad" }, { 7587, "habilidad" } }, -- DBM-Party-Classic/Shadowfangkeep/ArchmageArugal.lua
    { 0, { 7068, "habilidad" } }, -- DBM-Party-Classic/Shadowfangkeep/BaronSilverlaine.lua
    { 0, { 7125, "habilidad" } }, -- DBM-Party-Classic/Shadowfangkeep/FenrustheDevourer.lua
    { 0, { 7487, "habilidad" }, { 7489, "habilidad" }, { 7488, "habilidad" } }, -- DBM-Party-Classic/Shadowfangkeep/WolfMasterNandos.lua
    { 0, { 7964, "habilidad" } }, -- DBM-Party-Classic/StormwindStockaid/BazilThredd.lua
    { 0, { 6742, "habilidad" } }, -- DBM-Party-Classic/StormwindStockaid/Hamhock.lua
    { 0, { 17405, "habilidad" }, { 66290, "habilidad" }, { 13704, "habilidad" }, { 86620, "interrumpir" } }, -- DBM-Party-Classic/Stratholme/Balnazzar.lua
    { 0, { 16867, "habilidad" }, { 18327, "habilidad" }, { 17244, "cambiar" } }, -- DBM-Party-Classic/Stratholme/BaronessAnastari.lua
    { 0, { 12734, "habilidad" }, { 15245, "interrumpir" } }, -- DBM-Party-Classic/Stratholme/CommanderMalor.lua
    { 0, { 16798, "interrumpir" } }, -- DBM-Party-Classic/Stratholme/HearthsingerForresten.lua
    { 0, { 17293, "habilidad" }, { 17366, "habilidad" } }, -- DBM-Party-Classic/Stratholme/InstructorGalford.lua
    { 0, { 17473, "habilidad" }, { 17480, "habilidad" } }, -- DBM-Party-Classic/Stratholme/LordAuriusRivendare.lua
    { 0, { 10887, "habilidad" }, { 14099, "habilidad" } }, -- DBM-Party-Classic/Stratholme/MagistrateBarthilas.lua
    { 0, { 16869, "habilidad" } }, -- DBM-Party-Classic/Stratholme/MalekithePallid.lua
    { 0, { 17235, "habilidad" }, { 6016, "habilidad" } }, -- DBM-Party-Classic/Stratholme/Narubenkan.lua
    { 0, { 17307, "habilidad" }, { 5568, "habilidad" } }, -- DBM-Party-Classic/Stratholme/RamsteintheGorger.lua
    { 0, { 8599, "habilidad" } }, -- DBM-Party-Classic/Stratholme/TimmytheCruel.lua
    { 0, { 17279, "habilidad" } }, -- DBM-Party-Classic/Stratholme/WilleyHopebreaker.lua
    { 0, { 12889, "habilidad" }, { 12888, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/AvatarofHakkar.lua
    { 0, { 12882, "habilidad" }, { 12884, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/Dreamscythe.lua
    { 0, { 12882, "habilidad" }, { 12884, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/Hazzas.lua
    { 0, { 12492, "habilidad" }, { 8376, "habilidad" }, { 12468, "habilidad" }, { 12479, "aviso" }, { 12493, "habilidad" }, { 11639, "habilidad" }, { 12471, "interrumpir" } }, -- DBM-Party-Classic/SunkenTemple/JammalantheProphet.lua
    { 0, { 12882, "habilidad" }, { 12884, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/Morphaz.lua
    { 0, { 12890, "habilidad" }, { 12533, "habilidad" }, { 24375, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/ShadeofEranikus.lua
    { 0, { 12882, "habilidad" }, { 12884, "habilidad" } }, -- DBM-Party-Classic/SunkenTemple/Weaver.lua
    { 0, { 10132, "habilidad" }, { 10094, "habilidad" } }, -- DBM-Party-Classic/Uldaman/AncientStoneKeeper.lua
    { 0, { 10252, "habilidad" }, { 10258, "habilidad" }, { 6524, "habilidad" } }, -- DBM-Party-Classic/Uldaman/Archaedas.lua
    { 0, { 11969, "habilidad" }, { 6725, "interrumpir" }, { 3356, "interrumpir" } }, -- DBM-Party-Classic/Uldaman/GalgannFirehammer.lua
    { 0, { 6742, "habilidad" }, { 9906, "habilidad" }, { 3636, "habilidad" }, { 8292, "interrumpir" }, { 12167, "interrumpir" } }, -- DBM-Party-Classic/Uldaman/Grimlok.lua
    { 0, { 8374, "habilidad" }, { 11876, "habilidad" } }, -- DBM-Party-Classic/Uldaman/Ironaya.lua
    { 0, { 9941, "habilidad" }, { 10072, "habilidad" } }, -- DBM-Party-Classic/Uldaman/ObsidianSentinel.lua
    { 0, { 16006, "interrumpir" }, { 15801, "interrumpir" } }, -- DBM-Party-Classic/Uldaman/Revelosh.lua
    { 0, { 16805, "habilidad" } }, -- DBM-Party-Classic/UpperBlackrockSpire/GeneralDrakkisath.lua
    { 0, { 8040, "interrumpir" } }, -- DBM-Party-Classic/WailingCaverns/DeviateFaerieDragon.lua
    { 0, { 8040, "interrumpir" }, { 23381, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/LadyAnacondra.lua
    { 0, { 8040, "interrumpir" }, { 23381, "habilidad" }, { 17330, "habilidad" }, { 7965, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/LordCobrahn.lua
    { 0, { 8040, "interrumpir" }, { 23381, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/LordPythas.lua
    { 0, { 8040, "interrumpir" }, { 23381, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/LordSerpentis.lua
    { 0, { 7967, "interrumpir" }, { 7399, "habilidad" }, { 8150, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/MutanustheDevourer.lua
    { 0, { 6254, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/Skum.lua
    { 0, { 8142, "habilidad" } }, -- DBM-Party-Classic/WailingCaverns/VerantheEverliving.lua
    { 0, { 8376, "habilidad" }, { 4971, "habilidad" }, { 11895, "interrumpir" }, { 15982, "interrumpir" }, { 11894, "cambiar" } }, -- DBM-Party-Classic/ZulFarrak/Antusul.lua
    { 0, { 8269, "habilidad" } }, -- DBM-Party-Classic/ZulFarrak/ChiefUkorzSandscalp.lua
    { 0, { 11836, "habilidad" }, { 11902, "habilidad" } }, -- DBM-Party-Classic/ZulFarrak/Gahzrilla.lua
    { 0, { 12491, "interrumpir" } }, -- DBM-Party-Classic/ZulFarrak/HydromancerVelrath.lua
    { 0, { 8600, "habilidad" }, { 8362, "interrumpir" }, { 12039, "interrumpir" }, { 13704, "habilidad" } }, -- DBM-Party-Classic/ZulFarrak/Nekrum_Sezzziz.lua
    { 0, { 8600, "habilidad" }, { 11089, "habilidad" } }, -- DBM-Party-Classic/ZulFarrak/ThekatheMartyr.lua
    { 0, { 11086, "habilidad" }, { 12491, "interrumpir" }, { 15245, "interrumpir" } }, -- DBM-Party-Classic/ZulFarrak/WitchDoctorZumrah.lua
    { 0, { 57055, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/Amanitar.lua
    { 0, { 56926, "habilidad" }, { 56855, "habilidad" }, { 60029, "habilidad" }, { 60030, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/JedogaShadowseeker.lua
    { 0, { 56130, "habilidad" }, { 59467, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/Nadox.lua
    { 0, { 55959, "habilidad" }, { 55931, "habilidad" }, { 59513, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/Taldaram.lua
    { 0, { 62660, "esquivar" }, { 57496, "habilidad" } }, -- DBM-Party-WotLK/AhnKahet/Volazj.lua
    { 0, { 53472, "habilidad" }, { 59433, "habilidad" } }, -- DBM-Party-WotLK/AzjolNerub/Anubarak.lua
    { 0, { 53030, "habilidad" }, { 53400, "suelo" }, { 59417, "habilidad" }, { 59419, "habilidad" } }, -- DBM-Party-WotLK/AzjolNerub/Hadronox.lua
    { 0, { 52592, "aviso" }, { 59368, "habilidad" } }, -- DBM-Party-WotLK/AzjolNerub/Krikthir.lua
    { 0, { 48873, "habilidad" }, { 48920, "habilidad" }, { 22686, "habilidad" }, { 48878, "habilidad" } }, -- DBM-Party-WotLK/DrakTharon/Dred.lua
    { 1, { 49179, "habilidad" }, { 59856, "disipar" }, { 59854, "apartarse" } }, -- DBM-Party-WotLK/DrakTharon/NovosTheSummoner.lua
    { 0, { 49356, "habilidad" }, { 49548, "habilidad" }, { 59969, "habilidad" } }, -- DBM-Party-WotLK/DrakTharon/ProphetTharonja.lua
    { 0, { 59803, "habilidad" }, { 49555, "habilidad" } }, -- DBM-Party-WotLK/DrakTharon/Trollgore.lua
    { 0, { 68872, "aviso" }, { 68839, "apartarse" } }, -- DBM-Party-WotLK/ForgeofSouls/Bronjahm.lua
    { 0, { 68939, "habilidad" }, { 68820, "habilidad" }, { 69051, "reflejo" }, { 68899, "aviso" }, { 68982, "interrumpir" }, { 70322, "habilidad" }, { 70324, "habilidad" } }, -- DBM-Party-WotLK/ForgeofSouls/DevourerofSouls.lua
    { 0, { 54878, "habilidad" }, { 54850, "habilidad" }, { 59451, "suelo" } }, -- DBM-Party-WotLK/Gundrak/BloodstoneAnnihilator.lua
    { 0, { 59824, "apartarse" }, { 59829, "habilidad" }, { 59827, "habilidad" } }, -- DBM-Party-WotLK/Gundrak/Galdarah.lua
    { 0, { 55101, "habilidad" }, { 55098, "interrumpir" } }, -- DBM-Party-WotLK/Gundrak/Moorabi.lua
    { 0, { 55081, "habilidad" } }, -- DBM-Party-WotLK/Gundrak/Sladran.lua
    { 0, { 52027, "correr" }, { 52028, "habilidad" } }, -- DBM-Party-WotLK/HallsOfLightning/Bjarngrin.lua
    { 0, { 52770, "habilidad" }, { 52658, "apartarse" }, { 59795, "habilidad" } }, -- DBM-Party-WotLK/HallsOfLightning/Ionar.lua
    { 0, { 52960, "correr" }, { 59835, "habilidad" } }, -- DBM-Party-WotLK/HallsOfLightning/Loken.lua
    { 0, { 52237, "habilidad" }, { 59529, "habilidad" } }, -- DBM-Party-WotLK/HallsOfLightning/Volkhan.lua
    { 0, { 247, "habilidad" } }, -- DBM-Party-WotLK/HallsOfStone/BrannBronzebeard.lua
    { 0, { 50810, "habilidad" }, { 50833, "habilidad" } }, -- DBM-Party-WotLK/HallsOfStone/Krystallus.lua
    { 0, { 50761, "habilidad" }, { 50752, "habilidad" }, { 50760, "apartarse" }, { 59726, "habilidad" }, { 59772, "habilidad" }, { 59727, "habilidad" } }, -- DBM-Party-WotLK/HallsOfStone/MaidenOfGrief.lua
    { 0, { 50834, "apartarse" }, { 50840, "habilidad" }, { 59848, "habilidad" }, { 59861, "habilidad" }, { 51849, "habilidad" }, { 59846, "habilidad" } }, -- DBM-Party-WotLK/HallsOfStone/SjonnirTheIronshaper.lua
    { 0, { 72435, "habilidad" }, { 72426, "habilidad" }, { 72422, "habilidad" }, { 72452, "habilidad" }, { 72453, "habilidad" } }, -- DBM-Party-WotLK/HallsofReflection/Falric.lua
    { 0, { 72362, "apartarse" }, { 72363, "habilidad" }, { 72436, "habilidad" } }, -- DBM-Party-WotLK/HallsofReflection/Marwyn.lua
    { 0, { 150, "habilidad" } }, -- DBM-Party-WotLK/HallsofReflection/WaveTimers.lua
    { 0, { 58848, "habilidad" }, { 52772, "habilidad" }, { 52766, "habilidad" } }, -- DBM-Party-WotLK/OldStratholme/ChronoLordEpoch.lua
    { 0, { 52721, "habilidad" }, { 58849, "habilidad" } }, -- DBM-Party-WotLK/OldStratholme/MalGanis.lua
    { 0, { 52696, "habilidad" }, { 58823, "habilidad" } }, -- DBM-Party-WotLK/OldStratholme/Meathook.lua
    { 0, { 58845, "habilidad" }, { 52709, "habilidad" }, { 52451, "habilidad" } }, -- DBM-Party-WotLK/OldStratholme/SalrammTheFleshCrafter.lua
    { 0, { 68785, "habilidad" }, { 70381, "habilidad" }, { 68789, "apartarse" }, { 68786, "acumulaciones" }, { 68788, "habilidad" }, { 72930, "habilidad" }, { 70335, "habilidad" }, { 70336, "habilidad" } }, -- DBM-Party-WotLK/PitofSaron/ForgemasterGarfrost.lua
    { 0, { 68987, "correr" }, { 69024, "apartarse" }, { 69015, "aviso" }, { 68989, "correr" }, { 69029, "habilidad" }, { 70434, "habilidad" }, { 69012, "habilidad" }, { 70850, "habilidad" }, { 70436, "habilidad" } }, -- DBM-Party-WotLK/PitofSaron/Ick.lua
    { 0, { 69155, "habilidad" }, { 69172, "reflejo" }, { 69246, "apartarse" }, { 69238, "apartarse" }, { 69167, "aviso" }, { 69629, "habilidad" }, { 69627, "habilidad" }, { 69628, "habilidad" } }, -- DBM-Party-WotLK/PitofSaron/ScourgelordTyrannus.lua
    { 0, { 47743, "habilidad" } }, -- DBM-Party-WotLK/TheNexus/Anomalus.lua
    { 0, { 19134, "habilidad" }, { 38619, "correr" }, { 38618, "habilidad" } }, -- DBM-Party-WotLK/TheNexus/Commander.lua
    { 0, { 50997, "habilidad" }, { 48179, "habilidad" }, { 8599, "habilidad" } }, -- DBM-Party-WotLK/TheNexus/Keristrasza.lua
    { 0, { 48017, "habilidad" }, { 61564, "habilidad" }, { 47981, "reflejo" }, { 47958, "esquivar" }, { 57082, "habilidad" }, { 57083, "habilidad" }, { 57086, "habilidad" } }, -- DBM-Party-WotLK/TheNexus/OrmorokTheTreeShaper.lua
    { 0, { 51162, "habilidad" }, { 51170, "habilidad" } }, -- DBM-Party-WotLK/TheOculus/LeyGuardianEregos.lua
    { 0, { 51121, "aviso" }, { 51110, "apartarse" }, { 59376, "habilidad" }, { 59377, "habilidad" } }, -- DBM-Party-WotLK/TheOculus/MageLordUrom.lua
    { 0, { 51054, "habilidad" }, { 59371, "habilidad" } }, -- DBM-Party-WotLK/TheOculus/VarosCloudstrider.lua
    { 0, { 67823, "habilidad" }, { 67781, "apartarse" }, { 67751, "correr" }, { 67729, "habilidad" }, { 67886, "habilidad" }, { 67882, "habilidad" }, { 67876, "habilidad" } }, -- DBM-Party-WotLK/TrialoftheChampion/Black_Knight.lua
    { 0, { 67528, "habilidad" }, { 66043, "habilidad" }, { 67594, "apartarse" }, { 66045, "disipar" }, { 67534, "disipar" }, { 68318, "habilidad" }, { 68311, "habilidad" }, { 68316, "habilidad" } }, -- DBM-Party-WotLK/TrialoftheChampion/Champions.lua
    { 0, { 66515, "habilidad" }, { 66620, "habilidad" }, { 66537, "disipar" }, { 66538, "disipar" }, { 66619, "disipar" }, { 67679, "habilidad" }, { 67675, "habilidad" }, { 67676, "habilidad" }, { 67678, "habilidad" } }, -- DBM-Party-WotLK/TrialoftheChampion/Confessor.lua
    { 0, { 66867, "habilidad" }, { 66889, "habilidad" }, { 66935, "mirar" }, { 66940, "disipar" }, { 66905, "aviso" } }, -- DBM-Party-WotLK/TrialoftheChampion/Eadric_the_Pure.lua
    { 0, { 43650, "habilidad" }, { 52611, "habilidad" } }, -- DBM-Party-WotLK/UtgardeKeep/ConstructorAndController.lua
    { 0, { 42730, "habilidad" }, { 42729, "aviso" }, { 42723, "esquivar" }, { 42669, "habilidad" }, { 59706, "habilidad" }, { 59709, "habilidad" }, { 42708, "habilidad" }, { 59708, "habilidad" }, { 59734, "habilidad" }, { 59735, "habilidad" } }, -- DBM-Party-WotLK/UtgardeKeep/IngvarThePlunderer.lua
    { 0, { 48400, "habilidad" } }, -- DBM-Party-WotLK/UtgardeKeep/Keleseth.lua
    { 0, { 48261, "habilidad" }, { 59268, "habilidad" } }, -- DBM-Party-WotLK/UtgardePinnacle/GortokPalehoof.lua
    { 1, { 50258, "habilidad" }, { 59322, "correr" }, { 59331, "habilidad" }, { 50255, "habilidad" }, { 59334, "habilidad" }, { 50228, "habilidad" } }, -- DBM-Party-WotLK/UtgardePinnacle/SkadiTheRuthless.lua
    { 0, { 48267, "habilidad" }, { 48276, "habilidad" } }, -- DBM-Party-WotLK/UtgardePinnacle/SvalaSorrowgrave.lua
    { 0, { 48294, "habilidad" }, { 51750, "habilidad" }, { 59301, "habilidad" } }, -- DBM-Party-WotLK/UtgardePinnacle/Ymiron.lua
    { 0, { 58694, "habilidad" }, { 58693, "habilidad" }, { 59374, "disipar" }, { 59369, "habilidad" } }, -- DBM-Party-WotLK/VioletHold/Cyanigosa.lua
    { 0, { 54479, "habilidad" }, { 59471, "habilidad" } }, -- DBM-Party-WotLK/VioletHold/Erekem.lua
    { 0, { 54396, "habilidad" } }, -- DBM-Party-WotLK/VioletHold/Moragg.lua
    { 0, { 122, "habilidad" } }, -- DBM-Party-WotLK/VioletHold/PortalTimers.lua
    { 0, { 59743, "habilidad" }, { 59745, "disipar" }, { 54343, "aviso" }, { 54361, "habilidad" }, { 54524, "habilidad" } }, -- DBM-Party-WotLK/VioletHold/Zuramat.lua
    { 0, { 38451, "habilidad" }, { 38452, "habilidad" }, { 38455, "habilidad" }, { 38330, "interrumpir" }, { 38306, "cambiar" }, { 38304, "cambiar" }, { 38236, "cambiar" }, { 38445, "habilidad" }, { 38441, "habilidad" } }, -- DBM-Serpentshrine/Fathomlord.lua
    { 0, { 38235, "habilidad" }, { 38246, "habilidad" }, { 37935, "habilidad" }, { 38215, "habilidad" }, { 38216, "habilidad" }, { 38217, "habilidad" }, { 38219, "habilidad" }, { 38220, "habilidad" }, { 38221, "habilidad" }, { 38218, "habilidad" }, { 38231, "habilidad" }, { 40584, "habilidad" }, { 38222, "habilidad" }, { 38230, "habilidad" }, { 40583, "habilidad" }, { 25035, "habilidad" } }, -- DBM-Serpentshrine/Hydross.lua
    { 1, { 37676, "aviso" }, { 37749, "habilidad" }, { 37640, "correr" } }, -- DBM-Serpentshrine/Leotheras.lua
    { 0, { 37363, "habilidad" }, { 37433, "aviso" }, { 120, "habilidad" }, { 20568, "habilidad" } }, -- DBM-Serpentshrine/TheLurkerBelow.lua
    { 0, { 37730, "habilidad" }, { 38049, "habilidad" }, { 37854, "habilidad" }, { 37764, "habilidad" }, { 37850, "habilidad" }, { 38023, "habilidad" }, { 38024, "habilidad" }, { 38025, "habilidad" } }, -- DBM-Serpentshrine/Tidewalker.lua
    { 2, { 38280, "apartarse" }, { 38316, "habilidad" }, { 38575, "apartarse" }, { 38511, "habilidad" }, { 38132, "habilidad" }, { 38112, "habilidad" }, { 38253, "habilidad" }, { 38509, "habilidad" } }, -- DBM-Serpentshrine/Vashj.lua
    { 0, { 45150, "acumulaciones" }, { 46394, "aviso" }, { 45185, "provocar" } }, -- DBM-Sunwell/Brutallus.lua
    { 0, { 45248, "habilidad" }, { 45256, "habilidad" }, { 45333, "apartarse" }, { 45329, "apartarse" }, { 45230, "disipar" }, { 45347, "acumulaciones" }, { 45348, "acumulaciones" }, { 45342, "habilidad" } }, -- DBM-Sunwell/EredarTwins.lua
    { 0, { 45665, "apartarse" }, { 45402, "aviso" }, { 45855, "aviso" }, { 45866, "provocar" }, { 45717, "aviso" }, { 45392, "habilidad" } }, -- DBM-Sunwell/Felmyst.lua
    { 0, { 45018, "acumulaciones" }, { 44799, "habilidad" }, { 45029, "habilidad" }, { 46021, "habilidad" }, { 44867, "habilidad" }, { 44978, "habilidad" }, { 45001, "habilidad" }, { 45002, "habilidad" }, { 45004, "habilidad" }, { 45006, "habilidad" }, { 45010, "habilidad" } }, -- DBM-Sunwell/Kalecgos.lua
    { 3, { 45641, "aviso" }, { 45740, "habilidad" }, { 45848, "aviso" }, { 46589, "apartarse" }, { 46605, "apartarse" }, { 46680, "habilidad" }, { 45737, "habilidad" }, { 45680, "habilidad" }, { 45892, "habilidad" } }, -- DBM-Sunwell/Kil'jaeden.lua
    { 1, { 45996, "habilidad" }, { 46282, "habilidad" }, { 46177, "habilidad" }, { 46268, "habilidad" } }, -- DBM-Sunwell/M'uru.lua
    { 1, { 35410, "provocar" }, { 35181, "habilidad" }, { 34229, "esquivar" }, { 35383, "apartarse" }, { 34342, "habilidad" } }, -- DBM-TheEye/Alar.lua
    { 4, { 44863, "habilidad" }, { 37018, "habilidad" }, { 37027, "aviso" }, { 36834, "habilidad" }, { 36797, "habilidad" }, { 36723, "habilidad" }, { 36735, "habilidad" }, { 36819, "interrumpir" }, { 35966, "habilidad" }, { 36815, "aviso" }, { 35859, "acumulaciones" }, { 105, "habilidad" }, { 39427, "habilidad" }, { 35941, "habilidad" } }, -- DBM-TheEye/KaelThas.lua
    { 1, { 33045, "habilidad" }, { 37135, "interrumpir" }, { 42783, "apartarse" } }, -- DBM-TheEye/Solarian.lua
    { 0, { 34172, "esquivar" }, { 25778, "habilidad" }, { 34162, "habilidad" } }, -- DBM-TheEye/VoidReaver.lua
    { 1, { 64584, "aviso" }, { 65108, "habilidad" }, { 64412, "acumulaciones" }, { 64596, "esquivar" }, { 64443, "habilidad" }, { 64122, "habilidad" }, { 64598, "habilidad" }, { 62301, "habilidad" } }, -- DBM-Ulduar/Algalon.lua
    { 0, { 64396, "habilidad" }, { 64386, "aviso" }, { 64389, "interrumpir" }, { 64675, "apartarse" }, { 64688, "apartarse" }, { 64447, "habilidad" }, { 64678, "habilidad" }, { 64422, "habilidad" }, { 64455, "habilidad" }, { 64459, "habilidad" } }, -- DBM-Ulduar/Auriaya.lua
    { 0, { 62297, "habilidad" }, { 62475, "aviso" }, { 62396, "habilidad" }, { 62374, "habilidad" }, { 62907, "habilidad" } }, -- DBM-Ulduar/FlameLeviathan.lua
    { 1, { 63571, "apartarse" }, { 62869, "cambiar" }, { 62584, "habilidad" }, { 64604, "apartarse" }, { 64587, "habilidad" }, { 62865, "apartarse" }, { 62438, "habilidad" }, { 62859, "aviso" }, { 62437, "habilidad" }, { 62678, "habilidad" }, { 62873, "habilidad" }, { 62619, "habilidad" }, { 62589, "habilidad" }, { 64650, "habilidad" }, { 63601, "habilidad" }, { 62451, "habilidad" }, { 62283, "habilidad" }, { 62439, "habilidad" }, { 62861, "habilidad" }, { 62862, "habilidad" }, { 62930, "habilidad" }, { 62519, "habilidad" } }, -- DBM-Ulduar/Freya.lua
    { 0, { 62928, "provocar" }, { 62344, "correr" }, { 62932, "aviso" } }, -- DBM-Ulduar/Freya_Elders.lua
    { 0, { 62660, "esquivar" }, { 63276, "apartarse" }, { 63322, "habilidad" }, { 62662, "defensivo" }, { 62661, "interrumpir" }, { 63145, "cambiar" }, { 212, "habilidad" }, { 63364, "habilidad" } }, -- DBM-Ulduar/GeneralVezax.lua
    { 0, { 65123, "aviso" }, { 61968, "aviso" }, { 62188, "apartarse" }, { 63512, "habilidad" }, { 62478, "habilidad" }, { 65133, "habilidad" }, { 62038, "habilidad" } }, -- DBM-Ulduar/Hodir.lua
    { 0, { 63477, "habilidad" }, { 62488, "habilidad" }, { 63472, "aviso" }, { 62382, "cambiar" }, { 63473, "habilidad" }, { 62680, "habilidad" }, { 62548, "habilidad" }, { 63474, "habilidad" }, { 62717, "habilidad" } }, -- DBM-Ulduar/Ignis.lua
    { 0, { 64215, "habilidad" }, { 63486, "correr" }, { 63481, "correr" }, { 63483, "interrumpir" }, { 64320, "habilidad" }, { 63490, "apartarse" }, { 62274, "disipar" }, { 62273, "habilidad" }, { 61973, "habilidad" }, { 61903, "habilidad" }, { 61888, "habilidad" }, { 63494, "habilidad" }, { 61920, "habilidad" }, { 63479, "habilidad" }, { 61879, "habilidad" }, { 63493, "habilidad" }, { 63489, "habilidad" }, { 62269, "habilidad" }, { 61869, "habilidad" }, { 62277, "habilidad" }, { 63967, "habilidad" }, { 64637, "habilidad" }, { 61887, "habilidad" }, { 61912, "habilidad" }, { 61915, "habilidad" } }, -- DBM-Ulduar/IronCouncil.lua
    { 0, { 63346, "correr" }, { 64002, "acumulaciones" }, { 63355, "habilidad" }, { 64003, "habilidad" }, { 64292, "habilidad" }, { 62166, "habilidad" }, { 63981, "habilidad" }, { 64290, "habilidad" }, { 63783, "habilidad" }, { 63982, "habilidad" }, { 63976, "habilidad" } }, -- DBM-Ulduar/Kologarn.lua
    { 0, { 63666, "habilidad" }, { 64529, "defensivo" }, { 63631, "correr" }, { 63027, "habilidad" }, { 63274, "esquivar" }, { 64402, "esquivar" }, { 63414, "habilidad" }, { 63811, "habilidad" }, { 64383, "habilidad" }, { 64566, "habilidad" }, { 610, "habilidad" }, { 64570, "habilidad" }, { 64623, "habilidad" }, { 65333, "habilidad" }, { 64616, "apartarse" }, { 62997, "habilidad" }, { 65192, "habilidad" }, { 65026, "habilidad" }, { 64444, "habilidad" } }, -- DBM-Ulduar/Mimiron.lua
    { 0, { 63236, "habilidad" }, { 64733, "apartarse" }, { 118, "habilidad" }, { 64771, "provocar" }, { 64021, "habilidad" }, { 63317, "habilidad" }, { 64704, "habilidad" } }, -- DBM-Ulduar/Razorscale.lua
    { 1, { 62042, "habilidad" }, { 62526, "apartarse" }, { 62017, "apartarse" }, { 62466, "habilidad" }, { 62130, "provocar" }, { 62507, "aviso" }, { 150, "habilidad" }, { 62605, "habilidad" }, { 62604, "habilidad" }, { 62597, "habilidad" }, { 64390, "habilidad" }, { 62131, "habilidad" }, { 62279, "habilidad" }, { 62580, "habilidad" }, { 62527, "habilidad" } }, -- DBM-Ulduar/Thorim.lua
    { 0, { 65121, "apartarse" }, { 64234, "apartarse" }, { 62776, "aviso" }, { 63849, "habilidad" }, { 64206, "suelo" }, { 62775, "habilidad" }, { 63018, "habilidad" }, { 63024, "habilidad" }, { 64208, "habilidad" } }, -- DBM-Ulduar/XT002.lua
    { 2, { 63138, "aviso" }, { 63802, "aviso" }, { 63830, "apartarse" }, { 64125, "habilidad" }, { 64059, "habilidad" }, { 64163, "mirar" }, { 64486, "habilidad" }, { 64189, "aviso" }, { 64144, "habilidad" }, { 64465, "habilidad" }, { 62979, "habilidad" }, { 63881, "habilidad" }, { 64126, "habilidad" }, { 63894, "habilidad" }, { 64775, "habilidad" }, { 63050, "habilidad" } }, -- DBM-Ulduar/YoggSaron.lua
    { 0, { 28785, "aviso" }, { 28783, "habilidad" }, { 56090, "habilidad" }, { 54021, "habilidad" } }, -- DBM-VanillaNaxx/ArachnidQuarter/Anub'Rekhan.lua
    { 0, { 28732, "habilidad" }, { 28131, "defensivo" }, { 28794, "suelo" }, { 28796, "habilidad" }, { 28798, "habilidad" }, { 54100, "habilidad" }, { 54097, "habilidad" }, { 54099, "habilidad" }, { 54098, "habilidad" } }, -- DBM-VanillaNaxx/ArachnidQuarter/Faerlina.lua
    { 0, { 28622, "cambiar" }, { 29484, "habilidad" }, { 54125, "habilidad" } }, -- DBM-VanillaNaxx/ArachnidQuarter/Maexxna.lua
    { 0, { 19451, "disipar" }, { 28375, "habilidad" }, { 29685, "habilidad" }, { 28371, "habilidad" }, { 54426, "habilidad" } }, -- DBM-VanillaNaxx/ConstructQuarter/Gluth.lua
    { 0, { 28169, "aviso" }, { 28240, "habilidad" }, { 54364, "habilidad" }, { 28157, "habilidad" } }, -- DBM-VanillaNaxx/ConstructQuarter/Grobbulus.lua
    { 0, { 28308, "habilidad" }, { 59192, "habilidad" } }, -- DBM-VanillaNaxx/ConstructQuarter/Patchwerk.lua
    { 0, { 28089, "habilidad" }, { 28338, "habilidad" } }, -- DBM-VanillaNaxx/ConstructQuarter/Thaddius.lua
    { 2, { 27808, "aviso" }, { 27810, "apartarse" }, { 27819, "apartarse" }, { 28410, "habilidad" }, { 29897, "esbirros" }, { 246, "habilidad" }, modelo = "creature\\lich\\lich.m2" }, -- DBM-VanillaNaxx/FrostwyrmLair/Kel'Thuzad.lua
    { 0, { 28542, "habilidad" }, { 28560, "habilidad" }, { 28547, "suelo" }, { 28522, "habilidad" }, { 28524, "aviso" }, { 55665, "habilidad" }, { 55696, "habilidad" }, { 55699, "habilidad" } }, -- DBM-VanillaNaxx/FrostwyrmLair/Sapphiron.lua
    { 1, { 275, "habilidad" }, { 235, "habilidad" } }, -- DBM-VanillaNaxx/MilitaryQuarter/Gothik.lua
    { 0, { 57467, "habilidad" }, { 28863, "aviso" }, { 28883, "habilidad" }, { 29061, "habilidad" }, { 28884, "habilidad" }, { 28832, "habilidad" }, { 28833, "habilidad" }, { 28834, "habilidad" }, { 28835, "habilidad" }, { 53638, "habilidad" }, { 57466, "habilidad" }, { 32455, "habilidad" } }, -- DBM-VanillaNaxx/MilitaryQuarter/Horsemen.lua
    { 0, { 29107, "habilidad" }, { 29060, "habilidad" }, { 29061, "habilidad" }, { 605, "habilidad" }, { 55543, "habilidad" } }, -- DBM-VanillaNaxx/MilitaryQuarter/Razuvious.lua
    { 0, { 30122, "habilidad" } }, -- DBM-VanillaNaxx/PlagueQuarter/Heigan.lua
    { 0, { 29234, "habilidad" }, { 29204, "habilidad" }, { 30281, "habilidad" }, { 29184, "habilidad" }, { 29195, "habilidad" }, { 29197, "habilidad" }, { 29199, "habilidad" } }, -- DBM-VanillaNaxx/PlagueQuarter/Loatheb.lua
    { 0, { 29213, "habilidad" }, { 29208, "habilidad" }, { 29247, "esbirros" } }, -- DBM-VanillaNaxx/PlagueQuarter/Noth.lua
    { 2, { 18500, "habilidad" }, { 18435, "habilidad" }, { 18392, "habilidad" }, { 17646, "habilidad" }, { 17086, "habilidad" }, { 18584, "aviso" }, { 68959, "esbirros" }, { 68958, "correr" }, { 18431, "aviso" }, { 18351, "habilidad" }, { 18564, "habilidad" }, { 18576, "habilidad" }, { 18596, "habilidad" }, { 18609, "habilidad" }, { 18617, "habilidad" }, { 68970, "habilidad" }, { 68926, "habilidad" }, { 68963, "habilidad" }, { 68867, "habilidad" }, { 69286, "habilidad" } }, -- DBM-VanillaOnyxia/Onyxia.lua
    { 0, { 58678, "habilidad" }, { 60894, "habilidad" }, { 60880, "habilidad" }, { 58663, "habilidad" }, { 58963, "habilidad" }, { 60895, "habilidad" }, { 58941, "habilidad" } }, -- DBM-VoA/Archavon.lua
    { 0, { 64218, "habilidad" }, { 65279, "correr" }, { 64216, "habilidad" }, { 64217, "habilidad" } }, -- DBM-VoA/Emalon.lua
    { 0, { 66665, "habilidad" }, { 66725, "habilidad" }, { 66721, "habilidad" }, { 66684, "apartarse" }, { 67328, "habilidad" }, { 68161, "habilidad" }, { 67332, "habilidad" } }, -- DBM-VoA/Koralon.lua
    { 0, { 72090, "habilidad" }, { 72034, "habilidad" }, { 72091, "habilidad" }, { 72004, "habilidad" }, { 300, "habilidad" }, { 72096, "habilidad" }, { 72095, "habilidad" }, { 72104, "habilidad" }, { 72098, "habilidad" } }, -- DBM-VoA/Toravon.lua
    { 0, { 37751, "habilidad" }, { 45954, "habilidad" } }, -- DBM-WorldEvents/Holidays/Ahune.lua
    { 0, { 68821, "habilidad" }, { 68927, "suelo" }, { 68934, "habilidad" } }, -- DBM-WorldEvents/Holidays/ApothecaryTrio.lua
    { 0, { 47310, "correr" }, { 47442, "habilidad" }, { 47376, "habilidad" }, { 47340, "habilidad" }, { 51413, "habilidad" } }, -- DBM-WorldEvents/Holidays/CorenDirebrew.lua
    { 0, { 42380, "habilidad" }, { 42514, "habilidad" } }, -- DBM-WorldEvents/Holidays/HeadlessHorseman.lua
    { 0, { 24210, "aviso" }, { 24212, "habilidad" } }, -- DBM-ZG/Arlokk.lua
    { 0, { 24318, "habilidad" }, { 24314, "aviso" }, { 16856, "habilidad" } }, -- DBM-ZG/Bloodlord.lua
    { 0, { 24728, "habilidad" }, { 24664, "habilidad" }, { 24684, "habilidad" }, { 8269, "habilidad" }, { 24699, "habilidad" }, { 24683, "habilidad" } }, -- DBM-ZG/EdgeOfMadness.lua
    { 0, { 16099, "habilidad" }, { 22421, "habilidad" } }, -- DBM-ZG/Gahzranka.lua
    { 0, { 24324, "habilidad" }, { 24327, "habilidad" }, { 24328, "apartarse" }, { 24686, "habilidad" }, { 24689, "disipar" }, { 24690, "habilidad" }, { 24687, "habilidad" }, { 24688, "habilidad" } }, -- DBM-ZG/Hakkar.lua
    { 0, { 23918, "habilidad" }, { 22884, "habilidad" }, { 23952, "habilidad" }, { 23954, "interrumpir" } }, -- DBM-ZG/Jeklik.lua
    { 0, { 24306, "aviso" }, { 17172, "habilidad" }, { 24261, "habilidad" }, { 24466, "habilidad" }, { 24309, "cambiar" }, { 24262, "cambiar" } }, -- DBM-ZG/Jindo.lua
    { 0, { 24083, "habilidad" }, { 24300, "habilidad" }, { 24111, "habilidad" }, { 24109, "disipar" } }, -- DBM-ZG/Marli.lua
    { 1, { 21060, "habilidad" }, { 12540, "habilidad" }, { 24183, "habilidad" }, { 24208, "interrumpir" }, { 24813, "habilidad" } }, -- DBM-ZG/Thekal.lua
    { 0, { 23865, "habilidad" }, { 23861, "habilidad" }, { 23895, "disipar" }, { 23860, "interrumpir" } }, -- DBM-ZG/Venoxis.lua
    { 0, { 43648, "aviso" } }, -- DBM-ZulAman/Akil'zon.lua
    { 0, { 43303, "habilidad" }, { 43139, "disipar" }, { 43290, "habilidad" }, { 43302, "aviso" } }, -- DBM-ZulAman/Halazzi.lua
    { 0, { 43140, "aviso" }, { 43962, "aviso" }, { 42630, "esquivar" } }, -- DBM-ZulAman/Jan'alai.lua
    { 0, { 43501, "habilidad" }, { 43383, "aviso" }, { 43548, "interrumpir" }, { 43451, "interrumpir" }, { 43431, "interrumpir" }, { 43421, "disipar" }, { 43429, "habilidad" }, { 43436, "cambiar" } }, -- DBM-ZulAman/Malacrass.lua
    { 0, { 42398, "habilidad" } }, -- DBM-ZulAman/Nalorakk.lua
    { 0, { 43093, "habilidad" }, { 43095, "disipar" }, { 43150, "habilidad" }, { 43213, "habilidad" } }, -- DBM-ZulAman/Zul'jin.lua
}
H.por = {
    [639] = 186, [642] = 191, [643] = 191, [644] = 190, [645] = 185, [646] = 189, [647] = 184, [1716] = 257,
    [1717] = 258, [1763] = 187, [1853] = 251, [2748] = 279, [3586] = 188, [3654] = 291, [3669] = 288, [3670] = 289,
    [3671] = 287, [3673] = 290, [3674] = 292, [3887] = 254, [3927] = 256, [3974] = 248, [3975] = 246, [3976] = 250,
    [3977] = 250, [3983] = 249, [4274] = 255, [4275] = 253, [4420] = 242, [4421] = 239, [4422] = 237, [4424] = 238,
    [4428] = 240, [4542] = 247, [4543] = 245, [4829] = 162, [4831] = 165, [4832] = 166, [4842] = 241, [4854] = 281,
    [4887] = 164, [5709] = 276, [5710] = 274, [5719] = 275, [5720] = 277, [5721] = 272, [5722] = 273, [5775] = 293,
    [5912] = 286, [6109] = 15, [6168] = 243, [6229] = 208, [6235] = 209, [6243] = 163, [6487] = 244, [6910] = 284,
    [7023] = 283, [7079] = 211, [7206] = 278, [7228] = 282, [7267] = 295, [7271] = 300, [7272] = 299, [7273] = 296,
    [7275] = 298, [7291] = 280, [7354] = 235, [7355] = 236, [7356] = 234, [7357] = 233, [7358] = 231, [7795] = 297,
    [7796] = 298, [7800] = 210, [8127] = 294, [8443] = 271, [8567] = 232, [8983] = 173, [9016] = 168, [9017] = 176,
    [9018] = 172, [9019] = 169, [9024] = 181, [9025] = 177, [9033] = 171, [9034] = 182, [9035] = 182, [9036] = 182,
    [9037] = 182, [9038] = 182, [9039] = 182, [9040] = 182, [9041] = 183, [9056] = 170, [9156] = 167, [9196] = 214,
    [9236] = 218, [9237] = 220, [9319] = 174, [9499] = 180, [9502] = 179, [9537] = 175, [9568] = 216, [9736] = 217,
    [9938] = 178, [10000] = 344, [10184] = 110, [10220] = 213, [10268] = 212, [10363] = 285, [10435] = 265, [10436] = 260,
    [10437] = 267, [10438] = 266, [10439] = 268, [10440] = 264, [10504] = 252, [10558] = 262, [10584] = 219, [10596] = 215,
    [10808] = 269, [10811] = 263, [10812] = 259, [10813] = 259, [10997] = 270, [11032] = 261, [11347] = 423, [11348] = 423,
    [11380] = 421, [11382] = 416, [11486] = 204, [11487] = 203, [11488] = 199, [11489] = 206, [11490] = 207, [11492] = 192,
    [11496] = 200, [11501] = 201, [11502] = 91, [11518] = 229, [11519] = 228, [11520] = 230, [11583] = 26, [11663] = 90,
    [11664] = 90, [11981] = 25, [11982] = 89, [11983] = 24, [11988] = 87, [12017] = 21, [12018] = 90, [12056] = 85,
    [12057] = 84, [12098] = 93, [12118] = 88, [12201] = 225, [12203] = 222, [12225] = 221, [12236] = 223, [12259] = 86,
    [12264] = 92, [12397] = 17, [12435] = 27, [13020] = 28, [13280] = 198, [13282] = 224, [13596] = 226, [13601] = 227,
    [14020] = 22, [14321] = 195, [14322] = 205, [14323] = 197, [14324] = 194, [14325] = 193, [14326] = 196, [14327] = 202,
    [14507] = 424, [14509] = 423, [14510] = 422, [14515] = 415, [14517] = 420, [14601] = 23, [14834] = 419, [14887] = 20,
    [14888] = 18, [14889] = 16, [14890] = 19, [14988] = 416, [15083] = 417, [15114] = 418, [15263] = 11, [15275] = 13,
    [15276] = 13, [15299] = 14, [15339] = 4, [15340] = 3, [15341] = 5, [15348] = 2, [15369] = 1, [15509] = 8,
    [15510] = 7, [15511] = 12, [15516] = 10, [15517] = 9, [15543] = 12, [15544] = 12, [15589] = 6, [15687] = 76,
    [15688] = 82, [15689] = 77, [15690] = 79, [15691] = 74, [15727] = 6, [15928] = 101, [15931] = 99, [15932] = 98,
    [15936] = 107, [15952] = 97, [15953] = 96, [15954] = 109, [15956] = 95, [15989] = 103, [15990] = 102, [16011] = 108,
    [16028] = 100, [16060] = 104, [16061] = 106, [16063] = 105, [16064] = 105, [16065] = 105, [16151] = 71, [16152] = 71,
    [16457] = 75, [16524] = 81, [16807] = 145, [16808] = 144, [17225] = 78, [17257] = 94, [17307] = 143, [17308] = 142,
    [17381] = 141, [17521] = 72, [17533] = 80, [17534] = 80, [17537] = 143, [17711] = 111, [17767] = 58, [17770] = 138,
    [17796] = 135, [17797] = 136, [17798] = 134, [17808] = 54, [17826] = 139, [17842] = 56, [17848] = 129, [17862] = 131,
    [17879] = 127, [17880] = 128, [17881] = 126, [17882] = 140, [17888] = 57, [17941] = 132, [17968] = 55, [17975] = 153,
    [17976] = 155, [17977] = 157, [17978] = 156, [17980] = 154, [17991] = 133, [18096] = 130, [18105] = 137, [18168] = 83,
    [18341] = 122, [18343] = 124, [18344] = 123, [18371] = 114, [18373] = 113, [18472] = 117, [18473] = 116, [18649] = 102,
    [18651] = 102, [18655] = 102, [18656] = 102, [18664] = 102, [18667] = 119, [18672] = 102, [18708] = 120, [18728] = 112,
    [18731] = 118, [18732] = 121, [18805] = 374, [18831] = 53, [18832] = 53, [18834] = 53, [18835] = 53, [18836] = 53,
    [19044] = 52, [19218] = 159, [19219] = 158, [19220] = 161, [19514] = 372, [19516] = 375, [19622] = 373, [19710] = 160,
    [20342] = 102, [20344] = 102, [20345] = 102, [20346] = 102, [20347] = 102, [20348] = 102, [20349] = 102, [20350] = 102,
    [20351] = 102, [20352] = 102, [20353] = 102, [20354] = 102, [20355] = 102, [20357] = 102, [20358] = 102, [20359] = 102,
    [20360] = 102, [20361] = 102, [20368] = 102, [20370] = 102, [20372] = 102, [20373] = 102, [20376] = 102, [20377] = 102,
    [20378] = 102, [20379] = 102, [20380] = 102, [20400] = 102, [20401] = 102, [20419] = 102, [20420] = 102, [20870] = 152,
    [20885] = 149, [20886] = 151, [20912] = 150, [21212] = 365, [21213] = 364, [21214] = 360, [21215] = 362, [21216] = 361,
    [21217] = 363, [21752] = 73, [22841] = 34, [22871] = 37, [22887] = 33, [22898] = 36, [22917] = 31, [22930] = 125,
    [22947] = 35, [22948] = 29, [22949] = 32, [22950] = 32, [22951] = 32, [22952] = 32, [23035] = 115, [23418] = 30,
    [23574] = 425, [23576] = 429, [23577] = 426, [23578] = 427, [23682] = 414, [23775] = 414, [23863] = 430, [23872] = 413,
    [23953] = 350, [23954] = 349, [23980] = 349, [24200] = 348, [24201] = 348, [24239] = 428, [24560] = 146, [24664] = 147,
    [24723] = 148, [24850] = 369, [24882] = 366, [25038] = 368, [25165] = 367, [25166] = 367, [25315] = 370, [25740] = 411,
    [25741] = 371, [26529] = 332, [26530] = 333, [26532] = 330, [26533] = 331, [26630] = 312, [26631] = 310, [26632] = 311,
    [26668] = 353, [26687] = 351, [26693] = 352, [26723] = 339, [26763] = 337, [26794] = 340, [26798] = 338, [26861] = 354,
    [27447] = 343, [27483] = 309, [27655] = 342, [27656] = 341, [27975] = 325, [27977] = 324, [27978] = 326, [28070] = 323,
    [28132] = 102, [28163] = 102, [28546] = 320, [28586] = 319, [28587] = 322, [28684] = 308, [28859] = 51, [28860] = 38,
    [28921] = 307, [28923] = 321, [29120] = 306, [29281] = 353, [29304] = 318, [29305] = 317, [29306] = 316, [29307] = 315,
    [29308] = 304, [29309] = 303, [29310] = 302, [29311] = 305, [29314] = 359, [29315] = 356, [29316] = 357, [30258] = 301,
    [30449] = 41, [30451] = 39, [30452] = 40, [30549] = 105, [30658] = 329, [31125] = 407, [31134] = 355, [32845] = 382,
    [32857] = 384, [32865] = 388, [32867] = 384, [32871] = 376, [32906] = 379, [32913] = 380, [32914] = 380, [32915] = 380,
    [32926] = 382, [32927] = 384, [32930] = 385, [33113] = 378, [33118] = 383, [33186] = 387, [33271] = 381, [33288] = 390,
    [33293] = 389, [33412] = 386, [33432] = 386, [33515] = 377, [33993] = 408, [34441] = 47, [34444] = 47, [34445] = 47,
    [34447] = 47, [34448] = 47, [34449] = 47, [34450] = 47, [34451] = 47, [34453] = 47, [34454] = 47, [34455] = 47,
    [34456] = 47, [34458] = 47, [34459] = 47, [34460] = 47, [34461] = 47, [34463] = 47, [34465] = 47, [34466] = 47,
    [34467] = 47, [34468] = 47, [34469] = 47, [34470] = 47, [34471] = 47, [34472] = 47, [34473] = 47, [34474] = 47,
    [34475] = 47, [34496] = 50, [34497] = 50, [34564] = 46, [34657] = 345, [34701] = 345, [34702] = 345, [34703] = 345,
    [34705] = 345, [34780] = 48, [34796] = 49, [34797] = 49, [34799] = 49, [34928] = 346, [35013] = 409, [35119] = 347,
    [35144] = 49, [35451] = 344, [35569] = 345, [35570] = 345, [35571] = 345, [35572] = 345, [35617] = 345, [36272] = 412,
    [36296] = 412, [36476] = 335, [36477] = 335, [36494] = 334, [36497] = 313, [36502] = 314, [36565] = 412, [36597] = 63,
    [36612] = 67, [36626] = 68, [36627] = 70, [36658] = 336, [36661] = 336, [36678] = 69, [36789] = 60, [36853] = 59,
    [36855] = 65, [36939] = 66, [37215] = 66, [37226] = 63, [37755] = 59, [37813] = 64, [37955] = 62, [37970] = 61,
    [37972] = 61, [37973] = 61, [38004] = 62, [38112] = 327, [38113] = 328, [38433] = 410, [39746] = 45, [39747] = 44,
    [39751] = 42, [39863] = 43, [99999] = 27,
}
