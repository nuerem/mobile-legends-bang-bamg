# Mobile Legends Bang Bamg (3D Prototype)

A lightweight, mobile-first **3D MOBA prototype** built in **Godot 4.3** (`GL Compatibility` renderer for smooth performance on Android phones), compiled automatically to an APK via **GitHub Actions**.

## What's in Phase 1 (Testable APK)
- **1-Lane 3D Brawl Arena:** Stone lane, river divider, blue/red spawn fountains, outer towers + base cores with minion-first targeting.
- **3 Starter Heroes (Switchable Anytime):**
  - **Valen** *(Fighter / Tank)* — Sword & Shield | Dash, Spin, Seismic Leap Ult
  - **Kira** *(Marksman)* — Bow | Roll, Piercing Arrow, 5-Bolt Barrage Ult
  - **Lyra** *(Mage)* — Arcane Staff | Splash Fireball, Frost Ring Stun, Meteor Drop Ult
- **Procedural 3D Rig & Animations:** Idle bob, run stride, attack lunge, skill spin, and VFX rings/bursts/meteors — structured cleanly in `Hero.build_visual_rig()` so **KayKit / Quaternius CC0 `.glb` models** can be dropped in later.
- **Multi-Touch Mobile HUD:** Bottom-left 360° virtual analog joystick, bottom-right Attack + 3 Skill buttons with cooldown counters, top scoreboard/timer/FPS counter, floating 3D-projected HP bars, and damage numbers.
- **AI Opponent + Minion Waves:** 3-minion waves spawn every 12 seconds per side; enemy AI bot pushes lane, casts skills, and retreats when low HP.

## Build the APK in GitHub Actions
1. Create a new GitHub repository (e.g., `mobile-legends-bang-bamg`).
2. Push this folder to `main`:
   ```bash
   git init
   git add .
   git commit -m "Phase 1: 3D mobile MOBA prototype"
   git branch -M main
   git remote add origin https://github.com/<YOUR_USER>/<YOUR_REPO>.git
   git push -u origin main
   ```
3. Wait ~3–4 minutes for **Actions → Build Android APK** to finish.
4. Download `mlbb-bang-bamg-debug.apk` from **Releases → latest-apk** (or the Actions artifact), install on your phone, and test!

## Roadmap
- **Phase 2:** Swap procedural rigs for **KayKit Adventurers / Quaternius UAL** `.glb` animations, add hero hit-react/recall, sound effects, and aimable skillshot arrows.
- **Phase 3:** Add jungle camps, gold/items shop, level-up scaling, and minimap radar.
- **Phase 4:** Online multiplayer + unique "better than MLBB" mechanics (fast 5-min matches, zero pay-to-win emblems).
