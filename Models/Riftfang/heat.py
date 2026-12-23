# Render-only emissive channels for the mineral fractures in the base palette.
def lava(mat):
 t=mat.node_tree;sh=t.nodes.get('Principled BSDF')
 tex=next(n for n in t.nodes if n.type=='TEX_IMAGE')
 sep=t.nodes.new('ShaderNodeSeparateColor');t.links.new(tex.outputs[0],sep.inputs[0])
 red=t.nodes.new('ShaderNodeMath');red.operation='SUBTRACT';t.links.new(sep.outputs[0],red.inputs[0]);t.links.new(sep.outputs[2],red.inputs[1])
 boost=t.nodes.new('ShaderNodeMath');boost.operation='MULTIPLY';boost.inputs[1].default_value=1.85;boost.use_clamp=True;t.links.new(red.outputs[0],boost.inputs[0])
 t.links.new(tex.outputs[0],sh.inputs['Emission Color']);t.links.new(boost.outputs[0],sh.inputs['Emission Strength'])
 sh.inputs['Roughness'].default_value=.55
