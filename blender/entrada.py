# Gera a entrada do restaurante: batente, porta dupla de vidro aberta pra dentro,
# tapete e placa "ENTRADA" em cima da parede.
# Uso: blender --background --python blender/entrada.py
# Saída: assets-cenário/entrada.glb (+ blender/entrada.blend)
#
# Origem = centro do vão, no chão, no meio da espessura da parede.
# Lado de FORA = +Y (vira -Z no Godot, lado da câmera). Lado de dentro = -Y.
import bpy, math, os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import juntar

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GLB = os.path.join(RAIZ, "assets-cenário", "entrada.glb")
BLEND = os.path.join(RAIZ, "blender", "entrada.blend")

VAO_L, VAO_A = 1.8, 1.9      # tem que bater com o recorte na parede (node_3d.tscn)
PAREDE_E = 1.0               # espessura da parede da frente
PAREDE_A = 2.236             # altura da parede da frente
BATENTE = 0.12

bpy.ops.wm.read_factory_settings(use_empty=True)


def material(nome, cor, metal=0.0, rug=0.5, alfa=1.0):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*cor, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rug
    if alfa < 1:
        b.inputs["Alpha"].default_value = alfa
        m.surface_render_method = "BLENDED"
    return m


def cubo(nome, tam, pos, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.active_object
    o.name = nome
    o.scale = tam
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(mat)
    return o


METAL = material("Metal", (0.25, 0.25, 0.27), metal=1.0, rug=0.35)
VIDRO = material("Vidro", (0.65, 0.85, 0.95), rug=0.05, alfa=0.3)
TAPETE = material("Tapete", (0.45, 0.07, 0.06), rug=0.9)
PLACA = material("Placa", (0.62, 0.08, 0.07), rug=0.5)
BRANCO = material("Branco", (0.95, 0.95, 0.92), rug=0.5)

pecas = []
meio = VAO_L / 2 - BATENTE / 2
# batente
for lado in (-1, 1):
    pecas.append(cubo("Batente%s" % ("E" if lado < 0 else "D"), (BATENTE, PAREDE_E, VAO_A), (lado * meio, 0, VAO_A / 2), METAL))
pecas.append(cubo("BatenteTopo", (VAO_L, PAREDE_E, BATENTE), (0, 0, VAO_A - BATENTE / 2), METAL))
# portas de vidro abertas pra dentro, encostadas nas laterais do vão
folha_l = VAO_L / 2 - BATENTE
folha_a = VAO_A - BATENTE - 0.02
for lado in (-1, 1):
    x = lado * (VAO_L / 2 - BATENTE - 0.03)
    y = -PAREDE_E / 2 - folha_l / 2
    pecas.append(cubo("Vidro%d" % lado, (0.02, folha_l - 0.08, folha_a - 0.08), (x, y, folha_a / 2 + 0.01), VIDRO))
    for nome, tam, pos in (("Sup", (0.04, folha_l, 0.04), (x, y, folha_a - 0.01)),
                           ("Inf", (0.04, folha_l, 0.08), (x, y, 0.05)),
                           ("Pux", (0.03, 0.03, 0.4), (x - lado * 0.04, y - folha_l / 2 + 0.08, 1.0))):
        pecas.append(cubo("Porta%s%d" % (nome, lado), tam, pos, METAL))
# tapete logo depois da porta
pecas.append(cubo("Tapete", (VAO_L - 0.5, 0.9, 0.015), (0, -PAREDE_E / 2 - 0.5, 0.008), TAPETE))
# placa ENTRADA em cima da parede, virada pra fora (câmera)
for lado in (-1, 1):
    pecas.append(cubo("SuportePlaca%d" % lado, (0.05, 0.05, 0.3), (lado * 0.8, 0, PAREDE_A + 0.15), METAL))
pecas.append(cubo("Placa", (2.2, 0.08, 0.5), (0, 0, PAREDE_A + 0.55), PLACA))
# texto dos dois lados da placa (fora e dentro do restaurante)
for y, rz in ((0.045, 180), (-0.045, 0)):
    bpy.ops.object.text_add(location=(0, y, PAREDE_A + 0.55), rotation=(math.radians(90), 0, math.radians(rz)))
    t = bpy.context.active_object
    t.name = "TextoEntrada" if y > 0 else "TextoEntradaDentro"
    t.data.body = "ENTRADA"
    t.data.size = 0.34
    t.data.extrude = 0.01
    t.data.align_x, t.data.align_y = "CENTER", "CENTER"
    bpy.ops.object.convert(target="MESH")
    t.data.materials.clear()
    t.data.materials.append(BRANCO)
    pecas.append(t)

raiz = bpy.data.objects.new("Entrada", None)
bpy.context.scene.collection.objects.link(raiz)
for p in pecas:
    p.parent = raiz
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
juntar.juntar("Entrada")
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", export_apply=True, export_yup=True)
print("EXPORTADO", GLB)
