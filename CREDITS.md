# Alder Reach credits

The terrain, roads, shader effects, vegetation layout, vehicle, and synthesized audio were created for this project. The screenshots informed the art direction. No game screenshots or extracted files are used in the world.

The visitor, the two missing hikers, the landmarks and The Fourth Knock are original to Alder Reach. The score and effects in `assets/sound/haunts` use synthesized strings, music box tones, drums, filtered noise, resonant bells and wordless voices.

The Bellwether story adapts the supplied original concept *The Empty Place*. The shipwreck, the Mercy House interiors and the spirit trail use procedural meshes. The storm, porcelain, chair and borrowed-body cues were synthesized for this adaptation.

The Blender generator in `art/habitat.py` creates the editable collection in `art/Alder Reach.blend` and exports the eleven meshes in `assets/habitat/woodland.glb`. Godot applies the bark and rock maps credited below to the timber and ledges.

The distant crown textures are eight views of each of 18 tree forms generated in this project. The Godot script in `tools/crowns.gd` bakes their colour, coverage and normal directions. The fir sprays come from the original needle generator in `tools/fir.ts`. The shrubs share the cottonwood twig material.

## Bellwether Railway

No. 28 uses [Locomotive](https://sketchfab.com/3d-models/locomotive-d89f7d5a37ef43119e7b6c37b41c69cb) by [yanix](https://sketchfab.com/yanix), licensed under [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/). The model and its textures were supplied as `locomotive.glb`. The adapted model in `assets/rail/puffin.glb` retains the lower chassis, valve gear and wheels with revised pivots and a fourth pair of drivers. The new boiler, side tanks, cab, instruments, coupling rods, coal tender, freight wagons and tower valve are original Blender assemblies from `art/cab.py`. See `art/puffin.py` for the Blender conversion and `scripts/rail/engine.gd` for the animation and material changes.

The water tower, bridges and track are generated in Godot. The whistle, bell, exhaust, rail joint, wheel slide, shovelling and fire sounds come from `art/rail_sounds.py`. Shore wash comes from `art/surf.py`. The engine and track reuse surface textures credited below.

## Poly Haven

These source assets are available under [CC0](https://polyhaven.com/license). Some materials have been repacked with their alpha masks.

- [Shrub Sorrel 01](https://polyhaven.com/a/shrub_sorrel_01) and [Grass Medium 02](https://polyhaven.com/a/grass_medium_02) by Rico Cilliers
- [Nettle Plant](https://polyhaven.com/a/nettle_plant) by Rob Tuytel and Rico Cilliers
- [Kloofendal 38d Partly Cloudy Pure Sky](https://polyhaven.com/a/kloofendal_38d_partly_cloudy_puresky) by Greg Zaal, with sky edits by Jarod Guest. The sky shader reads a two-channel map derived from the 4K HDR panorama.
- [Fir Tree 01](https://polyhaven.com/a/fir_tree_01) by Rob Tuytel and Rico Cilliers supplied the earlier fir material.
- [Fern 02](https://polyhaven.com/a/fern_02) by Rob Tuytel, Rico Cilliers
- [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) by Kless Gyzen
- [Shrub 02](https://polyhaven.com/a/shrub_02) by Rico Cilliers
- [Flower Ursinia](https://polyhaven.com/a/flower_ursinia) by Jenelle van Heerden, Rico Cilliers
- [Tree Stump 01](https://polyhaven.com/a/tree_stump_01) by Rob Tuytel
- [Rock Face 01](https://polyhaven.com/a/rock_face_01) by Dario Barresi
- [Pine Roots](https://polyhaven.com/a/pine_roots) by Rob Tuytel
- [Dead Tree Trunk](https://polyhaven.com/a/dead_tree_trunk) by Rob Tuytel
- [Rock Face 02](https://polyhaven.com/a/rock_face_02) by Dario Barresi, Rico Cilliers
- [Namaqualand Cliff 01](https://polyhaven.com/a/namaqualand_cliff_01) by Jenelle van Heerden, Rico Cilliers
- [Shrub 03](https://polyhaven.com/a/shrub_03) by Rico Cilliers
- [Grass Path 3](https://polyhaven.com/a/grass_path_3) by Rob Tuytel
- [Bark Platanus](https://polyhaven.com/a/bark_platanus) by Dimitrios Savva
- [Forest Leaves 03](https://polyhaven.com/a/forest_leaves_03) by Rob Tuytel, Dimitrios Savva
- [Grass Ground](https://polyhaven.com/a/grass_ground) by Charlotte Baglioni
- [Forest Ground 04](https://polyhaven.com/a/forest_ground_04) by Rob Tuytel, Rico Cilliers
- [Rock Face 03](https://polyhaven.com/a/rock_face_03) by Dario Barresi, Rico Cilliers
- [Stony Dirt Path](https://polyhaven.com/a/stony_dirt_path) by eye-candy.xyz
- [Rocky Trail](https://polyhaven.com/a/rocky_trail) by Amal Kumar
- [Aerial Grass Rock](https://polyhaven.com/a/aerial_grass_rock) by Rob Tuytel
- [Rough Wood](https://polyhaven.com/a/rough_wood) by Rob Tuytel, used for the bridge, fence and haunted structures.
- [Pine Bark](https://polyhaven.com/a/pine_bark) by Dimitrios Savva
- [Jolcham Oak Bark 01](https://polyhaven.com/a/jolcham_oak_bark_01) by Charlotte Baglioni. The oaks use the 2K diffuse and OpenGL normal maps and the 1K ambient occlusion map.

## ambientCG

[Leaf 001](https://ambientcg.com/view?id=Leaf001) supplies the close leaf surface, opacity and normal maps. [Moss 001](https://ambientcg.com/view?id=Moss001) supplies the moss colour and surface normals. Both are [CC0](https://ambientcg.com/license).

## Art and technical references

Daniel Stok’s [Forza Horizon 4 tree trunk](https://danielstok.artstation.com/projects/Pmv253?album_id=10924595) and [Clouded Forest moss](https://danielstok.artstation.com/projects/YBWJzY?album_id=10924594) informed the bark and local growth treatment. The foliage lighting and coverage work also drew on Gilbert Sanders’ [GDC presentation on vegetation in Horizon Zero Dawn](https://media.gdcvault.com/gdc2018/presentations/gilbert_sanders_between_tech_and.pdf#page=49).

Guerrilla’s [procedural placement talk](https://www.guerrilla-games.com/read/gpu-based-procedural-placement-in-horizon-zero-dawn) informed the grouping of shrub and grass colonies. Naughty Dog’s [Uncharted 4 technical art presentation](https://www.advances.realtimerendering.com/other/2016/naughty_dog/NaughtyDog_TechArt_Final.pdf#page=60) was a reference for weathered rock and foliage.

## Engine

Built with [Godot Engine](https://godotengine.org/license/). See [the Godot third-party notices](https://github.com/godotengine/godot/blob/4.6.2-stable/COPYRIGHT.txt) for bundled library credits.

## Menus

The navigation scenes, tree and flower artwork, selection flourish and black textured frame come from the local Guru-Game project supplied for this adaptation. The public project plays the game's synthesized forest ambience in the menus. The optional local music loop is excluded. The stag panorama, North Crossing and lakeside camp illustrations were generated for Alder Reach using OpenAI image generation. The campsite uses the in-game 4×4 as a visual reference.

Jim Nightshade by Brian J. Bonislawsky, Astigmatic, is distributed with its [SIL Open Font License](fonts/OFL.txt). The Lucide font and codepoints are accompanied by the [Lucide license](icons/LUCIDE_LICENSE.txt).

## Thirteen Vigils

The cast, ferryman masks, ferry shrines, interior fittings and bell mechanism are original Blender geometry generated by `art/mercy.py`. The runtime shares their meshes in `assets/mercy/procession.glb`. The silver salts, shutter and splintered choir cues are original synthesized recordings generated by `art/undertone.py`.
