# Junta todas as peças da cena numa malha só (uma superfície por material).
# Cada peça solta custa um desenho por quadro no Godot, então isto é chamado logo antes
# de exportar o .glb. O .blend é salvo antes, com as peças ainda separadas pra editar.
import bpy


def _assinatura(m):
    b = m.node_tree.nodes.get("Principled BSDF") if m.use_nodes else None
    if b is None or any(e.is_linked for e in b.inputs):
        return m.name
    val = [e.default_value for e in b.inputs if hasattr(e, "default_value")]
    return str([tuple(round(x, 4) for x in v) if hasattr(v, "__len__") else round(v, 4)
                for v in val if not isinstance(v, str)]) + str(m.use_backface_culling)


def juntar(nome):
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    novas = []
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        me.transform(o.matrix_world)
        novas.append(bpy.data.objects.new(nome, me))
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    iguais = {}   # materiais idênticos viram um só
    for o in novas:
        bpy.context.scene.collection.objects.link(o)
        for i, m in enumerate(o.data.materials):
            if m:
                o.data.materials[i] = iguais.setdefault(_assinatura(m), m)
    bpy.ops.object.select_all(action="DESELECT")
    for o in novas:
        o.select_set(True)
    bpy.context.view_layer.objects.active = novas[0]
    if len(novas) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    print("JUNTO %s pecas=%d superficies=%d" % (nome, len(novas), len(o.data.materials)))
