package mods.friends_tracker_board;

import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/** The board's colors and texts, in Hero Quick Switch's look. */
class Ui {
	public static inline final GOLD = 0xFFD24A;

	public static inline final PURPLE = 0xD08CFF;

	public static inline final GREEN = 0x8BE28B;

	public static inline final BLUE = 0x6FB7FF;

	public static inline final GRAY = 0xBBBBBB;

	public static inline final DIM = 0x888888;

	/** Fills of buttons. */
	public static inline final JOIN = 0x18C234;

	public static inline final LEAVE = 0xD42020;

	public static inline final FULL = 0xA86A12;

	public static inline final PLAIN = 0x3A3F3A;

	public static inline final PLAIN_OVER = 0x66551F;

	public static function text(value:String, x:Float, y:Float, width:Float, size:Int, color:Int, centred:Bool = false):TextField {
		var field = new TextField();
		var format = new TextFormat("_sans", size, color, true);
		if (centred)
			format.align = TextFormatAlign.CENTER;
		field.defaultTextFormat = format;
		field.selectable = false;
		field.mouseEnabled = false;
		field.x = x;
		field.y = y;
		field.width = width;
		field.height = size + 8;
		field.text = value;
		return field;
	}

	public static function set(field:TextField, value:String):Void {
		if (field.text != value)
			field.text = value;
	}

	public static function tint(field:TextField, color:Int):Void {
		if ((field.textColor : Int) != color)
			field.textColor = color;
	}

	/** Clicked, it lets go of the keyboard: a button that then goes away would keep it, and no key would reach the game. */
	public static function onPress(view:Sprite, press:Void->Void):Void {
		view.buttonMode = true;
		view.tabEnabled = false;
		view.mouseChildren = false;
		view.addEventListener(MouseEvent.CLICK, function(_) {
			if (view.stage != null)
				view.stage.focus = null;
			press();
		});
	}

	public static function fill(s:Sprite, width:Float, height:Float, color:Int, alpha:Float, round:Float = 8):Void {
		s.graphics.clear();
		s.graphics.beginFill(color, alpha);
		s.graphics.drawRoundRect(0, 0, width, height, round, round);
		s.graphics.endFill();
	}
}
