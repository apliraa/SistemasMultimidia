# Gera o balcão de entrega (guichês numerados), o trecho lateral liso e a barreira das filas.
# Uso: blender --background --python blender/balcao_e_filas.py
# Saídas: assets-cenário/balcao_entrega.glb, balcao_lateral.glb, barreira_fila.glb (+ .blend em blender/)
#
# Convenção: no Blender o lado dos CLIENTES é +Y (vira -Z no Godot, de frente pra câmera).
import bpy, math, os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import juntar

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CENARIO = os.path.join(RAIZ, "assets-cenário")

COMPRIMENTO = 13.11      # atravessa a sala de parede a parede, separando clientes e cozinha
PROFUNDIDADE = 0.7
ALTURA = 1.0
# Na cena o balcão é girado 180° (clientes do lado do fundo da sala), então -X local vira +X
# no mundo, que é a esquerda da tela. Guichê 1 fica à esquerda. 3 m entre as filas.
GUICHES_X = (-3.0, 0.0, 3.0)
# Trechos lisos que continuam o balcão: (nome do arquivo, comprimento)
TRECHOS_LISOS = (("balcao_lateral", 1.62), ("bancada_ingrediente", 2.4), ("bancada_proteinas", 3.6))


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(nome, cor, metal=0.0, rug=0.5):
    m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*cor, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rug
    return m


def cubo(nome, tam, pos, mat, chanfro=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o = bpy.context.active_object
    o.name = nome
    o.scale = tam
    bpy.ops.object.transform_apply(scale=True)
    if chanfro:
        md = o.modifiers.new("Chanfro", "BEVEL")
        md.width, md.segments = chanfro, 2
    o.data.materials.append(mat)
    return o


def cilindro(nome, raio, prof, pos, mat, rot=(0, 0, 0), verts=20):
    bpy.ops.mesh.primitive_cylinder_add(radius=raio, depth=prof, location=pos, rotation=rot, vertices=verts)
    o = bpy.context.active_object
    o.name = nome
    o.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    return o


def texto(nome, conteudo, pos, tamanho, mat, pra_tras=False):
    # pra_tras=False: lido do lado +Y (clientes); True: lido do lado -Y (cozinha)
    rot = (math.radians(90), 0, 0) if pra_tras else (math.radians(90), 0, math.radians(180))
    bpy.ops.object.text_add(location=pos, rotation=rot)
    o = bpy.context.active_object
    o.name = nome
    o.data.body = conteudo
    o.data.size = tamanho
    o.data.extrude = 0.01
    o.data.align_x, o.data.align_y = "CENTER", "CENTER"
    bpy.ops.object.convert(target="MESH")
    o.data.materials.clear()
    o.data.materials.append(mat)
    return o


def exportar(nome_raiz, pecas, glb, blend):
    raiz = bpy.data.objects.new(nome_raiz, None)
    bpy.context.scene.collection.objects.link(raiz)
    for p in pecas:
        p.parent = raiz
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    juntar.juntar(nome_raiz)
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_apply=True, export_yup=True)
    print("EXPORTADO", glb)


# ---------------- BALCÃO DE ENTREGA ----------------
limpar()
MADEIRA = material("Madeira", (0.36, 0.20, 0.09), rug=0.7)
TAMPO = material("Tampo", (0.85, 0.82, 0.76), rug=0.4)
INOX = material("Inox", (0.78, 0.78, 0.80), metal=1.0, rug=0.3)
PRETO = material("Preto", (0.04, 0.04, 0.04), rug=0.6)
PLACA = material("Placa", (0.62, 0.08, 0.07), rug=0.5)
BRANCO = material("Branco", (0.95, 0.95, 0.92), rug=0.5)

L, P, H = COMPRIMENTO, PROFUNDIDADE, ALTURA
pecas = [
    cubo("Corpo", (L, P, H - 0.05), (0, 0, (H - 0.05) / 2), MADEIRA, 0.01),
    cubo("Rodape", (L + 0.02, P + 0.02, 0.08), (0, 0, 0.04), PRETO),
    cubo("Tampo", (L + 0.08, P + 0.12, 0.05), (0, 0, H - 0.025), TAMPO, 0.008),
]
for i, gx in enumerate(GUICHES_X, start=1):
    # bandeja de inox onde o prato é entregue
    pecas.append(cubo("Bandeja%d" % i, (1.0, P * 0.8, 0.02), (gx, 0, H + 0.01), INOX, 0.004))
    # faixa vermelha na frente do guichê (lado do cliente)
    pecas.append(cubo("Faixa%d" % i, (1.0, 0.02, 0.12), (gx, P / 2 + 0.01, H - 0.15), PLACA))
    # poste + placa com o número, no fundo do balcão pra não tapar a bandeja
    pecas.append(cilindro("Poste%d" % i, 0.025, 0.9, (gx + 0.55, -P / 2 + 0.08, H + 0.45), INOX))
    pecas.append(cubo("Placa%d" % i, (0.42, 0.04, 0.32), (gx + 0.55, -P / 2 + 0.08, H + 1.0), PLACA, 0.02))
    pecas.append(texto("Numero%d" % i, str(i), (gx + 0.55, -P / 2 + 0.08 + 0.03, H + 1.0), 0.26, BRANCO))
    pecas.append(texto("NumeroCozinha%d" % i, str(i), (gx + 0.55, -P / 2 + 0.08 - 0.03, H + 1.0), 0.26, BRANCO, True))
    # sininho
    pecas.append(cilindro("BaseSino%d" % i, 0.04, 0.012, (gx - 0.4, P / 2 - 0.12, H + 0.006), PRETO))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.035, location=(gx - 0.4, P / 2 - 0.12, H + 0.02))
    s = bpy.context.active_object
    s.name, s.scale.z = "Sino%d" % i, 0.8
    s.data.materials.append(INOX)
    bpy.ops.object.shade_smooth()
    pecas.append(s)
exportar("BalcaoEntrega", pecas, os.path.join(CENARIO, "balcao_entrega.glb"),
         os.path.join(RAIZ, "blender", "balcao_entrega.blend"))

# ---------------- TRECHOS LISOS DO BALCÃO ----------------
for arquivo, comp in TRECHOS_LISOS:
    limpar()
    MADEIRA = material("Madeira", (0.36, 0.20, 0.09), rug=0.7)
    TAMPO = material("Tampo", (0.85, 0.82, 0.76), rug=0.4)
    PRETO = material("Preto", (0.04, 0.04, 0.04), rug=0.6)
    pecas = [
        cubo("Corpo", (comp, P, H - 0.05), (0, 0, (H - 0.05) / 2), MADEIRA, 0.01),
        cubo("Rodape", (comp + 0.02, P + 0.02, 0.08), (0, 0, 0.04), PRETO),
        cubo("Tampo", (comp + 0.08, P + 0.12, 0.05), (0, 0, H - 0.025), TAMPO, 0.008),
    ]
    exportar("Balcao", pecas, os.path.join(CENARIO, arquivo + ".glb"),
             os.path.join(RAIZ, "blender", arquivo + ".blend"))

# ---------------- BARREIRA DA FILA ----------------
# 3 postes ao longo de -Y (vira +Z no Godot), de 0 até -COMP, com corda vermelha entre eles.
limpar()
INOX = material("Inox", (0.78, 0.78, 0.80), metal=1.0, rug=0.3)
PRETO = material("Preto", (0.04, 0.04, 0.04), rug=0.6)
CORDA = material("Corda", (0.55, 0.05, 0.06), rug=0.6)
COMP = 3.0
ALT_CORDA = 0.85
pecas = []
postes_y = [0.0, -COMP / 2, -COMP]
for i, y in enumerate(postes_y):
    pecas.append(cilindro("Base%d" % i, 0.16, 0.03, (0, y, 0.015), PRETO, verts=24))
    pecas.append(cilindro("Poste%d" % i, 0.025, ALT_CORDA, (0, y, ALT_CORDA / 2), INOX))
    pecas.append(cilindro("Topo%d" % i, 0.04, 0.04, (0, y, ALT_CORDA + 0.02), INOX))
for i in range(2):
    y0, y1 = postes_y[i], postes_y[i + 1]
    curva = bpy.data.curves.new("Corda%d" % i, "CURVE")
    curva.dimensions = "3D"
    curva.bevel_depth = 0.014
    curva.bevel_resolution = 3
    sp = curva.splines.new("BEZIER")
    sp.bezier_points.add(2)
    for bp, (y, z) in zip(sp.bezier_points, [(y0, ALT_CORDA - 0.04), ((y0 + y1) / 2, ALT_CORDA - 0.2), (y1, ALT_CORDA - 0.04)]):
        bp.co = (0, y, z)
        bp.handle_left_type = bp.handle_right_type = "AUTO"
    o = bpy.data.objects.new("Corda%d" % i, curva)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.convert(target="MESH")
    o.data.materials.append(CORDA)
    bpy.ops.object.shade_smooth()
    pecas.append(o)
exportar("BarreiraFila", pecas, os.path.join(CENARIO, "barreira_fila.glb"),
         os.path.join(RAIZ, "blender", "barreira_fila.blend"))
