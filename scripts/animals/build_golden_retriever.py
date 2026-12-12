"""Build the Golden Retriever coat GLB from the credited original Sketchfab file.

Run Blender headlessly with --python-exit-code 1 --python this_script.py
followed by -- ORIGINAL.glb OUTPUT.glb.
The game applies its own articulated skeleton and skin weights at load time.
"""
import hashlib
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector


EXPECTED_SHA256 = "710f712ec8fa738a559384355aba556f955b7a6ac490dab75e09465b88931fa0"
YAW = -2.627990754
SOURCE_ORIGIN = (-0.08017079, 0.12650925, -0.762191)


def build(source: Path, destination: Path) -> None:
    with source.open("rb") as original:
        if hashlib.file_digest(original, "sha256").hexdigest() != EXPECTED_SHA256:
            raise ValueError("Use the original source GLB from the credited Sketchfab archive.")

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    mesh, = (item for item in bpy.context.scene.objects if item.type == "MESH")
    bpy.context.view_layer.objects.active = mesh
    mesh.select_set(True)
    for material in mesh.data.materials:
        shader = next(node for node in material.node_tree.nodes if node.type == "BSDF_PRINCIPLED")
        for name, value in (("Metallic", 0.0), ("Roughness", 0.84)):
            socket = shader.inputs[name]
            for link in list(socket.links):
                material.node_tree.links.remove(link)
            socket.default_value = value
        material.use_backface_culling = True

    used_images = {
        node.image
        for material in mesh.data.materials
        for node in material.node_tree.nodes
        if node.type == "TEX_IMAGE" and node.image is not None and node.outputs["Color"].is_linked
    }
    for image in used_images:
        width, height = image.size
        edge_limit = 2048 if image.colorspace_settings.name == "sRGB" else 1024
        if max(width, height) > edge_limit:
            scale = edge_limit / max(width, height)
            image.scale(round(width * scale), round(height * scale))
            image.pack()

    modifier = mesh.modifiers.new("Reduce the source mesh for Godot", "DECIMATE")
    modifier.ratio = 0.034
    modifier.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=modifier.name)

    # Normalize the bilateral paw centers, ground plane and model forward axis.
    transform = (
        Matrix.Translation(Vector((0, -0.028, 0)))
        @ Matrix.Scale(0.53, 4)
        @ Matrix.Rotation(YAW, 4, "Z")
        @ Matrix.Translation(-Vector(SOURCE_ORIGIN))
    )
    mesh.data.transform(transform @ mesh.matrix_world)
    mesh.matrix_world = Matrix.Identity(4)
    mesh.name = "Retriever"
    destination.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(destination),
        export_format="GLB",
        export_image_format="AUTO",
        export_materials="EXPORT",
        export_animations=False,
    )


if __name__ == "__main__":
    source, destination = map(Path, sys.argv[sys.argv.index("--") + 1 :])
    build(source, destination)
