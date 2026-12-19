package com.taomee.seer2.app.arena.controller {
import com.taomee.seer2.app.actor.ActorManager;
import com.taomee.seer2.app.arena.ArenaScene;
import com.taomee.seer2.app.arena.FightManager;
import com.taomee.seer2.app.arena.Fighter;
import com.taomee.seer2.app.arena.animation.ArenaAnimationManager;
import com.taomee.seer2.app.arena.animation.ArenaAnimationType;
import com.taomee.seer2.app.arena.cmd.ResourceReadyCMD;
import com.taomee.seer2.app.arena.cmd.UseChangeCMD;
import com.taomee.seer2.app.arena.data.*;
import com.taomee.seer2.app.arena.decoration.DecorationControl;
import com.taomee.seer2.app.arena.events.FightStartEvent;
import com.taomee.seer2.app.arena.parser.FightTurnResultParser;
import com.taomee.seer2.app.arena.processor.*;
import com.taomee.seer2.app.arena.util.*;
import com.taomee.seer2.app.config.FitConfig;
import com.taomee.seer2.app.config.ItemConfig;
import com.taomee.seer2.app.config.item.EmblemItemDefinition;
import com.taomee.seer2.app.config.pet.PetFitDefinition;
import com.taomee.seer2.app.config.skill.SkillTypeRelation;
import com.taomee.seer2.app.inventory.ItemManager;
import com.taomee.seer2.app.net.CommandSet;
import com.taomee.seer2.app.net.Connection;
import com.taomee.seer2.app.pet.data.PetInfo;
import com.taomee.seer2.app.pet.data.PetInfoManager;
import com.taomee.seer2.app.pet.events.PetInfoEvent;
import com.taomee.seer2.app.popup.ServerMessager;
import com.taomee.seer2.core.module.ModuleManager;
import com.taomee.seer2.core.scene.SceneManager;
import com.taomee.seer2.core.scene.events.SceneEvent;
import com.taomee.seer2.core.sound.SoundManager;
import com.taomee.seer2.core.utils.DisplayObjectUtil;
import com.taomee.seer2.core.utils.URLUtil;

import flash.display.Sprite;
import flash.events.Event;

import seer2.next.fight.auto.AutoFightPanel;

public class FightController implements IFightController {

    private static var _isFightAngle:Boolean;

    public static var isChangeSuccess:uint = 0;

    public static var isRightPetDead:Boolean;

    public static var isLeftPetDead:Boolean;

    private static var metamorphosis:Boolean;

    private var angerCorrecter:AngerCorrecter;

    private var _processores:Vector.<ArenaProcessor>;

    private var _scene:ArenaScene;

    private var _turnResultParser:FightTurnResultParser;

    private var _revenueInfo:RevenueInfo;

    private var _resultInfo:FightResultInfo;

    private var _fightChangeController:FightChangeController;

    private var _fightState:String;

    private var _buffResultInfoVec:Vector.<BuffResultInfo>;

    private var _turnResultInfoVec:Vector.<TurnResultInfo>;

    private var _pvpFightChangeInfos:Vector.<PvpFightChangeInfo>;

    private var _extraHpBatches:Vector.<ExtraHpBatchInfo>;

    private var _stateSyncQueue:Vector.<StateSyncInfo>;

    private var _hasServerStateSync:Boolean = false;

    public function FightController(param1:ArenaScene) {
        this._pvpFightChangeInfos = new Vector.<PvpFightChangeInfo>();
        this._extraHpBatches = new Vector.<ExtraHpBatchInfo>();
        this._stateSyncQueue = new Vector.<StateSyncInfo>();
        super();
        this._scene = param1;
        FightController.isChangeSuccess = 0;
        FightController.isRightPetDead = false;
        FightController.isLeftPetDead = false;
        this._fightChangeController = new FightChangeController(this._scene);
        this.changeFighterState(FightState.PRESENTATION);
        if (this._turnResultParser == null) {
            this._turnResultParser = new FightTurnResultParser(this._scene);
            this._turnResultParser.addEventListener(FightTurnResultParser.PARSE_END, this.turnParseEnd);
        }
        this.angerCorrecter = AngerCorrecter.getInstance();
        this._turnResultInfoVec = new Vector.<TurnResultInfo>();
        this._buffResultInfoVec = new Vector.<BuffResultInfo>();
        this._processores = new Vector.<ArenaProcessor>();
        this._processores.push(new Processor_1501(this._scene));
        this._processores.push(new Processor_1502(this._scene));
        this._processores.push(new Processor_2(this._scene));
        this._processores.push(new Processor_3(this._scene));
        this._processores.push(new Processor_7(this._scene));
        this._processores.push(new Processor_5(this._scene));
        this._processores.push(new Processor_1507(this._scene));
        this._processores.push(new Processor_9(this._scene));
        this._processores.push(new Processor_8(this._scene));
        this._processores.push(new Processor_1031(this._scene));
        this._processores.push(new Processor_10(this._scene));
        this._processores.push(new Processor_11(this._scene));
        this._processores.push(new Processor_12(this._scene));
        this._processores.push(new Processor_15(this._scene));
        this._processores.push(new Processor_16(this._scene));
        this._processores.push(new Processor_17(this._scene));
        this._processores.push(new Processor_18(this._scene));
        this._processores.push(new Processor_19(this._scene));
        this._processores.push(new Processor_7101(this._scene));
        this._processores.push(new Processor_7102(this._scene));
    }

    public function addPar(param1:Sprite):void {
    }

    public function parseTurnResult():void {
        var turnResultInfoSort:Function = null;
        turnResultInfoSort = function (param1:TurnResultInfo, param2:TurnResultInfo):int {
            if (param1.notifyIndex > param2.notifyIndex) {
                return -1;
            }
            return 1;
        };
        this.changeFighterState(FightState.FIGHTING);
        this._turnResultInfoVec = this._turnResultInfoVec.sort(turnResultInfoSort);
        this._turnResultParser.parseTurnResult(this._turnResultInfoVec, this._buffResultInfoVec);
    }

    private function turnParseEnd(param1:Event = null):void {
        Connection.releaseCommand(CommandSet.FIGHT_CHANGE_PET_19);
        Connection.blockCommand(CommandSet.FIGHT_CHANGE_PET_19);
        this.checkPetFit();
        this.checkPlayCatchMovie();
        this.excutePvpFightInfo();
        this.checkFightEnd();
        if (DecorationControl._isShowDecoration) {
            DecorationControl.update();
        }
        this._turnResultParser.parsingTurnResultInfo = null;
    }

    private function checkPetFit():void {
        var _loc3_:FighterTurnResultInfo = null;
        var _loc4_:Fighter = null;
        var _loc5_:PetFitDefinition = null;
        var _loc1_:TurnResultInfo = this._turnResultParser.parsingTurnResultInfo;
        var _loc2_:Boolean = this._scene.arenaData.isFightEnd;
        if (Boolean(_loc1_) && _loc2_ == false) {
            for each(_loc3_ in _loc1_.fighterTurnResultInfoVec) {
                _loc4_ = this._scene.arenaData.getFighter(_loc3_.userId, _loc3_.catchTime);
                if (!_loc3_.isAtker) {
                    continue;
                }
                if (!(Boolean(_loc5_ = FitConfig.formSkillIdGetPetFitDefinition(_loc3_.skillId)) && (FitConfig.checkPetType(_loc5_) || _loc3_.userId != ActorManager.actorInfo.id))) {
                    continue;
                }
                DisplayObjectUtil.removeFromParent(_loc4_);
                ArenaAnimationManager.abortCountDown();
                Connection.releaseCommand(CommandSet.FIT_CHANGE_HP_POS_18);
                Connection.blockCommand(CommandSet.FIT_CHANGE_HP_POS_18);
                if (_loc3_.userId != ActorManager.actorInfo.id) {
                    this.updateFitPet(this.rightTeam, _loc5_);
                    continue;
                }
                this.updateFitPet(this.leftTeam, _loc5_);
                _isFightAngle = true;
                new UseChangeCMD(this.leftTeam.getFighterToBounchId(_loc5_.id).fighterInfo.catchTime).send();
                if (_loc5_.type == "void") {
                    continue;
                }
                switch (_loc5_.type) {
                    case "item":
                        ItemManager.reduceItemQuantity(_loc5_.content, 1);
                        break;
                }
            }
        }
    }

    private function updateFitPet(param1:FighterTeam, param2:PetFitDefinition):void {
        if (param1.getFighterToBounchId(param2.id) == null) {
            return;
        }
        param1.replaceFighterPositionWithActive(FightPostion.MAIN, param1.getFighterToBounchId(param2.id));
        param1.getFighterToBounchId(param2.id).updatePosition();
        param1.getFighterToBounchId(param2.id).fighterInfo.fightAnger = param1.getFighterToBounchId(param2.id).fighterInfo.fightAnger + param2.anger;
        this._scene.mapModel.content.addChild(param1.getFighterToBounchId(param2.id));
    }

    private function checkPlayCatchMovie():void {
        var _loc1_:FighterTurnResultInfo = this.rightMainFighter.fighterTurnResultInfo;
        var _loc2_:BuffResultInfo = this.rightMainFighter.fighterBuffResultInfo;
        if (_loc1_ != null && _loc1_.isDying == true || _loc2_ != null && _loc2_.isDying == true) {
            if (this._scene.arenaData.fightMode == 3 && this._scene.arenaData.canCatchAfterSptDead) {
                this._scene.arenaData.canCatchAfterSptDeadNow = true;
            }
            ArenaAnimationManager.createAnimation(ArenaAnimationType.CATCHHIT);
        }
    }

    private function checkFightEnd():void {
        var showFightResultPanel:Function = null;
        var fightMode:uint = 0;
        var delayTime:int = 0;
        var showTeamWin:Function = function (param1:FighterTeam):void {
            var _loc2_:Fighter = param1.mainFighter;
            var _loc3_:Fighter = param1.subFighter;
            _loc2_.action = FighterActionType.WIN;
            if (_loc3_ != null) {
                _loc3_.action = FighterActionType.WIN;
            }
        };
        var showTeamFailure:Function = function (param1:FighterTeam):void {
            var _loc2_:Fighter = param1.mainFighter;
            var _loc3_:Fighter = param1.subFighter;
            if (_loc2_.action != FighterActionType.DEAD) {
                _loc2_.action = FighterActionType.DEAD;
            }
            if (_loc3_ != null && _loc3_.action != FighterActionType.DEAD) {
                _loc3_.action = FighterActionType.DEAD;
            }
        };
        showFightResultPanel = function (param1:Object):void {
            var _loc2_:int = int(param1["delayTime"]);
            if (_resultInfo.showWinnerSider == FightSide.RIGHT) {
                SoundManager.backgroundSoundEnabled = true;
            }
            var _loc3_:Object = {
                "petInfoVec": PetInfoManager.getAllBagPetInfo(),
                "revenueInfo": _revenueInfo,
                "resultInfo": _resultInfo,
                "fightMode": fightMode,
                "closeHandler": exitFight,
                "delayTime": _loc2_
            };
            ModuleManager.toggleModule(URLUtil.getAppModule("FightResultPanel"), "正在打开战斗结算面板...", _loc3_);
        };
        var isFightEnd:Boolean = this._scene.arenaData.isFightEnd;
        if (isFightEnd == true) {
            ArenaUIIsNew.enableClick = false;
            ArenaAnimationManager.abortCountDown();
            if (this._resultInfo.showWinnerSider == FightSide.LEFT) {
                showTeamWin(this.leftTeam);
                showTeamFailure(this.rightTeam);
            } else {
                showTeamWin(this.rightTeam);
                showTeamFailure(this.leftTeam);
            }
            if (AutoFightPanel.isRunning) {
                this.exitFight();
                return;
            }
            fightMode = this._scene.fightMode;
            delayTime = 0;
            if (fightMode == FightMode.FIGHT_RING) {
                delayTime = -1;
            }
            ArenaAnimationManager.createAnimation(ArenaAnimationType.KOANIMATION, null, showFightResultPanel, {"delayTime": delayTime});
        } else {
            this.startNextTurn();
        }
    }

    public function changeFighter(param1:uint, param2:uint, param3:uint, param4:uint = 1):void {
        this._fightChangeController.changeFighter(param1, param2, param3, param4);
    }

    public function checkRightFighterChanged():void {
        this._fightChangeController.checkRightFighterChanged();
    }

    public function changeFighterState(param1:String):void {
        this._fightState = param1;
    }

    public function get state():String {
        return this._fightState;
    }

    public function addBuffResultInfo(param1:BuffResultInfo):void {
        this._buffResultInfoVec.push(param1);
    }

    public function addTurnResultInfo(param1:TurnResultInfo):void {
        this._turnResultInfoVec.push(param1);
    }

    public function addPvpFightInfo(param1:PvpFightChangeInfo):void {
        this._pvpFightChangeInfos.push(param1);
    }

    public function get hasServerStateSync():Boolean {
        return this._hasServerStateSync;
    }

    public function addExtraHpBatch(param1:ExtraHpBatchInfo):void {
        this._extraHpBatches.push(param1);
    }

    public function addStateSync(param1:StateSyncInfo):void {
        this._hasServerStateSync = true;
        if (param1.reason == StateSyncInfo.REASON_SWITCH && this._fightState != FightState.FIGHTING && this._turnResultInfoVec.length == 0 && this._extraHpBatches.length == 0) {
            this.applyStateSync(param1);
            return;
        }
        this._stateSyncQueue.push(param1);
    }

    public function consumeTurnExtraHp(param1:int):void {
        if (param1 <= 0 || this._extraHpBatches.length == 0) {
            return;
        }
        var _loc2_:Vector.<ExtraHpBatchInfo> = new Vector.<ExtraHpBatchInfo>();
        var _loc3_:uint = 0;
        var _loc4_:int = 0;
        var _loc5_:int = int(this._extraHpBatches.length);
        while (_loc4_ < _loc5_) {
            var _loc6_:ExtraHpBatchInfo = this._extraHpBatches[_loc4_];
            if (_loc6_.phase == ExtraHpBatchInfo.PHASE_TURN && _loc6_.notifyIndex == param1) {
                _loc3_ = this.playExtraHpBatch(_loc6_, _loc3_);
            } else {
                _loc2_.push(_loc6_);
            }
            _loc4_++;
        }
        this._extraHpBatches = _loc2_;
    }

    public function consumeNextTurnEndStateSync():void {
        var _loc1_:int = 0;
        var _loc2_:int = int(this._stateSyncQueue.length);
        while (_loc1_ < _loc2_) {
            if (this._stateSyncQueue[_loc1_].reason == StateSyncInfo.REASON_TURN_END) {
                var _loc3_:StateSyncInfo = this._stateSyncQueue.splice(_loc1_, 1)[0];
                this.applyStateSync(_loc3_);
                return;
            }
            _loc1_++;
        }
    }

    public function flushPendingEvents():void {
        var _loc1_:uint = 0;
        while (this._extraHpBatches.length > 0) {
            _loc1_ = this.playExtraHpBatch(this._extraHpBatches.shift(), _loc1_);
        }
        while (this._stateSyncQueue.length > 0) {
            this.applyStateSync(this._stateSyncQueue.shift());
        }
    }

    private function playExtraHpBatch(param1:ExtraHpBatchInfo, param2:uint = 0):uint {
        if (param1 == null || param1.entries == null) {
            return param2;
        }
        var _loc3_:uint = param2;
        var _loc4_:int = 0;
        var _loc5_:int = int(param1.entries.length);
        var _loc6_:Boolean = false;
        while (_loc4_ < _loc5_) {
            var _loc7_:ExtraHpEntryInfo = param1.entries[_loc4_];
            var _loc8_:Fighter = this._scene.arenaData.getFighter(_loc7_.userId, _loc7_.catchTime);
            if (_loc8_ != null) {
                _loc6_ = true;
                if (_loc7_.maxHp > 0) {
                    _loc8_.fighterInfo.maxHp = uint(_loc7_.maxHp);
                }
                _loc8_.fighterInfo.hp = _loc7_.hp > 0 ? uint(_loc7_.hp) : 0;
                var _loc9_:String = _loc7_.label && _loc7_.label.length > 0 ? _loc7_.label : (_loc7_.changeHp < 0 ? "额外伤害" : "体力回复");
                var _loc10_:String = _loc7_.changeHp < 0 ? String(_loc7_.changeHp) : "+" + String(_loc7_.changeHp);
                var _loc11_:String = _loc7_.changeHp < 0 ? "#ff6666" : "#66ff66";
                this.arenaUIController.entryValue("<font color='#00ffff'>" + _loc8_.fighterInfo.name + "</font><font color='#ffffff'> " + _loc9_ + " </font><font color='" + _loc11_ + "'>" + _loc10_ + "</font>");
                if (_loc8_.fighterInfo.position == FightPostion.MAIN || _loc8_.fighterInfo.position == FightPostion.SUB) {
                    if (_loc7_.changeHp > 0) {
                        ArenaAnimationManager.createAnimation(ArenaAnimationType.HPINCREASE, {
                            "fightSide": _loc8_.fighterSide,
                            "fighter": _loc8_,
                            "changedHp": _loc7_.changeHp,
                            "startInterval": _loc3_
                        });
                        _loc3_ += 30;
                    } else if (_loc7_.changeHp < 0) {
                        var _loc12_:int = Math.abs(_loc7_.changeHp);
                        ArenaAnimationManager.createAnimation(ArenaAnimationType.HPDECREASE, {
                            "reducedHp": _loc12_,
                            "initChangeHp": _loc12_,
                            "fighter": _loc8_,
                            "fightSide": _loc8_.fighterSide,
                            "isBaoJi": false,
                            "skillTypeRelation": SkillTypeRelation.YIBAN
                        });
                        if (_loc8_.fighterInfo.hp == 0 && _loc8_.action != FighterActionType.DEAD) {
                            _loc8_.action = FighterActionType.DEAD;
                        }
                    }
                }
            }
            _loc4_++;
        }
        if (_loc6_) {
            this.arenaUIController.updateStatusPanel();
        }
        return _loc3_;
    }

    private function applyStateSync(param1:StateSyncInfo):void {
        if (param1 == null) {
            return;
        }
        if (param1.round > 0) {
            this._scene.arenaData.turnCount = param1.round;
        }
        this._scene.updateWeather(param1.weather);
        var _loc2_:int = 0;
        var _loc3_:int = int(param1.pets.length);
        while (_loc2_ < _loc3_) {
            var _loc4_:PetStateSyncInfo = param1.pets[_loc2_];
            var _loc5_:Fighter = this._scene.arenaData.getFighter(_loc4_.userId, _loc4_.catchTime);
            if (_loc5_ != null) {
                if (_loc4_.maxHp > 0) {
                    _loc5_.fighterInfo.maxHp = uint(_loc4_.maxHp);
                }
                _loc5_.fighterInfo.hp = (_loc4_.alive && _loc4_.hp > 0) ? uint(_loc4_.hp) : 0;
                var _loc6_:int = _loc4_.anger;
                if (_loc6_ < 0) {
                    _loc6_ = 0;
                } else if (_loc6_ > 100) {
                    _loc6_ = 100;
                }
                _loc5_.updateAnger(uint(_loc6_));
                _loc5_.updateFighterBuffer(_loc4_.buffInfoVec);
                _loc5_.fighterInfo.updateStages(
                    _loc4_.changedAtk,
                    _loc4_.changedDefence,
                    _loc4_.changedSpecialAtk,
                    _loc4_.changedSpecialDefence,
                    _loc4_.changedSpeed
                );
            }
            _loc2_++;
        }
        this.arenaUIController.updateStatusPanel();
        this.arenaUIController.updateAngerBar();
    }

    private function excutePvpFightInfo():void {
        var _loc1_:PvpFightChangeInfo = null;
        while (this._pvpFightChangeInfos.length > 0) {
            _loc1_ = this._pvpFightChangeInfos.pop();
            if (_loc1_.catch_time != 0) {
                this.changeFighter(_loc1_.user_id, _loc1_.catch_time, _loc1_.anger, _loc1_.position);
            }
        }
    }

    public function dispose():void {
        var _loc1_:uint = this._processores.length;
        var _loc2_:uint = 0;
        while (_loc2_ < _loc1_) {
            this._processores[_loc2_].dispose();
            _loc2_++;
        }
        this._processores = null;
        if (this._turnResultParser != null) {
            this._turnResultParser.removeEventListener(FightTurnResultParser.PARSE_END, this.turnParseEnd);
            this._turnResultParser.dispose();
            this._turnResultParser = null;
        }
        this.leftTeam.dispose();
        this.rightTeam.dispose();
        this._scene = null;
        this._buffResultInfoVec = null;
        this._turnResultInfoVec = null;
        this._extraHpBatches = null;
        this._stateSyncQueue = null;
        this._revenueInfo = null;
        this._resultInfo = null;
        this._fightChangeController.dispose();
        this._fightChangeController = null;
    }

    public function startFighter():void {
        var count:uint = 0;
        var onAnimationEnd:Function = null;
        onAnimationEnd = function ():void {
            --count;
            if (count <= 0) {
                new ResourceReadyCMD(_scene.arenaData.fightMode).send();
            }
        };
        count = 1;
        ArenaAnimationManager.fighterPresentAnimation(this.leftMainFighter, this._scene.arenaData, onAnimationEnd);
        if (this.leftSubFighter != null) {
            ArenaAnimationManager.fighterPresentAnimation(this.leftSubFighter, this._scene.arenaData, onAnimationEnd);
            count = 2;
        }
    }

    private function angerAndTurnCorrect():void {
        _isFightAngle = false;
        if (this._hasServerStateSync) {
            if (isLeftPetDead) {
                isLeftPetDead = false;
            }
            if (isChangeSuccess == 1 && isRightPetDead) {
                isChangeSuccess = 0;
                isRightPetDead = false;
            }
            if (metamorphosis) {
                metamorphosis = false;
                Processor_19.isChangeIng = false;
            }
            DecorationControl._trunCount += 1;
            return;
        }
        if (this.rightSubFighter != null) {
            this.rightSubFighter.updateAnger(this.rightSubFighter.fighterInfo.fightAnger + 15);
        }
        if (this.leftSubFighter != null) {
            this.leftSubFighter.updateAnger(this.leftSubFighter.fighterInfo.fightAnger + 15);
        }
        if (isLeftPetDead) {
            isLeftPetDead = false;
            return;
        }
        if (isChangeSuccess == 1 && isRightPetDead) {
            isChangeSuccess = 0;
            isRightPetDead = false;
            return;
        }
        if (metamorphosis) {
            this.leftMainFighter.updateAnger(this.leftMainFighter.fighterInfo.fightAnger + 15);
            metamorphosis = false;
            Processor_19.isChangeIng = false;
            return;
        }
        this.angerCorrecter.angerCalulater(this.leftMainFighter, this.rightMainFighter);
        DecorationControl._trunCount += 1;
    }

    private function startNextTurn():void {
        ArenaAnimationManager.hideWaiting();
        this._fightChangeController.checkRightFighterChanged();
        this.flushPendingEvents();
        this.angerAndTurnCorrect();
        if (isChangeSuccess == 1 || isRightPetDead) {
            isChangeSuccess = 0;
            isRightPetDead = false;
        }
        this.arenaUIController.updateAngerBar();
        this.arenaUIController.startSelectOperate();
        if (this.rightMainFighter.fighterInfo.hp <= 0 && !this._scene.arenaData.isDoubleMode) {
            isRightPetDead = true;
        }
        if (this.leftMainFighter.fighterInfo.hp <= 0 && !this._scene.arenaData.isDoubleMode) {
            isLeftPetDead = true;
            this.arenaUIController.activeControlPetPanel(this.leftMainFighter);
        }
        if (Processor_19.isChangeIng) {
            metamorphosis = true;
        }
    }

    public function exitFight():void {
        exitFight0(this._resultInfo, _scene);
    }

    public static function exitFight0(_resultInfo:FightResultInfo, _scene:ArenaScene):void {
        var petInfo:PetInfo = null;
        var j:int = 0;
        var changedPetInfo:PetInfo = null;
        var showPetGainEmblemMessage:Function = function (param1:uint, param2:uint):void {
            var _loc3_:PetInfo = PetInfoManager.getPetInfoFromBag(param1);
            var _loc4_:String = "";
            if (_loc3_ != null) {
                _loc4_ = _loc3_.name;
                _loc3_.emblemId = param2;
            }
            var _loc5_:EmblemItemDefinition = ItemConfig.getEmblemDefinition(param2);
            var _loc6_:String = "";
            if (_loc5_ != null) {
                _loc6_ = _loc5_.name;
                ServerMessager.addMessage(_loc4_ + "获得" + _loc6_ + "之力");
            }
        };
        var petInfoVec:Vector.<PetInfo> = PetInfoManager.getAllBagPetInfo();
        var petInfoLen:int = int(petInfoVec.length);
        var changedPetInfoLen:int = int(_resultInfo.changedPetInfoVec.length);
        var i:int = 0;
        ArenaAnimationManager.forCheckStuck = -1;
        ArenaAnimationManager.showCountDownTime = 0;
        while (i < petInfoLen) {
            petInfo = petInfoVec[i];
            j = 0;
            while (j < changedPetInfoLen) {
                changedPetInfo = _resultInfo.changedPetInfoVec[j];
                if (changedPetInfo.level > ActorManager.actorInfo.highestPetLevel) {
                    ActorManager.actorInfo.highestPetLevel = changedPetInfo.level;
                }
                if (petInfo.catchTime == changedPetInfo.catchTime) {
                    PetInfo.updateBaseInfo(petInfo, changedPetInfo);
                    petInfo.learningInfo.pointUnused = changedPetInfo.learningInfo.pointUnused;
                    petInfo.resourceId = changedPetInfo.resourceId;
                    petInfo.skillInfo.updateSkillInfoVec(changedPetInfo.skillInfo.skillInfoVec);
                    petInfo.skillInfo.addGainedSkillInfoVec(changedPetInfo.skillInfo.gainedSkillInfoVec);
                    PetInfoManager.dispatchEvent(PetInfoEvent.PET_PROPERTIES_CHANGE, petInfo);
                }
                j++;
            }
            i++;
        }
        if (_resultInfo.gainedEmblemPetId != 0) {
            showPetGainEmblemMessage(_resultInfo.gainedEmblemPetId, _resultInfo.gainedEmblemId);
        }
        _scene.exitFight();
        AutoFightPanel.FightOverEvent.dispatchEvent(new Event("fightOverEvent"));
        if (FightManager.hasEventListener(FightStartEvent.FIGHT_OVER)) {
            SceneManager.addEventListener(SceneEvent.SWITCH_COMPLETE, onSwitchEvent);
        }
        if (DecorationControl._isShowDecoration) {
            DecorationControl.dispose();
        }
    }

    private static function onSwitchEvent(param1:SceneEvent):void {
        SceneManager.removeEventListener(SceneEvent.SWITCH_COMPLETE, onSwitchEvent);
        FightManager.dispatchEvent(new FightStartEvent(FightStartEvent.FIGHT_OVER));
    }

    public function set resultInfo(param1:FightResultInfo):void {
        this._resultInfo = param1;
    }

    public function set revenueInfo(param1:RevenueInfo):void {
        this._revenueInfo = param1;
    }

    public function get leftTeam():FighterTeam {
        return this._scene.leftTeam;
    }

    public function get rightTeam():FighterTeam {
        return this._scene.rightTeam;
    }

    public function get arenaUIController():IArenaUIController {
        return this._scene.arenaUIController;
    }

    public function get rightMainFighter():Fighter {
        return this.rightTeam.mainFighter;
    }

    public function get leftMainFighter():Fighter {
        return this.leftTeam.mainFighter;
    }

    public function get rightSubFighter():Fighter {
        return this.rightTeam.subFighter;
    }

    public function get leftSubFighter():Fighter {
        return this.leftTeam.subFighter;
    }
}
}
