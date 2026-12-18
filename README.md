# Pong Game (Godot 4.8)

Two-player 2D Pong with TileMap levels, hazards, animated paddles, ball trail, audio buses, accessibility toggle, FSM spiked enemy, save/load, and game-feel polish.

## Controls
- **Player 1**: `W` / `S`
- **Player 2**: `Up` / `Down`
- **Menu / Restart**: `Esc` (Main Menu), `R` (Restart)

## Exported Builds
- **Windows Desktop (`exports/win/PongGame.exe`)**: Run `PongGame.exe` directly.
- **Web (`exports/web/index.html`)**: Serve over local HTTP (not `file://`), e.g. `npx serve exports/web` or `python -m http.server 8000 --directory exports/web`, then open `http://localhost:8000`.

### Web Platform Tweaks
- **Canvas Scaling**: Fixed `1152x648` viewport with `canvas_items` stretch mode and `keep` aspect ratio.
- **Touch Controls**: On-screen `TouchScreenButton` controls for both paddles, shown only when `DisplayServer.is_touchscreen_available()` is true.
- **Audio & Save/Load**: Browser audio unlocks on the **Start** button click; `user://save.cfg` persists in browser IndexedDB storage.
