<h1 align="center"><img src="Resources/DimAway.png" width="48" alt="" align="absmiddle"> DimAway</h1>

<p align="center"><strong>Let your AI agent work through the night without lighting up the room.</strong></p>

DimAway is a free, open-source macOS app built for people who leave a **Mac mini** running. It darkens your monitors while your Mac stays awake. In **Agent mode**, compatible AI agents and remote desktop clients can still see and use the desktop.

![Agent mode illustrated. Two monitors on a Mac mini go dark while a checklist continues to update on the remote laptop.](docs/images/AgentDemo.svg)

<p align="center">
  <strong><a href="https://github.com/Alexmmarin94/dimaway/releases/download/v0.1.11/DimAway.dmg">Download for Mac</a></strong> ·
  <a href="https://github.com/Alexmmarin94/dimaway/releases">Releases</a> ·
  <a href="docs/ES.md">Español</a>
</p>
<p align="center">Apple Silicon · macOS 14+ · English and Spanish · No account required
</p>

## Why Agent mode?

Imagine an agent testing a checkout flow in your browser. It needs to read the page, fill in fields and click through the steps. A black window can cover the very page it needs to see. Putting the displays to sleep can interrupt a remote connection.

**Agent mode darkens the picture sent to the monitors while leaving your windows in place.** In a test on a Mac mini with two monitors, both went dark while the desktop stayed visible in Chrome Remote Desktop. A remote double-click still worked without bringing the local picture back.

## Which mode fits your task?

| Mode | When to use it |
| --- | --- |
| **Agent mode** | Use apps remotely or let an agent browse while the monitors stay dark. Space and double-click work in apps. To restore the picture, tap **Esc 5 times in 3 seconds**. |
| **Remote access** | Leave a build running and check it later. The remote view may be black too. Press **Space** or **double-click** to restore both views. |
| **Max savings** | Stay nearby while a video exports. DimAway asks macOS to put the displays to sleep. Remote access may drop and macOS may lock. |

<p align="center">
  <a href="docs/images/AgentMode.png"><img src="docs/images/AgentMode.png" width="31%" align="top" alt="Agent mode with a one-minute timer and the emergency shortcut"></a>
  <a href="docs/images/RemoteAccess.png"><img src="docs/images/RemoteAccess.png" width="31%" align="top" alt="Remote access with two detected monitors and their brightness results"></a>
  <a href="docs/images/MaxSavings.png"><img src="docs/images/MaxSavings.png" width="31%" align="top" alt="Max savings with the warning about losing remote access"></a>
</p>
<p align="center"><em>DimAway on macOS with sample display readings. Select a screenshot to enlarge it.</em></p>

## One Mac, several monitors

DimAway detects your displays and checks each one separately. On supported monitors it lowers the actual brightness and restores it when you return. If a monitor, adapter or KVM blocks brightness control, DimAway tells you which screen may still glow. Click **ⓘ** beside that screen to see why.

You can set a different duration for each mode, from a quick break to a full night. DimAway runs locally and works alongside the agent or remote desktop app you already use. It doesn’t record your screen or lock your Mac.

## Try the 10-second test

1. Open the [DMG](https://github.com/Alexmmarin94/dimaway/releases/download/v0.1.11/DimAway.dmg), drag DimAway to **Applications** and open it there. The current build is locally signed and Apple hasn’t notarized it. [First launch help](docs/USAGE.md#install-on-apple-silicon)
2. Connect your remote desktop client while you’re near the Mac. Switch from **Remote access** to **Agent mode** and click **Test for 10 seconds**.
3. Check that the monitors go dark. In the remote window, click **Test click** and watch the count change. The picture should return on its own after ten seconds.

**Before leaving the Mac unattended**, check that your agent can still read its own screenshots and that you can reconnect. Results depend on the displays and capture method. Use a timer until you’ve tested both. [Agent mode and emergency exit](docs/USAGE.md#test-agent-mode)

## Guides

[Using DimAway](docs/USAGE.md) · [Guía en español](docs/ES.md) · [Monitor settings](docs/USAGE.md#choose-a-method-for-each-display) · [Recovery](docs/USAGE.md#recovery) · [Build from source](docs/USAGE.md#build-from-source-for-development)

[MIT license](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)
