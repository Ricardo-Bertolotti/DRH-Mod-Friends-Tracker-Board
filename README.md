# Friends Tracker Board

A mod for [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe), made from [DRH-Mods-Template](https://github.com/Tutez64/DRH-Mods-Template).

<!-- drh:show -->
All your friends in one table, so you see who is playing, where, and can join them with one click.

- Each row has the friend's hero, Steam picture, ascension, trophies, the dungeon they are in or the town, and how long they have been there. Offline friends show when you last saw them online.
- Ultimate Rampage maps have (UR) after their name, like Arena (UR).
- Search by name, and filter by map with words like ruins, 2-2 or boss.
- One click shows only Ultimate Rampage, only Icewater Caverns 2-2 or only the friends in town.
- Keep up to five sets of filters as presets. Click a plus to save the filters you have now, click its number to use them again, and right-click it to erase it.
- Click the star next to a friend to make them a favorite. Favorites always come first, and one button shows only them.
- Sort by friend or by map, from A to Z or from Z to A, by time, with the most recent or the longest first, or by trophies or ascension, with the highest or the lowest first.
- Show only the friends who are online, or all of them.
- The board remembers your searches and choices, even after you close the game. The Erase all filters button puts them back to the start and keeps your favorites and presets.
- The Join button takes you to your friend's dungeon.
- The button next to the X makes the board fill the screen, and puts it back.

Press F to open or close the board, in town or in a dungeon. Esc closes it too. You can change the key in the game's settings, under CONTROLS. Drag the title to move the board. The button with the circle puts it back in the middle of the screen.

In a dungeon, Join asks first, because you leave your own dungeon and lose its loot. If a dungeon was full when you tried to join, its button says Full until your friend moves on.

The time counts from when the mod sees your friend arrive. If they were already there when you started the game, the time has a plus, like 5+ min, because it can be longer. For an offline friend, seen 3 h ago is the last time the mod saw them online, while your game was open or when you closed it. They may have played since, while your game was closed. Hero, ascension and trophies are from the last time the game loaded your friends, so they can be out of date.

The mod asks the server for nothing extra. Join does what the game's own friend list does.
<!-- /drh:show -->

## Changelog

### 1.1.0

- Offline friends show when you last saw them online, like seen 3 h ago. Sorting by time puts the most recently seen first.
- The board follows the mouse exactly when you drag it, on any screen size.

### 1.0.1

- The X now closes the full screen board in a dungeon. All the buttons of the board work there, even over the game's own buttons.

### 1.0.0

- First release.

## License

GPL-3.0, see [LICENSE](LICENSE).

The close, maximize, minimize and crosshair icons are from [Lucide](https://lucide.dev), which took them from Feather, under the MIT License:

> Copyright (c) 2013-present Cole Bemis
>
> Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

The eraser icon is Lucide's own, under the ISC License:

> Copyright (c) 2026 Lucide Icons and Contributors
>
> Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted, provided that the above copyright notice and this permission notice appear in all copies.
>
> THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
