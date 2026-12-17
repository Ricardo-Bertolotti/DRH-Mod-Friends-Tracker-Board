package mods.friends_tracker_board;

import openfl.display.CapsStyle;
import openfl.display.Graphics;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;
import openfl.display.Shape;
import openfl.display.Sprite;

/** Lucide's x, maximize, minimize, crosshair and eraser icons (lucide.dev), drawn as lines. Their license is in the README. */
class Icons {
	/** Lucide draws on a 24 x 24 square. */
	static inline final SCALE = 0.67;

	public static function close():Shape {
		var icon = make();
		icon.graphics.moveTo(-6, -6);
		icon.graphics.lineTo(6, 6);
		icon.graphics.moveTo(6, -6);
		icon.graphics.lineTo(-6, 6);
		return icon;
	}

	public static function maximize():Shape {
		return corners(9);
	}

	public static function minimize():Shape {
		return corners(4);
	}

	public static function crosshair():Shape {
		var icon = make();
		var g:Graphics = icon.graphics;
		g.drawCircle(0, 0, 10);
		for (side in [-1, 1]) {
			g.moveTo(side * 10, 0);
			g.lineTo(side * 6, 0);
			g.moveTo(0, side * 10);
			g.lineTo(0, side * 6);
		}
		return icon;
	}

	public static function eraser():Shape {
		var icon = make();
		var g:Graphics = icon.graphics;
		g.moveTo(9, 9);
		g.lineTo(-4, 9);
		g.curveTo(-4.8, 9, -5.4, 8.4);
		g.lineTo(-9.4, 4.4);
		g.curveTo(-10.8, 3, -9.4, 1.6);
		g.lineTo(0.6, -8.4);
		g.curveTo(2, -9.8, 3.4, -8.4);
		g.lineTo(9.4, -2.4);
		g.curveTo(10.8, -1, 9.4, 0.4);
		g.lineTo(0.8, 9);
		g.moveTo(-6.9, -0.9);
		g.lineTo(1.9, 7.9);
		return icon;
	}

	/** The favorite star, full or only its outline, centred in a square that takes the clicks. */
	public static function favorite(into:Sprite, size:Float, on:Bool):Void {
		var g:Graphics = into.graphics;
		g.clear();
		g.beginFill(0xFFFFFF, 0.001);
		g.drawRect(0, 0, size, size);
		g.endFill();
		g.lineStyle(1.5, on ? Ui.GOLD : Ui.DIM, 1, false, LineScaleMode.NORMAL, CapsStyle.ROUND, JointStyle.ROUND);
		g.beginFill(Ui.GOLD, on ? 1 : 0.001);
		for (i in 0...11) {
			var radius = i % 2 == 0 ? 9.0 : 4.0;
			var angle = (i / 5 - 0.5) * Math.PI;
			var x = size / 2 + Math.cos(angle) * radius;
			var y = size / 2 + Math.sin(angle) * radius;
			if (i == 0)
				g.moveTo(x, y);
			else
				g.lineTo(x, y);
		}
		g.endFill();
	}

	/** Four rounded corners, turned outwards with their tips at 9 or inwards at 4. */
	static function corners(tip:Float):Shape {
		var icon = make();
		var g:Graphics = icon.graphics;
		var end = 13 - tip;
		var bend = tip == 9 ? 7 : 6;
		for (x in [-1, 1]) {
			for (y in [-1, 1]) {
				g.moveTo(x * end, y * tip);
				g.lineTo(x * bend, y * tip);
				g.curveTo(x * tip, y * tip, x * tip, y * bend);
				g.lineTo(x * tip, y * end);
			}
		}
		return icon;
	}

	/** Centred on 0, 0. */
	static function make():Shape {
		var icon = new Shape();
		icon.graphics.lineStyle(2, 0xFFFFFF, 1, false, LineScaleMode.NORMAL, CapsStyle.ROUND, JointStyle.ROUND);
		icon.scaleX = icon.scaleY = SCALE;
		return icon;
	}
}
