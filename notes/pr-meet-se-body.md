# feat(meetse): Meet SE camera support with autoframing and View Mode

## What and why

Adds OBSBOT Meet SE support on firmware 4.6.3.2, which requires different
control paths from other Meet and Tiny cameras:

- **Autoframing enable** skips the `cameraSetMediaModeU(AutoFrame)`
  preamble — on 4.6.3.2 it resets camera state and prevents tracking
  from enabling
- **Autoframing disable** uses `cameraSetMediaModeU(Normal)`; the SDK
  return value is ignored (camera responds correctly despite the
  category mismatch)
- **Tracking state** is read from `gesture_para.gesture_auto_frame`
  instead of `aiMode` (always 0 on Meet SE)
- **View Mode** selector (Group / Upper Body / Close-up) and hardware
  mirror toggle in the tracking panel; `framing_sub_mode` persisted to
  config
- Meet 2 deliberately excluded — its implementation depends on the
  MediaMode preamble that SE firmware rejects

The Meet SE status channel is dead (status cmd 63 fails to parse), so the
series introduces a commanded-state contract: the app treats its own
commands as the state of record. Polls are telemetry-only; UI state is
seeded from config and changed only by user actions. Zoom and FOV are
mutually exclusive; connect/reconnect/minimize command nothing; tracking-
off restore re-asserts only the active control; FOV needs a two-stage
assert (firmware swallows the first set after a mode switch).

One fix is shared with other cameras: `ai_sub_mode` is persisted only for
the Tiny 2 family. Non-Tiny2 cameras report the 0xFF sentinel, which was
saved unconditionally and rejected by the config loader on next launch
(raising the "ai_sub_mode must be between 0 and 5" recovery prompt).

All Meet SE paths are gated behind `isMeetSE()`; non-SE devices keep
exact upstream behavior.

## Testing

- Camera: OBSBOT Meet SE, firmware 4.6.3.2
- Verified: autoframing enable/disable, View Mode switching, checkbox
  stability across restarts, config persistence, reconnect behavior
- Builds clean on Ubuntu 24.04 (CI) and in the fedora:44 container

## Screenshots

<!-- TODO: attach tracking panel showing the View Mode selector -->

## Notes for reviewers

- Single commit; the full fix history was squashed for review ease.
  The upstream-collision detail worth knowing: `hasMeetSECapabilities()`
  coexists with `hasGimbal()` from #81 — Meet SE is non-gimbal, so the
  zoom-locks-while-tracking rule from that PR applies to it as intended.
- If #83/#84-style changes land first, the branch rebases cleanly
  (verified against v1.4.0).
