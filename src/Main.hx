package mods.friends_tracker_board;

import account.FriendInfo;
import distributedObjects.PresenceManager;
import events.RequestEntryFailedEvent;
import facade.DBFacade;
import facade.GameMasterLocale;
import haxe.Json;
import haxe.Timer;
import mods.api.Context;
import mods.api.Mod;
import mods.api.dungeon.Player;
import openfl.events.Event;

/**
 * Friends Tracker Board: your friends as a table, with the dungeon each one is in, since when, and a button to join.
 *
 * Everything shown is what the game already has: its friend list and the presence the server sends for it. The
 * mod asks the server for nothing; joining is the call the game's own friend list makes, once per click.
 *
 * Always on is only the clock of who went where when: one look at the friends' presence shortly after
 * the game says it changed. The board itself exists only while it is open.
 */
class Main extends Mod {
	/** The game's event for any change of the friends or of where they are. */
	static inline final REFRESH_FRIENDS = "REFRESH_FRIENDS_EVENT";

	/** Changes come in bursts (one per friend at login): they are read together, this long after the first. */
	static inline final GATHER_MS = 250;

	/** The server tells of every online friend at once after login: those it adds later have just come online. */
	static inline final LOGIN_SECONDS = 15;

	/** Leaving a dungeon takes a second or two: past this, the join is given up. */
	static inline final LEAVE_TIMEOUT_MS = 15000;

	/** The game's event for a join the server refuses, and its code for a full dungeon. */
	static inline final REFUSED = "REQUEST_ENTRY_FAILED";

	static inline final FULL_CODE = 502;

	/** The results screen's menu layer, which its own exit removes. */
	static inline final RESULTS = "DISTRIBUTED_DUNGEON_SUMMARY";

	/** The F key; rebindable under CONTROLS. */
	static inline final KEY_F = 70;

	public static inline final ESCAPE = 27;

	public var ctx(default, null):Context;

	public var game(default, null):Null<DBFacade>;

	/** Online friends by id, with the map node they are in (0 in town). Offline friends are not in it. */
	public var nodes(default, null):Map<Int, Int> = new Map();

	/** When an online friend entered the dungeon or the town they are in, in seconds of `Timer.stamp`. */
	public var since(default, null):Map<Int, Float> = new Map();

	/** Friends who were already there when first seen: for them `since` is when they were first seen. */
	public var earlier(default, null):Map<Int, Bool> = new Map();

	/**
	 * When each offline friend was last seen online, in seconds of the clock (kept between games in `seen.json`).
	 * The game does not know it: it is the moment they went offline while your game was open, or the moment you
	 * closed it while they were online.
	 */
	public var seen(default, null):Map<Int, Float> = new Map();

	var seenChanged:Bool = false;

	/** Friends whose dungeon was full when you tried to join, until they move. */
	public var full(default, null):Map<Int, Bool> = new Map();

	/** What the board is sorted by. */
	public static inline final BY_NAME = 0;

	public static inline final BY_MAP = 1;

	public static inline final BY_TIME = 2;

	public static inline final BY_TROPHIES = 3;

	public static inline final BY_ASCENSION = 4;

	/** The player's last choices, saved with the board's place. */
	public var sorting:Int = BY_NAME;

	/** Z to A, the longest time first, or the lowest number first. */
	public var descending:Bool = false;

	/** Only the favorites, or everybody with the favorites first. */
	public var favoritesOnly:Bool = false;

	/** Account ids, saved too. */
	public var favorites(default, null):Map<Int, Bool> = new Map();

	/** Saved filters, as `choices` gives them; null where there are none yet. */
	public var presets(default, null):Array<Dynamic> = [for (_ in 0...Presets.COUNT) null];

	public var nameFilter:String = "";

	public var mapFilter:String = "";

	/** The searches changed since the last save: saved when the board closes, not on every letter. */
	public var unsaved:Bool = false;

	public var large:Bool = false;

	public var onlineOnly:Bool = true;

	public var boardX:Float = Math.NaN;

	public var boardY:Float = Math.NaN;

	var ids:Array<Int> = [];

	/** The size of the game's friend list when `ids` was read. */
	var listed:Int = -1;

	/** The connection's presence object: a new one starts empty, so what was seen before no longer counts. */
	var presence:Null<PresenceManager>;

	/** When that connection was first seen: the friends it tells of just after were already where they are. */
	var presenceAt:Float = 0;

	var gathering:Null<Timer>;

	var board:Null<Board>;

	/** The friend to join once the dungeon is left; 0 when none. */
	var leavingFor:Int = 0;

	/** The last friend asked for, to know whose dungeon was full. */
	var asked:Int = 0;

	var leaveTimeout:Null<Timer>;

	var onRefresh:Event->Void;

	var onRefused:RequestEntryFailedEvent->Void;

	override public function init(ctx:Context):Void {
		this.ctx = ctx;
		ctx.keys.action("toggle", "Friends Tracker Board", "Opens or closes the Friends Tracker Board.", KEY_F).onPress(toggle);
		// Esc closes the board, and only that: the game does not see the press.
		ctx.onKeyDown(function(key) {
			if (board == null || (key : Int) != ESCAPE)
				return false;
			close();
			return true;
		});
		ctx.onTownExit(close);
		ctx.onTownEnter(close);
		// A friend joining or leaving your own floor changes what their button says.
		ctx.onHeroSpawned(function(_) if (board != null) gather());
		ctx.onHeroDespawned(function(_) if (board != null) gather());
	}

	override public function ready(ctx:Context):Void {
		game = ctx.core.facade;
		load();
		loadSeen();
		onRefresh = function(_) gather();
		game.eventManager.addEventListener(REFRESH_FRIENDS, onRefresh);
		onRefused = function(e:RequestEntryFailedEvent) {
			ctx.log("the server refused the join, code " + e.errorCode);
			if (asked != 0 && (e.errorCode : Int) == FULL_CODE)
				full.set(asked, true);
			asked = 0;
		};
		game.eventManager.addEventListener(REFUSED, onRefused);
		gather();
	}

	override public function dispose():Void {
		close();
		// Those still online were seen until now.
		for (id in nodes.keys())
			sawLast(id);
		saveSeen();
		leavingFor = 0;
		stopLeaveTimeout();
		if (gathering != null)
			gathering.stop();
		gathering = null;
		if (game != null) {
			game.eventManager.removeEventListener(REFRESH_FRIENDS, onRefresh);
			game.eventManager.removeEventListener(REFUSED, onRefused);
		}
		presence = null;
		game = null;
	}

	// --- Who is where ----------------------------------------------------------------------------

	function gather():Void {
		if (gathering == null)
			gathering = Timer.delay(look, GATHER_MS);
	}

	/** Reads every friend's presence once and notes who moved since the last look. */
	function look():Void {
		gathering = null;
		if (game == null || game.mDistributedObjectManager == null || game.dbAccountInfo == null)
			return;
		var live = game.mDistributedObjectManager.mPresenceManager;
		var infos = game.dbAccountInfo.friendInfos;
		if (live == null || infos == null)
			return;
		if (live != presence) {
			for (id in nodes.keys())
				sawLast(id);
			presence = live;
			presenceAt = Timer.stamp();
			nodes = new Map();
			since = new Map();
			earlier = new Map();
			full = new Map();
		}
		var size:Int = cast infos.size;
		var listChanged = size != listed;
		if (listChanged) {
			listed = size;
			ids = [for (f in friends()) (f.id : Int)];
		}
		var now = Timer.stamp();
		for (i in 0...ids.length) {
			var id:Int = ids[i];
			if (!live.isOnline(cast id)) {
				if (nodes.remove(id)) {
					forget(id);
					sawLast(id);
				}
				continue;
			}
			var node:Int = cast live.InDungeonId(cast id);
			var known = nodes.exists(id);
			if (known && nodes.get(id) == node)
				continue;
			nodes.set(id, node);
			forget(id);
			// Already there when first seen: since when is not known, and never guessed.
			var atLogin = !known && now - presenceAt < LOGIN_SECONDS;
			since.set(id, atLogin ? presenceAt : now);
			if (atLogin || (!known && node != 0))
				earlier.set(id, true);
		}
		saveSeen();
		if (board != null)
			board.update(listChanged);
	}

	function sawLast(id:Int):Void {
		seen.set(id, Date.now().getTime() / 1000);
		seenChanged = true;
	}

	public function toggleFavorite(id:Int):Void {
		if (!favorites.remove(id))
			favorites.set(id, true);
		save();
	}

	function forget(id:Int):Void {
		since.remove(id);
		earlier.remove(id);
		full.remove(id);
	}

	public function inDungeon(id:Int):Bool {
		return nodes.exists(id) && nodes.get(id) != 0;
	}

	/** Every friend but yourself, whom the game keeps in the same list. */
	public function friends():Array<FriendInfo> {
		if (game == null || game.dbAccountInfo == null || game.dbAccountInfo.friendInfos == null)
			return [];
		var me:Int = cast game.dbAccountInfo.id;
		var out:Array<FriendInfo> = [];
		for (item in game.dbAccountInfo.friendInfos.toArray()) {
			var f:FriendInfo = cast item;
			if (f != null && (f.id : Int) != me)
				out.push(f);
		}
		return out;
	}

	/** A map node's name as the game writes it, marked when it is an Ultimate Rampage. */
	public function mapName(node:Int):String {
		var map = game.gameMaster.getMapNode(cast node);
		if (map == null)
			return "In a dungeon";
		var name = StringTools.trim(GameMasterLocale.getGameMasterSubString("DUNGEON_NAME", map.Constant));
		return map.IsInfiniteDungeon ? name + " (UR)" : name;
	}

	/** The players in your dungeon now, by account: nobody to join there. */
	public function together():Map<Int, Bool> {
		var out:Map<Int, Bool> = new Map();
		var betweenFloors = ctx.state.floor == null;
		for (item in ctx.state.players) {
			var p:Player = item;
			if (p.hero != null || betweenFloors)
				out.set(cast p.accountId, true);
		}
		return out;
	}

	// --- Joining ---------------------------------------------------------------------------------

	/** Whether you are in a dungeon yourself. */
	public function playing():Bool {
		return game.mainStateMachine.currentStateName == "RunState";
	}

	/** Joins a friend's dungeon as the game's friend list does. From a dungeon, leaves it first. */
	public function join(id:Int, name:String):Void {
		var active = game.dbAccountInfo.activeAvatarInfo;
		if (active == null || game.dbAccountInfo.inventoryInfo.getEquipedItemsOnAvatar(active.id).length == 0) {
			board.say("Equip a weapon first. The game lets nobody into a dungeon without one.");
			return;
		}
		if (leavingFor != 0)
			return;
		asked = id;
		if (playing()) {
			leaveAndJoin(id, name);
			return;
		}
		if (!ctx.state.inTown)
			return;
		ctx.log("joining a friend from town");
		board.say("Joining " + name);
		// The game's own check for a server maintenance, which it makes before every join.
		game.playerActivityCount.afterMaintenanceCheck(function() {
			if (game != null && ctx.state.inTown)
				game.mainStateMachine.enterLoadingScreenState(0, "", cast id);
		});
	}

	/**
	 * The exit button's call, then, once the game has reloaded the account and would enter the town, the join. The
	 * friend is checked again there: if they have left their dungeon meanwhile, the town opens as usual.
	 */
	function leaveAndJoin(id:Int, name:String):Void {
		ctx.log("leaving the dungeon to join a friend");
		board.say("Leaving this dungeon to join " + name);
		leavingFor = id;
		var machine = game.mainStateMachine;
		machine.setOneShotReloadTownCallback(function() {
			var target = leavingFor;
			leavingFor = 0;
			stopLeaveTimeout();
			if (target == 0 || presence == null || !presence.isInDungeon(cast target)) {
				machine.enterTownState();
				return;
			}
			close();
			machine.enterLoadingScreenState(0, "", cast target);
		});
		leaveTimeout = Timer.delay(function() {
			leaveTimeout = null;
			leavingFor = 0;
			if (board != null)
				board.say("Leaving took too long, so the join was stopped.");
		}, LEAVE_TIMEOUT_MS);
		if (game.menuNavigationController.getTopUILayer() == RESULTS)
			game.menuNavigationController.removeLayer(RESULTS);
		game.mDistributedObjectManager.mMatchMaker.RequestExit();
		game.dbAccountInfo.dbAccountParams.flushParams();
	}

	function stopLeaveTimeout():Void {
		if (leaveTimeout != null)
			leaveTimeout.stop();
		leaveTimeout = null;
	}

	// --- The board -------------------------------------------------------------------------------

	function toggle():Void {
		if (board != null) {
			close();
			return;
		}
		if (game == null || !(ctx.state.inTown || playing()))
			return;
		board = new Board(this);
		ctx.log("board opened, " + ids.length + " friends");
	}

	/** The default size or the large one: the board is built again for it, with the same choices. */
	public function resize():Void {
		large = !large;
		save();
		close();
		board = new Board(this);
	}

	/** Closed, the board is gone: its rows, pictures, loader and clock with it. */
	public function close():Void {
		if (board == null)
			return;
		board.dispose();
		board = null;
		if (unsaved)
			save();
	}

	/** The searches, filters and sorting in use. */
	public function choices():Dynamic {
		return {
			name: nameFilter,
			map: mapFilter,
			onlineOnly: onlineOnly,
			favoritesOnly: favoritesOnly,
			sorting: sorting,
			descending: descending
		};
	}

	public function choose(c:Dynamic):Void {
		nameFilter = c.name;
		mapFilter = c.map;
		onlineOnly = c.onlineOnly;
		favoritesOnly = c.favoritesOnly;
		sorting = c.sorting;
		descending = c.descending;
	}

	public function inUse(c:Dynamic):Bool {
		return nameFilter == c.name && mapFilter == c.map && onlineOnly == c.onlineOnly && favoritesOnly == c.favoritesOnly
			&& sorting == c.sorting && descending == c.descending;
	}

	/** How the mod starts. The favorites and the presets stay. */
	public function eraseChoices():Void {
		choose({name: "", map: "", onlineOnly: true, favoritesOnly: false, sorting: BY_NAME, descending: false});
	}

	function file():String {
		return ctx.data + "/board.json";
	}

	function load():Void {
		try {
			if (!sys.FileSystem.exists(file()))
				return;
			var read:Dynamic = Json.parse(sys.io.File.getContent(file()));
			// No place until the board is dragged.
			if (read.x != null && read.y != null) {
				boardX = read.x;
				boardY = read.y;
			}
			large = read.large == true;
			if (read.choices != null)
				choose(read.choices);
			if (read.presets != null) {
				var kept:Array<Dynamic> = read.presets;
				for (i in 0...Presets.COUNT)
					presets[i] = kept[i];
			}
			if (read.favorites != null) {
				var saved:Array<Dynamic> = read.favorites;
				for (id in saved)
					favorites.set(id, true);
			}
		} catch (e:Dynamic) {
			ctx.log("board.json could not be read, starting fresh. " + e);
		}
	}

	function seenFile():String {
		return ctx.data + "/seen.json";
	}

	/** Pairs of friend id and seconds. */
	function loadSeen():Void {
		try {
			if (!sys.FileSystem.exists(seenFile()))
				return;
			var pairs:Array<Array<Float>> = Json.parse(sys.io.File.getContent(seenFile()));
			for (pair in pairs)
				seen.set(Std.int(pair[0]), pair[1]);
		} catch (e:Dynamic) {
			ctx.log("seen.json could not be read, starting fresh. " + e);
		}
	}

	/** Written only when someone went offline, and only for friends still in the list. */
	function saveSeen():Void {
		if (!seenChanged)
			return;
		seenChanged = false;
		var friendIds = [for (id in ids) id => true];
		try {
			sys.io.File.saveContent(seenFile(), Json.stringify([
				for (id in seen.keys())
					if (friendIds.exists(id) || ids.length == 0) [id, Math.round(seen.get(id))]
			]));
		} catch (e:Dynamic) {
			ctx.log("seen.json could not be saved. " + e);
		}
	}

	public function save():Void {
		unsaved = false;
		try {
			sys.io.File.saveContent(file(), Json.stringify({
				x: boardX,
				y: boardY,
				large: large,
				choices: choices(),
				presets: presets,
				favorites: [for (id in favorites.keys()) id]
			}));
		} catch (e:Dynamic) {
			ctx.log("board.json could not be saved. " + e);
		}
	}
}
