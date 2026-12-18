package mods.friends_tracker_board;

import brain.assetRepository.AssetLoadingComponent;
import haxe.Timer;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;

/**
 * The open board: searches, sorting, filters, and the rows in view (the wheel and the scroll bar move through the
 * rest). Built when opened or resized, gone when closed. It changes on presence events and clicks; its one timer moves
 * the times on.
 */
class Board {
	static inline final ROWS = 12;

	static inline final LEFT = 12;

	static inline final BAR = 10;

	/** The board's width beyond its rows. */
	static inline final SIDES = LEFT + 6 + BAR + 8;

	/** Title, two search lines, column names; then the rows; then the note. */
	static inline final LINE_1 = 37;

	static inline final LINE_2 = 65;

	static inline final HEADER = 96;

	/** The cup and ascension sorting, after the filters. */
	static inline final SORTS = 624;

	static inline final SORT_WIDTH = 104;

	static inline final TOP = 122;

	static inline final TRACK = ROWS * Row.HEIGHT - 2;

	static inline final HEIGHT = TOP + ROWS * Row.HEIGHT + 24;

	static inline final DEFAULT_SCALE = 1.25;

	static inline final CLOCK_MS = 20000;

	/** Icewater Caverns 2-2, a map many players repeat. */
	static inline final CAVERNS_2_2 = 50078;

	static inline final UR = "(UR)";

	static inline final TOWN = "In town";

	static inline final NOTE =
		"Hero, ascension and trophies can be out of date. They are from the last time the game loaded your friends.";

	var main:Main;

	var root:Sprite;

	var list:Sprite;

	var loader:AssetLoadingComponent;

	var art:Art;

	var columns:Columns;

	/** The board's own width; on screen it is times `scale`. */
	var width:Float;

	var scale:Float;

	var clock:Timer;

	var guard:HudGuard;

	var friends:Array<Friend> = [];

	/** The friends that pass the search and the filters, in order. */
	var matches:Array<Friend> = [];

	var rows:Array<Row> = [];

	/** Map names already looked up, by node, and their letters for sorting. */
	var names:Map<Int, String> = new Map();

	var order:Map<Int, Array<Int>> = new Map();

	var search:TextField;

	var mapSearch:TextField;

	var nameSort:Button;

	var mapSort:Button;

	var timeSort:Button;

	var trophySort:Button;

	var ascensionSort:Button;

	/** Filled once the game's art is in. */
	var cupIcon:Sprite;

	var starIcon:Sprite;

	var urOnly:Button;

	var cavernsOnly:Button;

	var townOnly:Button;

	var online:Button;

	var favoritesOnly:Button;

	var favoritesIcon:Sprite;

	/** Whether that icon is drawn full. */
	var favoritesFull:Bool;

	var presets:Presets;

	var count:TextField;

	var note:TextField;

	var empty:TextField;

	var bar:Sprite;

	var thumb:Sprite;

	var thumbHeight:Float = 0;

	var thumbGrab:Float = 0;

	var scroll:Int = 0;

	/** In a dungeon, joining takes a second click: the friend asked about, 0 when none. */
	var confirming:Int = 0;

	var dragX:Float = 0;

	var dragY:Float = 0;

	public function new(main:Main) {
		this.main = main;
		var viewWidth = main.ctx.viewWidth;
		var viewHeight = main.ctx.viewHeight;
		scale = main.large ? viewHeight * 0.96 / HEIGHT : DEFAULT_SCALE;
		width = Columns.NARROWEST + SIDES;
		if (main.large)
			width = Math.max(width, Math.ffloor(viewWidth * 0.98 / scale));
		scale = Math.min(scale, viewWidth / width);
		columns = new Columns(width - SIDES);
		loader = new AssetLoadingComponent(main.game);
		root = new Sprite();
		root.tabChildren = false;
		root.scaleX = root.scaleY = scale;
		Ui.fill(root, width, HEIGHT, 0x121512, 1, 12);
		// The header's own background, round at the top only, and a line under it.
		block(0x262C26, 0, HEADER, 12);
		block(0x262C26, HEADER / 2, HEADER / 2, 0);
		block(Ui.GOLD, HEADER, 2, 0);

		var handle = new Sprite();
		handle.graphics.beginFill(0xFFFFFF, 0.001);
		handle.graphics.drawRect(0, 0, width - 114, 30);
		handle.graphics.endFill();
		handle.mouseChildren = false;
		handle.addChild(Ui.text("Friends Tracker Board", 12, 6, 220, 15, Ui.GOLD));
		count = Ui.text("", 200, 9, 160, 12, Ui.GRAY);
		handle.addChild(count);
		if (!main.large)
			handle.addEventListener(MouseEvent.MOUSE_DOWN, grab);
		root.addChild(handle);
		if (!main.large)
			iconButton(Icons.crosshair(), width - 104, 6, Ui.PLAIN, recenter);
		iconButton(main.large ? Icons.minimize() : Icons.maximize(), width - 70, 6, Ui.PLAIN, main.resize);
		iconButton(Icons.close(), width - 36, 6, Ui.LEAVE, main.close);

		root.addChild(Ui.text("Name", LEFT, LINE_1 + 2, 44, 12, Ui.GRAY));
		search = input(LINE_1, main.nameFilter);
		nameSort = button("", 262, LINE_1, 48, Ui.PLAIN, function() sort(Main.BY_NAME));
		online = button("", 326, LINE_1, 100, Ui.PLAIN, function() {
			main.onlineOnly = !main.onlineOnly;
			choose();
		});
		favoritesOnly = button("", 442, LINE_1, 166, Ui.PLAIN, function() {
			main.favoritesOnly = !main.favoritesOnly;
			choose();
		});
		trophySort = button("", SORTS, LINE_1, SORT_WIDTH, Ui.PLAIN, function() sort(Main.BY_TROPHIES));
		ascensionSort = button("", SORTS, LINE_2, SORT_WIDTH, Ui.PLAIN, function() sort(Main.BY_ASCENSION));
		cupIcon = sortIcon(trophySort);
		starIcon = sortIcon(ascensionSort);
		favoritesIcon = new Sprite();
		favoritesFull = !main.favoritesOnly;
		favoritesIcon.x = 10;
		favoritesOnly.view.addChild(favoritesIcon);
		// Apart from the filters, in the middle of their two lines and of the room left.
		var eraseX = (SORTS + SORT_WIDTH + width - 164) / 2;
		var eraseY = (LINE_1 + LINE_2 + 22 - 32) / 2;
		var erase = new Button("Erase all filters", eraseX, eraseY, 164, 32, Ui.PLAIN, reset);
		var eraser = Icons.eraser();
		eraser.x = 20;
		eraser.y = 16;
		erase.view.addChild(eraser);
		root.addChild(erase.view);
		root.addChild(Ui.text("Map", LEFT, LINE_2 + 2, 44, 12, Ui.GRAY));
		mapSearch = input(LINE_2, main.mapFilter);
		mapSort = button("", 262, LINE_2, 48, Ui.PLAIN, function() sort(Main.BY_MAP));
		timeSort = button("", 326, LINE_2, 100, Ui.PLAIN, function() sort(Main.BY_TIME));
		urOnly = button("", 442, LINE_2, 42, Ui.PLAIN, function() only(UR));
		cavernsOnly = button("", 490, LINE_2, 44, Ui.PLAIN, function() only(main.mapName(CAVERNS_2_2)));
		townOnly = button("", 540, LINE_2, 68, Ui.PLAIN, function() only(TOWN));

		header("HERO", columns.hero - 4, 44, true);
		header("STEAM", columns.picture - 4, 44, true);
		header("FRIEND", columns.name, 100);
		header("ASCENSION", columns.ascension, 76);
		header("TROPHIES", columns.trophies, 74);
		header("DUNGEON (MAP)", columns.place, 100);
		header("TIME THERE", columns.time, 90);

		list = new Sprite();
		list.x = LEFT;
		list.y = TOP;
		root.addChild(list);
		empty = Ui.text("No friend matches", LEFT + 8, TOP + 10, 400, 13, Ui.GRAY);
		root.addChild(empty);
		bar = new Sprite();
		bar.x = width - BAR - 8;
		bar.y = TOP;
		Ui.fill(bar, BAR, TRACK, 0xFFFFFF, 0.12, BAR);
		bar.addEventListener(MouseEvent.MOUSE_DOWN, onTrack);
		root.addChild(bar);
		thumb = new Sprite();
		thumb.buttonMode = true;
		thumb.addEventListener(MouseEvent.MOUSE_DOWN, grabThumb);
		bar.addChild(thumb);
		note = Ui.text(NOTE, LEFT, HEIGHT - 21, width - 24, 11, Ui.DIM);
		root.addChild(note);
		// Last, so what it explains shows over the rest.
		presets = new Presets(main, chosen);
		presets.view.x = (width - Presets.WIDTH) / 2;
		presets.view.y = 6;
		root.addChild(presets.view);

		// Clicks and the wheel on the board never reach the game behind it.
		root.addEventListener(MouseEvent.MOUSE_DOWN, function(e:MouseEvent) e.stopPropagation());
		root.addEventListener(MouseEvent.RIGHT_MOUSE_DOWN, function(e:MouseEvent) e.stopPropagation());
		root.addEventListener(MouseEvent.MOUSE_WHEEL, onWheel);
		main.ctx.overlay.addChild(root);
		guard = new HudGuard(root);
		if (main.large || Math.isNaN(main.boardX))
			center();
		else
			place(main.boardX, main.boardY);

		art = new Art(loader, function() if (clock != null) draw());
		clock = new Timer(CLOCK_MS);
		clock.run = draw;
		update(true);
	}

	public function dispose():Void {
		clock.stop();
		guard.dispose();
		drop(null);
		dropThumb(null);
		var stage = root.stage;
		if (stage != null && (stage.focus == search || stage.focus == mapSearch))
			stage.focus = null;
		for (item in rows) {
			var row:Row = item;
			row.destroy();
		}
		rows = [];
		art.dispose();
		loader.destroy();
		if (root.parent != null)
			root.parent.removeChild(root);
	}

	public function say(message:String):Void {
		Ui.set(note, message);
		Ui.tint(note, Ui.GOLD);
	}

	/** The friends' presence changed, or the friend list itself did. */
	public function update(listChanged:Bool):Void {
		if (listChanged) {
			friends = [for (info in main.friends()) new Friend(info)];
			friends.sort(Friend.compare);
		}
		filter();
	}

	// --- Search, sort, filter --------------------------------------------------------------------

	/** The boxes, the buttons and the saved choices, applied to every friend. */
	function filter():Void {
		paintButtons();
		var name = StringTools.trim(search.text).toLowerCase();
		var map = StringTools.trim(mapSearch.text).toLowerCase();
		matches = [];
		var inTown:Array<Friend> = [];
		var away:Array<Friend> = [];
		for (i in 0...friends.length) {
			var f:Friend = friends[main.descending && main.sorting == Main.BY_NAME ? friends.length - 1 - i : i];
			var isOnline = main.nodes.exists(f.id);
			if (main.onlineOnly && !isOnline)
				continue;
			if (main.favoritesOnly && !main.favorites.exists(f.id))
				continue;
			if (name != "" && f.searched.indexOf(name) < 0)
				continue;
			if (map != "" && where(f.id).toLowerCase().indexOf(map) < 0)
				continue;
			if (!isOnline && (main.sorting == Main.BY_MAP || main.sorting == Main.BY_TIME))
				away.push(f);
			else if (main.sorting == Main.BY_MAP && !main.inDungeon(f.id))
				inTown.push(f);
			else
				matches.push(f);
		}
		// By map: the friends in a dungeon by its name, then those in town, then those offline.
		if (main.sorting == Main.BY_MAP) {
			for (item in matches)
				where((item : Friend).id);
			matches.sort(compareMaps);
			matches = matches.concat(inTown).concat(away);
		}
		// By time: the friends online, in a dungeon or in town, then those offline. By a number: everybody.
		if (main.sorting >= Main.BY_TIME) {
			matches.sort(compareNumbers);
			if (main.sorting == Main.BY_TIME)
				away.sort(compareSeen);
			matches = matches.concat(away);
		}
		// Favorites first, whatever the sorting.
		var chosen = matches.filter(function(f:Friend) return main.favorites.exists(f.id));
		if (chosen.length > 0)
			matches = chosen.concat(matches.filter(function(f:Friend) return !main.favorites.exists(f.id)));
		Ui.set(count, matches.length + " of " + friends.length + " friends");
		empty.visible = matches.length == 0;
		scroll = Std.int(Math.max(0, Math.min(scroll, maxScroll())));
		draw();
	}

	function where(id:Int):String {
		if (!main.nodes.exists(id))
			return "Offline";
		var node = main.nodes.get(id);
		if (node == 0)
			return TOWN;
		if (!names.exists(node)) {
			var name = main.mapName(node);
			names.set(node, name);
			order.set(node, Friend.lettersOf(name.toLowerCase()));
		}
		return names.get(node);
	}

	function compareMaps(a:Friend, b:Friend):Int {
		var x = main.nodes.get(a.id);
		var y = main.nodes.get(b.id);
		var result = x == y ? 0 : Friend.compareLetters(order.get(x), order.get(y));
		if (result == 0)
			return Friend.compare(a, b);
		return main.descending ? -result : result;
	}

	/** The highest first: the most recent is the highest time. */
	function compareNumbers(a:Friend, b:Friend):Int {
		var x = number(a);
		var y = number(b);
		if (x == y)
			return Friend.compare(a, b);
		return (x > y) == main.descending ? 1 : -1;
	}

	/** Offline friends by when they were last seen, in the same order as the online ones; never seen last. */
	function compareSeen(a:Friend, b:Friend):Int {
		var x = main.seen.exists(a.id) ? main.seen.get(a.id) : -1.;
		var y = main.seen.exists(b.id) ? main.seen.get(b.id) : -1.;
		if (x == y)
			return Friend.compare(a, b);
		if (x < 0 || y < 0)
			return x < 0 ? 1 : -1;
		return (x > y) == main.descending ? 1 : -1;
	}

	function number(f:Friend):Float {
		if (main.sorting == Main.BY_TIME)
			return main.since.get(f.id);
		return main.sorting == Main.BY_TROPHIES ? (f.info.trophies : Int) : (f.info.ascensionLevel : Int);
	}

	function onSearch(_:Event):Void {
		main.nameFilter = search.text;
		main.mapFilter = mapSearch.text;
		main.unsaved = true;
		scroll = 0;
		calm();
		filter();
	}

	/** A click on the sorting in use turns it around; on another one, starts it from A, the most recent or the highest. */
	function sort(by:Int):Void {
		main.descending = main.sorting == by && !main.descending;
		main.sorting = by;
		choose();
	}

	function reset():Void {
		main.eraseChoices();
		chosen();
	}

	/** The choices were changed as a whole: the boxes follow. */
	function chosen():Void {
		search.text = main.nameFilter;
		mapSearch.text = main.mapFilter;
		choose();
	}

	/** Shows the friends in one kind of place only; the same click again shows them all. */
	function only(place:String):Void {
		mapSearch.text = mapSearch.text == place ? "" : place;
		onSearch(null);
	}

	/** A saved choice changed. */
	function choose():Void {
		onSearch(null);
		main.save();
	}

	/** What is in use is gold. */
	function paintButtons():Void {
		markSort(nameSort, Main.BY_NAME, "A-Z", "Z-A");
		markSort(mapSort, Main.BY_MAP, "A-Z", "Z-A");
		markSort(timeSort, Main.BY_TIME, "Most recent", "Longest");
		markSort(trophySort, Main.BY_TROPHIES, "Highest", "Lowest");
		markSort(ascensionSort, Main.BY_ASCENSION, "Highest", "Lowest");
		mark(urOnly, "UR", mapSearch.text == UR);
		mark(cavernsOnly, "2-2", mapSearch.text == main.mapName(CAVERNS_2_2));
		mark(townOnly, TOWN, mapSearch.text == TOWN);
		mark(online, main.onlineOnly ? "Online only" : "All friends", main.onlineOnly);
		mark(favoritesOnly, main.favoritesOnly ? "Favorites only" : "Favorites first", main.favoritesOnly);
		if (favoritesFull != main.favoritesOnly) {
			favoritesFull = main.favoritesOnly;
			Icons.favorite(favoritesIcon, 22, main.favoritesOnly);
		}
		presets.paint();
	}

	function markSort(b:Button, by:Int, first:String, turned:String):Void {
		var on = main.sorting == by;
		mark(b, on && main.descending ? turned : first, on);
	}

	static function mark(b:Button, caption:String, on:Bool):Void {
		b.show(caption, Ui.PLAIN, on ? Ui.GOLD : Ui.GRAY);
	}

	// --- Rows ------------------------------------------------------------------------------------

	/** Shows the rows in view: those already there are kept and only moved, so no picture is loaded twice. */
	function draw():Void {
		var old = rows;
		rows = [];
		art.addCup(cupIcon, 18);
		art.addStar(starIcon, 18);
		var together = main.together();
		for (i in scroll...Std.int(Math.min(matches.length, scroll + ROWS))) {
			var f:Friend = matches[i];
			var row:Row = null;
			for (item in old) {
				var r:Row = item;
				if (r.friend == f)
					row = r;
			}
			if (row == null) {
				row = new Row(main, loader, art, columns, f, press, favor);
				list.addChild(row.view);
			} else {
				old.remove(row);
			}
			row.view.y = (i - scroll) * Row.HEIGHT;
			row.update(where(f.id), together.exists(f.id), confirming == f.id);
			rows.push(row);
		}
		for (item in old) {
			var r:Row = item;
			r.destroy();
		}
		drawBar();
	}

	function press(f:Friend):Void {
		if (main.playing() && confirming != f.id) {
			confirming = f.id;
			say("You leave this dungeon and lose its loot and unopened chests. The server can still say no. "
				+ "Click again to join " + f.name + ".");
			draw();
			return;
		}
		confirming = 0;
		main.join(f.id, f.name);
		draw();
	}

	function favor(f:Friend):Void {
		main.toggleFavorite(f.id);
		filter();
	}

	/** Any other action on the board takes back the question and the last message. */
	function calm():Void {
		confirming = 0;
		Ui.set(note, NOTE);
		Ui.tint(note, Ui.DIM);
	}

	// --- Scrolling -------------------------------------------------------------------------------

	function maxScroll():Int {
		return Std.int(Math.max(0, matches.length - ROWS));
	}

	function scrollTo(value:Int):Void {
		var next = Std.int(Math.max(0, Math.min(maxScroll(), value)));
		if (next == scroll)
			return;
		scroll = next;
		calm();
		draw();
	}

	function onWheel(e:MouseEvent):Void {
		e.stopPropagation();
		// Smooth wheels send moves of 0 between the real ones.
		if (e.delta != 0)
			scrollTo(scroll + (e.delta > 0 ? -3 : 3));
	}

	function drawBar():Void {
		bar.visible = matches.length > ROWS;
		if (!bar.visible)
			return;
		var height = Math.max(24, TRACK * ROWS / matches.length);
		if (height != thumbHeight) {
			thumbHeight = height;
			Ui.fill(thumb, BAR, height, Ui.GOLD, 0.9, BAR);
		}
		thumb.y = (TRACK - height) * scroll / maxScroll();
	}

	/** A click on the bar, off the thumb: a page up or down. */
	function onTrack(e:MouseEvent):Void {
		if (e.target == bar)
			scrollTo(scroll + (bar.mouseY < thumb.y ? -ROWS : ROWS));
	}

	function grabThumb(_:MouseEvent):Void {
		thumbGrab = thumb.mouseY;
		// Heard first (capture), so a game screen under the mouse cannot keep the release from us.
		root.stage.addEventListener(MouseEvent.MOUSE_MOVE, moveThumb, true);
		root.stage.addEventListener(MouseEvent.MOUSE_UP, dropThumb, true);
	}

	function moveThumb(e:MouseEvent):Void {
		// The button was let go outside the window: the drag is over.
		if (!e.buttonDown) {
			dropThumb(null);
			return;
		}
		var room = TRACK - thumbHeight;
		if (room > 0)
			scrollTo(Math.round(Math.max(0, Math.min(room, bar.mouseY - thumbGrab)) / room * maxScroll()));
	}

	function dropThumb(_:MouseEvent):Void {
		if (root.stage == null)
			return;
		root.stage.removeEventListener(MouseEvent.MOUSE_MOVE, moveThumb, true);
		root.stage.removeEventListener(MouseEvent.MOUSE_UP, dropThumb, true);
	}

	// --- Parts -----------------------------------------------------------------------------------

	function block(color:Int, y:Float, height:Float, round:Float):Void {
		root.graphics.beginFill(color);
		root.graphics.drawRoundRect(0, y, width, height, round, round);
		root.graphics.endFill();
	}

	function header(value:String, x:Float, width:Float, centred:Bool = false):Void {
		root.addChild(Ui.text(value, LEFT + x, TOP - 18, width, 10, Ui.DIM, centred));
	}

	function button(caption:String, x:Float, y:Float, width:Float, color:Int, press:Void->Void):Button {
		var b = new Button(caption, x, y, width, 22, color, press);
		root.addChild(b.view);
		return b;
	}

	function sortIcon(b:Button):Sprite {
		var icon = new Sprite();
		icon.x = 6;
		icon.y = 2;
		b.view.addChild(icon);
		return icon;
	}

	function iconButton(icon:Shape, x:Float, y:Float, color:Int, press:Void->Void):Void {
		icon.x = 14;
		icon.y = 11;
		button("", x, y, 28, color, press).view.addChild(icon);
	}

	function input(y:Float, value:String):TextField {
		var field = new TextField();
		field.type = TextFieldType.INPUT;
		field.defaultTextFormat = new TextFormat("_sans", 13, 0xFFFFFF);
		field.background = true;
		field.backgroundColor = 0x000000;
		field.border = true;
		field.borderColor = 0x666666;
		field.x = 56;
		field.y = y;
		field.width = 200;
		field.height = 22;
		field.maxChars = 24;
		field.text = value;
		field.addEventListener(Event.CHANGE, onSearch);
		// Typing goes to the box only, not to the game's own keys behind it. The api leaves a box its Esc.
		field.addEventListener(KeyboardEvent.KEY_DOWN, function(e:KeyboardEvent) {
			e.stopPropagation();
			if ((e.keyCode : Int) != Main.ESCAPE)
				return;
			// As the game does, so Esc does not leave the full screen.
			e.preventDefault();
			main.close();
		});
		field.addEventListener(KeyboardEvent.KEY_UP, function(e:KeyboardEvent) e.stopPropagation());
		root.addChild(field);
		return field;
	}

	// --- Moving ----------------------------------------------------------------------------------

	function grab(_:MouseEvent):Void {
		// In the overlay's own space (DRH scales it to 1920x1080), not window pixels.
		dragX = root.x - root.parent.mouseX;
		dragY = root.y - root.parent.mouseY;
		root.stage.addEventListener(MouseEvent.MOUSE_MOVE, drag, true);
		root.stage.addEventListener(MouseEvent.MOUSE_UP, drop, true);
	}

	function drag(e:MouseEvent):Void {
		if (e.buttonDown && root.parent != null)
			place(root.parent.mouseX + dragX, root.parent.mouseY + dragY);
		else
			drop(e);
	}

	function drop(e:MouseEvent):Void {
		if (root.stage == null)
			return;
		root.stage.removeEventListener(MouseEvent.MOUSE_MOVE, drag, true);
		root.stage.removeEventListener(MouseEvent.MOUSE_UP, drop, true);
		if (e == null)
			return;
		main.boardX = Math.round(root.x);
		main.boardY = Math.round(root.y);
		main.save();
	}

	function center():Void {
		place((main.ctx.viewWidth - width * scale) / 2, (main.ctx.viewHeight - HEIGHT * scale) / 2);
	}

	/** Back to the middle, and it opens there again until it is dragged. */
	function recenter():Void {
		center();
		main.boardX = main.boardY = Math.NaN;
		main.save();
	}

	/** Keeps the board on screen. */
	function place(x:Float, y:Float):Void {
		root.x = Math.max(0, Math.min(main.ctx.viewWidth - width * scale, x));
		root.y = Math.max(0, Math.min(main.ctx.viewHeight - HEIGHT * scale, y));
	}
}
