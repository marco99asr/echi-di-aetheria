// ENHANCED met1n2-INSPIRED PBR SHADER
// High-quality physically-based rendering con effetti met1n2

shader_type spatial;
render_mode blend_mix,cull_back,diffuse_burley,specular_schlick_ggx;

// TEXTURE INPUTS
uniform sampler2D albedo_texture : hint_default_white;
uniform sampler2D normal_map : hint_normal;
uniform sampler2D roughness_texture : hint_default_white;
uniform sampler2D metallic_texture : hint_default_white;
uniform sampler2D ao_texture : hint_default_white;

// MATERIAL PROPERTIES
uniform vec3 albedo : hint_color = vec3(0.8, 0.7, 0.6);
uniform float metallic : hint_range(0.0, 1.0) = 0.3;
uniform float roughness : hint_range(0.0, 1.0) = 0.7;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.0;
uniform float ao_strength : hint_range(0.0, 1.0) = 1.0;

// met1n2 EFFECTS
uniform float rim_light_strength : hint_range(0.0, 2.0) = 0.5;
uniform vec3 rim_color : hint_color = vec3(0.9, 0.7, 0.3);
uniform float subsurface_strength : hint_range(0.0, 1.0) = 0.1;

// DETAIL & POLISH
uniform bool use_parallax = false;
uniform float parallax_height : hint_range(0.0, 0.1) = 0.03;
uniform bool use_detail_normal = false;
uniform sampler2D detail_normal : hint_normal;
uniform float detail_strength : hint_range(0.0, 2.0) = 0.5;

// EMISSIVE (per glowing objects, rare loot, etc.)
uniform bool use_emissive = false;
uniform sampler2D emissive_texture : hint_default_black;
uniform vec3 emissive_color : hint_color = vec3(1.0, 0.8, 0.0);
uniform float emissive_strength : hint_range(0.0, 2.0) = 1.0;

// TINT & COLOR GRADING
uniform vec3 color_tint : hint_color = vec3(1.0, 1.0, 1.0);
uniform float saturation : hint_range(0.0, 2.0) = 1.0;
uniform float contrast : hint_range(0.5, 2.0) = 1.0;

void vertex() {
    // Normal vertex processing
}

void fragment() {
    // UV Sampling
    vec2 uv = UV;
    
    // PARALLAX MAPPING (optional)
    if (use_parallax) {
        vec3 V = normalize(VIEW);
        float height = texture(roughness_texture, uv).r;
        vec2 parallax_offset = (height - 0.5) * parallax_height * (V.xy / (V.z + 0.1));
        uv += parallax_offset;
    }
    
    // ========== BASE MATERIAL PROPERTIES ==========
    
    // Albedo with color tint
    vec3 base_color = texture(albedo_texture, uv).rgb * albedo * color_tint;
    
    // Metallic
    float metallic_value = metallic * texture(metallic_texture, uv).r;
    
    // Roughness
    float roughness_value = roughness * texture(roughness_texture, uv).r;
    roughness_value = max(0.05, roughness_value); // Prevent zero roughness
    
    // Ambient Occlusion
    float ao = mix(1.0, texture(ao_texture, uv).r, ao_strength);
    
    // ========== NORMAL MAPPING ==========
    
    vec3 normal_map_data = texture(normal_map, uv).rgb;
    
    // Unpack normal map (OpenGL format)
    vec3 normal = normalize(normal_map_data * 2.0 - 1.0);
    normal.xy *= normal_strength;
    normal = normalize(normal);
    
    // Apply detail normal if enabled
    if (use_detail_normal) {
        vec3 detail_norm = texture(detail_normal, uv * 2.0).rgb;
        detail_norm = normalize(detail_norm * 2.0 - 1.0);
        detail_norm.xy *= detail_strength;
        normal = normalize(mix(normal, detail_norm, 0.5));
    }
    
    NORMAL = normal;
    
    // ========== ALBEDO & METALLIC ==========
    
    // Apply saturation and contrast to albedo
    vec3 lum = vec3(0.299, 0.587, 0.114);
    float gray = dot(base_color, lum);
    base_color = mix(vec3(gray), base_color, saturation);
    base_color = mix(vec3(0.5), base_color, contrast);
    base_color = clamp(base_color, 0.0, 1.0);
    
    ALBEDO = base_color * ao;
    METALLIC = metallic_value;
    ROUGHNESS = roughness_value;
    
    // ========== EMISSIVE LAYER ==========
    
    if (use_emissive) {
        vec3 emissive = texture(emissive_texture, uv).rgb * emissive_color * emissive_strength;
        EMISSION = emissive;
        EMISSION_ENERGY_MULTIPLIER = 2.0;
    }
    
    // ========== RIM LIGHT (met1n2 signature effect) ==========
    
    float rim = pow(1.0 - dot(NORMAL, VIEW), 3.0);
    vec3 rim_effect = rim_light_strength * rim * rim_color * ao;
    EMISSION += rim_effect;
    
    // ========== SUBSURFACE SCATTERING (subtle, for translucent objects) ==========
    
    if (subsurface_strength > 0.0) {
        // Simple fake SSS via back-lighting
        float backlight = max(0.0, -dot(NORMAL, LIGHT));
        EMISSION += subsurface_strength * backlight * base_color * 0.3;
    }
    
    // ========== SPECULAR ADJUSTMENTS ==========
    
    // Fine-tuned specular response for met1n2 aesthetic
    SPECULAR_SCALAR = mix(0.5, 1.0, metallic_value);
}

// ========== LIGHT SHADER (Optional Advanced Lighting) ==========

void light() {
    // Enhanced light interaction
    // Can add custom shadow filtering, light scattering, etc. here
}
