# Local notes (fork-only, never part of upstream PRs)

## Parked WIP: preview JPEG frame repair (from dropped stash)

**Recovered from**: stash `b91b54f3f7e98d80875365e9fecc2436d81e6294`
(dropped 2026-12-15; full patch preserved in `notes/stash-v4l2-jpeg-repair.patch`)

### The issue

`FilterPreviewWidget::updateVideoFrame()` silently drops any frame whose
decode fails — current code (as of upstream v1.4.0):

```cpp
QImage image = copy.toImage();
if (image.isNull()) {
    return;   // preview freezes on that frame; no log, no repair attempt
}
```

Suspected trigger: truncated MJPEG frames from V4L2 capture (buffers read
mid-frame → missing EOI marker `0xFF 0xD9`). Symptom: preview freezes or
goes blank while the camera itself is healthy. SDK-mode streams may never
hit this — the WIP dates from the v4l2-fallback era.

### Gist of the parked fix (never tested to completion)

In `FilterPreviewWidget::updateVideoFrame()`, when `toImage()` returns
null, repair and retry:

1. Map the frame, read raw bytes
2. Verify JPEG SOI marker (`0xFF 0xD8`) — bail if not JPEG
3. Copy to a `QByteArray`; check for EOI (`0xFF 0xD9`) at the end
4. If missing: chop trailing zero/garbage bytes, append proper EOI
5. Retry with `QImage::loadFromData(jpegData, "JPEG")`

Adds `repairAndConvertJpegFrame()` to `FilterPreviewWidget` (+~70 lines,
h + cpp) — full implementation in the patch file. Upstream has nothing
like it; PR #80 touched this file for unrelated GL-shutdown fixes.

### If the symptom ever comes back

```
git stash apply b91b54f3f7e98d80875365e9fecc2436d81e6294
# or, after gc prunes the object:
git apply notes/stash-v4l2-jpeg-repair.patch
```

Re-apply on a fresh branch off current main; the patch predates upstream's
FilterPreviewWidget changes, so expect minor context drift.

## Same stash, second piece: uninstall.sh ~/bin layout rework

Reworks `uninstall.sh` for the local `~/bin` install layout:
- removes SDK library (`libdev.so*`) from `~/.local/lib`
- removes `.bin` backup binaries (wrapper-script era leftovers)
- prompts before deleting `$HOME/Pictures/obsbot-control` snapshots
- drops the old hicolor icon path

Complements `build-and-install.sh` (which installs to `~/bin`). If the
container install flow becomes the everyday default, this is worth
committing properly rather than re-deriving.

## Branch layout

- `main` — personal integration branch: full 7-commit Meet SE history +
  merge + this local tooling. Pushed to `nzwulfin`, never PR'd as-is.
- `feat/meet-se` — single-commit PR branch off upstream `main`
  (`aaronsb/obsbot-camera-control`), build-validated, ready for review.
- Upstream remote: `origin`; fork remote: `fork`.
