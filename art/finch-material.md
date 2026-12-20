# Returnee material layout

Godot binds each GLB surface by material name in [returnee.gd](../scripts/characters/returnee.gd). The two models use the same rendering paths and a shared cache. Blender preview materials help with placement. Inspect the final shading in Godot.

| Material | Geometry and texture data |
| --- | --- |
| Original | Hands use the original UV islands, `finch_Portrait.png` and `finch_PortraitNormal.jpg` from the [credited source](../CREDITS.md). Each hand carries its own vertex tint. |
| FinchSkin | The rebuilt surface uses `finch_skin.gdshader`. UV.x codes the upper and lower lid edges, UV.y stores facial depth, and UV2 locates the tissue in rest coordinates. Vertex RGB carries short-range occlusion. Vertex alpha fades the complexion into the nape. |
| Complexion | Rowan’s sculpt has a separate painted complexion. The second chart fades colour into the throat. Each survivor has a `_skin` albedo, `_relief` tangent normal and `_surface` texture with red occlusion and green roughness. Regenerate these in `art/characters/paint.py`. |
| Iris | Local UV2 coordinates put the pupil at the centre of the moving eye. Finch uses a green-grey vertex tint with radial detail. Alpha distinguishes the moving eyeballs from the fixed wet corners. `loom.png` supplies fine variation. |
| Detail | Vertex colour carries brow hairs, lashes, beard growth and small anatomical details. |
| Fibre | Each `_fibres.png` stores direction in RG, strand depth in B and coverage in A. Use linear sampling with mipmaps and no alpha border repair. UV2.x advances along the card, UV2.y identifies the layer. In Blender, 0.15, 0.50 and 0.85 mark the base, body and outer wisps. The short tapered ends use 0.97. The glTF export flips the V coordinate. Only the base casts shadows. |
| Pigment | `Dye` supplies the fabric colour and contact shading. UV and UV2.y carry three bind-space coordinates. UV2.x selects canvas, leather, denim, knit, sole rubber and metal at 0.10, 0.26, 0.42, 0.58, 0.74 and 0.90. Keep each panel on one material code. |

The hair core and body use depth-tested cutouts. The Wisp surface override uses alpha blending with depth writes disabled. Both share [fibre.gdshaderinc](../shaders/fibre.gdshaderinc). `Dye.a` is baked sky visibility, independent of atlas opacity. The four UV2.y codes in Blender are 0.15, 0.50, 0.85 and 0.97. Subtract the imported value from one to recover these. The last code uses one analytically tapered filament per ribbon. Preserve the combed normals and tangent frame on both sides. Without those normals a curl reflects the sky separately on every facet.

For individual filaments, [the vertex shader](../shaders/returnee_wisp.gdshader) expands each side by up to 0.71 pixels or 0.82 mm, whichever is smaller. Scale the opacity by the ratio of original width to expanded width. Take the absolute vertical projection scale because the sign depends on the render target. Check fine dark roots against the sky after changing this. A signed scale produced white streaks on Metal.

After face subdivision, [studio.py](characters/studio.py) samples 48 hemisphere directions up to 16 mm into the local geometry. The resulting colour in `Dye.rgb` gives the nostrils, folds and lip contact a little shade. Keep hair, clothing and moving eyes out of this bake. Preserve `Dye.a` for Finch’s neck transition.

The image-generated `dermis.png` contains local material samples. [skin_detail.gdshaderinc](../shaders/skin_detail.gdshaderinc) subtracts the local mip average and keeps pore, pigment and stubble variation. Keep linear sampling and mipmaps enabled. Broad skin tones come from the registered complexion and original atlas.

The built-in image tool supplied `wear.png` with four fabric and leather swatches. `returnee.gdshader` samples them at a consistent physical size across the coat, sleeves, jeans, boots and bag. `loom.png` and `waxed_canvas.png` add weave and surface variation. These three textures are source assets. The design sheets stay in the art folder.

## Finch’s face, hands and hair

The editable dressed source is [Finch.blend](Finch.blend). The new [binding step](characters/atlas/playable.py) uses the independent bust after the outfit and hair are built. The workflow and export checks live in [atlas](characters/atlas/README.md).

The face chart is measured in millimetres relative to 1.60 m. In Godot recover X and height as `(UV2 - vec2(.5,.4375)) * vec2(200.,-320.)` and forward depth as `(UV.y-.34)*235.`. The rest eyelid edge is above .5 in UV.x on the upper lid and below .5 on the lower lid. Leave this chart on the skinned vertices during animation. The pigment shader uses a second skin sample around the orbit so a brow or closed eye from the source swatch cannot appear twice.

The eye pivots are at the centres of the 12.1 mm spheres. One UV2 unit on the eyes spans 13.05 mm. FinchDetail carries the jaw-weighted lower teeth, fixed upper crowns, inner mouth, studs, lashes and brows. Expression retains the nails. Check the contact arc in the full blink and exposed teeth in the speaking pose. The ponytail binding and ferrule use the scarf and hardware material codes and follow Head. The two Back chains bend separately below the knot.

# Finch’s coat

The built-in imagegen tool generated `assets/characters/waxed_canvas.png` for the fabric shader with this prompt.

> Generate a square, perfectly top-down, scan-quality SEAMLESS tileable diffuse albedo texture, one edge-to-edge square of vintage faded olive-khaki weathered waxed cotton expedition jacket canvas, photographed from straight above. Realistic video game character textile asset for a storm-battered island. The square represents 48 cm by 48 cm of fabric. Midvalue moss and brownish faded olive, very tactile and detailed, extremely fine densely woven cotton duck threads visible, worn wax areas and faint irregular patina, light salt stains, subtly wrinkled and softly scuffed weather-faded fibres, fine scratches and nuanced small variations, scattered hairline wear like a real vintage outdoor coat. Subtle diagonal stress lines. Absolutely flat diffuse lighting, edge to edge uniform luminosity, no directional shadows, no vignette. NO pockets, NO folds casting shadows, NO seams, NO logos, NO people, NO words, NO borders or collage, this is a single square photo texture to UV wrap onto a 3D mesh.

The eye shader uses a per-instance `eye_pose` value on Finch’s Eyes mesh. X and Y are horizontal and vertical gaze in radians. Z is eyelid closure. Keep it on the instance since each actor blinks separately. The 12.1 mm distance to the apex and 13.05 mm UV2 span come from this exported globe. Remeasure them when replacing it. The quay test checks four points in a blink. Compare the [face study](characters/review.md#finch-face-review) after changing the landmarks or pigment sampling.

### Finch portrait detail

[finch_detail.py](characters/finch_detail.py) measures local luminance variation on the supplied portrait. The [linear detail texture](../assets/characters/finch_detail.png) stores signed pore relief, pigment contrast and lip fluting in R, G and B with neutral value 128. Keep mipmaps enabled. The shader samples this map in neutral UV2 millimetres. The eyes, teeth, opening between the lips and hair have their own geometry. Both survivors use the same material for hands, so preserve the hand exclusion when changing the detail lookup.

Rebake only when the source sheet or registration changes. From the repository root with NumPy and Pillow installed, run `python3 art/characters/finch_detail.py previews/characters/bellwether/reference/finch-target.png`. The input is the original 2172 × 724 sheet, kept locally. The game loads only the packed map. Use the three-view test in [the character workflow](characters/README.md#finch-registration) to check any change.
