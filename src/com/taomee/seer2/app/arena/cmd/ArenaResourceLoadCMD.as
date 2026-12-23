package com.taomee.seer2.app.arena.cmd {
import com.taomee.seer2.app.arena.ArenaScene;
import com.taomee.seer2.app.arena.data.ArenaDataInfo;
import com.taomee.seer2.app.arena.data.FighterTeam;
import com.taomee.seer2.app.arena.data.TeamInfo;
import com.taomee.seer2.app.arena.decoration.DecorationControl;
import com.taomee.seer2.app.arena.util.FightMode;
import com.taomee.seer2.app.arena.util.FightSide;
import com.taomee.seer2.app.net.CommandSet;
import com.taomee.seer2.app.net.Connection;
import com.taomee.seer2.app.popup.AlertManager;
import com.taomee.seer2.core.net.MessageEvent;
import com.taomee.seer2.core.scene.LayerManager;

import flash.utils.IDataInput;

import seer2.next.fight.auto.AutoFightPanel;
import seer2.next.fight.auto.ScriptBattleConsole;
import seer2.next.fight.ui.FightUI;

public class ArenaResourceLoadCMD implements IArenaBaseCMD {

    public static var theSide:uint;

    private var _arenaData:ArenaDataInfo;

    private var _onGetInfoComplete:Function;

    private var _arenaScene:ArenaScene;

    private var _init4FightUi:Function;

    public function ArenaResourceLoadCMD(param1:ArenaDataInfo, param2:Function, arenaScene:ArenaScene, init4FightUi:Function) {
        super();
        this._arenaData = param1;
        this._onGetInfoComplete = param2;
        _arenaScene = arenaScene;
        _init4FightUi = init4FightUi;
        this.init();
    }

    public function init():void {
        FightUI.initProtocolListener();
        Connection.addCommandListener(CommandSet.FIGHT_LOAD_RES_1, this.onGetResourceInfo);
    }

    public function send():void {
        Connection.send(CommandSet.FIGHT_LOAD_RES_1);
    }

    private function onGetResourceInfo(param1:MessageEvent):void {
        Connection.removeCommandListener(CommandSet.FIGHT_LOAD_RES_1, this.onGetResourceInfo);
        var _loc2_:IDataInput = param1.message.getRawData();
        this._arenaData.fightMode = _loc2_.readUnsignedByte();
        var _loc3_:TeamInfo = new TeamInfo(_loc2_, this._arenaData.fightMode);
        var _loc4_:TeamInfo = new TeamInfo(_loc2_, this._arenaData.fightMode);
        if (_loc3_.clientSide == FightSide.LEFT) {
            theSide = 1;
            this._arenaData.leftTeam = new FighterTeam(_loc3_);
            this._arenaData.rightTeam = new FighterTeam(_loc4_);
        } else {
            theSide = 2;
            this._arenaData.rightTeam = new FighterTeam(_loc3_);
            this._arenaData.leftTeam = new FighterTeam(_loc4_);
        }
        if (this._arenaData.leftTeam.subFighterInfo != null || this._arenaData.rightTeam.subFighterInfo != null) {
            this._arenaData.isDoubleMode = true;
        }
        this._arenaData.fightWeather = _loc2_.readUnsignedByte();
        this._arenaData.canCatch = _loc2_.readUnsignedByte() == 0;
        if (FightMode.isPVPMode(this._arenaData.fightMode) == false || this._arenaData.rightTeam.fighterVec.length == 1) {
            if (_loc4_.fightUserInfoVec[0].fighterInfoVec[0].resourceId == 301) {
                DecorationControl.fightPetInfo = _loc4_.fightUserInfoVec[0].fighterInfoVec[0];
            }
            if (_loc4_.fightUserInfoVec[0].fighterInfoVec[0].resourceId == 302) {
                DecorationControl.fightPetInfo = _loc4_.fightUserInfoVec[0].fighterInfoVec[0];
            }
            if (_loc4_.fightUserInfoVec[0].fighterInfoVec[0].resourceId == 304) {
                DecorationControl.fightPetInfo = _loc4_.fightUserInfoVec[0].fighterInfoVec[0];
            }
            if (_loc4_.fightUserInfoVec[0].fighterInfoVec[0].resourceId == 305) {
                DecorationControl.fightPetInfo = _loc4_.fightUserInfoVec[0].fighterInfoVec[0];
            }
            if (_loc4_.fightUserInfoVec[0].fighterInfoVec[0].resourceId == 306) {
                DecorationControl.fightPetInfo = _loc4_.fightUserInfoVec[0].fighterInfoVec[0];
            }
            if (_loc4_.fightUserInfoVec[0].fighterInfoVec[0].resourceId == 307) {
                DecorationControl.fightPetInfo = _loc4_.fightUserInfoVec[0].fighterInfoVec[0];
            }
            if (_loc4_.fightUserInfoVec[0].fighterInfoVec[0].resourceId == 1276) {
                DecorationControl.fightPetInfo = _loc4_.fightUserInfoVec[0].fighterInfoVec[0];
            }
            if (_loc4_.fightUserInfoVec[0].fighterInfoVec[0].resourceId == 1296) {
                DecorationControl.fightPetInfo = _loc4_.fightUserInfoVec[0].fighterInfoVec[0];
            }
        }

        // 服务端若通过 7100 通知本场使用 7101 帧协议，则自动启用 FightUI（不改写用户本地设置）；
        // 原版服务器未下发 7100 时，完全遵循用户自己在设置里选择的经典/现代/改服 UI。
        var useFrameProtocol:Boolean = FightUI.consumeServerFrameProtocol();
        if (AutoFightPanel.simpleView) {
            _init4FightUi();
            var console:ScriptBattleConsole = new ScriptBattleConsole(_arenaScene, _arenaData, useFrameProtocol);
            LayerManager.root.addChildAt(console, 1);
            console.start();
        } else if (FightUI.enable || useFrameProtocol) {
            _init4FightUi();
            var arenaSceneRef:ArenaScene = _arenaScene;
            var arenaDataRef:ArenaDataInfo = _arenaData;
            FightUI.ensureLoaded(function ():void {
                var fightUI:FightUI = new FightUI();
                LayerManager.root.addChildAt(fightUI, 1);
                fightUI.init(arenaSceneRef, arenaDataRef);
            }, function (reason:String):void {
                AlertManager.showAutoCloseAlert(reason, 5, arenaSceneRef.exitFight);
            });
        } else {
            this._onGetInfoComplete();
        }
        this.dispose();
    }

    public function dispose():void {
        this._arenaData = null;
        this._onGetInfoComplete = null;
    }
}
}
