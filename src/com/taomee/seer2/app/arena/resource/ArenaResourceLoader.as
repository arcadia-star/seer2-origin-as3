package com.taomee.seer2.app.arena.resource {
import com.taomee.seer2.app.arena.Fighter;
import com.taomee.seer2.app.arena.data.ArenaDataInfo;
import com.taomee.seer2.app.arena.data.FighterInfo;
import com.taomee.seer2.app.arena.data.FighterTeam;
import com.taomee.seer2.app.arena.decoration.DecorationControl;
import com.taomee.seer2.app.arena.effect.FighterSound;
import com.taomee.seer2.app.arena.effect.SkillEffect;
import com.taomee.seer2.app.arena.effect.SkillSound;
import com.taomee.seer2.app.arena.resource.events.ResourceQueueEvent;
import com.taomee.seer2.app.arena.util.FightMode;
import com.taomee.seer2.app.pet.data.SkillInfo;
import com.taomee.seer2.core.cache.CacheType;
import com.taomee.seer2.core.loader.ContentInfo;
import com.taomee.seer2.core.loader.resource_internal;
import com.taomee.seer2.core.scene.LayerManager;
import com.taomee.seer2.core.sound.SoundManager;
import com.taomee.seer2.core.utils.DisplayObjectUtil;

import flash.events.Event;
import flash.events.ProgressEvent;

public class ArenaResourceLoader {

    private static var _instance:ArenaResourceLoader;


    private var _onComplete:Function;

    private var _fighters:ResourceQueue;
    private var _background:ResourceQueue;
    resource_internal var onFailure:Function;

    private var _arenaLoadingBar:ArenaLoadingBar;

    public function ArenaResourceLoader() {
        super();
    }

    public static function get instance():ArenaResourceLoader {
        if (_instance == null) {
            _instance = new ArenaResourceLoader();
        }
        return _instance;
    }

    public static function addLoadingBar():void {
        instance.addArenaLoadingBar();
    }

    public static function hideLoadingBar():void {
        instance.removeLoadingBar();
    }

    private function addArenaLoadingBar():void {
        this._arenaLoadingBar = new ArenaLoadingBar();
        LayerManager.stage.addEventListener(Event.RESIZE, this.onResize);
        this.onResize(null);
        this._arenaLoadingBar.addEventListener(Event.CLOSE, this.onArenaLoadingBarClose);
        LayerManager.topLayer.addChild(this._arenaLoadingBar);
    }

    private function onResize(param1:Event):void {
        this._arenaLoadingBar.scaleX = LayerManager.stage.stageWidth / 1200;
        this._arenaLoadingBar.scaleY = LayerManager.stage.stageHeight / 660;
    }

    private function removeLoadingBar():void {
        // 自定义对战界面会隐藏默认加载条，时间轴仍负责入场结束通知。
        _arenaLoadingBar.visible = false;
    }

    private function closeBar():void {
        LayerManager.stage.removeEventListener(Event.RESIZE, onResize);
        _arenaLoadingBar.removeEventListener(Event.CLOSE, onArenaLoadingBarClose);
        _arenaLoadingBar.dispose();
        DisplayObjectUtil.removeFromParent(_arenaLoadingBar);
        _arenaLoadingBar = null;
        _onComplete = null;
        this.resource_internal::onFailure = null;
        SoundManager.backgroundSoundEnabled = true;
    }

    private function onArenaLoadingBarClose(event:Event):void {
        var ready:Function = _onComplete;
        closeBar();
        ready();
    }

    public function updateLoadingBarShowData(param1:Function, param2:FighterInfo, param3:FighterInfo, param4:FighterInfo, param5:FighterInfo, param6:ArenaDataInfo = null):void {
        this._onComplete = param1;
        this._arenaLoadingBar.setLeftFighterInfo(param2, param4);
        this._arenaLoadingBar.setRightFighterInfo(param3, param5);
        this._arenaLoadingBar.setFightPress(param2, param4, param3, param5);
        if (param6) {
            if (param6.fightMode == FightMode.SINGLE_PVE) {
                if (param3.typeId != 1) {
                    this._arenaLoadingBar.addFightInfoRelation(param3.typeId);
                }
            }
        }
    }

    public function loadFightResource(left:FighterTeam, right:FighterTeam, data:ArenaDataInfo):void {
        _fighters = new ResourceQueue();
        left.createFighter(_fighters, data);
        right.createFighter(_fighters, data);
        _fighters.addEventListener(ProgressEvent.PROGRESS, onQueueProgress);
        _fighters.addEventListener(ResourceQueueEvent.QUEUE_ERROR, onQueueError);
        _fighters.addEventListener(ResourceQueueEvent.QUEUE_COMPLETE, onQueueLoaded);

        // 两批请求共用 QueueLoader 的并发额度，只有精灵动画阻塞开战。
        _background = new ResourceQueue();
        _fighters.startLoad();
        if (!_background) return; // 缓存命中也可能同步报告素材错误。
        if (DecorationControl._isShowDecoration) DecorationControl.startLoad(_background);
        addSkillEffects(left);
        addSkillEffects(right);
        if (SoundManager.isAvailable) {
            addSkillSounds(left);
            addSkillSounds(right);
            for each (var fighter:Fighter in left.fighterVec) {
                var voice:FighterSound = new FighterSound(fighter.fighterInfo.resourceId);
                fighter.setFighterSound(voice);
                _background.addCache(CacheType.SOUND, voice.getSoundUrl(), voice.onSoundLoaded);
            }
        }
        _background.addEventListener(ResourceQueueEvent.QUEUE_COMPLETE, onBackgroundLoaded);
        _background.startLoad();
    }

    private function onQueueProgress(event:ProgressEvent):void {
        _arenaLoadingBar.updateProgress(_fighters.getLoadedPercent());
    }

    private function releaseFighters():void {
        _fighters.removeEventListener(ProgressEvent.PROGRESS, onQueueProgress);
        _fighters.removeEventListener(ResourceQueueEvent.QUEUE_ERROR, onQueueError);
        _fighters.removeEventListener(ResourceQueueEvent.QUEUE_COMPLETE, onQueueLoaded);
        _fighters = null;
    }

    private function onQueueLoaded(event:ResourceQueueEvent):void {
        releaseFighters();
        _arenaLoadingBar.finish();
    }

    private function onBackgroundLoaded(event:ResourceQueueEvent):void {
        _background.removeEventListener(ResourceQueueEvent.QUEUE_COMPLETE, onBackgroundLoaded);
        _background = null;
    }

    private function onQueueError(event:ResourceQueueEvent):void {
        var message:String = _fighters.failure;
        var failed:Function = this.resource_internal::onFailure;
        releaseFighters();
        this.resource_internal::cancel();
        failed(message);
    }

    resource_internal function cancel():void {
        if (_fighters) {
            _fighters.cancelAll();
            releaseFighters();
        }
        if (_background) {
            _background.removeEventListener(ResourceQueueEvent.QUEUE_COMPLETE, onBackgroundLoaded);
            _background.cancelAll();
            _background = null;
        }
        if (_arenaLoadingBar) closeBar();
    }

    private function addSkillEffects(team:FighterTeam):void {
        for each (var fighter:Fighter in team.fighterVec) {
            for each (var skill:SkillInfo in fighter.fighterInfo.skillInfoVec) {
                if (skill.id == 0) continue;
                addEffect(fighter, new SkillEffect(fighter.fighterInfo.bunchId, skill));
            }
        }
    }

    private function addEffect(fighter:Fighter, effect:SkillEffect):void {
        // 特效到达后才交给精灵；已经播过的动作不补播。
        _background.addCache(CacheType.EFFECT, effect.getResourceUrl(), function(info:ContentInfo):void {
            effect.onResourceLoaded(info);
            fighter.addSkillEffect(effect);
        });
    }

    private function addSkillSounds(team:FighterTeam):void {
        for each (var fighter:Fighter in team.fighterVec) addSounds(fighter);
        for each (var substitute:Fighter in team.changeFighterVec) addSounds(substitute);
    }

    private function addSounds(fighter:Fighter):void {
        for each (var skill:SkillInfo in fighter.fighterInfo.skillInfoVec) {
            if (skill.id == 0) continue;
            var sound:SkillSound = new SkillSound(fighter.fighterInfo.bunchId, skill);
            var url:String = sound.getSoundUrl();
            if (!skill.soundId) continue;
            fighter.addSkillSound(sound);
            _background.addCache(CacheType.SOUND, url, sound.onSoundLoaded);
        }
    }
}
}
