package mods.friends_tracker_board;

import account.FriendInfo;

/** A friend on the open board, with what sorting and searching need worked out once. */
class Friend {
	public var id(default, null):Int;

	public var info(default, null):FriendInfo;

	/** The name as the player wrote it: the game sends it HTML-escaped ("&lt;3"). */
	public var name(default, null):String;

	public var searched(default, null):String;

	var letters:Array<Int>;

	public function new(info:FriendInfo) {
		this.info = info;
		id = cast info.id;
		var raw = info.name;
		name = raw == null ? "" : raw.indexOf("&") < 0 ? raw : StringTools.htmlUnescape(raw);
		searched = name.toLowerCase();
		letters = lettersOf(searched);
	}

	public static function compare(a:Friend, b:Friend):Int {
		var order = compareLetters(a.letters, b.letters);
		return order != 0 ? order : a.id - b.id;
	}

	/** Alphabet order, letter by letter (the game's mod compiler cannot order text with `<`). */
	public static function compareLetters(x:Array<Int>, y:Array<Int>):Int {
		var n = x.length < y.length ? x.length : y.length;
		for (i in 0...n)
			if (x[i] != y[i])
				return x[i] - y[i];
		return x.length - y.length;
	}

	/** A lower case text's letters and digits as they read: marks and emoji do not count. */
	public static function lettersOf(text:String):Array<Int> {
		var out:Array<Int> = [];
		for (i in 0...text.length) {
			var c:Int = text.charCodeAt(i);
			// Full-width letters read as plain ones.
			if (c >= 0xFF01 && c <= 0xFF5E)
				c -= 0xFEE0;
			if (c >= 65 && c <= 90)
				c += 32;
			if (isLetter(c))
				out.push(c);
		}
		return out;
	}

	static function isLetter(c:Int):Bool {
		if (c < 128)
			return (c >= 48 && c <= 57) || (c >= 97 && c <= 122);
		if (c < 0xC0 || c == 0xD7 || c == 0xF7)
			return false;
		// Punctuation, arrows, symbols and dingbats; CJK punctuation; surrogates, private use and variation
		// selectors; emoji.
		if (c >= 0x2000 && c <= 0x2BFF)
			return false;
		if (c >= 0x3000 && c <= 0x303F)
			return false;
		if (c >= 0xD800 && c <= 0xF8FF)
			return false;
		return !(c >= 0xFE00 && c <= 0xFE0F) && c != 0xFEFF && c < 0x1F000;
	}
}
