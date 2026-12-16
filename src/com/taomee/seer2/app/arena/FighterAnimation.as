package com.taomee.seer2.app.arena {
import com.taomee.seer2.app.arena.events.FighterEvent;
import com.taomee.seer2.app.arena.util.FighterActionType;
import com.taomee.seer2.app.arena.util.HitInfoConfig;
import com.taomee.seer2.core.animation.IAnimation;
import com.taomee.seer2.core.config.ClientConfig;
import com.taomee.seer2.core.player.FighterMoviePlayer;

import flash.display.FrameLabel;
import flash.display.MovieClip;
import flash.display.Sprite;
import flash.events.Event;

import seer2.next.entry.DynSwitch;

public class FighterAnimation extends Sprite implements IAnimation {

    public static const EVT_END:String = "end";

    public static const EVT_HIT:String = "fighterHit";

    private static const MODE_ATTACK:String = "attack";

    private static const MODE_STOP_IDLE:String = "stopIdle";

    private static const MODE_STOP_LAST_FRAME:String = "stopLastFrame";

    private static const MODE_REPLAY:String = "replay";

    private static const MODE_BLANK:String = "blank";


    private var _mc:MovieClip;

    private var _actionAnimation:MovieClip;

    private var _currentLabel:String;

    private var _mode:String;

    private var _fighterResourceId:uint;

    private var _moviePlayer:FighterMoviePlayer;

    private var _hitFrames:Array;
    private var _nextHit:int;

    public function FighterAnimation() {
        super();
        this.mouseChildren = false;
        this.mouseEnabled = false;
    }

    public function setup(param1:MovieClip, param2:uint):void {
        this._fighterResourceId = param2;
        if (param1 != null) {
            this._mc = param1;
            addChild(this._mc);
            return;
        }
        throw new Error("没有战斗精灵的素材资源！[" + this._fighterResourceId + "]");
    }

    public function get totalFrameNum():uint {
        return this._mc.totalFrames;
    }

    public function get currentFrameIndex():uint {
        return this._mc.currentFrame;
    }

    public function get currentFrameLabel():String {
        return this._mc.currentFrameLabel;
    }

    public function play():void {
        this._mc.play();
    }

    public function stop():void {
        this._mc.stop();
    }

    public function gotoAndPlay(param1:uint):void {
        this._mc.gotoAndPlay(param1);
    }

    public function gotoAndStop(param1:uint):void {
        this._mc.gotoAndStop(param1);
    }

    public function hasLabel(param1:String):Boolean {
        var _loc5_:FrameLabel = null;
        var _loc2_:Array = this._mc.currentLabels;
        var _loc3_:int = int(_loc2_.length);
        var _loc4_:int = 0;
        while (_loc4_ < _loc3_) {
            if ((_loc5_ = _loc2_[_loc4_] as FrameLabel).name == param1) {
                return true;
            }
            _loc4_++;
        }
        return false;
    }

    private function adjustCurrentLabel(param1:String):String {
        if (param1 == FighterActionType.ABOUT_TO_DIE && this.hasLabel(FighterActionType.ABOUT_TO_DIE) == false) {
            return FighterActionType.DEAD;
        }
        if (param1 == FighterActionType.PRESENT && this.hasLabel(FighterActionType.PRESENT) == false) {
            return FighterActionType.IDLE;
        }
        return param1;
    }

    private function calculateMode(label:String):String {
        switch (label) {
            case FighterActionType.IDLE:
                return MODE_REPLAY;
            case FighterActionType.ATK_BUF:
            case FighterActionType.ATK_PHY:
            case FighterActionType.ATK_POW:
            case FighterActionType.INTERCOURSE:
            case FighterActionType.ATK_SPE:
                return MODE_ATTACK;
            case FighterActionType.MISS:
            case FighterActionType.UNDER_ATK:
            case FighterActionType.PRESENT:
            case FighterActionType.CHANGE_STATUS:
                return MODE_STOP_IDLE;
            case FighterActionType.ABOUT_TO_DIE:
            case FighterActionType.DEAD:
            case FighterActionType.WIN:
                return MODE_STOP_LAST_FRAME;
        }
        return MODE_BLANK;
    }

    public function gotoLabel(param1:String):void {
        this.removeActionPlayEventListener();
        this._currentLabel = this.adjustCurrentLabel(param1);
        this._mode = this.calculateMode(this._currentLabel);
        if (this._mode != MODE_BLANK) {
            this._mc.addEventListener(Event.FRAME_CONSTRUCTED, this.onFrameConstructed);
        }
        this._mc.gotoAndStop(this._currentLabel);
    }

    private function onFrameConstructed(event:Event):void {
        if (!_mc || !_mc.numChildren) return;
        _mc.removeEventListener(Event.FRAME_CONSTRUCTED, onFrameConstructed);
        _actionAnimation = _mc.getChildAt(0) as MovieClip;

        if (_mode == MODE_ATTACK) {
            _hitFrames = HitInfoConfig.getHitData(_fighterResourceId).getHitArray(_currentLabel, DynSwitch.hitDmgMode);
            _nextHit = 0;
            var lastFrame:int = _hitFrames[_hitFrames.length - 1];
            if (lastFrame > _actionAnimation.totalFrames) {
                throw new RangeError("精灵 " + _fighterResourceId + " " + _currentLabel +
                        " 打击帧 " + lastFrame + " 超出动作总帧数 " + _actionAnimation.totalFrames);
            }
            playAnimation(doActionEnd, onAttackFrame);
            onAttackFrame();
        } else {
            playAnimation(doActionEnd);
        }
    }

    private function onAttackFrame():void {
        // 一次更新可能跨过多个打击点，按顺序逐个触发。
        while (_nextHit < _hitFrames.length && _hitFrames[_nextHit] <= _actionAnimation.currentFrame) {
            _nextHit++;
            dispatchEvent(FighterEvent.hit(EVT_HIT, _nextHit, _hitFrames.length));
        }
    }

    private function playAnimation(complete:Function, updateFrame:Function = null):void {
        _moviePlayer = new FighterMoviePlayer(_actionAnimation, complete, ClientConfig.timeRate, 1, updateFrame);
    }

    private function removeActionPlayEventListener():void {
        if (this._moviePlayer != null) {
            this._moviePlayer.destroy();
            this._moviePlayer = null;
        }
    }

    private function doActionEnd():void {
        _moviePlayer = null;
        if (_mode == MODE_ATTACK || _mode == MODE_STOP_IDLE) {
            this.gotoLabel(FighterActionType.IDLE);
        } else if (this._mode == MODE_STOP_LAST_FRAME) {
            this._actionAnimation.stop();
        } else if (this._mode == MODE_REPLAY) {
            this.playAnimation(this.onReplayComplete);
        }
        this.dispathchActionEndEvent(EVT_END);
    }

    private function onReplayComplete():void {
        this.playAnimation(this.onReplayComplete);
    }

    private function dispathchActionEndEvent(param1:String):void {
        if (this.hasEventListener(param1)) {
            dispatchEvent(new Event(param1));
        }
    }

    public function isStopAllAnimation(param1:Boolean):void {
    }

    public function update():void {
    }

    public function dispose():void {
        this.removeActionPlayEventListener();
        this._actionAnimation = null;
        if (this._mc != null) {
            _mc.removeEventListener(Event.FRAME_CONSTRUCTED, onFrameConstructed);
            try {
                this._mc.gotoAndStop(FighterActionType.BLANK);
            } catch (e:*) {
            }
            removeChild(this._mc);
        }
        this._mc = null;
    }
}
}
