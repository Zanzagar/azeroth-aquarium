Azeroth Aquarium companion (test build)
=======================================

Shows your Azeroth Aquarium tank on your desktop: in a window, and as a Windows screensaver.
It needs the Azeroth Aquarium addon for World of Warcraft: Forever. Log out or type /reload once
with the addon on, and your fish are here.


To install it
-------------
1. Unzip everything: right-click the zip and choose "Extract All".
2. Press Windows+R, type  %LOCALAPPDATA%\Programs  and press Enter.
3. Move the AzerothAquarium folder in there. The app is then in
   %LOCALAPPDATA%\Programs\AzerothAquarium
4. Open that folder and start AzerothAquarium.exe.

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
In Status, press "Remove screensaver". Quit the app, and delete these two folders:
%LOCALAPPDATA%\Programs\AzerothAquarium   the app
%LOCALAPPDATA%\AzerothAquarium            its settings and its copy of your tank


What it does not do
-------------------
It reads your save and never changes it. It writes nothing in the WoW folder, never touches the
running game, uses no network, and does not start with Windows.

Not affiliated with or endorsed by Blizzard Entertainment.
World of Warcraft is a trademark of Blizzard Entertainment, Inc.

The app is free software under the MIT licence: LICENSE-AzerothAquarium.txt in its folder. The other
LICENSE files there belong to the parts that others made.
