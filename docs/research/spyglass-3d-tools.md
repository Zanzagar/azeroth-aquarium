# Original 3D fish for Spyglass from Codex

Date: 2026-12-18 · Status: research

## Summary

**I** Use original species meshes built with Blender Python. Have Codex change the script, inspect
several views locally, then compare the fish in the actual tank. Keep Blender on
the development machine. A live Blender connection is useful for directing an open scene. A hosted
generator is worth considering for alternative silhouettes if the owner wants to spend credits.
Both local studies below ran without a connector or credits.

**V** The [owner's decision](../design/owner-forks.md#decided-spyglass-original-3d-2026-12-18)
keeps Blizzard models in WoW. AAQ 1 supplies item, quality and swim style per resident. The catalogue
and visual rules supply the rest. Preview edits stay separate. [DC2 still follows the DC1 Windows
report](../design/asap-plan.md). This study changes no release decision.

**V** means read in the cited documentation or code. **I** marks recommendations and inferences.
Renderer paths below refer to the December 18 `spyglass-3d` worktree draft under
`companion/src/renderer/`. Sections 5 and 6 give local measurements. Windows performance and live connectors remain untested.

## 1. Building a fish locally

**V** Blender's [command line](https://docs.blender.org/manual/en/5.1/advanced/command_line/arguments.html)
can run Python in the background and exit with a chosen failure code on a script exception.
Its [mesh API](https://docs.blender.org/api/current/bpy.types.Mesh.html) accepts vertices, edges and
faces through `Mesh.from_pydata`. Blender's [licence](https://www.blender.org/about/license/)
distinguishes its GPL software from original artwork and data created with it.

**I** For a repeatable build use the [shared memory cap](../../tools/capped.sh) and an isolated output folder.

```sh
tools/capped.sh blender --background --factory-startup --disable-autoexec \
  --python-exit-code 1 --python build_fish.py
```

Pin the Blender version, script and input parameters. Write into scratch. Review the script before
running it. [Blender's scripting guide](https://docs.blender.org/manual/en/5.1/advanced/scripting/security.html)
warns that Python has broad access. Disabling automatic execution in loaded scenes leaves the
explicitly invoked script free to act with the process's permissions.

**I** Start with a side view, then check the head, underside and both flanks. Give the fish a
recognizable tail fork and an eye that survives at tank size. Build rings of vertices across the
body, adding more around the narrow tail base where the fish bends. Keep the skull steady while
the bend grows toward the tail. Check the extremes for a collapsing tail, detached fins and
intersections. Give a ray moving wing edges and a crab articulated legs. For an authored rig,
paint separate influences at each joint.

**V** Blender's [Armature modifier](https://docs.blender.org/manual/en/5.1/modeling/modifiers/deform/armature.html)
uses vertex group weights to control each bone's influence.

## 2. What a live connection buys

**V** [Codex MCP support](https://learn.chatgpt.com/docs/extend/mcp?surface=cli) includes local
processes over standard input and output, remote Streamable HTTP, OAuth and a per-server
`enabled_tools` allowlist. The Model Context Protocol connects an agent to tools. The specific
server determines what it can ask Blender to do.

**V** [Blender Lab publishes an MCP server](https://www.blender.org/lab/mcp-server/).
It requires Blender 5.1 or newer, a separate add-on, server and client.
The [project README](https://projects.blender.org/lab/blender_mcp/src/branch/main/readme.md)
shows a local MCP process talking over TCP to the add-on inside a running Blender session.
Blender explicitly warns that generated code can delete or transmit data and recommends isolation.

**V** The separate community project [MCP for Blender](https://github.com/ahujasid/mcp-for-blender)
documents scene inspection, viewport captures and live Python execution. Its socket lacks
authentication and encryption. Its optional script checks default to off.
The [telemetry section](https://github.com/ahujasid/mcp-for-blender#telemetry-control) distinguishes
default usage reporting from opt-in content collection. It documents `DISABLE_TELEMETRY=true`
to disable both.

**I** If live direction becomes valuable, try Blender Lab first in a disposable environment with
only the sample scene, no personal files and a local-only connection. Keep the exact scripts for
rebuilding. Tool allowlists can exclude Python execution, but admitting an unrestricted Python
tool grants much more than permission to move a fin.

## 3. Hosted generation

**V** [Meshy 3D for Codex](https://docs.meshy.ai/en/webapp/plugins/codex/introduction) documents
text or one to four reference images, texture generation, remeshing and GLB download. Meshy's
[remote MCP](https://docs.meshy.ai/en/api/remote-mcp) also supports OAuth at
`https://mcp.meshy.ai/mcp`. Sign-in is available on any plan. Generation spends credits,
downloads depend on the plan and models follow web-app retention. The [direct API](https://docs.meshy.ai/en/api/pricing)
requires Pro or higher. Its table lists 20 credits for a Meshy 7.5 text-to-3D mesh before textures
or surcharges. The [rigging API](https://docs.meshy.ai/en/api/rigging) documents humanoids and
four-legged animals. The [web editor](https://docs.meshy.ai/en/webapp/guides/3d-model/rigging)
also offers Smart Rig in beta for other creatures, with GLB export and no animation library.
There is no verified automated fish swim cycle here.

**V** Under [Meshy's December 4 terms, §§2.2–2.5, 2.9 and 3.2–3.3](https://www.meshy.ai/terms-of-use),
inputs require appropriate rights and must exclude personally identifiable information.
Free-plan output carries CC BY 4.0 with credit to Meshy.
Paid users can keep work private and own output as between themselves and Meshy where law permits.
Public community sharing has separate terms. Non-enterprise inputs and outputs may be used for
training unless opted out or otherwise agreed. The terms prohibit removing or altering
identifiers marking output as AI-generated.

**I** Before a trial, agree on a credit ceiling and use an original sketch or description only.
Keep game files, screenshots and player data out. Record provenance, confirm redistribution and
identifier requirements before conversion, and inspect the topology before investing in animation.

## 4. Getting the art into Spyglass

**V** Blender's [glTF exporter](https://docs.blender.org/manual/en/5.1/addons/import_export/scene_gltf2.html)
can pack geometry and textures into a GLB and export bone and shape key animation.
The Spyglass draft reads triangles with six floats per vertex, three for position and three for
skin, pearl and trim. The nose points along +X, up is +Y and the near side is +Z
(`fish-mesh.js:1–18`). Its shader moves vertices directly and shades them from the resident's
quality and the lighting (`fish-layer.js:26–79,126–171`). It has no GLB or skeletal animation reader.

**I** For a low-cost compatibility test, export the rest pose to those triangles. Convert axes, scale and
paint weights explicitly. Feed the resulting arrays through the draft's `meshFor(body)` callback
(`fish-layer.js:112,126–139`). Keep the shader's motion. This loses arbitrary vertex paint and the authored
swim cycle, so compare it with the pilot before choosing the production path. Save a GLB for interchange and check it with
the [Khronos validator](https://github.com/KhronosGroup/glTF-Validator). A skinned GLB would need a
loader and animation playback before the tank could display its authored motion.

**I** Compare the same saved fish by day and night, facing both ways, in motion and at rest.
Force loss of the 3D layer and check the same residents and banner return in 2D while secondary
screensaver displays keep water only (`models.js:14–32`, `draw.js:308–327`, `../main/screensaver.js:58–78`).
Judge the result in the viewer before building the rest of the catalogue.

## 5. What the local pilot established

**WSL-verified, December 18.** A Lua 5.1 pass over the 166 records in
[Catalog.lua](../../AzerothAquarium/Data/Catalog.lua) fed each fish item and its listed quality
through [Visuals.Resolve](../../AzerothAquarium/Data/Visuals.lua). Of 41 fish records, 12 are Bloated
variants. The 31 Common entries split into 15 smallfish and 16 frenzy. The 10 Uncommon entries
all resolve to piranha. These are catalog rows. The number of biological species, actual catch
frequency and the player's collection cannot be inferred from that tally. The earlier preview's
nine bodies used sample quality and body choices. For the underlying catch research see
[Forever fishing](forever-fishing.md).

Three Common entries expose the issue with quality as the main visual distinction.
These designs interpret the item names. Their shapes and colours are original art.
The snapper and eel share their current sprite. Both received the suggested body motion in study 01.

| Item from the catalog | Body and suggested style | Visual cue in this study | Triangles |
|---|---|---|---:|
| 6308 Raw Bristle Whisker Catfish | smallfish, midwater | Broad head, trailing whiskers, bronze fins | 8,744 |
| 6359 Firefin Snapper | frenzy, darter | Scarlet flank, swept flame crest | 8,284 |
| 13757 Lightning Eel | frenzy, darter | Long flexing spine with a bright zigzag | 7,636 |

The pilot used a checksum-verified [Blender 4.5.18 LTS build](https://download.blender.org/release/Blender4.5/)
in background mode. Each self-contained GLB carries vertex colour, eight shape keys and a looping
weight animation. The Khronos validator 2.0.0-dev.3.10 reported zero errors or warnings for each.
The 5.1 requirement applies specifically to the Blender Lab connector.

An offline study page reads this small subset of GLB, including sparse shape keys. It runs the
prototype's existing Lua simulation on these three sample records. Headless Electron with software
WebGL checked per-fish movement, rotation, night lighting, 2D switching without moving the fish
and a run with WebGL disabled. No live save, connector or external generation service was involved.
The study's reader only handles these exports. The regular viewer and screensaver remain unchanged.
See the [December 18 handoff](../handoffs/2026-12-18-spyglass.md) for the build and evidence.

**I** Keep species recognition independent of quality. Start with shape and motion at thumbnail
size, then layer on individual scale, fin variation, markings and quality accents. Keep these
choices data-driven so two catches can share geometry. Give a Bloated variant a full belly and
keep its underlying species recognizable. A striking colour change alone is a weak test.
Use the project's sourced palette, readable expressions and weighty, playful motion. Keep the
art original under [the project rules](../../AGENTS.md).

## 6. From catalog catches to a shared tank

**Stub-verified** on December 18. Study 02 starts with seven catalog catches in
the [login and logout fixture](../../tests/test_export.lua). The real
[Tank](../../AzerothAquarium/Sim/Tank.lua) picks motion by quality.
[Export](../../AzerothAquarium/Adapters/Export.lua) writes the swimmer's style.
The companion decoder read all seven records back as AAQ 1. The following four
join the earlier three models.

| Catalog item | Quality | Exported motion | Current sprite | Triangles |
|---|---|---|---|---:|
| 6291 Raw Brilliant Smallfish | Common | midwater | frenzy | 5,540 |
| 6643 Bloated Brilliant Smallfish | Uncommon | darter | piranha | 5,540 |
| 13755 Raw Winter Squid | Common | midwater | frenzy | 7,260 |
| 13888 Darkclaw Lobster | Common | midwater | smallfish | 8,696 |

The first study used the body suggestion from Visuals for the snapper and eel.
On export both are **midwater**, just like the catfish. Reef uses the exported
motion for all seven. The squid's tentacles and the lobster's limbs animate
locally while the shared simulation moves them through the water.

**WSL-verified** with headless Blender and Electron. The two Smallfish share
a forked tail, pale diamonds and gold fins. The second has a deeper belly.
In the same side view its silhouette covered about 34% more pixels. The seven
GLBs had zero validator errors or warnings. Each loop moved with the camera
fixed. Frame 33 matched frame 1 when the editable scene reopened.
The browser study checked turning, night lighting, shared positions on a 2D
switch and automatic sprite fallback with WebGL disabled or lost.

The fixed sample order lets the page track a palette, markings and size per
fish until the page closes. In 2D the size remains visible and the sprite keeps
its existing colours. The page restores the paint in 3D. Never use this ordering
to attach edits across player saves. AAQ 1 supplies no persistent resident ID.

**I** Before choosing a loader or a final mesh budget, measure frame time and
memory beside WoW. Check overlap and head-on views in a full tank. The samples
give no Windows performance or in-client evidence. DC1 remains a separate gate.

## Study 03, Tideglass Cove

**WSL-verified, December 19.** The [offline study](../handoffs/2026-12-18-spyglass.md#study-tideglass-cove-2026-12-19)
reuses Reef's seven animated meshes. It draws the same fish from the same
Lua positions after switching to sprites. Both views apply the chosen palette,
pattern and size. Species can still share a sprite. The six decorations use
procedural triangle meshes and cached views, so the player can turn them even
when WebGL is unavailable.

The day and night sample codes each restored the same scene pixels after
switching views. The gallery was also checked at 390 by 844 pixels. This
measures layout in headless Electron. It says nothing about touch hardware.
The code identifies a fixed catalog sequence. It carries no player history,
account information or saved positions. Keep it separate from AAQ 1.

## Study 04, Moonbell Reef

**Stub-verified, December 19.** A [twelve-slot fixture](../handoffs/2026-12-18-spyglass.md#study-moonbell-reef-2026-12-19)
uses the original seven items and five more from the [catalog](../../AzerothAquarium/Data/Catalog.lua).
The fixture takes class and subclass from the same catalog row. The exported
style is authoritative. A sample entry does not establish that a player
can fish it up. See the [fishing evidence](forever-fishing.md) for provenance.

**WSL-verified.** The Blender study adds overlapping plates to Plated
Armorfish, a crescent and tall dorsal fin to Nightfin Snapper, a forked
tail and finlets to Rainbow Fin Albacore, separate trailing fin lobes to
Whimsyfin and a one-sided pair of eyes to Spinefin Halibut. These are
original interpretations. The new meshes range from 6,480 to 9,736
triangles with eight animated poses apiece.

The opening view uses a fixed seed chosen for spacing in the existing Lua
simulation. The swimmers can still cross. The three pulsing jellyfish in
the grotto are procedural scenery, outside the resident list. COVE1
imports keep Tideglass Cove and its original fish selection. Keep the
new COVE2 choices local to this sample until the export can distinguish
individuals. Windows frame time, memory use beside WoW and the real
graphics driver remain unmeasured.
