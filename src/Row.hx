package mods.friends_tracker_board;

import account.PlayerSpecialStatus;
import brain.assetRepository.AssetLoadingComponent;
import brain.assetRepository.SwfAsset;
import facade.DBFacade;
import haxe.Timer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import uI.portrait.PlayerPortraitView;

/** One friend's line. Built when the friend comes into view; then only what changed is written. */
class Row {
	public static inline final HEIGHT = 44;

	static inline final PICTURE = 36;

	static inline final FAVORITE = 30;

	static inline final BUTTON = 82;

	public var view(default, null):Sprite;

	public var friend(default, null):Friend;

	var main:Main;

	var loader:AssetLoadingComponent;

	var art:Art;

	var width:Float;

	var favorite:Sprite;

	var favored:Bool;

	var portrait:PlayerPortraitView;

	var hero:Sprite;

	var skin:Int = -1;

	var star:Sprite;

	var cup:Sprite;

	var ascension:TextField;

	var trophies:TextField;

	var place:TextField;

	var time:TextField;

	var button:Button;

	var together:TextField;

	public function new(main:Main, loader:AssetLoadingComponent, art:Art, columns:Columns, friend:Friend, press:Friend->Void,
			favor:Friend->Void) {
		this.main = main;
		this.loader = loader;
		this.art = art;
		this.friend = friend;
		view = new Sprite();
		// Drawn as one picture until something in it changes, not piece by piece on every frame.
		view.cacheAsBitmap = true;
		width = columns.width;
		light(false);
		view.addEventListener(MouseEvent.ROLL_OVER, function(_) light(true));
		view.addEventListener(MouseEvent.ROLL_OUT, function(_) light(false));
		favorite = new Sprite();
		favorite.x = columns.favorite;
		favorite.y = (HEIGHT - 2 - FAVORITE) / 2;
		Ui.onPress(favorite, function() favor(friend));
		view.addChild(favorite);
		favored = main.favorites.exists(friend.id);
		Icons.favorite(favorite, FAVORITE, favored);
		hero = part(columns.hero + PICTURE / 2, HEIGHT / 2 - 1);
		// The game's own portrait view: the Steam picture from the game's cache, the hero until it has one. Bound to
		// the friend, it follows a new picture by itself.
		portrait = new PlayerPortraitView(main.game, PICTURE, false);
		portrait.x = columns.picture + PICTURE / 2;
		portrait.y = HEIGHT / 2 - 1;
		portrait.bindFriend(friend.info);
		view.addChild(portrait);
		// Green and orange names as in the game's own list: it colors them by their first sign.
		var color:Int = friend.name == "" ? 0xFFFFFF : cast PlayerSpecialStatus.getSpecialTextColor(friend.name, cast 0xFFFFFF);
		view.addChild(Ui.text(friend.name, columns.name, 11, columns.ascension - columns.name - 6, 14, color));
		star = part(columns.ascension, 6);
		cup = part(columns.trophies, 8);
		ascension = Ui.text("", columns.ascension + 32, 11, 40, 14, Ui.PURPLE);
		trophies = Ui.text("", columns.trophies + 30, 11, 50, 14, Ui.GOLD);
		place = Ui.text("", columns.place, 12, columns.time - columns.place - 6, 12, Ui.GRAY);
		time = Ui.text("", columns.time, 12, columns.join - columns.time - 4, 12, Ui.BLUE);
		together = Ui.text("With you", columns.join, 12, BUTTON, 12, Ui.GREEN, true);
		for (field in [ascension, trophies, place, time, together])
			view.addChild(field);
		button = new Button("Join", columns.join, 7, BUTTON, HEIGHT - 16, Ui.JOIN, function() press(friend));
		view.addChild(button.view);
	}

	/** The row under the mouse is gold. */
	function light(on:Bool):Void {
		Ui.fill(view, width, HEIGHT - 2, on ? Ui.GOLD : 0xFFFFFF, on ? 0.28 : 0.08);
	}

	public function destroy():Void {
		portrait.destroy();
		if (view.parent != null)
			view.parent.removeChild(view);
	}

	public function update(where:String, withYou:Bool, confirming:Bool):Void {
		var info = friend.info;
		var level:Int = cast info.ascensionLevel;
		if (favored != main.favorites.exists(friend.id)) {
			favored = !favored;
			Icons.favorite(favorite, FAVORITE, favored);
		}
		art.addStar(star, 30);
		art.addCup(cup, 26);
		star.visible = level > 0;
		Ui.set(ascension, level > 0 ? "" + level : "");
		Ui.set(trophies, "" + (info.trophies : Int));
		showHero(cast info.skinId);
		Ui.set(place, where);
		Ui.set(time, howLong());
		Ui.tint(time, main.nodes.exists(friend.id) ? Ui.BLUE : Ui.GRAY);
		var inside = main.inDungeon(friend.id);
		Ui.tint(place, inside ? Ui.GREEN : Ui.GRAY);
		together.visible = inside && withYou;
		button.view.visible = inside && !withYou;
		if (confirming)
			button.show("Leave?", Ui.LEAVE);
		else if (main.full.exists(friend.id))
			button.show("Full", Ui.FULL);
		else
			button.show("Join", Ui.JOIN);
	}

	/** Time in the dungeon or in town. A plus when the friend was already there when first seen: at least that long. */
	function howLong():String {
		if (!main.since.exists(friend.id))
			return lastSeen();
		var minutes = Std.int((Timer.stamp() - main.since.get(friend.id)) / 60);
		var plus = main.earlier.exists(friend.id) ? "+" : "";
		if (minutes < 1)
			return plus == "" ? "just now" : "already there";
		if (minutes < 60)
			return minutes + plus + " min";
		return Std.int(minutes / 60) + " h " + minutes % 60 + plus + " min";
	}

	/** An offline friend: when the mod last saw them online (they may have played since, while your game was closed). */
	function lastSeen():String {
		if (main.nodes.exists(friend.id) || !main.seen.exists(friend.id))
			return "";
		var minutes = Std.int((Date.now().getTime() / 1000 - main.seen.get(friend.id)) / 60);
		if (minutes < 1)
			return "seen just now";
		if (minutes < 60)
			return "seen " + minutes + " min ago";
		var hours = Std.int(minutes / 60);
		if (hours < 24)
			return "seen " + hours + " h ago";
		var days = Std.int(hours / 24);
		return "seen " + days + (days == 1 ? " day ago" : " days ago");
	}

	function part(x:Float, y:Float):Sprite {
		var s = new Sprite();
		s.x = x;
		s.y = y;
		s.mouseEnabled = false;
		s.mouseChildren = false;
		view.addChild(s);
		return s;
	}

	/** The hero's round icon; the game's loader keeps each icon file once for everybody. */
	function showHero(skinId:Int):Void {
		if (skinId == skin)
			return;
		skin = skinId;
		hero.removeChildren();
		var gm = main.game.gameMaster.getSkinByType(cast skinId);
		if (gm == null || gm.UISwfFilepath == null || gm.IconName == null)
			return;
		loader.getSwfAsset(DBFacade.buildFullDownloadPath(gm.UISwfFilepath), function(asset:SwfAsset) {
			var type:Dynamic = asset.getClass(gm.IconName);
			if (type == null || skin != skinId)
				return;
			var clip:MovieClip = cast ASCompat.createInstance(type, []);
			clip.stop();
			var bounds = clip.getBounds(clip);
			var scale = PICTURE / Math.max(bounds.width, bounds.height);
			clip.scaleX = clip.scaleY = scale;
			clip.x = -(bounds.x + bounds.width / 2) * scale;
			clip.y = -(bounds.y + bounds.height / 2) * scale;
			hero.addChild(clip);
		});
	}
}
