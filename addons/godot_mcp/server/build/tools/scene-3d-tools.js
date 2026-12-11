import { z } from "zod";
import { formatErrorForMcp } from "../utils/errors.js";
export function registerScene3DTools(server, godot) {
    // ─── 1. add_mesh_instance ──────────────────────────────────────────────
    server.tool("add_mesh_instance", "Add a MeshInstance3D node with a primitive mesh (Box, Sphere, Cylinder, Capsule, Plane, Prism, Torus, Quad) or load a 3D model file (.glb/.gltf/.obj). Set position, rotation, scale, and mesh-specific properties.", {
        mesh_type: z
            .string()
            .optional()
            .describe("Primitive mesh type: BoxMesh, SphereMesh, CylinderMesh, CapsuleMesh, PlaneMesh, PrismMesh, TorusMesh, QuadMesh"),
        mesh_file: z
            .string()
            .optional()
            .describe("Path to a 3D model file (res://path/to/model.glb, .gltf, .obj). Use instead of mesh_type for imported models"),
        parent_path: z
            .string()
            .optional()
            .describe("Parent node path (default: root '.')"),
        name: z.string().optional().describe("Node name (default: MeshInstance3D)"),
        position: z
            .any()
            .optional()
            .describe("Position as Vector3 string 'Vector3(x,y,z)', object {x,y,z}, or array [x,y,z]"),
        rotation: z
            .any()
            .optional()
            .describe("Rotation in degrees as Vector3 string, object {x,y,z}, or array [x,y,z]"),
        scale: z
            .any()
            .optional()
            .describe("Scale as Vector3 string, object {x,y,z}, or array [x,y,z]"),
        mesh_properties: z
            .record(z.string(), z.any())
            .optional()
            .describe("Properties to set on the mesh resource (e.g. {\"size\": \"Vector3(2,1,2)\"} for BoxMesh)"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("add_mesh_instance", params);
            return {
                content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
            };
        }
        catch (e) {
            return {
                content: [{ type: "text", text: formatErrorForMcp(e) }],
                isError: true,
            };
        }
    });
    // ─── 2. setup_lighting ─────────────────────────────────────────────────
    server.tool("setup_lighting", "Add a light node (DirectionalLight3D, OmniLight3D, SpotLight3D, or AreaLight3D on Godot 4.7+) to the scene. Supports preset configurations: 'sun' (directional with shadows), 'indoor' (warm omni), 'dramatic' (focused spot with shadows).", {
        light_type: z
            .string()
            .optional()
            .describe("Light type: DirectionalLight3D, OmniLight3D, SpotLight3D, AreaLight3D (Godot 4.7+; returns an error naming the running version on older Godot). Not needed if preset is specified"),
        preset: z
            .string()
            .optional()
            .describe("Preset configuration: 'sun' (directional, shadows, -45deg), 'indoor' (warm omni, range 8), 'dramatic' (spot, high energy, shadows)"),
        parent_path: z
            .string()
            .optional()
            .describe("Parent node path (default: root '.')"),
        name: z.string().optional().describe("Node name"),
        color: z
            .any()
            .optional()
            .describe("Light color as Color string or hex (default: white)"),
        energy: z
            .number()
            .optional()
            .describe("Light energy/intensity (default: 1.0)"),
        shadows: z
            .boolean()
            .optional()
            .describe("Enable shadow casting (default: false, true for sun/dramatic presets)"),
        range: z
            .number()
            .optional()
            .describe("Range for OmniLight3D/SpotLight3D (default: 5.0); alias for area_range on AreaLight3D"),
        attenuation: z
            .number()
            .optional()
            .describe("Attenuation for OmniLight3D/SpotLight3D (default: 1.0); alias for area_attenuation on AreaLight3D"),
        spot_angle: z
            .number()
            .optional()
            .describe("Spot angle in degrees for SpotLight3D (default: 45.0)"),
        spot_angle_attenuation: z
            .number()
            .optional()
            .describe("Spot angle attenuation for SpotLight3D (default: 1.0)"),
        area_size: z
            .union([
            z.object({ x: z.number(), y: z.number() }),
            z.array(z.number()).length(2),
            z.string(),
        ])
            .optional()
            .describe("AreaLight3D only (Godot 4.7+): rectangle size in meters as {x,y}, [x,y] or 'Vector2(x, y)'"),
        area_range: z
            .number()
            .optional()
            .describe("AreaLight3D only (Godot 4.7+): light range in meters"),
        area_attenuation: z
            .number()
            .optional()
            .describe("AreaLight3D only (Godot 4.7+): distance attenuation curve"),
        area_normalize_energy: z
            .boolean()
            .optional()
            .describe("AreaLight3D only (Godot 4.7+): keep total emitted energy constant regardless of area_size"),
        area_texture: z
            .string()
            .optional()
            .describe("AreaLight3D only (Godot 4.7+): res:// path to a Texture2D that colors the emitting area"),
        contact_shadows: z
            .boolean()
            .optional()
            .describe("Godot 4.8+: allow screen-space contact shadows for this light (shadow_contact_shadows_allow; Godot's default is true) — small shadows that shadow maps miss, where objects touch. Drawn only for a DirectionalLight3D with shadows=true, in the Forward+ renderer, and only once the project setting rendering/lights_and_shadows/contact_shadow/enabled is true (off by default; use set_project_setting). The result reports that setting and anything still missing."),
        contact_shadows_blur: z
            .number()
            .optional()
            .describe("Godot 4.8+: contact shadow edge blur (shadow_contact_shadows_blur, >= 0; 0 = sharp, default 1). Giving it implies contact_shadows=true unless contact_shadows=false."),
        position: z
            .any()
            .optional()
            .describe("Position as Vector3 string, object {x,y,z}, or array [x,y,z]"),
        rotation: z
            .any()
            .optional()
            .describe("Rotation in degrees as Vector3 string, object {x,y,z}, or array [x,y,z]"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("setup_lighting", params);
            return {
                content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
            };
        }
        catch (e) {
            return {
                content: [{ type: "text", text: formatErrorForMcp(e) }],
                isError: true,
            };
        }
    });
    // ─── 3. set_material_3d ────────────────────────────────────────────────
    server.tool("set_material_3d", "Create and apply a StandardMaterial3D to a MeshInstance3D. Configure PBR properties: albedo color/texture, metallic, roughness, ambient occlusion, emission, transparency, normal maps. orm_texture assigns a packed occlusion/roughness/metallic map (glTF/Substance convention R=AO, G=roughness, B=metallic) to all three slots with the right channels. Can save the material as a .tres (save_path) and apply it as material_override for every surface (target='override'). Textures that cannot be loaded are listed in missing_textures.", {
        node_path: z
            .string()
            .describe("Path to the MeshInstance3D node"),
        surface_index: z
            .number()
            .optional()
            .describe("Surface index to apply material to (default: 0)"),
        albedo_color: z
            .any()
            .optional()
            .describe("Albedo color as Color string 'Color(r,g,b,a)', hex '#ff0000', or object {r,g,b,a}"),
        albedo_texture: z
            .string()
            .optional()
            .describe("Path to albedo texture (res://path/to/texture.png)"),
        metallic: z
            .number()
            .optional()
            .describe("Metallic value 0.0-1.0; Godot multiplies it by the metallic map (default: 1.0 when metallic_texture or orm_texture is given, else 0.0)"),
        roughness: z
            .number()
            .optional()
            .describe("Roughness value 0.0-1.0 (default: 1.0)"),
        metallic_texture: z
            .string()
            .optional()
            .describe("Path to metallic texture"),
        roughness_texture: z
            .string()
            .optional()
            .describe("Path to roughness texture"),
        normal_texture: z
            .string()
            .optional()
            .describe("Path to normal map texture (auto-enables normal mapping). Godot expects OpenGL-style (Y+) normal maps."),
        normal_scale: z
            .number()
            .optional()
            .describe("Normal map strength (default: 1.0)"),
        orm_texture: z
            .string()
            .optional()
            .describe("Packed ORM texture: R = ambient occlusion, G = roughness, B = metallic. Sets ao_texture/roughness_texture/metallic_texture to it with channels RED/GREEN/BLUE and enables AO. Separate *_texture / *_channel params override individual slots."),
        ao_texture: z
            .string()
            .optional()
            .describe("Path to an ambient occlusion texture (enables AO)"),
        ao_texture_channel: z
            .enum(["RED", "GREEN", "BLUE", "ALPHA", "GRAYSCALE"])
            .optional()
            .describe("Channel of ao_texture to read (default: RED)"),
        ao_light_affect: z
            .number()
            .optional()
            .describe("How much AO also darkens direct light, 0.0-1.0 (default: 0.0)"),
        metallic_texture_channel: z
            .enum(["RED", "GREEN", "BLUE", "ALPHA", "GRAYSCALE"])
            .optional()
            .describe("Channel of metallic_texture to read (default: RED; BLUE with orm_texture)"),
        roughness_texture_channel: z
            .enum(["RED", "GREEN", "BLUE", "ALPHA", "GRAYSCALE"])
            .optional()
            .describe("Channel of roughness_texture to read (default: RED; GREEN with orm_texture)"),
        emission: z
            .any()
            .optional()
            .describe("Emission color (auto-enables emission). Color string or hex"),
        emission_color: z
            .any()
            .optional()
            .describe("Alias for emission"),
        emission_energy: z
            .number()
            .optional()
            .describe("Emission energy multiplier (default: 1.0)"),
        emission_texture: z
            .string()
            .optional()
            .describe("Path to emission texture"),
        transparency: z
            .string()
            .optional()
            .describe("Transparency mode: DISABLED, ALPHA, ALPHA_SCISSOR, ALPHA_HASH, ALPHA_DEPTH_PRE_PASS"),
        cull_mode: z
            .string()
            .optional()
            .describe("Cull mode: BACK, FRONT, DISABLED"),
        target: z
            .enum(["surface", "override"])
            .optional()
            .describe("'surface' (default) sets the surface override material at surface_index; 'override' sets material_override, covering every surface"),
        save_path: z
            .string()
            .optional()
            .describe("Also save the material to this res:// path (.tres/.res/.material) and reference it from the node instead of embedding it in the scene"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("set_material_3d", params);
            return {
                content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
            };
        }
        catch (e) {
            return {
                content: [{ type: "text", text: formatErrorForMcp(e) }],
                isError: true,
            };
        }
    });
    // ─── 4. setup_environment ──────────────────────────────────────────────
    server.tool("setup_environment", "Add or configure a WorldEnvironment node with sky, ambient light, tonemap, fog, glow, SSAO, SSR, and SDFGI settings.", {
        parent_path: z
            .string()
            .optional()
            .describe("Parent node path (default: root '.')"),
        node_path: z
            .string()
            .optional()
            .describe("Path to an existing WorldEnvironment to modify instead of creating a new one"),
        name: z
            .string()
            .optional()
            .describe("Node name (default: WorldEnvironment)"),
        background_mode: z
            .string()
            .optional()
            .describe("Background mode: 'sky', 'color', 'canvas', 'clear_color' (default: sky)"),
        background_color: z
            .any()
            .optional()
            .describe("Background color when mode is 'color'"),
        sky: z
            .object({
            sky_top_color: z.any().optional().describe("Sky top color"),
            sky_horizon_color: z.any().optional().describe("Sky horizon color"),
            ground_bottom_color: z.any().optional().describe("Ground bottom color"),
            ground_horizon_color: z
                .any()
                .optional()
                .describe("Ground horizon color"),
            sun_angle_max: z
                .number()
                .optional()
                .describe("Maximum sun angle in degrees"),
            sky_curve: z
                .number()
                .optional()
                .describe("Sky color curve (0.0-1.0)"),
        })
            .optional()
            .describe("ProceduralSkyMaterial settings"),
        ambient_light_color: z.any().optional().describe("Ambient light color"),
        ambient_light_energy: z
            .number()
            .optional()
            .describe("Ambient light energy"),
        ambient_light_source: z
            .string()
            .optional()
            .describe("Ambient light source: BACKGROUND, DISABLED, COLOR, SKY"),
        tonemap_mode: z
            .string()
            .optional()
            .describe("Tonemap mode: LINEAR, REINHARDT, FILMIC, ACES"),
        tonemap_exposure: z.number().optional().describe("Tonemap exposure"),
        tonemap_white: z.number().optional().describe("Tonemap white point"),
        fog_enabled: z.boolean().optional().describe("Enable volumetric fog"),
        fog_light_color: z.any().optional().describe("Fog light color"),
        fog_density: z.number().optional().describe("Fog density"),
        fog_light_energy: z.number().optional().describe("Fog light energy"),
        glow_enabled: z.boolean().optional().describe("Enable glow/bloom"),
        glow_intensity: z.number().optional().describe("Glow intensity"),
        glow_strength: z.number().optional().describe("Glow strength"),
        glow_bloom: z.number().optional().describe("Glow bloom amount"),
        ssao_enabled: z
            .boolean()
            .optional()
            .describe("Enable Screen-Space Ambient Occlusion"),
        ssao_radius: z.number().optional().describe("SSAO radius"),
        ssao_intensity: z.number().optional().describe("SSAO intensity"),
        ssr_enabled: z
            .boolean()
            .optional()
            .describe("Enable Screen-Space Reflections"),
        ssr_max_steps: z.number().optional().describe("SSR max steps"),
        ssr_fade_in: z.number().optional().describe("SSR fade in"),
        ssr_fade_out: z.number().optional().describe("SSR fade out"),
        sdfgi_enabled: z
            .boolean()
            .optional()
            .describe("Enable Signed Distance Field Global Illumination"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("setup_environment", params);
            return {
                content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
            };
        }
        catch (e) {
            return {
                content: [{ type: "text", text: formatErrorForMcp(e) }],
                isError: true,
            };
        }
    });
    // ─── 5. setup_camera_3d ────────────────────────────────────────────────
    server.tool("setup_camera_3d", "Add or configure a Camera3D node. Set projection mode, FOV, near/far planes, position, rotation, look-at target, and cull mask.", {
        parent_path: z
            .string()
            .optional()
            .describe("Parent node path (default: root '.')"),
        node_path: z
            .string()
            .optional()
            .describe("Path to an existing Camera3D to configure instead of creating a new one"),
        name: z.string().optional().describe("Node name (default: Camera3D)"),
        projection: z
            .string()
            .optional()
            .describe("Projection mode: 'perspective', 'orthogonal'/'orthographic', 'frustum'"),
        fov: z
            .number()
            .optional()
            .describe("Field of view in degrees for perspective (default: 75)"),
        size: z
            .number()
            .optional()
            .describe("View size for orthogonal projection"),
        near: z
            .number()
            .optional()
            .describe("Near clipping plane (default: 0.05)"),
        far: z
            .number()
            .optional()
            .describe("Far clipping plane (default: 4000)"),
        cull_mask: z
            .number()
            .optional()
            .describe("Cull mask as integer bitmask"),
        current: z
            .boolean()
            .optional()
            .describe("Make this the current/active camera (default: false)"),
        position: z
            .any()
            .optional()
            .describe("Position as Vector3 (default: (0, 1, 3) for new cameras)"),
        rotation: z
            .any()
            .optional()
            .describe("Rotation in degrees as Vector3"),
        look_at: z
            .any()
            .optional()
            .describe("Target position to look at as Vector3 (overrides rotation)"),
        environment_path: z
            .string()
            .optional()
            .describe("Path to an Environment resource for camera-specific environment override"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("setup_camera_3d", params);
            return {
                content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
            };
        }
        catch (e) {
            return {
                content: [{ type: "text", text: formatErrorForMcp(e) }],
                isError: true,
            };
        }
    });
    // ─── 6. add_gridmap ────────────────────────────────────────────────────
    server.tool("add_gridmap", "Add or configure a GridMap node with a MeshLibrary. Optionally set cells at specific grid positions with item IDs and orientations.", {
        parent_path: z
            .string()
            .optional()
            .describe("Parent node path (default: root '.')"),
        node_path: z
            .string()
            .optional()
            .describe("Path to an existing GridMap to configure instead of creating a new one"),
        name: z.string().optional().describe("Node name (default: GridMap)"),
        mesh_library_path: z
            .string()
            .optional()
            .describe("Path to a MeshLibrary resource (res://path/to/library.meshlib or .tres)"),
        cell_size: z
            .any()
            .optional()
            .describe("Cell size as Vector3 (default: (2, 2, 2))"),
        position: z.any().optional().describe("GridMap position as Vector3"),
        cells: z
            .array(z.object({
            x: z.number().describe("Cell X coordinate"),
            y: z.number().describe("Cell Y coordinate"),
            z: z.number().describe("Cell Z coordinate"),
            item: z
                .number()
                .optional()
                .describe("MeshLibrary item index (default: 0)"),
            orientation: z
                .number()
                .optional()
                .describe("Cell orientation index (default: 0)"),
        }))
            .optional()
            .describe("Array of cells to set with grid positions and item IDs"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("add_gridmap", params);
            return {
                content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
            };
        }
        catch (e) {
            return {
                content: [{ type: "text", text: formatErrorForMcp(e) }],
                isError: true,
            };
        }
    });
    // ─── 7. get_gridmap_info ───────────────────────────────────────────────
    server.tool("get_gridmap_info", "Inspect a GridMap: MeshLibrary path, cell size, used-cell count, bounds of used cells, per-item counts, and (Godot 4.7+) an octant summary. Optionally list cells filtered by item and/or cell-space bounds, capped by max_cells (truncation is always reported). On Godot 4.5/4.6 the octant block reports available=false.", {
        node_path: z.string().describe("Path to the GridMap node"),
        item: z
            .number()
            .int()
            .optional()
            .describe("Only list/count cells with this MeshLibrary item ID (implies list_cells=true)"),
        bounds: z
            .object({
            min: z.object({ x: z.number(), y: z.number(), z: z.number() }).optional(),
            max: z.object({ x: z.number(), y: z.number(), z: z.number() }).optional(),
            position: z.object({ x: z.number(), y: z.number(), z: z.number() }).optional(),
            size: z.object({ x: z.number(), y: z.number(), z: z.number() }).optional(),
        })
            .optional()
            .describe("Cell-coordinate box to list cells from: {min,max} (both corners inclusive) or {position,size} (size cells starting at position, like an AABB; size 1 = one cell). Implies list_cells=true"),
        list_cells: z
            .boolean()
            .optional()
            .describe("Include a 'cells' array (default: true when item or bounds is given, else false)"),
        max_cells: z
            .number()
            .int()
            .optional()
            .describe("Maximum cells returned in 'cells' (default: 500). 'cells_truncated' tells whether more matched"),
        include_octants: z
            .boolean()
            .optional()
            .describe("Include the octant summary on Godot 4.7+ (default: true)"),
        max_octants: z
            .number()
            .int()
            .optional()
            .describe("Maximum octants listed (default: 200)"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("get_gridmap_info", params);
            return {
                content: [{ type: "text", text: JSON.stringify(result, null, 2) }],
            };
        }
        catch (e) {
            return {
                content: [{ type: "text", text: formatErrorForMcp(e) }],
                isError: true,
            };
        }
    });
    // ─── 8. add_trail_3d ───────────────────────────────────────────────────
    server.tool("add_trail_3d", "Godot 4.8+. Add a Trail3D node: a ribbon drawn behind a moving object (sword swings, projectiles, tire marks, motion streaks). Parent it to the object that moves — the trail stays empty while the node is still. Undoable.", {
        parent_path: z.string().optional().describe("Parent node path, normally the moving object (default: scene root)"),
        name: z.string().optional().describe("Node name (default: Trail3D)"),
        limit_mode: z.enum(["lifetime", "max_length"]).optional().describe("What ends the trail: 'lifetime' (seconds, default) or 'max_length' (world units)"),
        lifetime: z.number().optional().describe("Seconds a trail section lives, used with limit_mode 'lifetime' (> 0)"),
        max_length: z.number().optional().describe("Maximum trail length in world units, used with limit_mode 'max_length' (> 0)"),
        width: z.number().optional().describe("Trail width in world units (> 0)"),
        color: z.any().optional().describe("Trail color as a hex string or {r,g,b,a}"),
        color_gradient: z
            .array(z.object({ offset: z.number(), color: z.any() }))
            .optional()
            .describe("Color along the trail as at least two {offset 0-1, color} stops, e.g. opaque at 0 fading to transparent at 1"),
        alignment: z.enum(["local", "billboard"]).optional().describe("'local' follows the node's orientation, 'billboard' always faces the camera"),
        material_mode: z.enum(["mix", "add"]).optional().describe("Blend mode of the built-in material: 'mix' or 'add' (glow-like)"),
        tiling_mode: z.enum(["stretch", "tile"]).optional().describe("How a texture maps along the trail"),
        tiling_multiplier: z.number().optional().describe("Texture repeats along the trail (> 0)"),
        min_section_length: z.number().optional().describe("Minimum distance moved before a new section is added (>= 0); smaller is smoother and costlier"),
        pin_uv: z.boolean().optional().describe("Keep the texture pinned in world space instead of sliding with the trail"),
        emitting: z.boolean().optional().describe("Whether the trail is being drawn (default: true)"),
        position: z.any().optional().describe("Local position as Vector3 string, object {x,y,z}, or array [x,y,z]"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("add_trail_3d", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    // ─── focus_node ────────────────────────────────────────────────────────
    server.tool("focus_node", "Point a 3D editor viewport camera at a node so it fills the view (like pressing F on a selection, but with a chosen view angle and fill ratio). Frames the combined bounds of every visible mesh/geometry under the node; a node without geometry is framed as a 1 m box at its origin. Switches the main screen to 3D by default and waits two frames, so get_editor_screenshot right after shows the new view. The camera is placed directly (as set_editor_camera does), so the next manual orbit in that viewport may jump.", {
        node_path: z.string().describe("Path to the Node3D to frame (e.g. 'Chest' or 'Props/Barrel')"),
        view: z
            .enum(["current", "front", "back", "left", "right", "top", "bottom", "three_quarter"])
            .optional()
            .describe("Viewing direction: 'current' keeps the camera's present angle (default); 'front' looks down -Z; 'three_quarter' is a front-right view from above (yaw 35, pitch -25)"),
        yaw_degrees: z.number().optional().describe("Override the yaw (0 = looking down -Z, 90 = looking down -X)"),
        pitch_degrees: z.number().optional().describe("Override the pitch (negative looks down; clamped to -89.9..89.9)"),
        fill: z.number().optional().describe("Fraction of the frame the object's bounds may occupy along the tighter axis, 0.05-1.0 (default: 0.8)"),
        viewport_index: z.number().optional().describe("3D viewport index 0-3 when split views are used (default: 0)"),
        switch_to_3d: z.boolean().optional().describe("Switch the editor main screen to 3D first (default: true)"),
        select: z.boolean().optional().describe("Also select the node in the editor (default: false — the selection outline and gizmo would show in screenshots)"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("focus_node", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
}
//# sourceMappingURL=scene-3d-tools.js.map