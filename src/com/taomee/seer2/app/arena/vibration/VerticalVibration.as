package com.taomee.seer2.app.arena.vibration {
import flash.display.DisplayObject;
import flash.events.Event;
import flash.geom.Point;

public class VerticalVibration {


    private var _target:DisplayObject;

    private var _targetRecordX:Number;

    private var _targetRecordY:Number;

    private var _vibrationPostionVec:Vector.<Point>;

    private var _vibrationIndex:int;

    public function VerticalVibration() {
        super();
        this.initialize();
    }

    private function initialize():void {
        this._vibrationPostionVec = new Vector.<Point>();
        this._vibrationPostionVec.push(new Point(-5, -5));
        this._vibrationPostionVec.push(new Point(5, 5));
        this._vibrationPostionVec.push(new Point(-4, -4));
        this._vibrationPostionVec.push(new Point(4, 4));
        this._vibrationPostionVec.push(new Point(-3, -3));
        this._vibrationPostionVec.push(new Point(3, 3));
        this._vibrationPostionVec.push(new Point(-2, -2));
        this._vibrationPostionVec.push(new Point(2, 2));
        this._vibrationPostionVec.push(new Point(-1, -1));
        this._vibrationPostionVec.push(new Point(1, 1));
    }

    public function vibrate(target:DisplayObject):void {
        if (_target === target) return;
        dispose();
        _target = target;
        _targetRecordX = target.x;
        _targetRecordY = target.y;
        target.addEventListener(Event.ENTER_FRAME, onTargetEnterFrame);
        target.addEventListener(Event.REMOVED_FROM_STAGE, dispose);
    }

    private function onTargetEnterFrame(param1:Event):void {
        if (this._vibrationIndex <= this._vibrationPostionVec.length - 1) {
            this._target.x = this._targetRecordX + this._vibrationPostionVec[this._vibrationIndex].x;
            this._target.y = this._targetRecordY + this._vibrationPostionVec[this._vibrationIndex].y;
            this._vibrationIndex += 1;
        } else {
            this.dispose();
        }
    }

    public function dispose(event:Event = null):void {
        if (!_target) return;
        _target.removeEventListener(Event.ENTER_FRAME, onTargetEnterFrame);
        _target.removeEventListener(Event.REMOVED_FROM_STAGE, dispose);
        _target.x = _targetRecordX;
        _target.y = _targetRecordY;
        _target = null;
        _vibrationIndex = 0;
    }
}
}
