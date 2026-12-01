# Autoklikker

Minecraft Java. Windows. Stand AFK at XP farm. It clicks. You get XP.

## Use
1. In Minecraft: press **F3+P** (no pause when tabbed out).
2. Aim at the mobs in the farm.
3. Double-click `start-autoklikker.bat`.
4. **Page Up** = start/pause. **Page Down** = quit.

After Page Up: wait 5 s, then first click. Window shows every click.

Default: click, 0.7 s, click, 20 s, repeat.

Other pattern:
```bat
start-autoklikker.bat -Pauses 0.7,10
start-autoklikker.bat -Pauses 5
start-autoklikker.bat -NoBackground
```

Not clicking? Window prints which window was focused. Open an issue with that line.

## What it does
- Clicks only in the Minecraft window. Also when you tab out.
- Works with any Java launcher (official, CurseForge, Prism, Lunar ...).
- No install. Just PowerShell.

## Safe?
- No network.
- No files read/written.
- No admin.
- No keylogger. Only checks Page Up/Page Down.
- `Bypass` in `.bat` only applies to this run.

## Allowed?
- Singleplayer: yes.
- Realms/friends' server: ask the owner.
- Big servers (e.g. [Hypixel](https://support.hypixel.net/hc/en-us/articles/6472550754962/)): often banned. Read the rules.

## License
MIT
