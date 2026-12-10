# Shuttle Court

Android-first first-person badminton prototype in Godot 4 (GDScript). Original placeholder geometry; no third-party game assets.

- Landscape touch: drag the left pad to move, drag on the right to look, tap the round button to serve or swing.
- Desktop: WASD, mouse look after click, left click or Space to hit, Esc to release mouse.
- Lead the landing marker and swing when HIT NOW appears. The camera direction aims your return.
- CPU singles, modeled net and boundaries, restartable 11-point prototype rule (win by two, cap 15). This is not a full implementation of official tournament rules.

## Run

Import project.godot in Godot 4 and press F6 on Court.tscn or F5 for the project.

    godot --headless --path . --script res://tests/smoke.gd

## Export Android

Install matching Godot export templates and configure Android SDK and JDK in the editor. Then use the Android export preset:

    mkdir -p build
    godot --headless --path . --export-debug Android build/shuttle-court.apk

Android packaging requires the SDK/tooling; desktop simulation is not a substitute for testing on a physical Android device.
