# Gera a caixa registradora (balcão + máquina) e exporta para o Godot.
# Uso: blender --background --python blender/caixa_registradora.py
# Saídas: assets-cenário/caixa_registradora.glb e blender/caixa_registradora.blend
import bpy, math, os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import juntar

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GLB = os.path.join(RAIZ, "assets-cenário", "caixa_registradora.glb")
BLEND = os.path.join(RAIZ, "blender", "caixa_registradora.blend")

bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene

# Mede a altura do Chef para a escala ficar coerente com os personagens
chef = os.path.join(RAIZ, "assets-personagens", "Chef.glb")
if os.path.exists(chef):
    bpy.ops.import_scene.gltf(filepath=chef)
    zs = []
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            for c in o.bound_box:
                zs.append((o.matrix_world @ __import__("mathutils").Vector(c)).z)
    print("ALTURA_CHEF=%.3f" % (max(zs) - min(zs)))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cena = bpy.context.scene


def material(nome, cor, metal=0.0, rug=0.5, emissao=None):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*cor, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rug
    if emissao:
        b.inputs["Emission Color"].default_value = (*emissao, 1)
        b.inputs["Emission Strength"].default_value = 1.5
    return m


MADEIRA = material("Madeira", (0.36, 0.20, 0.09), rug=0.7)
TAMPO = material("Tampo", (0.85, 0.82, 0.76), rug=0.4)
CORPO = material("CorpoCaixa", (0.62, 0.08, 0.07), metal=0.3, rug=0.35)
METAL = material("Metal", (0.75, 0.75, 0.78), metal=1.0, rug=0.25)
PRETO = material("Preto", (0.04, 0.04, 0.04), rug=0.6)
TECLA = material("Tecla", (0.92, 0.90, 0.85), rug=0.5)
TELA = material("Tela", (0.05, 0.25, 0.08), emissao=(0.2, 0.9, 0.3))
PAPEL = material("Papel", (0.97, 0.97, 0.95), rug=0.8)


def cubo(nome, tam, pos, mat, rot=(0, 0, 0), chanfro=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.active_object
    o.name = nome
    o.scale = tam
    bpy.ops.object.transform_apply(scale=True)
    if chanfro:
        mod = o.modifiers.new("Chanfro", "BEVEL")
        mod.width = chanfro
        mod.segments = 2
    o.data.materials.append(mat)
    return o


def cilindro(nome, raio, prof, pos, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(radius=raio, depth=prof, location=pos, rotation=rot, vertices=24)
    o = bpy.context.active_object
    o.name = nome
    o.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    return o


# Medidas em metros, origem no chão, frente do balcão = -Y
L, P, H = 1.3, 0.65, 1.0
pecas = []
pecas.append(cubo("Balcao", (L, P, H - 0.05), (0, 0, (H - 0.05) / 2), MADEIRA, chanfro=0.01))
pecas.append(cubo("Rodape", (L + 0.02, P + 0.02, 0.08), (0, 0, 0.04), PRETO))
pecas.append(cubo("Tampo", (L + 0.08, P + 0.08, 0.05), (0, 0, H - 0.025), TAMPO, chanfro=0.008))
for i, x in enumerate((-0.33, 0.33)):  # painéis decorativos na frente
    pecas.append(cubo("Painel%d" % i, (0.5, 0.02, 0.6), (x, -P / 2 - 0.005, 0.5), MADEIRA, chanfro=0.01))

# Máquina registradora em cima do tampo (lado direito)
mx, my, base = 0.25, 0.02, H
pecas.append(cubo("Gaveta", (0.46, 0.42, 0.10), (mx, my, base + 0.05), CORPO, chanfro=0.01))
pecas.append(cubo("PuxadorGaveta", (0.14, 0.02, 0.02), (mx, my - 0.22, base + 0.05), METAL))
pecas.append(cubo("Corpo", (0.42, 0.24, 0.16), (mx, my + 0.08, base + 0.18), CORPO, chanfro=0.015))
# teclado inclinado
inc = math.radians(25)
teclado = cubo("Teclado", (0.40, 0.20, 0.05), (mx, my - 0.10, base + 0.15), CORPO, rot=(inc, 0, 0), chanfro=0.01)
pecas.append(teclado)
for lin in range(3):
    for col in range(5):
        yl = -0.06 + lin * 0.055
        x = mx - 0.14 + col * 0.07
        y = my - 0.10 + yl * math.cos(inc)
        z = base + 0.15 + yl * math.sin(inc) + 0.03 * math.cos(inc)
        t = cubo("Tecla_%d_%d" % (lin, col), (0.045, 0.04, 0.02), (x, y, z), TECLA, rot=(inc, 0, 0), chanfro=0.004)
        pecas.append(t)
# visor
pecas.append(cubo("SuporteVisor", (0.04, 0.04, 0.12), (mx, my + 0.14, base + 0.32), METAL))
pecas.append(cubo("Visor", (0.24, 0.06, 0.09), (mx, my + 0.14, base + 0.42), PRETO, chanfro=0.01))
pecas.append(cubo("TelaVisor", (0.20, 0.01, 0.055), (mx, my + 0.108, base + 0.42), TELA))
# bobina de papel
pecas.append(cilindro("Bobina", 0.035, 0.08, (mx + 0.15, my + 0.15, base + 0.29), PAPEL, rot=(0, math.radians(90), 0)))
pecas.append(cubo("Recibo", (0.06, 0.003, 0.08), (mx + 0.15, my + 0.115, base + 0.31), PAPEL))
# manivela lateral
pecas.append(cilindro("EixoManivela", 0.012, 0.06, (mx + 0.24, my + 0.08, base + 0.18), METAL, rot=(0, math.radians(90), 0)))
pecas.append(cubo("BracoManivela", (0.015, 0.015, 0.10), (mx + 0.27, my + 0.08, base + 0.22), METAL))
pecas.append(cilindro("PegaManivela", 0.018, 0.05, (mx + 0.27, my + 0.06, base + 0.27), PRETO, rot=(math.radians(90), 0, 0)))
# enfeites no balcão: pote de gorjeta e sininho
pecas.append(cilindro("PoteGorjeta", 0.05, 0.12, (-0.35, -0.05, base + 0.06), METAL))
pecas.append(cilindro("BaseSino", 0.04, 0.012, (-0.12, -0.12, base + 0.006), PRETO))
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.035, location=(-0.12, -0.12, base + 0.02))
sino = bpy.context.active_object
sino.name = "Sino"
sino.scale.z = 0.8
sino.data.materials.append(METAL)
bpy.ops.object.shade_smooth()
pecas.append(sino)

# Agrupa tudo sob um nó raiz
raiz = bpy.data.objects.new("CaixaRegistradora", None)
cena.collection.objects.link(raiz)
for p in pecas:
    p.parent = raiz

os.makedirs(os.path.dirname(GLB), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
juntar.juntar("CaixaRegistradora")
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", export_apply=True, export_yup=True)
print("EXPORTADO", GLB)
