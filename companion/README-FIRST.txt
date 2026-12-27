Azeroth Aquarium companion (test build)
=======================================

Shows your Azeroth Aquarium tank on your desktop: in a window, and as a Windows screensaver.
It needs the Azeroth Aquarium addon for World of Warcraft: Forever. Log out or type /reload once
with the addon on, and your fish are here.


To install it
-------------
Use an empty destination for the app. Never merge a new installation with an existing folder.
Startup can replace an existing "AzerothAquarium.scr" beside the app, even on the first run.
This happens when you start AzerothAquarium.exe.

1. Unzip everything into a fresh folder. Right-click the zip and choose "Extract All".
2. Press Windows+R, type %LOCALAPPDATA% and press Enter.
   Open Programs or create a folder named Programs if it is missing.
   To keep two copies, choose a separate empty folder for each.
3. Quit any running copy from the tray icon. Close any screensaver settings windows.
4. Move the AzerothAquarium folder into the chosen folder. The default location is
   %LOCALAPPDATA%\Programs\AzerothAquarium
5. Open the folder you moved and start AzerothAquarium.exe.

It needs no administrator rights. It does need a folder it may write to, for the screensaver,
so do not put it in Program Files or in the WoW folder. A desktop or a folder that OneDrive or a
similar service keeps in sync may not work either.

A folder without spaces in its path is best. Windows may not start the screensaver by itself if
there is a space, such as in a Windows user name of two words. If it does not, show file name
extensions in File Explorer, quit all copies, move the app to a folder without spaces in its path,
such as C:\Apps\AzerothAquarium, and press "Use as screensaver" there.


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
Your fish swim in the Moonbell reef, unless you choose "2D" under "Look" in Status. 2D is the choice
for a slow PC. When this PC cannot draw the reef or is too slow for it, the tank goes back to 2D by
itself. For the window, Status says why.

With several accounts, "Newest save" follows the one that saved last, within about a minute. Picking
an account keeps to it, even if its save disappears, until you choose "Newest save" again. The tank
on show stays until the other save has been read.

Before editing settings.json, use Quit in each viewer's tray menu. Close all Status and tank
windows, including any opened from screensaver settings. Close screensaver settings too.
For a newer settings file, update Spyglass instead of changing its version.
In a new file, omit "v" or use the number 1, without quotes.
As long as Spyglass cannot use that file, it does not make or update the screensaver.
Spyglass replaces the complete file in one step. If an external editor changes or deletes it
between the final read and the rename, Spyglass can overwrite the change or recreate the file.


The screensaver
---------------
In Status, press "Use as screensaver". Wait while Spyglass checks the files. If the check fails,
leave the files and Windows selection alone. Quit all copies, show file name extensions in File
Explorer and check the app folder before trying again. Keep the folder unchanged while Windows
opens its dialog.
With AzerothAquarium chosen, set how long to wait and press OK. A key, a click or the mouse
ends the screensaver. The small preview in the Windows dialog stays blank in this version.
If it does not start by itself, see the end of "To install it".

While it runs, the tank is at night on the display you picked under "Tank on" in Status, or else on
the primary one. Every other display shows the reef without fish and without its jellyfish, or plain
water if you chose "2D". A display that cannot draw the reef or is too slow for it goes back to 2D
by itself. The others keep it.

With several displays, "Tank on" also offers "Both displays, as one tank" ("All displays, as one
tank" with three or more). The displays must be side by side in Windows. One may stand higher or
lower than another, or have another size, and each shows the whole height of the water. Your fish
swim from one display to the next, from left to right and back. On an upright display they are
larger than in a tank on that display alone. The time and the text of an empty tank are on the
primary display. When one display cannot draw the reef or is too slow for it, all of them go back
to 2D together.

You can plug a display in or out while it runs. A new one is covered at once, and if the tank's
display goes, the tank moves to the primary one until its own is there again.

Spyglass makes "AzerothAquarium.scr" as a second name for AzerothAquarium.exe in the same
folder. That takes no extra space. Spyglass does this only on an NTFS drive of this PC. Windows may
refuse it in a folder that OneDrive or a similar service keeps in sync. The default location works.
Without file name extensions, File Explorer shows both as "AzerothAquarium". Show the extensions
before you start, rename, move or delete either file.

While Spyglass replaces an older screensaver, it keeps the old file beside it as
"AzerothAquarium.scr.previous" until the new one is checked. An interruption can leave that
file there. Status says so and what to do. If "AzerothAquarium.scr" is missing then, quit all
copies, start AzerothAquarium.exe and press "Use as screensaver" to make a new one.
Spyglass never deletes the older file later.


To update it
------------
Quit all copies and close screensaver settings. Find the old app folder.
If the folder is shared or you are unsure, stop.
Startup can replace an existing "AzerothAquarium.scr" during automatic repair.
In File Explorer, show file name extensions. Only those tell the app and the screensaver apart.
Check the files in that folder. Any existing screensaver must belong to this copy. If unsure, stop.
Rename the old AzerothAquarium.exe to a name that is not in use, such as AzerothAquarium-old.exe.
If Windows cannot rename it, stop. The screensaver can be the same file under another name, and
copying over it could damage both if the copy is interrupted.
Copy the contents of the new AzerothAquarium folder into the old app folder.
Let Windows replace the app files, then start AzerothAquarium.exe once.
When the app and the screensaver work, quit all copies and delete only the file you renamed.


To remove it
------------
Quit all running copies using Quit in each tray menu.
Without a tray icon, close every Status and tank window. Close screensaver settings.
Show file name extensions in File Explorer.
Before starting, verify the build and folder. Use this build with read-only removal.
Older builds can change your selection and delete files. Starting Spyglass to open Status
can replace an existing "AzerothAquarium.scr" during automatic repair, before you press any
button. Check that the file belongs to this installation. If unsure, stop before launch.

In File Explorer, open the intended app folder, type cmd in the address bar and press Enter.
In Command Prompt, run .\AzerothAquarium.exe --status
Wait for startup to finish if the button is disabled.
In Status, press "Remove screensaver". Wait for the result.
This check leaves files and the Windows selection unchanged.

Check the folder shown in Status. Stop on any error or failed check.
Stop if the folder differs or is missing, if the file or selection changed or if you are unsure.
In these cases, leave files and the Windows selection unchanged.
If Windows policy applies or cannot be checked, ask your administrator.

- Only if Status confirms this copy is selected, open Screen Saver Settings in Windows.
  If this copy is still selected, choose (None) or another screensaver and click OK.
  Otherwise leave the selection unchanged. Keep all files in place.
  Close Screen Saver Settings and retry Remove screensaver in Status. Wait for the new result.
- If Status reports no local screensaver file and gives no warning, there is nothing to delete.
  Leave other copies and the Windows selection alone.
- Only if Status verified this copy, found it unselected and gave File Explorer instructions,
  note the folder and file name. Then quit all copies and close screensaver settings.
  In File Explorer, show file name extensions. Confirm the folder and exact name.
  If anything changed or you are unsure, stop.
  If other Windows accounts use this folder, stop. One of them may have this screensaver selected.
  Delete only "AzerothAquarium.scr" in the folder shown in Status.
  Leave the folder and all other files in place.
- An interrupted update can leave "AzerothAquarium.scr.previous" there. Status names it, but
  this check does not cover it. Leave it in place unless you know it is your earlier screensaver.
  That note alone is not a warning.

To remove the app as well, first confirm in Status that the screensaver file is absent
without a warning. If necessary, repeat the check above. Quit all copies and close
screensaver settings. Close Command Prompt.

Do not delete the shared data folder as part of removing the app, even if you installed it there.
If you installed elsewhere, check the app folder first.
Delete that folder only if it contains just this copy of the app.
In the shared data folder or any mixed folder, remove only this copy's installed files listed
in the zip. Leave all other files in place.

All copies share your settings and the last saved tank.
Only if this was your last copy, you can also open
%LOCALAPPDATA%\AzerothAquarium
and remove these files:
- settings.json and last-good.json
- settings.lock, but only if it is empty (0 KB)
- files named after the first two with one or two numbers and .tmp, such as
  settings.json.1234.0.tmp and last-good.json.1234.0.tmp
Leave everything else there in place, also any other .tmp file.


What it does not do
-------------------
It reads your save and never changes it. It writes nothing in the WoW folder, never touches the
running game, uses no network, and does not start with Windows.

Not affiliated with or endorsed by Blizzard Entertainment.
World of Warcraft is a trademark of Blizzard Entertainment, Inc.

The app is free software under the MIT licence: LICENSE-AzerothAquarium.txt in its folder. The other
LICENSE files there belong to the parts that others made.
