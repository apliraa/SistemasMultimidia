# Gera os objetos do parque em volta da lanchonete (árvores, arbustos, flores, bancos, mesas...).
# Uso: blender --background --python blender/parque.py
# Saídas: assets-cenário/parque/*.glb (+ .blend em blender/parque/)
#
# Origem de cada peça = centro da base, no chão. Frente = -Y (vira +Z no Godot).
import bpy, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import juntar

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "assets-cenário", "parque")
BLENDS = os.path.join(RAIZ, "blender", "parque")
os.makedirs(SAIDA, exist_ok=True)
os.makedirs(BLENDS, exist_ok=True)
CORES = {
    "folha": (0.10, 0.32, 0.06), "folha2": (0.17, 0.42, 0.08), "folha3": (0.30, 0.50, 0.09),
    "pinho": (0.04, 0.22, 0.10), "pinho2": (0.06, 0.28, 0.12), "tronco": (0.20, 0.10, 0.045),
    "madeira": (0.42, 0.21, 0.08), "metal": (0.05, 0.06, 0.07), "branco": (0.9, 0.88, 0.82),
    "vermelho": (0.62, 0.05, 0.04), "amarelo": (0.9, 0.55, 0.04), "rosa": (0.85, 0.20, 0.38),
    "pedra": (0.36, 0.35, 0.33), "pao": (0.75, 0.36, 0.09), "carne": (0.17, 0.06, 0.03),
    "alface": (0.25, 0.6, 0.07), "agua": (0.10, 0.42, 0.62), "tufo": (0.13, 0.38, 0.06),
    "lilas": (0.55, 0.35, 0.8),
}


def novo():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(7)


def mat(cor):
    m = bpy.data.materials.get(cor)
    if m:
        return m
    m = bpy.data.materials.new(cor)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*CORES[cor], 1)
    b.inputs["Roughness"].default_value = 0.15 if cor == "agua" else 0.85
    return m


def pintar(o, cor):
    o.data.materials.clear()
    o.data.materials.append(mat(cor))
    return o


def cubo(tam, pos, cor, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.active_object
    o.scale = tam
    return pintar(o, cor)


def cone(r1, r2, h, z, cor, n=8, xy=(0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r1, radius2=r2, depth=h,
                                    location=(*xy, z + h / 2), rotation=rot)
    return pintar(bpy.context.active_object, cor)


def bola(r, pos, cor, esc=(1, 1, 1), ruido=0.0, sub=2, liso=False):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=pos)
    o = bpy.context.active_object
    o.scale = esc
    for v in o.data.vertices:
        v.co *= 1 + random.uniform(-ruido, ruido)
    if liso:
        bpy.ops.object.shade_smooth()
    return pintar(o, cor)


def malha(verts, faces, cor):
    me = bpy.data.meshes.new("m")
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new("m", me)
    bpy.context.scene.collection.objects.link(o)
    return pintar(o, cor)


def texto(s, tam, pos, cor, atras=False):
    bpy.ops.object.text_add(location=pos, rotation=(math.pi / 2, 0, math.pi if atras else 0))
    t = bpy.context.active_object
    t.data.body, t.data.size, t.data.extrude = s, tam, 0.015
    t.data.align_x, t.data.align_y = "CENTER", "CENTER"
    bpy.ops.object.convert(target="MESH")
    pintar(bpy.context.active_object, cor)


def exportar(nome):
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLENDS, nome + ".blend"))
    juntar.juntar(nome)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome + ".glb"), export_format="GLB",
                              export_apply=True, export_yup=True)


# árvores
novo()
cone(0.26, 0.17, 1.7, 0, "tronco")
bola(1.15, (0, 0, 2.45), "folha2", (1, 1, 0.9), 0.06)
bola(0.75, (0.75, 0.2, 2.1), "folha", ruido=0.06)
bola(0.7, (-0.7, -0.3, 2.15), "folha", ruido=0.06)
bola(0.7, (0.1, -0.25, 3.15), "folha3", ruido=0.06)
exportar("arvore_redonda")

novo()
cone(0.22, 0.14, 1.9, 0, "tronco")
bola(0.95, (0, 0, 2.7), "folha3", (1, 1, 1.35), 0.07)
bola(0.6, (0.45, -0.3, 2.1), "folha2", ruido=0.07)
exportar("arvore_alta")

novo()
cone(0.2, 0.16, 0.8, 0, "tronco")
for i, (r, z) in enumerate(((1.15, 0.6), (0.92, 1.35), (0.66, 2.1))):
    cone(r, 0.12, 1.25, z, "pinho2" if i % 2 else "pinho", 9)
exportar("pinheiro")

novo()
bola(0.45, (0, 0, 0.3), "folha", (1.1, 0.9, 0.85), 0.08)
bola(0.35, (0.42, 0.05, 0.22), "folha2", ruido=0.08)
bola(0.33, (-0.4, -0.06, 0.22), "folha2", ruido=0.08)
exportar("arbusto")

# canteiro de flores e tufos de grama
novo()
for i in range(22):
    a, r = random.uniform(0, 6.28), 0.75 * math.sqrt(random.random())
    x, y, h = r * math.cos(a), 0.65 * r * math.sin(a), random.uniform(0.16, 0.3)
    cone(0.018, 0.012, h, 0, "folha", 4, (x, y))
    bola(0.075, (x, y, h), ("vermelho", "amarelo", "rosa", "branco", "lilas")[i % 5], (1, 1, 0.6), sub=1)
for i in range(10):
    a = i * 0.63
    bola(0.15, (0.55 * math.cos(a), 0.36 * math.sin(a), 0.04), "folha2", (1.2, 1, 0.6), 0.08, 1)
exportar("flores")

novo()
vs, fs = [], []
for _ in range(60):
    cx, cy = random.uniform(-3, 3), random.uniform(-3, 3)
    for _ in range(5):
        a, h = random.uniform(0, 6.28), random.uniform(0.1, 0.22)
        dx, dy = math.cos(a), math.sin(a)
        n = len(vs)
        vs += [(cx - dy * 0.03, cy + dx * 0.03, 0), (cx + dy * 0.03, cy - dx * 0.03, 0),
               (cx + dx * 0.09, cy + dy * 0.09, h)]
        fs += [(n, n + 1, n + 2)]
malha(vs, fs, "tufo")
exportar("tufos_grama")

novo()
bola(0.4, (0, 0, 0.14), "pedra", (1.2, 0.9, 0.7), 0.12, 2)
bola(0.22, (0.5, -0.15, 0.08), "pedra", (1.1, 1, 0.7), 0.12, 2)
exportar("pedras")

# banco de praça
novo()
for y in (-0.16, 0, 0.16):
    cubo((1.5, 0.12, 0.05), (0, y, 0.43), "madeira")
for z in (0.6, 0.76):
    cubo((1.5, 0.04, 0.12), (0, 0.25 + (z - 0.6) * 0.2, z), "madeira")
for x in (-0.6, 0.6):
    cubo((0.06, 0.44, 0.06), (x, 0, 0.385), "metal")
    cubo((0.06, 0.06, 0.4), (x, -0.18, 0.2), "metal")
    cubo((0.06, 0.06, 0.84), (x, 0.225, 0.42), "metal")
exportar("banco")

# mesa com guarda-sol listrado e banquinhos
novo()
cone(0.06, 0.06, 2.1, 0, "branco", 8)
cone(0.3, 0.26, 0.08, 0, "pedra", 12)
cone(0.62, 0.62, 0.06, 0.7, "madeira", 16)
for i in range(4):
    a = i * math.pi / 2 + math.pi / 4
    p = (0.95 * math.cos(a), 0.95 * math.sin(a))
    cone(0.2, 0.2, 0.06, 0.4, "madeira", 12, p)
    cone(0.05, 0.05, 0.4, 0, "metal", 6, p)
N, R, Z0, Z1 = 12, 1.35, 1.8, 2.3
for i in range(N):
    a, b = 2 * math.pi * i / N, 2 * math.pi * (i + 1) / N
    p, q = (R * math.cos(a), R * math.sin(a)), (R * math.cos(b), R * math.sin(b))
    malha([(*p, Z0), (*q, Z0), (0, 0, Z1), (*p, Z0 - 0.14), (*q, Z0 - 0.14)],
          [(0, 1, 2), (3, 4, 1, 0)], "vermelho" if i % 2 else "branco")
bola(0.07, (0, 0, Z1), "vermelho", sub=1)
exportar("mesa_guarda_sol")

# poste de luz
novo()
cone(0.14, 0.1, 0.25, 0, "metal", 8)
cone(0.045, 0.04, 2.6, 0.2, "metal", 8)
bola(0.19, (0, 0, 2.92), "branco", liso=True)
cone(0.2, 0.03, 0.14, 3.02, "metal", 8)
exportar("poste")

# totem da lanchonete: hambúrguer gigante e letreiro dos dois lados
novo()
for x in (-0.95, 0.95):
    cone(0.08, 0.08, 1.7, 0, "metal", 8, (x, 0))
cubo((2.7, 0.16, 0.98), (0, 0, 1.75), "amarelo")
cubo((2.56, 0.2, 0.84), (0, 0, 1.75), "vermelho")
for y, atras in ((-0.105, False), (0.105, True)):
    texto("LANCHONETE", 0.34, (0, y, 1.93), "branco", atras)
    texto("COMUNITÁRIA", 0.34, (0, y, 1.56), "branco", atras)
z = 2.24
cone(0.5, 0.56, 0.16, z, "pao", 20)
cone(0.62, 0.62, 0.07, z + 0.16, "alface", 11)
cone(0.57, 0.57, 0.16, z + 0.23, "carne", 20)
cubo((0.9, 0.9, 0.04), (0, 0, z + 0.41), "amarelo", (0, 0, 0.5))
cone(0.58, 0.58, 0.07, z + 0.43, "vermelho", 20)
bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.58, location=(0, 0, z + 0.5))
topo = bpy.context.active_object
for v in topo.data.vertices:
    v.co.z = max(v.co.z, 0) * 0.75
bpy.ops.object.shade_smooth()
pintar(topo, "pao")
for i in range(16):
    a, f = i * 2.4, 0.15 + 0.6 * i / 16
    bola(0.03, (0.585 * math.sin(f) * math.cos(a), 0.585 * math.sin(f) * math.sin(a),
                z + 0.5 + 0.44 * math.cos(f)), "branco", sub=1)
exportar("totem")

# lago
novo()
M = 28
raio = [1 + 0.09 * math.sin(6 * math.pi * i / M + 1) for i in range(M)]
borda = [(3.4 * r * math.cos(2 * math.pi * i / M), 2.2 * r * math.sin(2 * math.pi * i / M), 0.03)
         for i, r in enumerate(raio)]
malha(borda, [tuple(range(M))], "agua")
for x, y, _ in borda:
    bola(random.uniform(0.2, 0.36), (x * 1.02, y * 1.02, 0.02), "pedra", (1.2, 1, 0.6), 0.12, 1)
for x, y in ((1.3, 0.5), (0.8, 0.9), (-1.6, -0.5)):
    cone(0.26, 0.26, 0.02, 0.04, "folha2", 9, (x, y))
bola(0.09, (1.3, 0.5, 0.1), "rosa", sub=1)
exportar("lago")
