# Screen Mirroring Hotkey for Mac

Press **Shift + Command + ,** (comma) to start mirroring your Mac's screen to another device. Press it again to stop.

It works with whatever shows up in your Mac's **Screen Mirroring** list: an **iPad**, an **Apple TV**, an **AirPlay-compatible smart TV**, or **another Mac**.

Normally that takes three clicks: Control Centre, then Screen Mirroring, then the device. This does those clicks for you, from any app.

> ⚠️ **Two things to know before you start**
>
> 1. **It does not work while an app is in full screen.** For example, if you are watching YouTube in full screen, or have a window in its own full-screen space, nothing will happen. This is because the menu bar is hidden in full screen, so the shortcut cannot reach Control Centre. Leave full screen first (press Esc, or move the mouse to the top of the screen and click the green button), then press the shortcut.
> 2. **You must give the app full Accessibility access, the "everything" option.** When macOS asks how much access to allow, choose full access, not "Choose Apps" or any limited option. The limited option will look like it worked, but the shortcut will fail, because macOS's own tool for clicking menus (System Events) checks for full access. Step 3 below shows where this is.

## What you need

- A Mac running **macOS 27** (it was built and tested on macOS 27.3). Apple moves the menu bar around between versions, so older versions may not work.
- **One device to mirror to**, switched on, awake and nearby:
  - an **iPad** must be signed in to the **same Apple Account** as your Mac, with Wi-Fi and Bluetooth on;
  - an **Apple TV**, **AirPlay TV** or **another Mac** must be on the **same Wi-Fi network** as your Mac. (For another Mac, turn on AirPlay Receiver on that Mac in System Settings > General > AirDrop & Handoff.)
- **Control Centre showing in your menu bar** (it is by default: the icon with two little switches, top right).
- Apple's free developer tools, which give your Mac the tools to build the two small apps. Step 1 installs them.

> **Only one device can be in the list.** The shortcut picks the device by being the only one in the Screen Mirroring list. If you have more than one (say an iPad *and* an Apple TV nearby), it stops and tells you, rather than guessing which one you meant. To check, click Control Centre > Screen Mirroring and see what is listed.

**Tested so far with an iPad only.** Apple TVs, AirPlay TVs and Macs appear in the same list and are clicked in exactly the same way, so they should work too, but they have not been tried yet. If you try one, opening an issue to say whether it worked would help others.

**Tip for Apple TVs and AirPlay TVs:** the first time you mirror to one, it may show a code on the TV for you to type in on your Mac. The shortcut cannot type that code for you, so connect by hand once first (Control Centre > Screen Mirroring > your TV). After that, the shortcut can do it.

## How it works (in plain terms)

There are two small apps:

- **Mirror Screen** does the work. When it opens, it clicks Control Centre, then Screen Mirroring, then your device, then closes Control Centre. If you are already mirroring, the same click disconnects it. It finds each button by its name rather than its position on screen, so it still works if your menu bar icons move.
- **Mirror Screen Hotkey** sits quietly in the background, starts when you log in, and listens for Shift + Command + ,. When you press it, it opens Mirror Screen. It needs no permissions.

If anything goes wrong, a message pops up saying exactly which step failed. It never fails silently.

## Setup

You will type a few commands into **Terminal** (in Applications > Utilities, or search for it with Command + Space). Copy each grey box, paste it into Terminal, and press Return.

### Step 1: Install Apple's developer tools

```
xcode-select --install
```

A window will pop up. Click **Install** and wait for it to finish (a few minutes). If it says the tools are already installed, that is fine, move on.

### Step 2: Download this project and build the apps

```
cd ~ && git clone https://github.com/troidlovesclaude/mac-screen-mirror-hotkey.git && cd mac-screen-mirror-hotkey
./build-app.sh
./build-hotkey.sh
```

This puts a folder called `mac-screen-mirror-hotkey` in your home folder and builds both apps inside it. **Keep the folder where it is.** The hotkey helper looks for Mirror Screen in that folder, and starts from there each time you log in.

You should see `Built: ...` and then `Installed and started: ...`.

### Step 3: Give Mirror Screen full Accessibility access

Mirror Screen needs permission to click things on screen for you.

1. Open **System Settings > Privacy & Security > Accessibility**.
2. Click the **+** button at the bottom of the list (you may need to enter your Mac password).
3. Go to your home folder > `mac-screen-mirror-hotkey`, choose **Mirror Screen**, and click **Open**.
4. Make sure its switch is **on**.
5. If macOS asks how much access to give, choose **full access (everything)**. Do **not** choose "Choose Apps" or any limited option, because the shortcut will not work with it.

You can also simply press the shortcut once: macOS will ask for permission and take you to the same place.

### Step 4: Try it

Make sure no app is in full screen, then press **Shift + Command + ,**. After a couple of seconds your Mac should start mirroring to your device. Press it again to stop.

## If something goes wrong

| What you see | What to do |
|---|---|
| Nothing happens at all | Check you are not in full screen. Then check the helper is running: `launchctl list \| grep screen-mirror` should print a line. If it doesn't, run `./build-hotkey.sh` again. |
| "The menu bar could not be read" | Mirror Screen does not have Accessibility access, or only has limited access. Redo Step 3 and choose full access. |
| "No screen mirroring device is listed" | Wake the device and keep it close. An iPad must be on the same Apple Account with Wi-Fi and Bluetooth on; a TV or Mac must be on the same Wi-Fi network. |
| "More than one screen mirroring device is listed" | More than one device is showing in the Screen Mirroring list. The shortcut only works when there is exactly one. Switch off or move away the ones you don't want. |
| "The Control Centre icon was not found" | Go to System Settings > Control Centre and set Control Centre to show in the menu bar. |
| "Shift+Command+, could not be registered" | Another app already uses that shortcut. Quit or change that app's shortcut, then run `./build-hotkey.sh` again. |
| A TV asks for a code | Connect by hand once (see the tip above), then use the shortcut. |

To see exactly which step fails, you can run the script directly from Terminal:

```
osascript ~/mac-screen-mirror-hotkey/mirror-screen.applescript
```

**If you rebuild Mirror Screen** (by running `./build-app.sh` again), macOS treats it as a new app. Go back to Step 3, remove the old Mirror Screen from the list with the **−** button, and add it again.

## Uninstall

```
launchctl bootout gui/$(id -u)/local.screen-mirror.hotkey
rm ~/Library/LaunchAgents/local.screen-mirror.hotkey.plist
rm -rf ~/mac-screen-mirror-hotkey
```

Then remove Mirror Screen from System Settings > Privacy & Security > Accessibility.

## Files

| File | What it is |
|---|---|
| `mirror-screen.applescript` | The steps that click through Control Centre |
| `build-app.sh` | Turns the script into the Mirror Screen app |
| `hotkey/main.swift` | The background helper that listens for the shortcut |
| `build-hotkey.sh` | Builds the helper and sets it to start when you log in |

## Licence

MIT. See [LICENSE](LICENSE).
