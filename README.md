# Call It On

[Download Call It On v0.2.0 for Windows, Linux and macOS](https://github.com/michaduarte10/WSL-game/releases/tag/v0.2.0)

Play the Reef Point Classic as **Niko Cruz**, or take the judge’s seat and decide the result of eight rides. Your best two rides count. If the total is tied, the highest individual ride wins, followed by a countback of the remaining rides.

![A barrel ride at Reef Point](https://raw.githubusercontent.com/michaduarte10/WSL-game/main/docs/reef-point.jpg)

## What changed in v0.2.0

A new sunset coastline frames the break. The lip rolls over the rider as a barrel forms, and light passes through the thin water at the crest. Each surfer shifts their weight as the board changes direction. Dropping, climbing, carving and snapping change the spray and the reflected silhouette.

Press **V** during a live ride or replay for an unobstructed view. Press **V** again or click anywhere to restore the controls. The scorecard returns automatically when the ride ends.

## Play

1. **Windows x64**. Extract `call-it-on-v0.2.0-windows-x86_64.zip` and open `CallItOn.exe`. Keep `CallItOn.pck` next to it.
2. **Linux x86-64**. Extract `call-it-on-v0.2.0-linux-x86_64.tar.gz` into a new folder. From that folder run `./CallItOn.x86_64`. Keep the data pack next to the executable.
3. **macOS Universal**. Extract `call-it-on-v0.2.0-macos-universal.zip` and open `Call It On.app`. The app supports Apple silicon and Intel. It is ad hoc signed. Apple has not notarized it, so macOS may block the downloaded app. See [Apple’s app security guidance](https://support.apple.com/en-us/102445).

For a graphical Linux session on Windows, use [WSL2 with WSLg](https://learn.microsoft.com/en-us/windows/wsl/tutorials/gui-apps). Extract the archive in the Linux filesystem to preserve executable permissions. With [Windows interop](https://learn.microsoft.com/en-us/windows/wsl/filesystems#run-windows-tools-from-linux) enabled, you can also run `./CallItOn.exe` from the extracted Windows folder in a WSL terminal.

| Action | Controls |
| --- | --- |
| Pick a role | Click **Surfer** or **Judge**, or press **1** or **2** |
| Navigate | Tab moves focus, Enter activates the selected or primary action |
| Pause, restart or switch roles | Esc opens the pause menu |
| Show or hide controls and guides during a ride | V |
| Toggle fullscreen | F11 |
| Toggle audio | M |
| Take or pass | T to take, P to pass |
| Build speed or climb | Down / S to drop, Up / W to climb |
| Carve, snap, tuck | Tap Space to turn. Hold Space through a barrel exit. |
| Bank a ride early | K |
| Replay as judge | R to restart, Space to pause playback, F for half speed |
| Score as judge | Drag the slider or use Left / Right for tenths and Up / Down for whole points. Enter locks the score. |

### Surf your first wave

You get first choice on the first wave. Stay between the guides. Tap Space on the open face at 30 speed or more. A snap needs 45 speed and the upper half of the line. To land a barrel, enter at 55 or more and hold Space through the exit. A turn costs speed, so sometimes it pays to skip one.

### Judge a heat

Watch the ride before setting a score. Weigh difficulty, execution, variety, and flow. Your score determines the heat result. After you lock it, compare it with the reference range. Replay at half speed to check the landing. The same eight rides return when you play another judging heat.

## Build from source

Use the [Godot 4.4.1 stable editor and matching export templates](https://github.com/godotengine/godot-builds/releases/tag/4.4.1-stable). Open `project.godot` in the standard editor and press F5 to run locally. The game uses typed GDScript and the Compatibility renderer.

Run these checks from the repository root with the editor binary on your path as `godot`.

```sh
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/model_test.gd
godot --headless --path . --script res://tests/ui_test.gd
```

For the Windows and Linux archives, use Python 3.9 or later and supply the editor binary and template bundle.

```sh
python3 build/package_release.py --godot /path/to/godot --templates /path/to/Godot_v4.4.1-stable_export_templates.tpz --output-dir dist
```

Use `--platform macos` on a Mac for the universal Mac ZIP, or `--platform all` for all three builds. For native launch checks, supply a single matching platform with `--smoke`.

The [release workflow](.github/workflows/release.yml) runs the model and scene checks, exports the game, and launches the extracted build headlessly on each target OS. It publishes the validated archives for the `v0.2.0` tag. The [game design](docs/game-design.md) covers the scoring rubric, simulation, and replay model. See [third-party notices](THIRD_PARTY.md) for engine and font credits.

## Rendering and replays

[RideSimulator](game/ride_simulator.gd) records trim, travel distance, crouch and barrel formation at 60 ticks per second. [Ocean](scenes/ocean.gd) renders the recorded state with the same clock in both modes. The [breaker shader](scenes/break.gdshader) combines ripple slopes, whitewater density and foam lighting. The [rail shader](scenes/rail.gdshader) reflects the [articulated surfer](scenes/rider.gd) in the water just below the board. The shader clock stops on pause and follows half-speed playback.

The texture maps are included. Artists can regenerate them with `python3 build/ocean_textures.py` in an environment with NumPy, Pillow and SciPy installed. Playing and exporting use the committed images.
