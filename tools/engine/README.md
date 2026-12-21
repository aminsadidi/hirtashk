# Slim Android engine template

`scons_args.txt` is the single source of truth for how the custom Godot Android template is built.
`.github/workflows/engine-templates.yml` builds it and publishes `android_source.zip` as a GitHub Release
`engine-<godot>-slim-<first 8 hex of sha256(scons_args.txt)>`; `ci.yml` / `release.yml` download it via
`tools/engine/fetch_template.sh` and fall back to the stock template when the release does not exist.

Nothing here edits game content. Kept on purpose: gl_compatibility renderer, 2D, advanced GUI (Tree/TextEdit/ItemList),
text_server_adv + freetype + msdfgen (Persian shaping, 2 fonts use MSDF), harfbuzz/icu, ogg/vorbis, webp/jpg/png,
websocket + mbedtls, regex, gdscript, zip/brotli, etcpak/astcenc/bcdec (texture decompress fallback).
Disabled (verified unused by grep in scenes/src/data/addons non-example, non-test code): 3D, XR, 2D physics, 2D navigation,
Vulkan/RenderingDevice, SVG, camera, enet, upnp, webrtc, multiplayer, theora, mp3, interactive music, noise, jsonrpc,
tga/hdr/dds/bmp/exr loaders, basis/ktx, visual shader, tilemap, text_server_fb, deprecated API.
To change the set, edit `scons_args.txt`: the hash changes, so a new release is built.
