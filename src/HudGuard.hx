package mods.friends_tracker_board;

import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.MouseEvent;

/**
 * Keeps the mouse over the board for the board. In a dungeon the HUD listens on the stage before anyone else, and
 * takes every click over its own buttons, whatever a mod draws on them. It does not look while the stage's
 * `mouseChildren` is off: so that is off for the moment the HUD hears an event meant for the board, and on again
 * right after, before the event goes on to the board.
 */
class HudGuard {
	static final EVENTS = [
		MouseEvent.MOUSE_MOVE,
		MouseEvent.MOUSE_DOWN,
		MouseEvent.MOUSE_UP,
		MouseEvent.CLICK,
		MouseEvent.RIGHT_MOUSE_DOWN,
		MouseEvent.RIGHT_MOUSE_UP,
		MouseEvent.RIGHT_CLICK
	];

	/** The HUD listens at this priority. */
	static inline final HUD = 1000;

	var stage:Stage;

	var board:Sprite;

	/** Whether the stage is off because of us: the game turns it off too, and that is not ours to undo. */
	var off:Bool = false;

	var before:MouseEvent->Void;

	var after:MouseEvent->Void;

	public function new(board:Sprite) {
		this.board = board;
		stage = board.stage;
		// Kept in fields, so the very same listeners are removed.
		before = function(e:MouseEvent) {
			restore();
			if (Std.isOfType(e.target, DisplayObject) && board.contains(cast e.target)) {
				off = true;
				stage.mouseChildren = false;
			}
		};
		after = function(_) restore();
		for (type in EVENTS) {
			stage.addEventListener(type, before, true, HUD + 1);
			stage.addEventListener(type, after, true, HUD - 1);
			// The HUD keeps the release of a press that began on it, so `after` misses that one. With the stage off,
			// the next event is the stage's own and comes here.
			stage.addEventListener(type, after);
		}
	}

	public function dispose():Void {
		for (type in EVENTS) {
			stage.removeEventListener(type, before, true);
			stage.removeEventListener(type, after, true);
			stage.removeEventListener(type, after);
		}
		restore();
	}

	function restore():Void {
		if (!off)
			return;
		off = false;
		stage.mouseChildren = true;
	}
}
