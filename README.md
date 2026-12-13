# Mephisto's Wrath

A game project inspired in Dragon Age: Origins.

## Headless tests

After importing the project in Godot, run from the project root:

```sh
godot --headless --path . --script res://tests/party_ui_test.gd
godot --headless --path . --script res://tests/scene_flow_test.gd
```

To check the first rendered frame of both scenes, run this with a graphical display (or Xvfb):

```sh
godot --path . --fixed-fps 60 --script res://tests/scene_fade_test.gd
```
