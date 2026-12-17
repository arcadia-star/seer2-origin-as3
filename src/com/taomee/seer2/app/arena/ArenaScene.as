package com.taomee.seer2.app.arena {
import com.taomee.seer2.app.actor.ActorManager;
import com.taomee.seer2.app.actor.events.ActorEvent;
import com.taomee.seer2.app.arena.cmd.ArenaResourceLoadCMD;
import com.taomee.seer2.app.arena.controller.ArenaUIController;
import com.taomee.seer2.app.arena.controller.FightController;
import com.taomee.seer2.app.arena.controller.FightWeatherController;
import com.taomee.seer2.app.arena.controller.IArenaUIController;
import com.taomee.seer2.app.arena.controller.IFightController;
import com.taomee.seer2.app.arena.data.ArenaDataInfo;
import com.taomee.seer2.app.arena.data.FightResultInfo;
import com.taomee.seer2.app.arena.data.FighterTeam;
import com.taomee.seer2.app.arena.decoration.DecorationControl;
import com.taomee.seer2.app.arena.events.FightStartEvent;
import com.taomee.seer2.app.arena.resource.ArenaResourceLoader;
import com.taomee.seer2.app.arena.util.FightMode;
import com.taomee.seer2.app.dialog.DialogPanel;
import com.taomee.seer2.app.gameRule.door.support.PVPDoorSupport;
import com.taomee.seer2.app.net.CommandSet;
import com.taomee.seer2.app.net.Connection;
import com.taomee.seer2.app.popup.AlertManager;
import com.taomee.seer2.core.loader.resource_internal;
import com.taomee.seer2.core.net.MessageEvent;
import com.taomee.seer2.core.scene.BaseScene;
import com.taomee.seer2.core.scene.LayerManager;
import com.taomee.seer2.core.scene.SceneManager;

import flash.display.Sprite;
import flash.events.Event;

import seer2.next.fight.auto.AutoFightPanel;

public class ArenaScene extends BaseScene {


    private var _arenaData:ArenaDataInfo;
    private var _loader:ArenaResourceLoader;
    private var _interrupted:Boolean;

    private var _fightController:IFightController;

    private var _arenaUIController:IArenaUIController;

    private var _weatherController:FightWeatherController;

    public function ArenaScene(param1:int) {
        this._arenaData = new ArenaDataInfo();
        super(param1);
    }

    override protected function updateScene():void {
        super.updateScene();
        var _loc1_:int = int(mapModel.ground.width);
        mapModel.ground.x = LayerManager.root.width - _loc1_ >> 1;
    }

    override protected function onTick(param1:int):void {
        super.onTick(param1);
        if (mapModel && mapModel.front && mapModel.front.parent && (LayerManager.stage.stageWidth < 1200 || LayerManager.stage.stageHeight < 660)) {
            mapModel.front.parent.x = 0;
            mapModel.front.parent.y = 0;
        }
    }

    override protected function syncToServer():void {
        ActorManager.addEventListener(ActorEvent.ACTOR_SYNC_SVR, this.onActorSyncSvr);
        ActorManager.syncToServer();
    }

    override public function dispose():void {
        ActorManager.removeEventListener(ActorEvent.ACTOR_SYNC_SVR, onActorSyncSvr);
        stopListeningForFightEnd();
        if (_loader) {
            _loader.resource_internal::cancel();
            _loader = null;
            if (!_fightController && DecorationControl._isShowDecoration) DecorationControl.dispose();
        }
        if (this._fightController != null) {
            this._fightController.dispose();
            this._fightController = null;
        }
        if (this._arenaUIController != null) {
            this._arenaUIController.dispose();
            this._arenaUIController = null;
        }
        if (this._weatherController != null) {
            this._weatherController.dispose();
            this._weatherController = null;
        }
        this._arenaData.dispose();
        super.dispose();
    }

    public function exitFight():void {
        var _loc1_:uint = uint(SceneManager.prevMapID);
        if (this.fightMode == FightMode.FIGHT_PVP_DOOR_NORMAL || this.fightMode == FightMode.FIGHT_PVP_DOOR_50V50) {
            _loc1_ = PVPDoorSupport.getInstance().supportInfo.targetMapId;
        }
        SceneManager.changeScene(SceneManager.prevSceneType, _loc1_);
        AutoFightPanel.FightOverEvent.dispatchEvent(new Event("fightOverEvent"));
    }

    public function updateWeather(param1:uint):void {
        if (this._weatherController == null) {
            this._weatherController = new FightWeatherController(this.fightMode, this);
            if (Boolean(this._arenaUIController) && Boolean(this._arenaUIController.getContent())) {
                this._weatherController.addPar(this._arenaUIController.getContent());
            }
        }
        this._weatherController.updateWeather(param1);
    }

    private function onActorSyncSvr(event:ActorEvent):void {
        ActorManager.removeEventListener(ActorEvent.ACTOR_SYNC_SVR, onActorSyncSvr);
        completeMap();
        DialogPanel.hide();
        Connection.addCommandListener(CommandSet.FIGHT_END_1507, onLoadingFightEnd);
        new ArenaResourceLoadCMD(_arenaData, onTeamsReady, this, stopListeningForFightEnd).send();
    }

    private function onTeamsReady():void {
        loadArenaResources(startFight, _arenaData);
    }

    protected function loadArenaResources(ready:Function, showData:ArenaDataInfo = null):void {
        _loader = ArenaResourceLoader.instance;
        _loader.resource_internal::onFailure = onResourceFailure;
        ArenaResourceLoader.addLoadingBar();
        if (showData) FightManager.dispatchEvent(new FightStartEvent(FightStartEvent.FIGHT_LOADING_START));
        _loader.updateLoadingBarShowData(ready, leftTeam.mainFighterInfo, rightTeam.mainFighterInfo,
                leftTeam.subFighterInfo, rightTeam.subFighterInfo, showData);
        _loader.loadFightResource(leftTeam, rightTeam, arenaData);
    }

    private function stopListeningForFightEnd():void {
        Connection.removeCommandListener(CommandSet.FIGHT_END_1507, onLoadingFightEnd);
    }

    private function onLoadingFightEnd(event:MessageEvent):void {
        var result:FightResultInfo = new FightResultInfo(event.message.getRawData());
        result.updateWinnerSider(fightMode, leftTeam, rightTeam);
        if (FightManager.currentFightRecord != null) {
            FightManager.currentFightRecord.endReason = result.endReason;
            FightManager.currentFightRecord.fightResult = result.showWinnerSider;
        }
        _interrupted = true;
    }

    private function onResourceFailure(reason:String):void {
        stopListeningForFightEnd();
        FightManager.dispatchEvent(new FightStartEvent(FightStartEvent.FIGHT_LOADING_END));
        AlertManager.showAutoCloseAlert("战斗精灵加载失败：" + reason, 5, exitFight);
    }

    private function startFight():void {
        stopListeningForFightEnd();
        if (_interrupted) {
            AlertManager.showAutoCloseAlert("对手已逃跑", 3, exitFight);
        } else {
            _arenaUIController = new ArenaUIController(this);
            _fightController = new FightController(this);
            updateWeather(_arenaData.fightWeather);
            _arenaUIController.startActiveFighter();
            _fightController.startFighter();
        }
        FightManager.dispatchEvent(new FightStartEvent(FightStartEvent.FIGHT_LOADING_END));
    }

    public function sortAllFighters():void {
        var ctt:Sprite;
        var len:uint;
        var i:uint;
        var sortByY:Function = null;
        var addToSortArray:Function = function (param1:Fighter, param2:Vector.<Fighter>):void {
            if (param1 != null) {
                param2.push(param1);
            }
        };
        sortByY = function (param1:Fighter, param2:Fighter):int {
            var _loc5_:uint = 0;
            var _loc6_:uint = 0;
            var _loc3_:uint = param1.fighterInfo.position;
            var _loc4_:uint = param2.fighterInfo.position;
            if (_loc3_ < _loc4_) {
                return 1;
            }
            if (_loc3_ == _loc4_) {
                _loc5_ = uint(param1.fighterSide);
                _loc6_ = uint(param2.fighterSide);
                if (_loc5_ < _loc6_) {
                    return 1;
                }
                return -1;
            }
            return -1;
        };
        var fighters:Vector.<Fighter> = new Vector.<Fighter>();
        if (this.leftTeam.subFighter != null) {
            addToSortArray(this.leftTeam.mainFighter, fighters);
            addToSortArray(this.leftTeam.subFighter, fighters);
        }
        if (this.rightTeam.subFighter != null) {
            addToSortArray(this.rightTeam.mainFighter, fighters);
            addToSortArray(this.rightTeam.subFighter, fighters);
        }
        fighters = fighters.sort(sortByY);
        ctt = mapModel.content;
        len = fighters.length;
        i = 0;
        while (i < len) {
            ctt.addChild(fighters[i]);
            i++;
        }
        fighters = null;
    }

    public function get fightController():IFightController {
        return this._fightController;
    }

    public function get arenaUIController():IArenaUIController {
        return this._arenaUIController;
    }

    public function get leftTeam():FighterTeam {
        return this._arenaData.leftTeam;
    }

    public function get rightTeam():FighterTeam {
        return this._arenaData.rightTeam;
    }

    public function get fightMode():uint {
        return this._arenaData.fightMode;
    }

    public function get arenaData():ArenaDataInfo {
        return this._arenaData;
    }
}
}
