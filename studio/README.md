# Video Studio

Open: double-click **Video Studio** on the Desktop (or `./open.sh`). Address: http://127.0.0.1:4777

- `server.mjs` web server. Only this computer can open it. For a real server: set `HOST=0.0.0.0` and `STUDIO_KEY=...`, behind https.
- `lib/actions.mjs` every function, once. The screens, Claude (`mcp.mjs`) and a future Telegram bot all call `POST /api/do/<name>` with `Authorization: Bearer <data/key>`.
- `lib/engines.mjs` video types. Add one here and it appears on every screen.
- `lib/queue.mjs` one heavy job at a time, waits when free memory < 22% or disk < 12 GB. After a crash it goes on with the same video.
- `ui/` the panel. One file per screen: `studio.js` (orders), `rack.js` (the machine: every lamp, card and cable shake is a real event), `review.js`, `library.js`, `editor.js`, `plan.js`, `channel.js`; `core.js` is shared; `posters/` one picture per type. Keys: 1-5 screens; Review A yes, D delete, L later; Editor Space, S cut, T words, Z undo.
- `lib/growth.mjs` + `thumbs.py` three titles, three covers, chapters, comment question, type scores, US posting times.
- `music/` your music from the YouTube Audio Library. It shows up in the editor.
- `lib/youtube.mjs` sign-in and upload. Written, NOT tested: there is no channel yet.
- `library/` videos, `export/` folders for manual upload, `data/` settings, key, tokens (private, never share).
- `../domino/` Godot world. `catalog.mjs` = objects and recipe maker, `assets/credits.json` = model authors (CC BY, must stay in descriptions).
- `../domino/lab/` 13 more video types: one `.gd` file each, listed in `types.mjs`. A new file plus one entry there shows up everywhere.
- `lib/autopilot.mjs` makes, approves and plans videos by itself while the studio is running. Uploading by itself is a separate switch (off).
