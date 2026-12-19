# DimAway

**Darken displays for remote access or put them to sleep while your Mac keeps working.**

[Guía de uso en español](docs/ES.md) · [Technical notes and research](docs/RESEARCH.md)

DimAway is a native macOS app for leaving background work running while your displays are dark. Everything runs locally.

- **Remote access** is selected on launch. It keeps video active and checks each display separately. Press Space or double-click to return.
- **Agent mode** darkens physical outputs while leaving the desktop available to remote clients and agents. **Tap Esc 5 times in 3 seconds** to restore the displays, even if the remote connection drops. Use the Mac’s keyboard with the KVM set to the Mac. **Control + Shift + Space** and **Restore displays** are alternatives. Plain Esc is reserved during the session. Space and double-click still work in apps. [Agent mode test guide](docs/AGENT.md).
- **Max savings** requests display sleep across all displays while holding an idle system sleep assertion. It bypasses monitor brightness controls. Stay near the Mac. A key, mouse movement or an app can wake displays early. DimAway reports an early wake during timed sessions and does not put them back to sleep. **Chrome Remote Desktop may lose access and macOS may lock.**

<img src="docs/images/AgentMode.png" width="300" alt="Agent mode showing the emergency shortcut before starting"> <img src="docs/images/AgentActive.png" width="300" alt="Active session showing the emergency shortcut and Restore displays">

*macOS previews with simulated monitor readings.*

**Compatibility** — In a Mac mini test with Chrome Remote Desktop, Agent mode kept the remote desktop visible while the local screens went dark. Remote access also darkened the remote view. Results depend on the display and client. Test with someone at the Mac first. A dark screen is not a security lock. In Remote access mode, apart from Space, keyboard events can still reach applications. Remote access intercepts clicks during blackout, which may affect mouse-driven agents. System security policies, manual sleep, a closed laptop lid or a remote client intercepting clicks can still interrupt access.

## Install on Apple Silicon

Requires macOS 14 or newer. Quit DimAway before updating. Choose **one** file from [Releases](https://github.com/Alexmmarin94/dimaway/releases).

- **DimAway.dmg** opens the Finder window where you drag DimAway onto Applications. Leave that window open during first launch to keep the visual guide and **Privacy** shortcut handy.
- **DimAway.zip** contains the same app without a disk image. Double-click the ZIP if needed, then drag the extracted DimAway app into Applications. GitHub’s separate source archive contains code only.

Open DimAway **from Applications**. If Apple says it cannot verify DimAway, click **Done** and double-click **Privacy** in the DMG. If macOS asks whether the “Privacy” Internet Locator can open **System Settings**, click **Open**. This only opens Settings. If you trust the copy you downloaded, find DimAway in **Privacy & Security → Security** and choose **Open Anyway**. If the shortcut is unavailable, open **System Settings → Privacy & Security** manually. Stop if macOS reports damage or malware.

If an older installer is still mounted and the instructions are missing, eject the old DimAway volumes in Finder and reopen the new DMG. From 0.1.11 onward the Finder window includes the release number.

Both downloads are subject to the same macOS first-launch checks on the app. A local signature cannot identify the developer to Apple. Check the release notes for the signing status and consult [Apple’s first-launch guidance](https://support.apple.com/102445) or the [distribution guide](docs/APPLE.md).

<img src="docs/images/Installer.png" width="510" alt="Installer preview with the app, Applications folder and Privacy shortcut">

## Build from source for development

Target macOS 14 or newer. Install Xcode Command Line Tools with Swift 5.9 or newer (`xcode-select --install` if needed). From the repository directory, run

```sh
bash scripts/build.sh --open
```

This creates a locally signed `.build/DimAway.app`. Copy it to Applications if desired. Development builds are not notarized. There are no additional package or service dependencies. The interface follows the system language (Spanish or English).

## Start a session

With three or more displays, scroll inside the display list in Remote access, Agent mode or Settings. The controls stay in place as you scroll to the fourth display and beyond.

**Test for 10 seconds** and **Darken displays** are both available as soon as screens are detected. No test is required. **Duration** controls only **Darken displays**. Choose **Until I return** (default), a preset or a custom time in hours, minutes and seconds. Agent mode starts with a 60-second duration. Each mode remembers its own choice. In Max savings the timer starts when macOS reports display sleep and requests wake at the end. System wake and remote access cannot be guaranteed.

## Test Remote access

1. Check the detected displays. The initial scan reads brightness without changing it. Enable DDC/CI in your monitor's own menu if supported. Keep your KVM on this computer.
2. Select **Test for 10 seconds** beside **Darken displays**. Both actions first cover all screens with opaque black panels. The timer starts once those panels are in place, before any potentially slow brightness requests. Let the timer restore the desktop, then check the results on each row. Hardware restoration can take a little longer. Confirm the original brightness in the monitor menu.
3. Repeat and **press Space** or **double-click anywhere on either display** during the blackout. Either gesture ends the session early.
4. With the Mac nearby, select **Settings → Test → Remote test · 60 sec**. Connect via Chrome Remote Desktop **after** the screens darken. Press Space or double-click inside the remote session, even if it is black. Confirm that you can see and control the desktop before the minute expires. The timer restores the picture if input fails. DimAway cannot distinguish local and remote input. Do not rely on unattended access until you have tested a fresh connection.

## Choose a method for each display

Open **Settings → Compare display methods** for an explanation of all four options. Changes save immediately. Only the affected display is checked again. You can click **Done**, switch methods or start a session while a check runs. A late reply cannot replace a newer selection.

| Mode | Output | Hardware brightness |
| --- | --- | --- |
| Minimum brightness + black (auto, default) | Black overlay plus zero RGB transfer tables when available | Tries native brightness on Apple panels, then DDC/CI on eligible external Apple Silicon routes. Requires a valid initial reading. |
| Alternate HDMI (experimental) | Same as automatic | Tries the alternate DDC address on the same display service. Requires two matching readings. Use only on a display with a failed send. |
| Image only | Black overlay plus zero RGB transfer tables when available | Unchanged |
| Black overlay | Black, nonactivating window across Spaces | Unchanged |

Hover over **ⓘ** for a quick explanation or click for the technical result, its impact and a shortcut to that display’s settings. The same Mac may get different results on two displays. For example, on one setup:

- **MSI MP273A · Brightness 59% → 0% → 59%** means the display reported the original level, the minimum and the restored level. Keep the automatic setting.
- **Samsung C27F390 · Image only · Brightness unchanged** with **DDC/CI send failed** means video works but the Mac could not send the brightness query. DimAway cannot safely restore an unknown level, so it leaves the backlight untouched. Black may look grey. The error alone cannot identify the monitor, port, adapter or KVM as the cause. It does not establish a model-wide limitation.

If available, enable DDC/CI in the monitor menu and select **Scan again**. DimAway tries up to seven read profiles automatically. If **Alternate HDMI** also fails, use **Black overlay** on just that display to skip brightness checks. Only the monitor’s own brightness controls can reduce its backlight in this configuration. No cable changes are needed.

DDC/CI is experimental and uses private macOS APIs. Intel Macs can use visual methods and eligible native Apple brightness. HDMI bridges and KVMs may forward video while blocking or emulating DDC. A zero value can still leave an LCD backlight glowing. DimAway cannot measure emitted light or power. Mirrored displays are treated as the logical screens provided by macOS.

## Recovery

Reopen DimAway to retry an interrupted restoration. Reconnect any missing displays through the original ports and retry **Restore displays**. The app preserves unconfirmed settings in `~/Library/Application Support/DimAway/session.json` and blocks new sessions while recovery is pending. If a monitor stops accepting commands, use its physical controls to restore brightness. See the [recovery notes](docs/ES.md#recuperación) before moving the journal.

## Development

Run `swift test` on macOS or Linux. The tests simulate display interactions, including a real ten-second timer. The macOS workflow also tests gamma and an own-window capture on a disposable hosted Mac when its virtual display supports it. The hardware test is disabled on personal Macs. It never writes hardware brightness or requests sleep. A successful build alone cannot verify DDC, gamma, Spaces, the cursor or remote access.

[MIT](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)
