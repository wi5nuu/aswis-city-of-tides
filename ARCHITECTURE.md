# Tideglass Harbor architecture

Godot 4.4.1 uses Vulkan Mobile and native Windows x64 export templates. Main.tscn loads Main.gd, which installs the default bindings and owns screen transitions, transactions, world state and the interaction dispatch. No game service or account is involved.

| Owner | Responsibility |
| --- | --- |
| World.gd and world_art | Deterministic 16-block layout, skyline, coast, scanned materials, static collision, batched meshes, sky, rain, daylight, traffic signals |
| AmbientActor.gd | Shared vehicle and pedestrian materials and meshes, waypoint activity, spacing, witness reaction and pulse stun |
| Player.gd and pilot | Kinematic capsule, yaw orbit and obstacle probe, rig animation, Tern body, input, wheel animation, traction, health, fuel and spatial audio |
| Apartment.gd | Furnished apartment, home activities and persisted family state |
| Sparring.gd | Timed park pursuit, unarmed round and a first-win reward |
| Plane.gd | Light-aircraft controls, cockpit audio, flight camera and guided runway approach |
| Patrol.gd | Grid patrol, reported position, sight query, search movement and emergency lights |
| Contracts.gd | Ordered stop arrays, requirements, timed delivery, completion and rewards |
| Main.gd | Wanted decay, custody, purchases, food, checkpoint autosaves and active/pause state |
| Save.gd | Version 1 data, SHA-256 integrity, alternating generations, recovery after interrupted write |
| Interface.gd, TitleArt.gd, CityAtlas.gd | UI controls, menu animation, remapping, settings, maps and HUD |
| Soundscape.gd | Locally synthesized district, surf, rain and patrol audio beds |
| ReleaseCheck.gd | Opt-in native gameplay regression driver with a separate QA save directory |

Mission targets, map data and World wayfinding agree on X/Z positions. The city uses a fixed bounded district. Near and far pedestrians update at different rates. Graphics quality changes shadow range and active populations. Audio and keyboard settings go under the Windows user profile.

## Rebuild

From D:\aaa_gta_6 run python scripts/build.py using Python 3, curl.exe, a graphical Windows session and a Vulkan driver. The first build downloads the pinned Godot editor and Windows release template. The script imports local assets, exports, stages notices, archives the folder, extracts it into TEMP and runs five native processes before publishing to Release. Failed tests leave the previous published archive in place. Subsequent builds use cached development tools. To edit, open game/project.godot with Godot 4.4.1.

