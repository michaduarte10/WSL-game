# Call It On

## Game design and implementation handoff

**Repository** [michaduarte10/WSL-game](https://github.com/michaduarte10/WSL-game)  
**First release** `v0.1.0`  
**Engine** Godot 4 with typed GDScript and the Compatibility renderer  
**Deliverables** One offline desktop game, with a Windows x64 executable and a Linux x86-64 executable for WSL2 with WSLg

On launch, choose **Play as surfer** or **Play as judge** with the keyboard or mouse. Both roles take place at the fictional Reef Point Classic. The first release contains one break, two fictional competitors, three wave sections, and a complete head-to-head heat in each role. Each mode ends with a scorecard and offers **Play again** and **Change role**.

The game borrows the two-best-waves scoring idea from competitive surfing. It uses its own short heat format and one playable judge. [World Surf League rules and judging](https://www.worldsurfleague.com/pages/rules-and-regulations)

## 1. Play as surfer

**The decision.** A clean face makes it easy to bank a carve. A barrel can score higher if you enter with enough speed and hold your line. Passing a small wave gives the opponent a chance to take it while you wait for a better set.

1. **Read the set.** Show eight wave opportunities per heat, one at a time. Preview the current wave’s height, section type, and estimated scoring potential. Show who has first choice. That right alternates each opportunity. The holder can take the wave or pass it to the other surfer. If both pass, advance to the next wave. Start the introductory heat with player priority and give each surfer at least one forgiving wave on their first-choice turns.
2. **Ride in real time.** Use a side-on camera. `Down` drops down the face and builds speed. `Up` climbs and spends speed. `Space` performs the move for the current section. `K` kicks out and banks the ride. `Esc` pauses. Use a short delay or an explicit **Take / Pass** prompt at each player decision so it can be read before the wave starts.
3. **Make the risk visible.** Show the breaking lip, the rider, the safe line, the speed gauge, and the next section. Use shape and text as well as color. A wipeout ends the ride and gives a reason such as **The lip caught you**. A finished ride shows its score and the moves that counted.
4. **Beat the other surfer.** The computer sees the same wave previews and uses the same ride simulation and scoring rules. Start with one style that favors clean rides, and give it small, seeded timing errors. Show both totals and the two counting scores throughout the heat. Finish after all eight opportunities resolve and the final ride or pass has been recorded.

### First-pass handling

All numbers here are tuning defaults. Keep them in one `RideConfig` resource. Run the ride at 60 simulation ticks per second. Track normalized height on the face, speed from 0 to 100, and distance ahead of the lip. Wave profiles supply section boundaries, lip speed, and the safe height band. Each tick, use board speed and lip speed to update the gap. A depleted gap or an extended departure from the safe band causes a wipeout. Telegraph both before the cutoff.

| Section | `Space` action | Starting requirement | Trade-off |
| --- | --- | --- | --- |
| Open face | Tap to carve | Speed ≥30 and within the safe band | Spends about 20 speed. Easy points now can leave too little speed for the next section. |
| Steep section | Tap to snap | Speed ≥45 and on the upper part of the safe band | Spends about 25 speed. The timing window is narrower. |
| Barrel | Hold to tuck | Enter at speed ≥55 and stay in the marked line for about 0.7 seconds | Scores on a clean exit. A late entry can end the ride. |

Start each ride near speed 45. Begin tuning with roughly +24 speed per second when descending and −18 when climbing, plus ordinary drag. Give moves a short cooldown and award each move once per section. Make a deliberate, early kick-out a viable way to protect a modest score.

## 2. Play as judge

**The decision.** A short, difficult barrel and a longer ride with linked turns can deserve similar scores. Let the player see how the rides were surfed and decide what mattered.

1. **Watch.** Present eight short rides, four per surfer, in an alternating order. Use the same wave view as surfer mode, with jersey plus name, move cues, and the exit or wipeout visible. Use seeded, rehearsed input sequences to create a varied first heat with clean, average, and failed rides. Provide replay, pause, and half-speed playback.
2. **Score.** After the first viewing, enable a `0.0` to `10.0` score in `0.1` increments. Include a keyboard-accessible number control alongside the slider. Keep the rubric visible with short examples of rough, solid, and excellent rides. **Lock score** records it once.
3. **Review.** After locking, reveal the game’s reference band and one reason tied to the ride, such as **Clean barrel exit. The fall on the last section reduced flow.** Advance on **Next ride**. The official in-game scorecard uses the player’s scores. The reference measures calibration separately.
4. **Finish.** Show the heat winner, all eight assigned scores with the two counting rides marked per surfer, and how many scores landed in the reference band. **Play again** resets the scorecard and lets the player judge the same heat for practice.

## 3. Scoring and heat rules

Use the same evaluation for surfer-mode rides and judge-mode references. Scores are integer tenths internally. Compare and add the integer values, then show one decimal place in the UI.

| Component | Points | Suggested first implementation |
| --- | ---: | --- |
| Difficulty | 0–3 | Add the first successful instance of each move family, using carve 1.0, snap 1.5, and barrel 2.3. Cap the sum at 3. |
| Execution | 0–3 | Average recorded timing and landing quality across attempted moves, scaled to 3. Failed attempts contribute zero. A wipeout deducts 1 point, with a floor of zero. |
| Variety | 0–2 | Award 0, 0.7, 1.4, or 2.0 for zero, one, two, or three distinct landed move families. |
| Flow | 0–2 | Award up to 2 based on the fraction of active ride ticks inside the safe line and speed range. Cap at 0.5 when the ride ends in a wipeout. |

Sum the components and round once to the nearest tenth. A ride with zero landed moves scores `0.0`. In judge mode, use a reference band of ±0.7 around the same rounded score, bounded by `0.0` and `10.0`. Show the difficulty, execution, variety, and flow breakdown after the score is locked.

For each surfer, add their best two scores, filling empty slots with zero. Break an equal heat total with the highest individual ride, then compare the remaining rides in descending order, padding with zero. If all scores are equal, declare a draw. One shared tally should serve the live scoreboard and the final result. For example, `8.1 + 5.9` beats `7.2 + 6.8` on highest ride when both surfers total `14.0`.

## 4. Architecture

Build one project using the Godot 4 Compatibility renderer. Use 2D scenes for the camera, wave presentation, and menus, with testable game rules in typed GDScript classes. Match the exact engine version to the export templates and record the pin in the repository README. [Godot renderer guidance](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) · [Godot export workflow](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html)

```mermaid
flowchart LR
    M[Role selection] --> S[Surfer heat]
    M --> J[Judge heat]
    S --> W[Wave and rider simulation]
    A[Seeded computer rider or fixture inputs] --> W
    W --> R[Ride record]
    R --> P[Replay player and shared wave view]
    P --> J
    R --> C[Reference scorer]
    C --> S
    C --> F[Judge feedback after lock]
    S --> H[Shared heat tally]
    J --> H
    H --> Z[Result and scorecard]
```

| Component | Responsibility |
| --- | --- |
| `HeatSession` | Own role, phase, seed, participants, wave or ride index, priority, and committed scores. Advance each opportunity or score exactly once. |
| `WaveProfile` and `RideSimulator` | Read data-driven sections and advance from sampled inputs at a fixed tick. Emit successful moves, failed moves, and exit or wipeout events. |
| `ComputerRider` | Choose waves and send the same actions available to the player. In the first judge fixture, source its inputs from curated sequences that produce recognizable rides. |
| `RideRecord` and `ReplayPlayer` | Record `ride_id`, `surfer_id`, `wave_id`, outcome, scoring metrics, tick-stamped events, and sampled transforms. Render playback from stored transforms and events. Pause and speed controls only affect the playback cursor. |
| `RideScorer` and `HeatTally` | Convert ride evidence into a reference score. Apply best-two totals and countbacks to the official scores. Surfer mode commits generated scores. Judge mode commits player scores. |
| Scenes and settings | Render the state, send input actions, and play wave and score audio. Keep audio levels in `user://settings.cfg` and use Godot input actions for keyboard mappings. Finish a heat within a single run of the game. |

Keep the simulation’s random stream separate from particles and audio. For the same game build, seed, and tick-by-tick inputs, require equivalent ride events and scores. Record replay samples during the simulation so frame rate, pausing, and replay speed leave the original evidence intact. Show each reference only after its ride is scored. A new heat gets new state while local settings persist.

### Proposed repository layout

```text
project.godot
export_presets.cfg
scenes/             # role menu, heat views, shared replay, results
game/               # session, wave and ride simulation, AI, scoring
content/            # wave profiles, competitors, judge fixtures
assets/             # wave art, sprites, effects, and audio
tests/              # headless scoring, replay, and transition checks
docs/               # this design and platform playtest notes
.github/workflows/  # check, export, package, then publish on a release tag
README.md
```

## 5. Build sequence and needs

1. **Make one ride feel good.** Build a single wave with the three sections and temporary art. Verify that a new player can land a carve, carry speed into a barrel, and understand a wipeout. Deliver a runnable desktop slice before spending time on final art.
2. **Finish surfer mode.** Add take/pass, priority, seeded waves, one opponent, and the end-of-heat scorecard. Verify a win, loss, draw, and the result of passing every opportunity.
3. **Finish judge mode.** Record the first fixture with eight rides. Reuse the wave presentation for playback and add scoring, reference feedback, and the final judge report. Verify a different valid scorecard can change the winner.
4. **Polish and ship.** Prepare one wave environment, two distinct surf jerseys and boards, takeoff/turn/tuck/wipeout animations, and a few surf and score sounds. Put the control hints next to the relevant action. Track asset sources and redistribution terms and ship Godot’s license notices. Use fictional names and original or redistribution-licensed art and audio. [Godot distribution license](https://godotengine.org/license/)

## 6. GitHub delivery and completion checks

Commit the project, settings, assets, and build workflow in [WSL-game](https://github.com/michaduarte10/WSL-game). Publish the playable archives as assets on the `v0.1.0` release. The repository README should lead with the release download and then give source-build instructions. [GitHub Releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases)

| Release asset | Contents and run path |
| --- | --- |
| `call-it-on-v0.1.0-windows-x86_64.zip` | Extract and run `CallItOn.exe` on Windows. Include its data pack if exported separately. With WSL interop enabled, users can also invoke this Windows executable from a WSL terminal. [Godot Windows export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html) · [Microsoft WSL interop](https://learn.microsoft.com/en-us/windows/wsl/filesystems#run-windows-tools-from-linux) |
| `call-it-on-v0.1.0-linux-x86_64.tar.gz` | Extract under a WSL2 Linux home directory and run `./CallItOn.x86_64`. Preserve executable permission and include its data pack if separate. The graphical Linux build requires WSLg when launched in WSL. [Godot Linux export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_linux.html) · [Microsoft WSL GUI requirements](https://learn.microsoft.com/en-us/windows/wsl/tutorials/gui-apps) |

Automate headless checks and both exports with pinned Godot templates. Keep build jobs read-only and grant release write permission only to the publishing job. Package the program, required data, controls, and notices together, then upload the exact artifacts that passed validation. [Godot command-line exports](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html#exporting-from-the-command-line) · [GitHub Actions token permissions](https://docs.github.com/en/actions/security-for-github-actions/security-guides/automatic-token-authentication)

**Completion checks**

- Launch each archive with its documented command on a clean target machine. Play a complete heat in each role, restart, and switch roles. Run the Linux smoke test in CI and test window, keyboard, and audio behavior on actual WSL2 with WSLg before claiming WSL support.
- Run a seeded fixture twice. Check equivalent ride events and scores, correct one-ride and zero-ride totals, a countback, and an exact draw. Check that double taps on take, pass, and lock cannot advance a heat twice.
- Score a replay, scrub or replay it, and verify the submitted score and ride evidence stay stable. Run the same eight rides with two scorecards and verify each winner matches the submitted scores.
- In the handoff, report the exact release URL, the two archive filenames, and which platform checks ran. Confirm a fresh checkout can reproduce the exports from the documented Godot version.

## Prompt for the implementation agent

> Build Call It On v0.1.0 in `michaduarte10/WSL-game` using this design. First make an end-to-end surfer heat playable. Then reuse its simulation and ride records to add judge mode. Make both roles selectable from the first screen. Commit the Godot project and export workflow. Produce the Windows and Linux release archives and report the exact checks completed on each platform.
