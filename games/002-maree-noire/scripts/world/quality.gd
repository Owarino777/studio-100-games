class_name Quality
extends RefCounted
## Graphics presets. The expensive features (volumetric fog, screen-space
## reflections and AO, shadowed lamps, MSAA, full-resolution 3D) scale down
## together so "Basse" runs on modest PCs.

## Each preset: volumetric fog, SSAO, SSR, shadowed lamps, MSAA, 3D scale, fog volume.
const PRESETS := [
	{"vfog": false, "ssao": false, "ssr": false, "lamp_shadows": 0, "msaa": Viewport.MSAA_DISABLED, "scale": 0.67, "fog_size": 64},
	{"vfog": true, "ssao": false, "ssr": false, "lamp_shadows": 2, "msaa": Viewport.MSAA_DISABLED, "scale": 0.85, "fog_size": 64},
	{"vfog": true, "ssao": true, "ssr": true, "lamp_shadows": 4, "msaa": Viewport.MSAA_2X, "scale": 1.0, "fog_size": 96},
	{"vfog": true, "ssao": true, "ssr": true, "lamp_shadows": 6, "msaa": Viewport.MSAA_4X, "scale": 1.0, "fog_size": 128},
]


static func apply(level: int, viewport: Viewport, env: Environment, lamps: Array[OmniLight3D]) -> void:
	var p: Dictionary = PRESETS[clampi(level, 0, PRESETS.size() - 1)]
	env.volumetric_fog_enabled = p["vfog"]
	# Without volumetric fog, cheap depth fog keeps the night mood.
	env.fog_enabled = not p["vfog"]
	env.fog_light_color = Color(0.32, 0.37, 0.44)
	env.fog_density = StationArena.DEPTH_FOG_CLEAR
	env.ssao_enabled = p["ssao"]
	env.ssr_enabled = p["ssr"]
	for i in lamps.size():
		lamps[i].shadow_enabled = i < int(p["lamp_shadows"])
	viewport.msaa_3d = p["msaa"]
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if float(p["scale"]) < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = p["scale"]
	RenderingServer.environment_set_volumetric_fog_volume_size(int(p["fog_size"]), int(p["fog_size"]) / 2)
