# DimAway

**Darken displays for remote access or put them to sleep while your Mac keeps working.**

[Guía de uso en español](docs/ES.md) · [Technical notes and research](docs/RESEARCH.md)

DimAway is a native macOS prototype for leaving background work running while your displays are dark. Everything runs locally.

- **Remote access** is selected on launch. It keeps video active and checks each display separately. Press Space or double-click to return.
- **Max savings** requests display sleep across all displays while holding an idle system sleep assertion. It bypasses monitor brightness controls. Use the 20-second test with the Mac within reach. Once macOS reports both sleep and wake, the next run lasts until wake. A key or mouse movement can wake displays. **Chrome Remote Desktop may lose access and macOS may lock.**

**Status** — Hardware validation is pending. Start with someone at the Mac. A dark screen is not a security lock. In Remote access mode, apart from Space, keyboard events can still reach applications. DimAway intercepts clicks during blackout, which may affect mouse-driven agents. System security policies, manual sleep, a closed laptop lid or a remote client intercepting clicks can still interrupt access.

## Install on Apple Silicon

Open **DimAway.dmg** from [Releases](https://github.com/Alexmmarin94/dimaway/releases), drag DimAway into Applications and open it there. Requires macOS 14 or newer. This preview uses an ad hoc signature and is not notarized. macOS may block it on first launch. See [Apple’s guidance](https://support.apple.com/102445).

## Build from source for development

Target macOS 14 or newer. Install Xcode Command Line Tools with Swift 5.9 or newer (`xcode-select --install` if needed). From the repository directory, run

```sh
bash scripts/build.sh --open
```

This creates a locally signed `.build/DimAway.app`. Copy it to Applications if desired. The prototype is not notarized. There are no additional package or service dependencies. The interface follows the system language (Spanish or English).

## Test Remote access

1. Check the detected displays. The initial scan reads brightness without changing it. Enable DDC/CI in your monitor's own menu if supported. Keep your KVM on this computer.
2. Select **Test for 10 seconds**. Let the timer restore the desktop, then check the results on each row. Hardware restoration can take a little longer. Confirm the original brightness in the monitor menu.
3. Repeat and **press Space** or **double-click anywhere on either display** during the blackout. This enables **Darken displays** for the current setup. DimAway remembers a successful trial on relaunch when displays are uniquely identified and their settings match. To repeat a trial, open Settings.
4. With the Mac nearby, select **Settings → Test → Remote test · 60 sec**. Connect via Chrome Remote Desktop **after** the screens darken. Press Space or double-click inside the remote session, even if it is black. Confirm that you can see and control the desktop before the minute expires. The timer restores the picture if input fails. DimAway cannot distinguish local and remote input. Do not rely on unattended access until you have tested a fresh connection.

## Choose a method for each display

| Mode | Output | Hardware brightness |
| --- | --- | --- |
| Minimum brightness + black (auto, default) | Zero RGB transfer tables with an overlay fallback | Tries native brightness on Apple panels, then DDC/CI on eligible external Apple Silicon routes. Requires a valid initial reading. |
| Alternate HDMI (experimental) | Same as automatic | Tries the alternate DDC address on the same display service. Requires two matching readings. Use only on a display with a failed send. |
| Image only | Zero transfer tables, otherwise overlay | Unchanged |
| Black overlay | Black, nonactivating window across Spaces | Unchanged |

A result like **Brightness 65% → 0% → 65%** shows the confirmed initial, minimum and restored levels. **Image only** leaves hardware brightness alone. Check DDC/CI in the monitor menu if available and click **Scan again**. DimAway tries up to seven read profiles automatically, with no cable changes.

DDC/CI is experimental and uses private macOS APIs. Intel Macs can use visual methods and eligible native Apple brightness. HDMI bridges and KVMs may forward video while blocking or emulating DDC. A zero value can still leave an LCD backlight glowing. DimAway cannot measure emitted light or power. Mirrored displays are treated as the logical screens provided by macOS.

## Recovery

Reopen DimAway to retry an interrupted restoration. Reconnect any missing displays through the original ports and retry **Restore displays**. The app preserves unconfirmed settings in `~/Library/Application Support/DimAway/session.json` and blocks new sessions while recovery is pending. If a monitor stops accepting commands, use its physical controls to restore brightness. See the [recovery notes](docs/ES.md#recuperación) before moving the journal.

## Development

Run `swift test` on macOS or Linux. The tests simulate display interactions, including a real ten-second timer. The macOS workflow builds and packages the app without changing runner displays. A successful build alone cannot verify DDC, gamma, Spaces, the cursor or remote access.

[MIT](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)
