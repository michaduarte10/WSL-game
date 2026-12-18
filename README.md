# Call It On

[Download the Windows and Linux builds](https://github.com/michaduarte10/WSL-game/releases/tag/v0.1.0)

Play the Reef Point Classic as **Niko Cruz**, or take the judge’s seat and decide the result of eight rides. Your best two rides count. If the total is tied, the highest individual ride wins, followed by a countback of the remaining rides.

## Play

1. **Windows x64**. Extract `call-it-on-v0.1.0-windows-x86_64.zip` and open `CallItOn.exe`. Keep `CallItOn.pck` next to it.
2. **Linux x86-64**. Extract `call-it-on-v0.1.0-linux-x86_64.tar.gz` into a new folder. From that folder run `./CallItOn.x86_64`. Keep the data pack next to the executable.

For a graphical Linux session on Windows, use [WSL2 with WSLg](https://learn.microsoft.com/en-us/windows/wsl/tutorials/gui-apps). Extract the archive in the Linux filesystem to preserve executable permissions. With [Windows interop](https://learn.microsoft.com/en-us/windows/wsl/filesystems#run-windows-tools-from-linux) enabled, you can also run `./CallItOn.exe` from the extracted Windows folder in a WSL terminal.

| Action | Controls |
| --- | --- |
| Pick a role | Click **Surfer** or **Judge**, or press **1** or **2** |
| Navigate | Tab moves focus, Enter activates the selected or primary action |
| Pause, restart or switch roles | Esc opens the pause menu |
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

For both archives, use Python 3.9 or later and supply the editor binary and template bundle.

```sh
python3 build/package_release.py --godot /path/to/godot --templates /path/to/Godot_v4.4.1-stable_export_templates.tpz --output-dir dist
```

The [release workflow](.github/workflows/release.yml) runs the model and scene checks, exports the game, and launches the extracted build headlessly on each target OS. It publishes the validated archives for the `v0.1.0` tag. The [game design](docs/game-design.md) covers the scoring rubric, simulation, and replay model. See [third-party notices](THIRD_PARTY.md) for engine and font credits.
