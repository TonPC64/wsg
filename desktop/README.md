# WSG — Native Desktop UI (Optional)

An optional, pure-native Rust desktop app (`eframe` / `egui`, no webview) for WSG (Workspace Storage Guard) that connects to the `wsg` core service via `--json`.

## Run from checkout

```sh
cd desktop
cargo run
```

By default, when launched from `desktop/`, it uses `../.venv/bin/python ../storage_guard.py` if present, otherwise `wsg` (falling back to legacy `storage-guard`) on `PATH` (or set `WSG_BIN=/path/to/wsg`).
