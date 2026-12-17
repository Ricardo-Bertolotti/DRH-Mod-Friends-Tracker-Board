package mods.friends_tracker_board;

import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;

/** A button of one color. Under the mouse it has a gold edge, and a plain one is gold inside too. */
class Button {
	public var view(default, null):Sprite;

	var label:TextField;

	var width:Float;

	var height:Float;

	var color:Int;

	var over:Bool = false;

	public function new(caption:String, x:Float, y:Float, width:Float, height:Float, color:Int, press:Void->Void) {
		this.width = width;
		this.height = height;
		this.color = color;
		view = new Sprite();
		// One picture too, as each row is.
		view.cacheAsBitmap = true;
		view.x = x;
		view.y = y;
		label = Ui.text(caption, 0, (height - 18) / 2, width, 12, 0xFFFFFF, true);
		view.addChild(label);
		paint();
		view.addEventListener(MouseEvent.ROLL_OVER, function(_) hover(true));
		view.addEventListener(MouseEvent.ROLL_OUT, function(_) hover(false));
		Ui.onPress(view, press);
	}

	public function show(caption:String, color:Int, textColor:Int = 0xFFFFFF):Void {
		Ui.set(label, caption);
		Ui.tint(label, textColor);
		if (color == this.color)
			return;
		this.color = color;
		paint();
	}

	function hover(value:Bool):Void {
		over = value;
		paint();
	}

	function paint():Void {
		Ui.fill(view, width, height, over && color == Ui.PLAIN ? Ui.PLAIN_OVER : color, over ? 1 : 0.85);
		if (!over)
			return;
		view.graphics.lineStyle(1.5, Ui.GOLD);
		view.graphics.drawRoundRect(0, 0, width, height, 8, 8);
	}
}
