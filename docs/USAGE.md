# Using DimAway

[Overview](../README.md) · [Guía en español](ES.md) · [Agent mode](#test-agent-mode) · [Remote access](#test-remote-access) · [Max savings](#max-savings) · [Recovery](#recovery)

## Install on Apple Silicon

Requires macOS 14 or newer. Quit DimAway before updating. Choose **one** file from [Releases](https://github.com/Alexmmarin94/dimaway/releases).

- **DimAway.dmg** opens the Finder window where you drag DimAway onto Applications. Leave that window open during first launch to keep the visual guide and **Privacy** shortcut handy.
- **DimAway.zip** contains the same app without a disk image. Double-click the ZIP if needed, then drag the extracted DimAway app into Applications. GitHub’s separate source archive contains code only.

Open DimAway **from Applications**. If Apple says it cannot verify DimAway, click **Done** and double-click **Privacy** in the DMG. If macOS asks whether the “Privacy” Internet Locator can open **System Settings**, click **Open**. This only opens Settings. If you trust the copy you downloaded, find DimAway in **Privacy & Security → Security** and choose **Open Anyway**. If the shortcut is unavailable, open **System Settings → Privacy & Security** manually. Stop if macOS reports damage or malware.

If an older installer is still mounted and the instructions are missing, eject the old DimAway volumes in Finder and reopen the new DMG. From 0.1.11 onward the Finder window includes the release number.

Both downloads are subject to the same macOS first-launch checks on the app. A local signature cannot identify the developer to Apple. Check the release notes for the signing status and consult [Apple’s first-launch guidance](https://support.apple.com/102445) or the [distribution guide](APPLE.md).

<img src="images/Installer.png" width="510" alt="Installer preview with the app, Applications folder and Privacy shortcut">

## Start a session

With three or more displays, scroll inside the display list in Remote access, Agent mode or Settings. The controls stay in place as you scroll to the fourth display and beyond.

**Test for 10 seconds** and **Darken displays** are both available as soon as screens are detected. No test is required. **Duration** controls only **Darken displays**. Choose **Until I return** (default), a preset or a custom time in hours, minutes and seconds. Agent mode starts with a 60-second duration. Each mode remembers its own choice. In Max savings the timer starts when macOS reports display sleep and requests wake at the end. System wake and remote access cannot be guaranteed.

DimAway works alongside your remote client or AI agent. It cannot provide remote access on its own. Darkening the displays leaves the local keyboard and mouse active. Anyone with physical access may restore the picture. Your Mac’s normal lock policy still applies.

## Test Agent mode

Use this mode when a person or agent needs to see and interact with the desktop while the monitors stay dark. DimAway temporarily changes the color output sent to each display. It keeps the desktop clear of black overlays. If macOS cannot confirm the change on every display, DimAway stops and attempts to restore all displays.

1. With someone at the Mac, open a document in TextEdit and connect your remote client. Choose **Agent mode → Test for 10 seconds**. Check each local display, including whether the pointer is visible.
2. Remotely, watch the timer advance and click **Test click**. Check that the counter changes. Wait for the timer to restore the picture. Physical brightness may take a little longer.
3. For a longer session, select **Duration → 1 minute** and click **Darken displays**. Type a few words in TextEdit and double-click one. The local displays should stay dark. If you use an agent, have it read a word from its own screenshot. Its view may differ from the remote client’s.
4. Disconnect and reconnect while someone is at the Mac. Check the picture, pointer and recovery before trying **Until I return**.

<img src="images/AgentActive.png" width="320" alt="Agent mode in progress with the live timer, Test click and Restore displays">

**Emergency exit** — Use the Mac’s keyboard with the KVM set to the Mac. Tap **Esc 5 times in 3 seconds** or press **Control + Shift + Space**. Holding Esc counts once. DimAway reserves plain Esc during Agent mode. Single presses do not reach other applications. You can also click **Restore displays** or reopen DimAway from the Dock.

If you lose the remote connection while away from the Mac, you cannot send a shortcut through that connection. A timer only works while DimAway is running. [Recovery after an interruption](#recovery)

## Test Remote access

1. Check the detected displays. The initial scan reads brightness without changing it. Enable DDC/CI in your monitor's own menu if supported. Keep your KVM on this computer.
2. Select **Test for 10 seconds** beside **Darken displays**. Both actions first cover all screens with opaque black panels. The timer starts once those panels are in place, before any potentially slow brightness requests. Let the timer restore the desktop, then check the results on each row. Hardware restoration can take a little longer. Confirm the original brightness in the monitor menu.
3. Repeat and **press Space** or **double-click anywhere on either display** during the blackout. Either gesture ends the session early.
4. With the Mac nearby, select **Settings → Test → Remote test · 60 sec**. Connect via Chrome Remote Desktop **after** the screens darken. Press Space or double-click inside the remote session, even if it is black. Confirm that you can see and control the desktop before the minute expires. The timer restores the picture if input fails. DimAway cannot distinguish local and remote input. Do not rely on unattended access until you have tested a fresh connection.

The black panels intercept clicks. Apart from Space, keyboard input can still reach applications. Switch to **Agent mode** if your workflow depends on reading screenshots or clicking through apps while the local screens are dark.

## Max savings

Use this experimental mode for jobs that need the Mac awake but can finish without a visible desktop. It asks macOS to put all displays to sleep without sending hardware brightness commands. Stay nearby. Moving the mouse, pressing a key or another app’s activity can wake the displays early. DimAway reports an early wake during timed sessions and leaves them awake. Remote access may drop or fail to reconnect, and macOS may require your password.

## Choose a method for each display

Open **Settings → Compare display methods** for an explanation of all four options. Changes save immediately. Only the affected display is checked again. You can click **Done**, switch methods or start a session while a check runs. A late reply cannot replace a newer selection.

| Method | How it works in Remote access |
| --- | --- |
| Minimum brightness + black (auto, default) | Covers the desktop in black and sets the RGB transfer tables to zero when available. With a valid initial reading, it also lowers brightness using native controls on Apple panels or DDC/CI on eligible external Apple Silicon routes. |
| Alternate HDMI (experimental) | If the brightness query fails to send, try this option. It uses the same visual method as automatic and tests an alternate DDC address on the same display service. Requires two matching readings. |
| Image only | Covers the desktop in black and sets the RGB transfer tables to zero when available. Leaves hardware brightness unchanged. |
| Black overlay | Uses a black, nonactivating window across Spaces. Leaves color output and hardware brightness unchanged. |

Hover over **ⓘ** for a quick explanation or click for the technical result, its impact and a shortcut to that display’s settings. The same Mac may get different results on two displays. These readings come from one setup.

- **MSI MP273A · Brightness 59% → 0% → 59%** means the display reported the original level, the minimum and the restored level. Keep the automatic setting.
- **Samsung C27F390 · Image only · Brightness unchanged** with **DDC/CI send failed** means video works but the Mac could not send the brightness query. DimAway cannot safely restore an unknown level, so it leaves the backlight untouched. Black may look grey. The error alone cannot identify the monitor, port, adapter or KVM as the cause. It does not establish a model-wide limitation.

If available, enable DDC/CI in the monitor menu and select **Scan again**. DimAway tries up to seven read profiles automatically. If **Alternate HDMI** also fails, use **Black overlay** on just that display to skip brightness checks. Only the monitor’s own brightness controls can reduce its backlight in this configuration. No cable changes are needed.

DDC/CI is experimental and uses private macOS APIs. Intel Macs can use visual methods and eligible native Apple brightness. HDMI bridges and KVMs may forward video while blocking or emulating DDC. A zero value can still leave an LCD backlight glowing. DimAway cannot measure emitted light or power. Mirrored displays are treated as the logical screens provided by macOS.

<img src="images/Methods.png" width="340" alt="Four display methods in Settings"> <img src="images/MonitorHelp.png" width="306" alt="A monitor diagnostic explaining why hardware brightness stayed unchanged">

In Agent mode the selected method only determines whether DimAway tries physical brightness. Automatic and Alternate HDMI try it. Image only and Black overlay skip it. All four use the same color adjustment in Agent mode.

## Recovery

Reopen DimAway to retry an interrupted restoration. Reconnect any missing displays through the original ports and retry **Restore displays**. The app preserves unconfirmed settings in `~/Library/Application Support/DimAway/session.json` and blocks new sessions while recovery is pending. If a monitor stops accepting commands, use its physical controls to restore brightness. See the [recovery notes](ES.md#recuperación) before moving the journal.

## Build from source for development

Target macOS 14 or newer. Install Xcode Command Line Tools with Swift 5.9 or newer (`xcode-select --install` if needed). From the repository directory, run

```sh
bash scripts/build.sh --open
```

This creates a locally signed `.build/DimAway.app`. Copy it to Applications if desired. Development builds are not notarized. There are no additional package or service dependencies. The interface follows the system language (Spanish or English).

## Development

[Technical notes](RESEARCH.md) · [Use cases and alternatives](DEMANDA.md) · [Signing and distribution](APPLE.md) (Spanish)

Run `swift test` on macOS or Linux. The tests simulate display interactions, including a real ten-second timer. The macOS workflow also tests gamma and an own-window capture on a disposable hosted Mac when its virtual display supports it. The hardware test is disabled on personal Macs. It never writes hardware brightness or requests sleep. A successful build alone cannot verify DDC, gamma, Spaces, the cursor or remote access.

[MIT](../LICENSE) · [Third-party notices](../THIRD_PARTY_NOTICES.md)
