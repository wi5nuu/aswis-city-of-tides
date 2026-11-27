# ASWIS: City of Tides

**A personal open-world game project by Wisnu Alfian Nur Ashar**, built with the assistance of **Astra 6.2** and Godot 4.4.1. The current Windows build takes place in **Tideglass Harbor**.

Explore Tideglass as harbor courier Mara Vale, complete three assignments and continue exploring the coastal district. This is an original fictional setting with its own characters and story.

## Screenshots

These images were captured from the packaged Windows game.

### Tideglass Harbor

![Mara in the streets of Tideglass Harbor](docs/verification/02-harbor.png)

### Driving through the district

![Driving the Tern coupe through Tideglass](docs/verification/03-driving.png)

### Coastal promenade

![The Tideglass coastal promenade](docs/verification/05-promenade.png)

### Night and rain

![Tideglass during night and rain](docs/verification/06-night-rain.png)

### Flying over Tideglass

![A light aircraft above Tideglass Harbor](docs/verification/07-flight.png)

### Anchor Lofts

![Mara in the Anchor Lofts apartment with Elena](docs/verification/09-anchor-lofts.png)

## What is playable

- Three courier missions and a repeatable side job, **Dead Air**. Talk to Inez at Port Radio, 12 metres south of dispatch. Disable the moving relay above the north pier with three aimed pulse shots, then return for $120.
- Press **E** beside a pedestrian to ask for directions. Inez offers dialogue options to accept work, ask for a reminder or collect payment. Dialogue uses installed Windows text-to-speech voices and can be muted in Settings.
- Third-person movement, sprinting, jumping, a switchable first-person camera and one drivable coupe with engine audio that reacts to acceleration.
- Pedestrians, moving traffic, a harbor patrol and a wanted system.
- Up to 80 pedestrians on Ultra, with extra foot traffic near the center.
- A flyable light aircraft at Tideglass Airfield. Open the map with **M**, then follow the southeast road past the city wall. Press **F** to board, **W** to accelerate and **Space** to lift off. Use **A/D** to turn after climbing, **Shift** to descend at cruise altitude, and **E** to start the guided landing. Press **F** to exit after the aircraft stops.
- A market, fuel station, inventory, health, stamina and money.
- **Harbor Sparring** in the northwest park. Talk to Teo, catch him, then punch with **Q** or left mouse and guard with right mouse. A first win pays $55.
- **Anchor Lofts 12B** south of Dispatch. Use **E** at the entrance, then at the dining table, bed, or next to Mara's spouse Elena. Eating uses a ration and sleeping restores health and stamina. Discuss starting a family with Elena, spend a private evening together, and advance three more mornings by sleeping to meet Lio. The private evening is shown as a fade to black.
- Day and night, weather, a district map, graphics and audio settings, and remappable keyboard and mouse controls.
- Local save and load with recovery from a damaged latest save.

The current build covers a compact district with stylized and procedural art. Traffic follows fixed routes, and Anchor Lofts is the accessible interior. See [known issues](KNOWN_ISSUES.md) for the current scope.

## Playing on Windows

The portable release is generated locally under `Release/ViceReality/`. Open `ViceReality.exe`, select **New Game**, and press **E** at dispatch. Press **F** near the Tern coupe to enter it. Keep `ViceReality.pck` beside the executable. The game requires Windows x64 and a Vulkan-capable graphics driver.

The `Release` folder is excluded from this repository. To generate it from source, follow the build instructions below. A player with the packaged folder does not need Godot installed.

| Control | Action |
| --- | --- |
| W / A / S / D | Move, accelerate, reverse and steer |
| Mouse | Look |
| Shift / Space | Sprint / jump or handbrake |
| F / E | Enter or exit the car / interact |
| Left mouse / right mouse / R | Use pulse tool / aim / reload |
| M / Tab / Esc | Map / inventory / pause |
| H / V | Horn / change camera |
| Q / right mouse in sparring | Punch / guard |

## Build from source

On Windows, install Python 3 and ensure `curl.exe` is available, then run from the repository root:

```powershell
python scripts/build.py
```

The script obtains the Godot editor and Windows export template if needed, exports the game, and runs graphical checks before publishing the executable and ZIP under `Release`. A graphical Windows session and Vulkan driver are required for those checks. See [architecture and build details](ARCHITECTURE.md).

## Verification and assets

The packaged build passed 91 automated checks across gameplay, reopening a save, and additional systems. The first two stops in First Light were reached using movement input. Other mission stops used assisted positioning. The flight check starts beside the parked aircraft and uses player input through takeoff, an overflight of the city and a guided landing. See the [test report](TEST_REPORT.md) and [performance report](PERFORMANCE_REPORT.md) for methods and limits.

The city includes CC0 assets from Kenney and Poly Haven. The engine and third-party asset credits are listed in [ASSET_LICENSES.md](ASSET_LICENSES.md). Project plans and remaining work are in [NEXT_ACTIONS.md](NEXT_ACTIONS.md).

## Contributing

Ideas, bug reports and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for development priorities, setup instructions and how to propose a change.
