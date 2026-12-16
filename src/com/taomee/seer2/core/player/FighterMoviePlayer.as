package com.taomee.seer2.core.player {
import flash.display.MovieClip;
import flash.events.Event;

import org.taomee.manager.EventManager;
import org.taomee.player.MoviePlayer;
import org.taomee.utils.Tick;

public class FighterMoviePlayer {


    private var _onComplete:Function;

    private var _moviePlayer:MoviePlayer;

    private var _onUpdate:Function;

    public function FighterMoviePlayer(clip:MovieClip, complete:Function = null, frameDuration:uint = 40,
                                       repeatCount:uint = 1, update:Function = null) {
        super();
        if (clip != null) {
            this._onComplete = complete;
            this._onUpdate = update;
            this._moviePlayer = new MoviePlayer(null, frameDuration);
            this._moviePlayer.movie = clip;
            this._moviePlayer.repeatCount = repeatCount;
            Tick.instance.addRender(this.onTick);
            EventManager.addEventListener("DEPOSIT_EVENT", finish);
        }
    }

    private function onTick(elapsed:int):void {
        if (_moviePlayer.setInterval(elapsed)) {
            finish();
        } else if (_onUpdate != null) {
            _onUpdate();
        }
    }

    private function finish(event:Event = null):void {
        // TimePlayer 跨过末帧时会直接结束，先让更新回调看到末帧。
        if (_onUpdate != null) {
            _moviePlayer.currentFrame = _moviePlayer.totalFrames - 1;
            _onUpdate();
        }
        var complete:Function = _onComplete;
        destroy();
        if (complete != null) complete();
    }

    public function destroy():void {
        EventManager.removeEventListener("DEPOSIT_EVENT", finish);
        Tick.instance.removeRender(this.onTick);
        this._moviePlayer = null;
        this._onComplete = null;
        this._onUpdate = null;
    }
}
}
