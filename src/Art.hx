package mods.friends_tracker_board;

import brain.assetRepository.AssetLoadingComponent;
import brain.assetRepository.SwfAsset;
import facade.DBFacade;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObjectContainer;
import openfl.display.PixelSnapping;
import openfl.display.Sprite;
import openfl.geom.Matrix;

/**
 * The game's ascension star and trophy cup, from the friend slot of its town screen, without their numbers. Each is
 * drawn once when the board opens, shared by every row, and freed when the board closes.
 */
class Art {
	static inline final TOWN_SWF = "Resources/Art2D/UI/db_UI_town.swf";

	static inline final PIXELS = 64;

	var star:Null<BitmapData>;

	var cup:Null<BitmapData>;

	/** `ready` runs once the art is in: maybe at once, before this constructor returns. */
	public function new(loader:AssetLoadingComponent, ready:Void->Void) {
		loader.getSwfAsset(DBFacade.buildFullDownloadPath(TOWN_SWF), function(asset:SwfAsset) {
			var type:Dynamic = asset.getClass("friend_slot");
			if (type == null)
				return;
			var slot:DisplayObjectContainer = cast ASCompat.createInstance(type, []);
			star = draw(slot, "friend_ascension");
			cup = draw(slot, "friend_level");
			ready();
		});
	}

	public function dispose():Void {
		if (star != null)
			star.dispose();
		if (cup != null)
			cup.dispose();
		star = null;
		cup = null;
	}

	public function addStar(into:Sprite, size:Float):Void {
		add(star, into, size);
	}

	public function addCup(into:Sprite, size:Float):Void {
		add(cup, into, size);
	}

	static function add(data:Null<BitmapData>, into:Sprite, size:Float):Void {
		if (data == null || into.numChildren > 0)
			return;
		var image = new Bitmap(data, PixelSnapping.AUTO, true);
		image.width = size;
		image.height = size;
		into.addChild(image);
	}

	/** One part of the friend slot, without its number, in a square. */
	static function draw(slot:DisplayObjectContainer, name:String):Null<BitmapData> {
		var child = slot.getChildByName(name);
		if (!Std.isOfType(child, DisplayObjectContainer))
			return null;
		var part:DisplayObjectContainer = cast child;
		var number = part.getChildByName("level");
		if (number != null)
			part.removeChild(number);
		var bounds = part.getBounds(part);
		var scale = PIXELS / Math.max(bounds.width, bounds.height);
		var matrix = new Matrix();
		matrix.translate(-(bounds.x + bounds.width / 2), -(bounds.y + bounds.height / 2));
		matrix.scale(scale, scale);
		matrix.translate(PIXELS / 2, PIXELS / 2);
		var data = new BitmapData(PIXELS, PIXELS, true, 0);
		data.draw(part, matrix, null, null, null, true);
		return data;
	}
}
