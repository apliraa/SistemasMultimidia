# Separa o modelo "Lunch Counter" (cozinha do jogo) em módulos independentes,
# um .glb por estação, pra poder espalhar pela cozinha e programar cada uma.
# Uso: blender --background --python blender/cozinha_modulos.py
# Saídas: assets-cenário/cozinha/<modulo>.glb (+ blender/cozinha/<modulo>.blend)
#
# Cada módulo sai na escala real da cena (o modelo original era instanciado com escala 4),
# com a origem no chão e no centro da peça. A frente fica pra -Z no Godot (+Y no Blender),
# igual ao modelo original, exceto o balcão de montagem, cuja frente de trabalho é +Z.
import bpy, mathutils, os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import juntar

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEM = os.path.join(RAIZ, "assets-cenário", "Models", "GLB format",
                      "Lunch Counter by Alan Zimmerman - 8qkXF9-Ge7Y.glb")
SAIDA = os.path.join(RAIZ, "assets-cenário", "cozinha")
BLENDS = os.path.join(RAIZ, "blender", "cozinha")
ESCALA = 4.0
# como o modelo estava na cena antiga: posição da instância no Godot
INST = mathutils.Vector((12.330622, 0.4150874, 12.6345415))
CHAO_GODOT = -0.236

POR_NOME = {
    "group1358954356": "parede_azulejo",
    "group1315309911": "tapete_1",
    "group350602514": "tapete_2",
}


def godot(v):
    """Ponto do Blender (modelo original) -> posição no mundo da cena antiga."""
    return mathutils.Vector((ESCALA * v.x, ESCALA * v.z, -ESCALA * v.y)) + INST


def caixa(o):
    pts = [o.matrix_world @ mathutils.Vector(c) for c in o.bound_box]
    mn = mathutils.Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = mathutils.Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx


def modulo(o):
    if o.name in POR_NOME:
        return POR_NOME[o.name]
    mn, mx = caixa(o)
    c = godot((mn + mx) / 2)
    if c.z < 12.0:
        return "balcao_montagem"       # balcão comprido da frente, com os potes de ingrediente
    if c.x >= 15.0:
        return "geladeira"
    if c.x >= 14.3 and c.z >= 13.4:
        return "mural"
    if c.x >= 13.55:
        return "bancada_moedores"
    if c.x > 12.85:
        return "computador_pedidos"
    if c.x > 12.17:
        return "pia"
    if c.x > 10.05:
        return "fogao"
    if c.x > 9.7:
        return "lixeira"
    return "estante"


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ORIGEM)
grupos = {}
for o in list(bpy.context.scene.objects):
    if o.type == "MESH":
        grupos.setdefault(modulo(o), []).append(o.name)

os.makedirs(SAIDA, exist_ok=True)
os.makedirs(BLENDS, exist_ok=True)
# módulos que a cena não usa: não exporta (tire da lista pra voltar a gerar)
SEM_USO = {"geladeira", "fogao", "estante", "mural", "computador_pedidos", "bancada_moedores", "parede_azulejo"}
for nome, objetos in sorted(grupos.items()):
    if nome in SEM_USO:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=ORIGEM)
    for o in list(bpy.context.scene.objects):
        if o.name not in objetos:
            bpy.data.objects.remove(o, do_unlink=True)
    pecas = list(bpy.context.scene.objects)
    # escala real e origem no chão / centro
    pts = []
    for o in pecas:
        mn, mx = caixa(o)
        pts += [mn, mx]
    mn = mathutils.Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = mathutils.Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    chao_blender = (CHAO_GODOT - INST.y) / ESCALA
    centro = mathutils.Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, chao_blender))
    raiz = bpy.data.objects.new(nome, None)
    bpy.context.scene.collection.objects.link(raiz)
    for o in pecas:
        o.matrix_world = mathutils.Matrix.Scale(ESCALA, 4) @ mathutils.Matrix.Translation(-centro) @ o.matrix_world
        o.parent = raiz
    bpy.context.view_layer.update()
    for o in pecas:
        o.select_set(True)
    bpy.context.view_layer.objects.active = pecas[0]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    t = [ESCALA * (mx[i] - mn[i]) for i in range(3)]
    print("MODULO %s pecas=%d largura=%.2f prof=%.2f altura_topo=%.2f base=%.2f" % (
        nome, len(pecas), t[0], t[1], ESCALA * (mx.z - chao_blender), ESCALA * (mn.z - chao_blender)))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLENDS, nome + ".blend"))
    juntar.juntar(nome)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome + ".glb"), export_format="GLB",
                              export_apply=True, export_yup=True)
