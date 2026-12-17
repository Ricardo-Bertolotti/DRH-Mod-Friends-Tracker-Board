package mods.friends_tracker_board;

/** Where each column of a row starts. A wider board gives the room to the names and the dungeons. */
class Columns {
	public static inline final NARROWEST = 900;

	public var width(default, null):Float;

	public var favorite(default, null):Float = 6;

	public var hero(default, null):Float = 40;

	public var picture(default, null):Float = 84;

	public var name(default, null):Float = 132;

	public var ascension(default, null):Float;

	public var trophies(default, null):Float;

	public var place(default, null):Float;

	public var time(default, null):Float;

	public var join(default, null):Float;

	public function new(width:Float) {
		this.width = width;
		var half = (width - NARROWEST) / 2;
		ascension = 336 + half;
		trophies = 420 + half;
		place = 512 + half;
		time = width - 186;
		join = width - 90;
	}
}
