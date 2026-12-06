class_name GraphicsQuality
extends RefCounted
## Local presets; renderer selection requires a launcher/restart.

static var current: String = "medium"
const PRESETS: Dictionary = {
	"low": {"shadow_distance": 65.0, "msaa": Viewport.MSAA_DISABLED, "scale": 0.8},
	"medium": {"shadow_distance": 105.0, "msaa": Viewport.MSAA_2X, "scale": 1.0},
	"high": {"shadow_distance": 140.0, "msaa": Viewport.MSAA_4X, "scale": 1.0},
}

static func set_preset(value: String) -> void:
	current = value if PRESETS.has(value) else "medium"

static func apply(viewport: Viewport, environment: Environment, sun: DirectionalLight3D) -> void:
	var options: Dictionary = PRESETS[current]
	var renderer: String = RenderingServer.get_current_rendering_method()
	viewport.msaa_3d = options.msaa
	# Native medium/high benchmarking; low reduces 3D shading cost on Vulkan.
	viewport.scaling_3d_scale = options.scale if renderer != "gl_compatibility" else 1.0
	sun.directional_shadow_max_distance = options.shadow_distance
	# Expensive GI/SSAO/SSR remain off until a separate measured lighting pass.
	environment.ssao_enabled = false
	environment.ssr_enabled = false
	environment.sdfgi_enabled = false
	environment.glow_enabled = false
