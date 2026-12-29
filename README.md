# Screen3D for Godot 4

**Compatibility:** Godot Engine 4.x

**Purpose:** This allows you to put 2D UI into your 3D world.

---

## Gallery
- **Video Demo:** Coming Soon...
- **Screenshots:**
  <img width="1024" height="521" alt="image" src="https://github.com/user-attachments/assets/19ffab9d-180f-420e-a40d-5dc8acddb4d6" />
  <img width="1024" height="523" alt="image (1)" src="https://github.com/user-attachments/assets/6d3af3dc-fd1a-4004-9a47-986f38dce759" />
  <img width="1024" height="522" alt="image (2)" src="https://github.com/user-attachments/assets/36135dbf-66b9-4561-ba61-31d16d72e8a7" />
  <img width="1024" height="522" alt="image (3)" src="https://github.com/user-attachments/assets/9714ee74-f2b7-422d-8a57-13bdd7608a4e" />

---

## Features
- One-Node Setup: Excluding the SubViewport and Control, Screen3D already builds the 3d mesh, material, and Area3D collisions.
- Full 2D UI Support: Works with Buttons, ScrollContainers, OptionButtons, TextEdits, and etc. (From what I know, no promises! :D)
- Off-Screen Slider Dragging: Allows for the slider to be dragged even if the mouse slips away from the viewport.
- PC and Mobile Ready: Desktop mouse clicks and mobile touch and drags are supported (from what I have tested)
- Live Editor Preview: You can see the changes in the editor (through the @tool annotation!)

---

## Installation
### AssetLib
1. Open the Asset Library at the top of Godot 4
2. Search for Screen3D, then click Download → Install
3. Go to Project → Project Settings → Addons (or Plugins) and enable Screen3D

### Manual
1. Download this repository (click **Code → Download ZIP** on GitHub) and extract it.
2. Copy the `addons/screen_3d/` folder into your Godot project's `res://addons/` folder.
3. Go to **Project → Project Settings → Plugins** and enable **Screen3D**.

---

## How to Use
1. Add a Screen3D node to your 3D scene.
2. Add a SubViewport child inside Screen3D (and set its size).
3. Add your 2D Control UI inside the SubViewport and hit Play!

```text
# Basic Setup
Screen3D
└── SubViewport
	└── Control (Your 2D UI)

# With a 3D Model (Monitor, Folder, Wall, etc.)
Model
└── Screen3D
	└── SubViewport
		└── Control (Your 2D UI)
```

---

## Inspector Settings
- **Pixels Per Meter:** Think of it like a phone specs. In a phone, it is pixels per inch. Like 447 ppi. It works similarly, but it uses meters instead. To make the UI bigger, use a smaller pixels_per_meter, and to make the UI smaller do the opposite. (NOTE: You may need to adjust sizes, or manually configure the pixels_per_meter.) By default, it is set to 1,000 pixels.
- **Transparent:** This makes the background transparent instead of displaying the default Godot grey background. By default, it is set to true.
- **Shaded:** This makes the UI get affected by lights and shadows. By default, it is set to false.
- **Interactable:** Additional function that you can use if you want it to be interactable or not. You may use these in scenarios like cutscenes, where you want it to be turned OFF first before it finished, and then have it turn on after the cutscene. By default, it is set to true.

---

## Tips & Troubleshooting
- **`Screen3D` isn't showing up in the Add Node menu:** Make sure you enabled **Screen3D** under **Project → Project Settings → Plugins**.
- **The UI looks completely black when `Shaded` is enabled:** When `Shaded` is turned **On**, your scene needs a `Light3D` (`DirectionalLight3D`, `OmniLight3D`, etc.) or a `WorldEnvironment`—otherwise, there is no light hitting the screen!
- **Clicks/touches aren't registering on the 3D screen:** Check that you don't have a full-screen 2D `Control` node (like a HUD overlay) with **Mouse → Filter** set to **Stop** blocking the camera's rays from reaching `Screen3D`.
- **The screen is invisible from behind:** `Screen3D` uses a single-sided quad facing `+Z` (forward). If it looks invisible, rotate `Screen3D` 180° on the Y-axis so its front faces your `Camera3D`.

---

## Demo Scene
- Open `res://demo/screen_3d_demo.tscn` in Godot and press **Play** (`F5`) to test buttons, scrollbars, sliders, dropdown popups, and keyboard typing on a tilting 3D screen (and additionally, go and experiment with the Control Scene `res://demo/control_demo.tscn`).

---

## License
- This project is licensed under the **MIT License** — see the `LICENSE` file for details.
