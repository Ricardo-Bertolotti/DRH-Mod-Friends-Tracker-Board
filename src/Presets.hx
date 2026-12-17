package mods.friends_tracker_board;

import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;

/**
 * Five places to keep filters: a plus saves the ones in use there, its number brings them back, a right-click erases
 * it. Pointing at one tells what it holds and what a click does.
 */
class Presets {
	public static inline final COUNT = 5;

	static inline final LABEL = 58;

	static inline final SIZE = 28;

	static inline final STEP = 34;

	public static inline final WIDTH = LABEL + STEP * COUNT;

	public var view(default, null):Sprite;

	var main:Main;

	/** Runs after a preset was chosen. */
	var chosen:Void->Void;

	var buttons:Array<Button> = [];

	var tip:Sprite;

	var holds:TextField;

	var action:TextField;

	public function new(main:Main, chosen:Void->Void) {
		this.main = main;
		this.chosen = chosen;
		view = new Sprite();
		view.addChild(Ui.text("Presets", 0, 2, LABEL, 12, Ui.GRAY));
		for (i in 0...COUNT)
			add(i);
		tip = new Sprite();
		tip.mouseEnabled = false;
		tip.mouseChildren = false;
		tip.visible = false;
		tip.y = 28;
		holds = Ui.text("", 10, 5, 600, 12, Ui.GOLD);
		action = Ui.text("", 10, 23, 600, 12, 0xFFFFFF);
		tip.addChild(holds);
		tip.addChild(action);
		view.addChild(tip);
	}

	/** The one in use is gold. */
	public function paint():Void {
		for (i in 0...COUNT) {
			var saved = main.presets[i];
			var b:Button = buttons[i];
			b.show(saved == null ? "+" : "" + (i + 1), Ui.PLAIN, saved == null ? Ui.DIM : main.inUse(saved) ? Ui.GOLD : 0xFFFFFF);
		}
	}

	function add(i:Int):Void {
		var b = new Button("", LABEL + i * STEP, 0, SIZE, 22, Ui.PLAIN, function() {
			if (main.presets[i] == null) {
				main.presets[i] = main.choices();
				main.save();
				paint();
			} else {
				main.choose(main.presets[i]);
				chosen();
			}
			explain(i);
		});
		b.view.addEventListener(MouseEvent.RIGHT_CLICK, function(_) {
			main.presets[i] = null;
			main.save();
			paint();
			explain(i);
		});
		b.view.addEventListener(MouseEvent.ROLL_OVER, function(_) explain(i));
		b.view.addEventListener(MouseEvent.ROLL_OUT, function(_) tip.visible = false);
		buttons.push(b);
		view.addChild(b.view);
	}

	function explain(i:Int):Void {
		var saved = main.presets[i];
		Ui.set(holds, saved == null ? "Empty preset" : describe(saved));
		Ui.set(action, saved == null ? "Click to save your filters here" : "Click to use it, right-click to erase it");
		Ui.fill(tip, Math.max(holds.textWidth, action.textWidth) + 24, 46, 0x000000, 1);
		tip.x = LABEL + i * STEP;
		tip.visible = true;
	}

	static function describe(saved:Dynamic):String {
		var parts:Array<String> = [];
		if (saved.name != "")
			parts.push("Name " + saved.name);
		if (saved.map != "")
			parts.push("Map " + saved.map);
		if (saved.favoritesOnly)
			parts.push("Favorites only");
		parts.push(saved.onlineOnly ? "Online only" : "All friends");
		var turned:Bool = saved.descending;
		var by:Int = saved.sorting;
		if (by == Main.BY_TIME)
			parts.push(turned ? "Longest" : "Most recent");
		else if (by == Main.BY_TROPHIES)
			parts.push(turned ? "Lowest trophies" : "Highest trophies");
		else if (by == Main.BY_ASCENSION)
			parts.push(turned ? "Lowest ascension" : "Highest ascension");
		else
			parts.push((by == Main.BY_MAP ? "Map " : "Name ") + (turned ? "Z-A" : "A-Z"));
		return parts.join(", ");
	}
}
