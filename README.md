# Autoklikker

A simple autoclicker for **Minecraft Java** on **Windows**.
Made for standing AFK at XP farms: it clicks for you, you get the XP.

No install. No account. Just download and double-click.

## Download

1. **[Click here to download Autoklikker](https://github.com/Shreeew/Autoklikker/archive/refs/heads/main.zip)** (a ZIP file).
2. Open your **Downloads** folder.
3. **Right-click** the ZIP file and choose **Extract All...**, then **Extract**.
4. Open the new folder and **double-click `start-autoklikker.bat`**.

The Autoklikker window opens.

> **Windows shows a warning?** That is normal for files from the internet.
> If it says "Windows protected your PC", click **More info**, then **Run anyway**.
> If it asks "Do you want to run this file?", click **Run**.

## How to use

1. Start Minecraft and join your world.
2. In the game, press **F3 + P**. Now the game keeps running when you click on another window.
3. Stand at your XP farm and look at the mobs.
4. In Autoklikker, press **Start** (or **Page Up** on your keyboard).
5. The first click comes after **5 seconds**. Then it keeps clicking.
6. Press **Page Down** to stop.

You can go to other windows. It still clicks in Minecraft.

## Settings

| Setting | What it does | Default |
|---|---|---|
| Clicks in a row | How many clicks each round (1 = single, 2 = double ...) | 2 |
| Time between clicks in a row | Pause between those clicks | 0.7 s |
| Wait between rounds | Pause before the next round | 20 s |
| Random variation | Makes each pause a little different | Off (±0.2 s) |
| Stop automatically after | Stops after some minutes or clicks | Off |
| Hotkeys | Click the button, then press the key you want (mouse side buttons work too) | Page Up / Page Down |
| Click in background | Clicks even when Minecraft is not the active window | On |
| Keep window on top | Autoklikker stays above other windows | Off |

Your settings are saved, so they are the same next time.

## Is it safe?

- No internet. It does not download or send anything.
- No admin needed.
- It only clicks in the Minecraft window.
- It only listens to your two hotkeys. It does not save what you type.
- It only writes one file: `autoklikker-settings.json` (your settings), in the same folder.
- All the code is in `autoklikker.ps1`, so anyone can read it.

## Is it allowed?

- **Singleplayer:** yes.
- **Realms or a friend's server:** ask the owner first.
- **Big servers** (like [Hypixel](https://support.hypixel.net/hc/en-us/articles/6472550754962/)): often **not allowed**. You can get banned. Read the server rules.

## Problems?

- **It does not click:** check that Autoklikker says "Minecraft found". Press F3 + P in the game.
- **Nothing happens when I double-click:** make sure you extracted the ZIP first (step 3).
- Still stuck? [Open an issue](https://github.com/Shreeew/Autoklikker/issues).

## License

MIT
