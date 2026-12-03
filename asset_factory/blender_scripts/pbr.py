"""Packed, tileable PBR inputs for Blender exports."""
import bpy
import numpy as np


def material(name, color, roughness, weave=0):
    surface = bpy.data.materials.new(name)
    surface.diffuse_color = (*color, 1)
    surface.use_nodes = True
    nodes = surface.node_tree.nodes
    linking = surface.node_tree.links
    principled = nodes.get("Principled BSDF")
    principled.inputs["Base Color"].default_value = (*color, 1)
    principled.inputs["Roughness"].default_value = roughness
    if weave:
        size = 128
        u, v = np.meshgrid(np.arange(size) / size, np.arange(size) / size)
        fibers = .55 * np.sin(2 * np.pi * (u * 19 + .19*np.sin(v*6*np.pi))) * np.sin(v*2*np.pi*24)
        wear = .22 * np.sin(2*np.pi*(u*3+v*5)) + .18 * np.cos(2*np.pi*(u*5-v*2))
        height = weave * (fibers + wear)
        pixels = np.ones((size, size, 4), dtype=np.float32)
        for channel, component in enumerate(color):
            pixels[:, :, channel] = np.clip(np.power(component, 1/2.2) * (1+.26*height), 0, 1)
        albedo = bpy.data.images.new(name+" albedo", width=size, height=size, alpha=False)
        albedo.pixels.foreach_set(pixels.flatten())
        albedo.pack()
        base = nodes.new("ShaderNodeTexImage")
        base.image = albedo
        linking.new(base.outputs["Color"], principled.inputs["Base Color"])
        gradient = np.stack((np.roll(height, 1, 1)-np.roll(height,-1,1),
                             np.roll(height, 1, 0)-np.roll(height,-1,0),
                             np.ones_like(height)), axis=-1)
        gradient /= np.linalg.norm(gradient, axis=-1, keepdims=True)
        pixels[:, :, :3] = gradient*.5+.5
        normal_image = bpy.data.images.new(name+" normal", width=size, height=size, alpha=False)
        normal_image.colorspace_settings.name = "Non-Color"
        normal_image.pixels.foreach_set(pixels.flatten())
        normal_image.pack()
        pixels[:, :, :3] = np.clip(roughness + height[:, :, None] * .15, .05, .98)
        rough_image = bpy.data.images.new(name+" roughness", width=size, height=size, alpha=False)
        rough_image.colorspace_settings.name = "Non-Color"
        rough_image.pixels.foreach_set(pixels.flatten())
        rough_image.pack()
        rough = nodes.new("ShaderNodeTexImage")
        rough.image = rough_image
        linking.new(rough.outputs["Color"], principled.inputs["Roughness"])
        normal = nodes.new("ShaderNodeTexImage")
        normal.image = normal_image
        tangent = nodes.new("ShaderNodeNormalMap")
        tangent.inputs["Strength"].default_value = .21
        linking.new(normal.outputs["Color"], tangent.inputs["Color"])
        linking.new(tangent.outputs["Normal"], principled.inputs["Normal"])
    return surface
