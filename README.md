# Gambito

A high-resolution roguelike chess game for Android inspired by *Gambonanza*, built in Godot 4.7 (GL Compatibility).

## Highlights
- **No Checkmate, Pure Elimination**: Capture every enemy piece on compact, escalating boards (`5x5` to `7x7`).
- **Crumbling Board Pressure**: Stall too long and the outer ring collapses into the void.
- **Reserve & Permadeath**: Captured pieces go to the Graveyard unless protected by a **Blessing Tile**; deploy fresh pieces from your Reserve mid-match.
- **28 Rule-Bending Gambits**: Stack synergies across tempo, economy, movement, defense, and deck manipulation.
- **5 Special Tiles**: Gold, Blessing, Aegis Shield, Phantom, and Boost enchantments that persist across matches.
- **7 Abstract Geometric Bosses**: Animated, crisp high-resolution sacred-geometry sigils (no monsters) with unique tactical rule twists.
- **Piece Wheel**: Spin the 3-reel mechanical wheel between matches to recruit new pieces.

## Build Android APK
```bash
python gambito/build_apk.py
```
Outputs signed `gambito/Gambito-Android.apk`.
