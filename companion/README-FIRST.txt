Azeroth Aquarium companion (test build)
=======================================

Shows your Azeroth Aquarium tank on your desktop: in a window, and as a Windows screensaver.
It needs the Azeroth Aquarium addon for World of Warcraft: Forever. Log out or type /reload once
with the addon on, and your fish are here.


To install it
-------------
1. Unzip everything: right-click the zip and choose "Extract All".
2. Press Windows+R, type %LOCALAPPDATA% and press Enter.
   Open Programs or create a folder named Programs if it is missing.
   To keep two copies, choose a separate empty folder for each.
3. Quit any running copy from the tray icon. Close any screensaver settings windows.
4. Move the AzerothAquarium folder into the chosen folder. The default location is
   %LOCALAPPDATA%\Programs\AzerothAquarium
5. Open the folder you moved and start AzerothAquarium.exe.

It needs no administrator rights. It does need a folder it may write to, for the screensaver,
so do not put it in Program Files or in the WoW folder.


The first time, Windows warns you
---------------------------------
This is a test build, and it is not signed. So Windows says "Windows protected your PC" and calls
the publisher unknown. If you got the zip from
https://github.com/Zanzagar/azeroth-aquarium/releases
and want to go on, click "More info" and then "Run anyway".

Where Smart App Control is on, Windows blocks apps that are not signed and offers no such button.
Then this build is not for that PC.


The tank, and its status
------------------------
The window shows your tank as it was at your last logout or /reload. Closing the window hides it.
The gold fish among the icons at the clock brings it back, and has Status and Quit.

Before editing settings.json, use Quit in each viewer's tray menu. Close all Status and tank
windows, including any opened from screensaver settings. Close screensaver settings too.
For a newer settings file, update Spyglass instead of changing its version.
In a new file, omit "v" or use the number 1, without quotes.
Spyglass replaces the complete file in one step. If an external editor changes or deletes it
between the final read and the rename, Spyglass can overwrite the change or recreate the file.


The screensaver
---------------
In Status, press "Use as screensaver". Windows' own dialog opens with Azeroth Aquarium chosen: set
how long to wait, and press OK. A key, a click or the mouse ends the screensaver. The small preview
in Windows' dialog stays blank in this version.


To update it
------------
Quit the app (the gold fish, Quit). Move the new AzerothAquarium folder over the old one and let
Windows replace the files. Then start AzerothAquarium.exe once, and the screensaver follows.


To remove it
------------
Quit all running copies using the tray icon and close any screensaver settings windows.
Start AzerothAquarium.exe in the folder you want to remove.
In Status, press "Remove screensaver". Wait for the result before deleting files.
If screensaver removal reports an error, stop. Leave all files in place and retry removal
after resolving the error.
If the app cannot verify the path, check Screen Saver Settings in Windows.
Choose (None) and click OK only if the selection belongs to this copy.
If you use another copy or are unsure, leave the selection unchanged.
Quit the app from the tray. Return to the folder you started it from.

Do not delete the shared data folder as part of removing the app, even if you installed it there.
If you installed elsewhere, check the app folder first.
Delete that folder only if it contains just this copy of the app.
In the shared data folder or any mixed folder, remove only this copy's installed files listed
in the zip. Leave all other files in place.

All copies share your settings and the last saved tank.
Only if this was your last copy, you can also remove settings.json and last-good.json from
%LOCALAPPDATA%\AzerothAquarium


What it does not do
-------------------
It reads your save and never changes it. It writes nothing in the WoW folder, never touches the
running game, uses no network, and does not start with Windows.

Not affiliated with or endorsed by Blizzard Entertainment.
World of Warcraft is a trademark of Blizzard Entertainment, Inc.

The app is free software under the MIT licence: LICENSE-AzerothAquarium.txt in its folder. The other
LICENSE files there belong to the parts that others made.
