package com.taomee.seer2.core.utils {
import com.taomee.seer2.core.ui.UIManager;

import flash.display.Bitmap;
import flash.display.BitmapData;
import flash.display.Sprite;
import flash.geom.Matrix;
import flash.text.TextField;
import flash.text.TextFieldAutoSize;
import flash.text.TextFormat;

public class LabelRenderer {

    private static const RENDER_SCALE:Number = 2;

    private static var _tf:TextField;

    private static var _tfFormat:TextFormat;

    private static var _outlineMatrices:Array = [
        new Matrix(1, 0, 0, 1, 2, 0),
        new Matrix(1, 0, 0, 1, 0, 2),
        new Matrix(1, 0, 0, 1, 4, 2),
        new Matrix(1, 0, 0, 1, 2, 4),
        new Matrix(1, 0, 0, 1, 1, 1),
        new Matrix(1, 0, 0, 1, 3, 1),
        new Matrix(1, 0, 0, 1, 1, 3),
        new Matrix(1, 0, 0, 1, 3, 3)
    ];

    private static var _center:Matrix = new Matrix(1, 0, 0, 1, 2, 2);

    {
        initialize();
    }

    public function LabelRenderer(param1:Blocker) {
        super();
    }

    private static function initialize():void {
        _tf = new TextField();
        _tfFormat = new TextFormat("_sans", 12 * RENDER_SCALE);
        _tf.defaultTextFormat = _tfFormat;
    }

    private static function prepareTextFormat(param1:uint):void {
        if (param1 != 12) {
            _tf.defaultTextFormat = new TextFormat("_sans", param1 * RENDER_SCALE);
        } else {
            _tf.defaultTextFormat = _tfFormat;
        }
    }

    public static function getLabelImage(param1:String, param2:uint = 255, param3:uint = 16777215, param4:uint = 12):Bitmap {
        var _loc5_:Bitmap = new Bitmap();
        prepareTextFormat(param4);
        var _loc6_:TextField = changeTextField(param1, param2);
        var _loc7_:BitmapData = new BitmapData(Math.max(1, Math.ceil(_loc6_.width) + 4), Math.max(1, Math.ceil(_loc6_.height) + 4), true, 16777215);
        var _loc8_:TextField = changeTextField(param1, param3);
        for each (var _loc9_:Matrix in _outlineMatrices) {
            _loc7_.draw(_loc8_, _loc9_);
        }
        _loc7_.draw(changeTextField(param1, param2), _center);
        _tf.defaultTextFormat = _tfFormat;
        _loc5_.bitmapData = _loc7_;
        _loc5_.smoothing = true;
        _loc5_.scaleX = 1 / RENDER_SCALE;
        _loc5_.scaleY = 1 / RENDER_SCALE;
        return _loc5_;
    }

    public static function getYearVipImage(param1:String, param2:uint = 255, param3:uint = 16777215, param4:uint = 12):Bitmap {
        var _loc5_:Bitmap = new Bitmap();
        prepareTextFormat(param4);
        var _loc6_:TextField = changeTextField(param1, param2);
        var _loc7_:Number = _loc6_.textWidth / RENDER_SCALE + 2;
        var _loc8_:Sprite = UIManager.getMovieClip("YearVipIconBg") as Sprite;
        var _loc9_:Sprite = new Sprite();
        _loc9_.addChild(_loc8_);
        if (_loc7_ / 40 > 1) {
            _loc8_.scaleX = (_loc7_ / 40) * RENDER_SCALE;
        } else {
            _loc8_.scaleX = RENDER_SCALE;
        }
        _loc8_.scaleY = RENDER_SCALE;
        _loc9_.addChild(_loc6_);
        _loc6_.x = _loc8_.x + (_loc8_.width - _loc6_.width) / 2;
        _loc6_.y = _loc8_.y + (_loc8_.height - _loc6_.height) / 2 + 3 * RENDER_SCALE;
        var _loc10_:BitmapData = new BitmapData(Math.max(1, Math.ceil(_loc9_.width) + 4), Math.max(1, Math.ceil(_loc9_.height) + 4), true, 16777215);
        changeTextField(param1, param3);
        for each (var _loc11_:Matrix in _outlineMatrices) {
            _loc10_.draw(_loc9_, _loc11_);
        }
        changeTextField(param1, param2);
        _loc10_.draw(_loc9_, _center);
        _tf.defaultTextFormat = _tfFormat;
        _loc5_.bitmapData = _loc10_;
        _loc5_.smoothing = true;
        _loc5_.scaleX = 1 / RENDER_SCALE;
        _loc5_.scaleY = 1 / RENDER_SCALE;
        return _loc5_;
    }

    private static function changeTextField(param1:String, param2:uint):TextField {
        _tf.autoSize = TextFieldAutoSize.LEFT;
        _tf.textColor = param2;
        _tf.text = param1;
        return _tf;
    }
}
}

class Blocker {


    public function Blocker() {
        super();
    }
}
