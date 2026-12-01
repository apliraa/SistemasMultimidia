# Gera as estações da hamburgueria: chapa com hambúrgueres, caixas de ingredientes
# (tomate, alface, picles, pão), pilha de pratos e as placas com o desenho de cada produto.
# Uso: blender --background --python blender/estacoes_hamburguer.py
# Saídas: assets-cenário/hamburgueria/*.glb (+ blender/hamburgueria/*.blend)
#
# Convenção igual aos outros scripts: frente = +Y no Blender (vira -Z no Godot).
# As placas já saem inclinadas pra olhar pra câmera do jogo (instanciar sem rotação).
import bpy, math, os, random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import juntar

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "assets-cenário", "hamburgueria")
BLENDS = os.path.join(RAIZ, "blender", "hamburgueria")
os.makedirs(SAIDA, exist_ok=True)
os.makedirs(BLENDS, exist_ok=True)
# a câmera olha pra baixo ~53°: a placa gira pra ficar de frente pra ela
INCLINACAO_PLACA = math.radians(-36.87)


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(7)


def material(nome, cor, metal=0.0, rug=0.5):
    m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*cor, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rug
    return m


def mats():
    return dict(
        inox=material("Inox", (0.78, 0.78, 0.80), 1.0, 0.3),
        preto=material("Preto", (0.04, 0.04, 0.04), 0.2, 0.5),
        chapa=material("Chapa", (0.22, 0.22, 0.24), 0.1, 0.6),
        carne=material("Carne", (0.30, 0.13, 0.06), 0.0, 0.8),
        madeira=material("Madeira", (0.55, 0.35, 0.17), 0.0, 0.8),
        madeira_esc=material("MadeiraEscura", (0.36, 0.20, 0.09), 0.0, 0.8),
        tomate=material("Tomate", (0.80, 0.08, 0.05), 0.0, 0.35),
        folha=material("Folha", (0.20, 0.55, 0.12), 0.0, 0.6),
        alface=material("Alface", (0.45, 0.80, 0.25), 0.0, 0.6),
        picles=material("Picles", (0.35, 0.50, 0.12), 0.0, 0.5),
        picles_claro=material("PiclesClaro", (0.65, 0.75, 0.35), 0.0, 0.5),
        pao=material("Pao", (0.85, 0.55, 0.22), 0.0, 0.6),
        pao_claro=material("PaoClaro", (0.95, 0.80, 0.55), 0.0, 0.6),
        gergelim=material("Gergelim", (0.98, 0.95, 0.85), 0.0, 0.6),
        prato=material("Prato", (0.97, 0.97, 0.97), 0.0, 0.25),
        aro=material("AroPlaca", (0.62, 0.08, 0.07), 0.0, 0.5),
        fundo=material("FundoPlaca", (0.98, 0.97, 0.92), 0.0, 0.5),
    )


def ativo(nome, mat, smooth=False):
    o = bpy.context.active_object
    o.name = nome
    o.data.materials.append(mat)
    if smooth:
        bpy.ops.object.shade_smooth()
    return o


def cubo(nome, tam, pos, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = ativo(nome, mat)
    o.scale = tam
    bpy.ops.object.transform_apply(scale=True)
    return o


def cil(nome, r, h, pos, mat, rot=(0, 0, 0), v=24):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, location=pos, rotation=rot, vertices=v)
    return ativo(nome, mat, True)


def esfera(nome, r, pos, mat, escala=(1, 1, 1), sub=2):
    bpy.ops.mesh.primitive_ico_sphere_add(radius=r, location=pos, subdivisions=sub)
    o = ativo(nome, mat, True)
    o.scale = escala
    bpy.ops.object.transform_apply(scale=True)
    return o


def exportar(nome, pecas):
    raiz = bpy.data.objects.new(nome, None)
    bpy.context.scene.collection.objects.link(raiz)
    for p in pecas:
        if p.parent is None:
            p.parent = raiz
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLENDS, nome + ".blend"))
    juntar.juntar(nome)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome + ".glb"), export_format="GLB",
                              export_apply=True, export_yup=True)
    print("EXPORTADO", nome)


# ---------- itens (usados nas caixas e nos ícones) ----------
def tomate(M, x, y, z, r=0.06):
    p = [esfera("Tomate", r, (x, y, z), M["tomate"], (1, 1, 0.85))]
    for i in range(5):  # folhinhas em estrela
        a = i * 2 * math.pi / 5
        p.append(cubo("Folha", (r * 0.6, r * 0.18, r * 0.08),
                      (x + math.cos(a) * r * 0.3, y + math.sin(a) * r * 0.3, z + r * 0.85), M["folha"], (0, 0, a)))
    return p


def alface(M, x, y, z, r=0.08):
    p = [esfera("Alface", r, (x, y, z), M["alface"], (1, 1, 0.75), 1)]
    for i in range(4):  # folhas abertas em volta
        a = i * math.pi / 2 + 0.4
        p.append(esfera("FolhaAlface", r * 0.7, (x + math.cos(a) * r * 0.6, y + math.sin(a) * r * 0.6, z - r * 0.15),
                        M["folha"], (1.2, 0.8, 0.35), 1))
        p[-1].rotation_euler.z = a
    return p


def picles(M, x, y, z, r=0.04):
    p = [cil("Picles", r, r * 0.4, (x, y, z), M["picles"], v=14)]
    p.append(cil("MioloPicles", r * 0.75, r * 0.42, (x, y, z), M["picles_claro"], v=14))
    return p


def pao(M, x, y, z, r=0.07):
    p = [cil("PaoBaixo", r, r * 0.35, (x, y, z), M["pao_claro"], v=16)]
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, z + r * 0.2), segments=16, ring_count=8)
    o = ativo("PaoCima", M["pao"], True)
    o.scale = (1, 1, 0.6)
    bpy.ops.object.transform_apply(scale=True)
    p.append(o)
    for i in range(6):
        a = i * 1.05 + 0.3
        p.append(esfera("Gergelim", r * 0.06, (x + math.cos(a) * r * 0.45, y + math.sin(a) * r * 0.45, z + r * 0.75),
                        M["gergelim"], (1, 0.6, 0.5), 1))
    return p


def hamburguer(M, x, y, z, r=0.1):
    return [cil("Hamburguer", r, r * 0.35, (x, y, z), M["carne"], v=20)]


def prato(M, x, y, z, r=0.14):
    return [cil("Prato", r, 0.012, (x, y, z), M["prato"], v=28),
            cil("AroPrato", r * 0.7, 0.014, (x, y, z + 0.001), M["prato"], v=28)]


# ---------- CHAPA ----------
limpar()
M = mats()
L, P, H = 2.0, 0.75, 0.95
pecas = [cubo("Corpo", (L, P, H), (0, 0, H / 2), material("AcoChapa", (0.65, 0.66, 0.68), 0.1, 0.4)),
         cubo("Rodape", (L + 0.02, P + 0.02, 0.08), (0, 0, 0.04), M["preto"]),
         cubo("Chapa", (L - 0.1, P - 0.1, 0.04), (0, 0, H + 0.02), M["chapa"]),
         cubo("Borda", (L, 0.05, 0.12), (0, -P / 2 + 0.025, H + 0.06), M["inox"])]  # encosto no fundo
for i in range(4):  # botões na frente
    pecas.append(cil("Botao%d" % i, 0.035, 0.04, (-0.6 + i * 0.4, P / 2 + 0.02, H - 0.15), M["preto"],
                     rot=(math.radians(90), 0, 0)))
exportar("chapa", pecas)


# ---------- CAIXAS DE INGREDIENTE ----------
def caixa(nome, item, n_x, n_y, passo, altura_item):
    limpar()
    M = mats()
    C, Pc, Hc = 0.8, 0.55, 0.2
    p = [cubo("Fundo", (C, Pc, 0.03), (0, 0, 0.015), M["madeira_esc"])]
    for s in (-1, 1):
        p.append(cubo("LadoX", (0.03, Pc, Hc), (s * (C / 2 - 0.015), 0, Hc / 2), M["madeira"]))
        p.append(cubo("LadoY", (C, 0.03, Hc), (0, s * (Pc / 2 - 0.015), Hc / 2), M["madeira"]))
    for i in range(n_x):
        for j in range(n_y):
            x = (i - (n_x - 1) / 2) * passo + random.uniform(-0.01, 0.01)
            y = (j - (n_y - 1) / 2) * passo + random.uniform(-0.01, 0.01)
            p += item(M, x, y, altura_item)
    exportar(nome, p)


caixa("caixa_tomate", tomate, 5, 3, 0.14, 0.09)
caixa("caixa_alface", alface, 4, 3, 0.17, 0.09)
caixa("caixa_picles", lambda M, x, y, z: picles(M, x, y, z) + picles(M, x + 0.03, y - 0.02, z + 0.02),
      7, 4, 0.1, 0.05)
caixa("caixa_pao", pao, 5, 3, 0.15, 0.05)

# ---------- PILHA DE PRATOS ----------
limpar()
M = mats()
p = []
for k, x in enumerate((-0.17, 0.17)):
    for i in range(7):
        p += prato(M, x, 0, 0.008 + i * 0.016)
exportar("pilha_pratos", p)


# ---------- PLACAS COM O DESENHO DO PRODUTO ----------
def placa(nome, icone):
    limpar()
    M = mats()
    alt = 0.55
    p = [cil("Base", 0.06, 0.02, (0, 0, 0.01), M["preto"]),
         cil("Haste", 0.015, alt, (0, 0, alt / 2), M["inox"])]
    # disco no plano XY (normal +Z), depois inclinado pra câmera
    disco = [cil("Aro", 0.2, 0.025, (0, 0, 0), M["aro"], v=40),
             cil("Fundo", 0.17, 0.03, (0, 0, 0.001), M["fundo"], v=40)]
    disco += icone(M)
    piv = bpy.data.objects.new("Disco", None)
    bpy.context.scene.collection.objects.link(piv)
    for o in disco:
        o.parent = piv
    piv.location = (0, 0, alt + 0.17)
    piv.rotation_euler = (INCLINACAO_PLACA, 0, 0)
    exportar(nome, p + [piv])


placa("placa_tomate", lambda M: tomate(M, 0, 0, 0.04, 0.11))
placa("placa_alface", lambda M: alface(M, 0, 0, 0.03, 0.11))
placa("placa_picles", lambda M: picles(M, -0.05, 0.03, 0.025, 0.07) + picles(M, 0.06, -0.03, 0.03, 0.07))
placa("placa_pao", lambda M: pao(M, 0, 0, 0.03, 0.12))
placa("placa_hamburguer", lambda M: hamburguer(M, 0, 0, 0.035, 0.12))
placa("placa_pratos", lambda M: prato(M, 0, 0, 0.025, 0.13) + prato(M, 0, 0, 0.04, 0.13))


# ---------- TÁBUA DE CORTE ----------
def faca(M, x, y, z, comp=0.3, rot=0.0):
    lamina = cubo("Lamina", (comp * 0.62, 0.045, 0.006), (x + comp * 0.19, y, z), M["inox"])
    cabo = cubo("Cabo", (comp * 0.38, 0.03, 0.02), (x - comp * 0.31, y, z + 0.004), M["preto"])
    for o in (lamina, cabo):  # gira em volta do centro da faca
        o.location.x -= x
        o.location.y -= y
        o.location.rotate(__import__("mathutils").Euler((0, 0, rot)))
        o.location.x += x
        o.location.y += y
        o.rotation_euler.z = rot
    return [lamina, cabo]


limpar()
M = mats()
TABUA = material("Tabua", (0.80, 0.62, 0.38), 0.0, 0.7)
p = [cubo("Tabua", (0.6, 0.4, 0.03), (0, 0, 0.015), TABUA)]
exportar("tabua_corte", p)

placa("placa_corte", lambda M: [cubo("TabuaIcone", (0.22, 0.16, 0.02), (0, 0, 0.025), material("Tabua", (0.80, 0.62, 0.38), 0.0, 0.7))]
      + faca(M, 0.0, 0.0, 0.045, 0.26, math.radians(35)))


# ---------- PLACA DA MONTAGEM (hambúrguer montado) ----------
def lanche_montado(M):
    p = [cil("PaoBaixoIcone", 0.12, 0.03, (0, 0, 0.03), M["pao_claro"])]
    p += hamburguer(M, 0, 0, 0.06, 0.125)
    p.append(cil("AlfaceIcone", 0.13, 0.012, (0, 0, 0.087), M["alface"]))
    p.append(cil("TomateIcone", 0.11, 0.015, (0, 0, 0.1), M["tomate"]))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.12, location=(0, 0, 0.11))
    o = ativo("PaoCimaIcone", M["pao"], True)
    o.scale = (1, 1, 0.45)
    bpy.ops.object.transform_apply(scale=True)
    return p + [o]


placa("placa_montagem", lanche_montado)


# ---------- ESPAÇO DE MONTAGEM (bandeja marcada na ilha) ----------
limpar()
M = mats()
p = [cubo("Bandeja", (0.6, 0.45, 0.015), (0, 0, 0.0075), M["inox"])]
for s in (-1, 1):  # borda vermelha marcando o espaço
    p.append(cubo("BordaX", (0.6, 0.03, 0.025), (0, s * 0.21, 0.0125), M["aro"]))
    p.append(cubo("BordaY", (0.03, 0.45, 0.025), (s * 0.285, 0, 0.0125), M["aro"]))
exportar("espaco_montagem", p)  # vazio: o chef traz o prato da bancada de pratos


# ---------- ITENS SOLTOS (o chef pega, carrega e monta) ----------
# Um .glb por item em assets-cenário/hamburgueria/itens/, origem embaixo no centro,
# no mesmo tamanho dos itens das caixas (escala 1.2 da cena já aplicada).
SAIDA_CAIXAS, BLENDS_CAIXAS = SAIDA, BLENDS
SAIDA = os.path.join(SAIDA_CAIXAS, "itens")
BLENDS = os.path.join(BLENDS_CAIXAS, "itens")
os.makedirs(SAIDA, exist_ok=True)
os.makedirs(BLENDS, exist_ok=True)
E = 1.2


def item(nome, fazer):
    limpar()
    M = mats()
    M["cru"] = material("CarneCrua", (0.72, 0.25, 0.25), 0.0, 0.7)
    M["miolo_tomate"] = material("MioloTomate", (0.95, 0.40, 0.30), 0.0, 0.5)
    pecas = fazer(M)
    bpy.context.view_layer.update()   # encosta a base do item em z = 0
    base = min((o.matrix_world @ v.co).z for o in pecas for v in o.data.vertices)
    for o in pecas:
        o.location.z -= base
    exportar(nome, pecas)


def fatias(M, mat_fora, mat_dentro, r, n, passo_z=0.0, passo_x=0.0):
    p = []
    for i in range(n):
        x, z = (i - (n - 1) / 2) * passo_x, 0.006 + i * passo_z
        p.append(cil("Fatia%d" % i, r, 0.012, (x, 0, z), mat_fora))
        p.append(cil("Miolo%d" % i, r * 0.75, 0.013, (x, 0, z), mat_dentro))
    return p


def alface_picada(M):
    random.seed(3)
    p = []
    for i in range(9):
        a = i * 0.7
        d = 0.02 + (i % 3) * 0.025
        o = esfera("Pedaco%d" % i, 0.035 * E, (math.cos(a) * d, math.sin(a) * d, 0.012 + (i % 2) * 0.01),
                   M["alface"] if i % 2 else M["folha"], (1.3, 1.0, 0.3), 1)
        o.rotation_euler.z = a
        p.append(o)
    return p


def picles_inteiro(M):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.035 * E, location=(0, 0, 0.035 * E))
    o = ativo("Picles", M["picles"], True)
    o.scale = (2.4, 1, 1)
    bpy.ops.object.transform_apply(scale=True)
    return [o]


item("tomate", lambda M: tomate(M, 0, 0, 0.06 * E * 0.85, 0.06 * E))
item("tomate_cortado", lambda M: fatias(M, M["tomate"], M["miolo_tomate"], 0.055 * E, 3, passo_x=0.07))
item("alface", lambda M: alface(M, 0, 0, 0.08 * E * 0.6, 0.08 * E))
item("alface_cortada", alface_picada)
item("picles", picles_inteiro)
item("picles_cortado", lambda M: fatias(M, M["picles"], M["picles_claro"], 0.04 * E, 4, passo_x=0.06))
item("pao", lambda M: pao(M, 0, 0, 0.07 * E * 0.175, 0.07 * E))
item("pao_base", lambda M: [cil("PaoBase", 0.07 * E, 0.07 * E * 0.35, (0, 0, 0.07 * E * 0.175), M["pao_claro"])])


def pao_topo(M):
    p = pao(M, 0, 0, 0.07 * E * 0.4, 0.07 * E)  # base da peça em z = 0
    base = p.pop(0)  # tira a parte de baixo
    bpy.data.objects.remove(base, do_unlink=True)
    return p


item("pao_topo", pao_topo)
item("hamburguer_cru", lambda M: [cil("HamburguerCru", 0.1 * E, 0.035 * E, (0, 0, 0.0175 * E), M["cru"], v=20)])
item("hamburguer_pronto", lambda M: hamburguer(M, 0, 0, 0.0175 * E, 0.1 * E))
item("prato", lambda M: prato(M, 0, 0, 0.006, 0.14 * E))


# ---------- OVO, BACON, PONTOS QUEIMADOS, FRIGIDEIRA E FACA (itens soltos) ----------
def ovo(M, x=0, y=0, z=0.0, r=0.045):
    """z = altura da base do ovo deitado."""
    return [esfera("Ovo", r, (x, y, z + r), material("CascaOvo", (0.90, 0.68, 0.48), 0.0, 0.6), (1.3, 1, 1), 3)]


def ovo_frito(M, queimado=False):
    clara = material("ClaraQueimada", (0.10, 0.07, 0.05)) if queimado else material("Clara", (0.97, 0.96, 0.90))
    gema = material("GemaQueimada", (0.22, 0.12, 0.03)) if queimado else material("Gema", (0.98, 0.62, 0.03), 0.0, 0.3)
    p = [cil("Clara", 0.095, 0.014, (0, 0, 0.007), clara, v=28)]
    for i, (a, d, r) in enumerate(((0.4, 0.06, 0.05), (2.3, 0.065, 0.045), (4.3, 0.06, 0.05))):
        p.append(cil("Borda%d" % i, r, 0.012, (math.cos(a) * d, math.sin(a) * d, 0.006), clara))
    p.append(esfera("Gema", 0.042, (0.01, 0, 0.014), gema, (1, 1, 0.55), 3))
    return p


def bacon(M, x=0, y=0, z=0.0, estado="cru"):
    carne, gordura = {"cru": ((0.75, 0.22, 0.22), (0.97, 0.80, 0.74)),
                      "frito": ((0.42, 0.10, 0.05), (0.82, 0.52, 0.28)),
                      "queimado": ((0.06, 0.04, 0.03), (0.16, 0.11, 0.08))}[estado]
    mc, mg = material("Bacon_" + estado, carne), material("Gordura_" + estado, gordura)
    p, n = [], 8
    amp = 0.0 if estado == "cru" else 0.012   # frito fica ondulado
    for j, (dy, larg, m) in enumerate(((-0.026, 0.022, mc), (-0.009, 0.012, mg), (0.009, 0.024, mc), (0.027, 0.012, mg))):
        for i in range(n):
            p.append(cubo("Tira%d_%d" % (j, i), (0.032, larg, 0.012),
                          (x + (i - (n - 1) / 2) * 0.03, y + dy, z + 0.006 + amp * (i % 2)), m))
    return p


def frigideira(M):
    ferro = material("EsmalteVermelho", (0.62, 0.08, 0.07), 0.0, 0.5)
    fundo = material("FundoFrigideira", (0.20, 0.20, 0.21), 0.0, 0.7)
    p = [cil("Fundo", 0.17, 0.012, (0, 0, 0.006), fundo, v=32)]
    bpy.ops.mesh.primitive_torus_add(location=(0, 0, 0.03), major_radius=0.18, minor_radius=0.014,
                                     major_segments=32, minor_segments=8)
    p.append(ativo("Aro", ferro, True))
    bpy.ops.mesh.primitive_cylinder_add(radius=0.18, depth=0.04, location=(0, 0, 0.02), vertices=32, end_fill_type="NOTHING")
    lado = ativo("Lado", ferro, True)
    lado.modifiers.new("Espessura", "SOLIDIFY").thickness = 0.01
    p.append(lado)
    p.append(cubo("Cabo", (0.035, 0.2, 0.02), (0, 0.28, 0.035), ferro))  # cabo pra frente (+Y)
    return p


item("ovo", lambda M: ovo(M))
item("ovo_frito", lambda M: ovo_frito(M))
item("ovo_queimado", lambda M: ovo_frito(M, True))
item("bacon_cru", lambda M: bacon(M))
item("bacon_frito", lambda M: bacon(M, estado="frito"))
item("bacon_queimado", lambda M: bacon(M, estado="queimado"))
item("hamburguer_queimado", lambda M: [cil("HamburguerQueimado", 0.1 * E, 0.035 * E, (0, 0, 0.0175 * E),
                                            material("CarneQueimada", (0.04, 0.03, 0.025)), v=20)])
item("frigideira", frigideira)
item("faca", lambda M: faca(M, 0, 0, 0.006, 0.32 * E))

# ---------- FOGÃO, BANCADA FRIA E PLACAS ----------
SAIDA, BLENDS = SAIDA_CAIXAS, BLENDS_CAIXAS

limpar()
M = mats()
L, P, H = 1.7, 0.75, 0.95
p = [cubo("Corpo", (L, P, H), (0, 0, H / 2), material("Esmalte", (0.75, 0.76, 0.78), 0.1, 0.4)),
     cubo("Rodape", (L + 0.02, P + 0.02, 0.08), (0, 0, 0.04), M["preto"]),
     cubo("Mesa", (L - 0.04, P - 0.04, 0.02), (0, 0, H + 0.01), material("MesaFogao", (0.80, 0.80, 0.80), 0.1, 0.4)),
     cubo("Encosto", (L, 0.04, 0.14), (0, -P / 2 + 0.02, H + 0.07), M["inox"])]
for lado in (-1, 1):
    x = lado * 0.42
    p.append(cil("Boca", 0.15, 0.02, (x, -0.03, H + 0.03), material("Boca", (0.30, 0.30, 0.31), 0.2, 0.5)))
    p.append(cubo("PortaForno", (0.7, 0.02, 0.5), (x, P / 2 + 0.005, 0.42), M["preto"]))
    p.append(cil("Botao", 0.035, 0.04, (x, P / 2 + 0.02, H - 0.1), M["aro"], rot=(math.radians(90), 0, 0)))
exportar("fogao_frigideiras", p)


def bandeja(nome, conteudo):
    limpar()
    M = mats()
    p = [cubo("Fundo", (0.5, 0.36, 0.015), (0, 0, 0.0075), M["fundo"])]
    for s in (-1, 1):
        p.append(cubo("LadoX", (0.02, 0.36, 0.05), (s * 0.24, 0, 0.025), M["fundo"]))
        p.append(cubo("LadoY", (0.5, 0.02, 0.05), (0, s * 0.17, 0.025), M["fundo"]))
    exportar(nome, p + conteudo(M))


bandeja("bandeja_bacon", lambda M: sum([bacon(M, x, y, 0.016) for x in (-0.115, 0.125) for y in (-0.08, 0.06)], []))
bandeja("bandeja_carne", lambda M: [cil("Crua", 0.09, 0.04, (x, 0, 0.036 + k * 0.042),
                                        material("CarneCrua", (0.72, 0.25, 0.25), 0.0, 0.7), v=20)
                                    for x in (-0.11, 0.11) for k in range(2)])

limpar()
M = mats()
PALHA = material("Palha", (0.72, 0.52, 0.25), 0.0, 0.9)
p = [cil("FundoCesta", 0.19, 0.04, (0, 0, 0.02), PALHA, v=32)]
for k in range(4):
    bpy.ops.mesh.primitive_torus_add(location=(0, 0, 0.025 + k * 0.03), major_radius=0.19 + k * 0.006, minor_radius=0.02,
                                     major_segments=32, minor_segments=8)
    p.append(ativo("Trama%d" % k, PALHA, True))
for i in range(6):
    a = i * math.pi / 3
    p += ovo(M, math.cos(a) * 0.11, math.sin(a) * 0.11, 0.05)
p += ovo(M, 0, 0, 0.085)
exportar("cesta_ovos", p)


def icone_frigideira(M):
    p = frigideira(M) + ovo_frito(M)
    for o in p:   # reduz pra caber no disco
        o.location = o.location * 0.6
        o.location.y -= 0.05
        o.scale = (0.6, 0.6, 0.6)
        o.location.z += 0.02
    return p


placa("placa_frigideira", icone_frigideira)
placa("placa_ovo", lambda M: ovo(M, 0, 0, 0.015, 0.085))
placa("placa_bacon", lambda M: bacon(M, 0, -0.045, 0.018) + bacon(M, 0, 0.045, 0.018))
placa("placa_carne", lambda M: [cil("CarneIcone", 0.12, 0.04, (0, 0, 0.035), material("CarneCrua", (0.72, 0.25, 0.25), 0.0, 0.7))])
