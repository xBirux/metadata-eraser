<p align="center">
  <img src="assets/logo.png" width="160" alt="Metadata Eraser logo">
</p>

<h1 align="center">Metadata Eraser</h1>

<p align="center">
  A tiny native macOS app that strips metadata from video files — in place, without re-encoding.<br>
  <a href="#español">Leer en español ↓</a>
</p>

<p align="center">
  <img src="assets/screenshot.png" width="600" alt="Metadata Eraser window">
</p>

## Features

- **Drag & drop** one or many videos (or use *Choose files…*).
- **In place:** the cleaned file stays in the same folder with the same name. The original, metadata included, goes to the **Trash** so you can recover it if needed.
- **No re-encoding:** streams are copied bit-for-bit, so quality is identical and it takes seconds.
- **Formats:** `.mov`, `.mp4`, `.m4v`, `.avi`.
- **No dependencies:** pure Swift + AVFoundation. No ffmpeg, no network access.

## What gets removed

| Format | Removed | Kept |
| --- | --- | --- |
| MOV / MP4 / M4V | Container metadata (title, GPS location, camera make/model, software, dates…), track-level metadata, timed-metadata tracks (e.g. iPhone per-frame GPS), subtitle/chapter tracks | Video and audio tracks, rotation |
| AVI | `LIST INFO`, `IDIT` (recording date), `strd` (camera/EXIF data), `strn` (stream names), maker-note lists (e.g. Nikon `ncdt`), `JUNK` payloads | `movi` (audio/video data), `idx1`/OpenDML indexes, stream headers |
| All | Extended attributes: Finder tags, quarantine, “Where from” | — |

**How AVI works:** AVFoundation can't read AVI, so the app walks the RIFF tree itself and overwrites every non-essential chunk with a zero-filled `JUNK` chunk **of the same size**. Nothing moves, so all indexes and offsets stay valid and playback is unaffected.

## Install

1. Download `MetadataEraser-x.y.z.dmg` from [Releases](../../releases).
2. Open it and drag **Metadata Eraser** to **Applications**.
3. The app is ad-hoc signed (not notarised). The first time, **right-click → Open**, or allow it in *System Settings → Privacy & Security*.

Requires macOS 15 or later (Apple Silicon or Intel).

## Build from source

```bash
swift test                       # run the tests
./scripts/build-app.sh           # -> build/Metadata Eraser.app (universal)
VERSION=1.0.0 ./scripts/make-dmg.sh   # -> build/MetadataEraser-1.0.0.dmg (branded installer)
```

`make-dmg.sh` drives Finder via AppleScript to lay out the window, so run it from a logged-in session (macOS may ask to allow Terminal to control Finder).

Regenerate the artwork:

```bash
swift scripts/make-icon.swift assets/logo.png && ./scripts/make-icns.sh
```

## Project layout

```
Sources/
  EraserCore/          # the cleaning engine (library, fully tested)
    Eraser.swift         # public API: in-place flow, Trash, xattrs
    QuickTimeEraser.swift# MOV/MP4/M4V via AVFoundation passthrough
    AVIEraser.swift      # RIFF walker for AVI
  MetadataEraser/      # SwiftUI app
Tests/EraserCoreTests/ # generates sample videos full of metadata and checks they come out clean
Resources/             # Info.plist, AppIcon.icns
scripts/               # build-app, make-dmg, icon & DMG background generators
assets/                # logo and screenshots
```

## Limitations

- MKV, WebM and other formats unsupported by AVFoundation are not handled (yet).
- Subtitle and chapter tracks in MOV/MP4 are dropped, only video and audio are kept.
- Metadata *burned into the image* (e.g. a timestamp overlay) obviously can't be removed.

---

## Español

**Metadata Eraser** es una pequeña app nativa para macOS que borra los metadatos de tus vídeos **en su propia carpeta y sin recodificar**.

- Arrastra uno o varios vídeos a la ventana (o pulsa *Elegir archivos…*).
- El archivo limpio se queda en su sitio con el mismo nombre; el original con metadatos va a la **Papelera** por si necesitas recuperarlo.
- Formatos: `.mov`, `.mp4`, `.m4v` y `.avi`.
- Elimina título, ubicación GPS, marca y modelo de cámara, software, fechas, pistas de metadatos (GPS por fotograma del iPhone), datos EXIF de cámaras en AVI y atributos de Finder (etiquetas, cuarentena, «Descargado de»).
- Sin dependencias ni conexión a internet.

**Instalación:** descarga el `.dmg` de [Releases](../../releases), ábrelo y arrastra la app a Aplicaciones. Como no está notarizada, la primera vez haz **clic derecho → Abrir**.

## License

[MIT](LICENSE)
