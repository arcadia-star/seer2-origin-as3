package com.taomee.seer2.app.arena.parser {
import com.taomee.seer2.app.arena.ArenaScene;
import com.taomee.seer2.app.arena.Fighter;
import com.taomee.seer2.app.arena.animation.ArenaAnimationManager;
import com.taomee.seer2.app.arena.animation.ArenaAnimationType;
import com.taomee.seer2.app.arena.controller.FightController;
import com.taomee.seer2.app.arena.controller.IArenaUIController;
import com.taomee.seer2.app.arena.controller.IFightController;
import com.taomee.seer2.app.arena.data.BuffResultInfo;
import com.taomee.seer2.app.arena.data.FighterTeam;
import com.taomee.seer2.app.arena.data.FighterTurnResultInfo;
import com.taomee.seer2.app.arena.data.TurnResultInfo;
import com.taomee.seer2.app.arena.events.FighterEvent;
import com.taomee.seer2.app.arena.util.SkillCategoryName;
import com.taomee.seer2.app.arena.util.SkillCategoryValue;
import com.taomee.seer2.app.config.skill.SkillTypeRelation;
import com.taomee.seer2.app.pet.data.SkillInfo;
import com.taomee.seer2.app.popup.ServerMessager;

import flash.events.Event;
import flash.events.EventDispatcher;

public class FightTurnResultParser extends EventDispatcher {

    public static const PARSE_END:String = "parseEnd";


    private var _scene:ArenaScene;

    private var _turnResultInfoVec:Vector.<TurnResultInfo>;

    private var _buffResultInfoVec:Vector.<BuffResultInfo>;

    private var atker:Fighter;

    private var atkee:Fighter;

    public var parsingTurnResultInfo:TurnResultInfo;

    public function FightTurnResultParser(param1:ArenaScene) {
        super(this);
        this._scene = param1;
    }

    public function dispose():void {
        this._scene = null;
        this._turnResultInfoVec = null;
        this._buffResultInfoVec = null;
    }

    public function parseTurnResult(param1:Vector.<TurnResultInfo>, param2:Vector.<BuffResultInfo>):void {
        this._turnResultInfoVec = param1;
        this._buffResultInfoVec = param2;
        if (this._turnResultInfoVec.length > 0) {
            this.parseTurnResultInfo(this._turnResultInfoVec.pop());
        } else {
            this.parseBuffResult(false, SkillTypeRelation.YIBAN);
            this._scene.arenaData.effectHpPackage11();
            var _loc3_:FightController = this._scene.fightController as FightController;
            if (_loc3_ != null) {
                _loc3_.flushPendingEvents();
            }
            this.dispatchParseEvent(PARSE_END);
        }
    }

    private function parseTurnResultInfo(param1:TurnResultInfo):void {
        var turnResultVec:Vector.<FighterTurnResultInfo>;
        var arenaUIController:IArenaUIController = null;
        var _turnActionCount:int = 0;
        var recordCount:uint = 0;
        var fighterTurnInfo:FighterTurnResultInfo = null;
        var adjustPositionComplete:Function = null;
        var onFighterActionEnd:Function = null;
        var fighter:Fighter = null;
        var resultInfo:TurnResultInfo = param1;
        adjustPositionComplete = function ():void {
            _scene.sortAllFighters();
            _scene.mapModel.content.addChild(atker);
            atker.takeAction();
            var _loc1_:FighterTurnResultInfo = atker.fighterTurnResultInfo;
            showAtkerSkillInfo(_loc1_.skillId);
        };
        var showAtkerSkillInfo:Function = function (param1:uint):void {
            var _loc2_:SkillInfo = atker.fighterInfo.getSkillInfo(param1);
            if (_loc2_ != null) {
                arenaUIController.showSkillBubble(atker, _loc2_.name);
                arenaUIController.entryValue("<font color=\'#00ffff\'>" + atker.fighterInfo.name + ":" + "</font>" + "<font color=\'#ffffff\'>" + "使用技能" + "</font>" + "<font color=\'#ffff00\'>" + _loc2_.name + "</font>");
            } else {
                arenaUIController.showSkillBubble(atker, "技能不详");
            }
        };
        onFighterActionEnd = function (param1:FighterEvent):void {
            var _loc2_:Fighter = param1.target as Fighter;
            _loc2_.removeEventListener(FighterEvent.ACTION_END, onFighterActionEnd);
            if (_loc2_ == atker) atker.removeEventListener(FighterEvent.HIT, onAtkerHit);
            var _loc3_:FighterTurnResultInfo = atker.fighterTurnResultInfo;
            var _loc4_:SkillInfo;
            if ((Boolean(_loc4_ = atker.fighterInfo.getSkillInfo(_loc3_.skillId))) && _loc4_.categoryId == SkillCategoryValue.BUF_VALUE) {
                atkee.fakeAct();
            }
            recordPlayedAction();
        };
        var recordPlayedAction:Function = function ():void {
            ++_turnActionCount;
            if (atkee == atker || _turnActionCount == recordCount) {
                _turnActionCount = 0;
                var fc:FightController = _scene.fightController as FightController;
                if (parsingTurnResultInfo && fc != null) {
                    fc.consumeTurnExtraHp(parsingTurnResultInfo.notifyIndex);
                }
                if (_turnResultInfoVec.length > 0) {
                    if (fc != null) {
                        fc.consumeNextTurnEndStateSync();
                    }
                    parseTurnResultInfo(_turnResultInfoVec.pop());
                } else {
                    if (parsingTurnResultInfo) {
                        parseBuffResult(false, SkillTypeRelation.YIBAN);
                    }
                    if (fc != null) {
                        fc.flushPendingEvents();
                    }
                    arenaUIController.updateStatusPanel();
                    dispatchParseEvent(PARSE_END);
                }
            }
        };
        arenaUIController = this._scene.arenaUIController;
        this.parsingTurnResultInfo = resultInfo;
        turnResultVec = resultInfo.fighterTurnResultInfoVec;
        _turnActionCount = 0;
        recordCount = turnResultVec.length;
        for each(fighterTurnInfo in turnResultVec) {
            fighter = this._scene.arenaData.getFighter(fighterTurnInfo.userId, fighterTurnInfo.catchTime);
            fighter.turnResultInfo = resultInfo;
            fighter.addEventListener(FighterEvent.ACTION_END, onFighterActionEnd);
            if (fighterTurnInfo.isAtker) {
                this.atker = fighter;
                this.atker.addEventListener(FighterEvent.HIT, onAtkerHit);
            } else {
                this.atkee = fighter;
            }
        }
        this.updateMainPosition(Vector.<Fighter>([this.atker, this.atkee]), adjustPositionComplete);
    }

    private function onAtkerHit(hit:FighterEvent):void {
        var result:TurnResultInfo = parsingTurnResultInfo;
        var skill:SkillInfo = atker.fighterInfo.getSkillInfo(atker.fighterTurnResultInfo.skillId);
        if (skill.categoryId != SkillCategoryValue.BUF_VALUE) {
            if (hit.isLastHit) atkee.takeAction();
            else atkee.sectionSkill();

            var damage:int = int(result.changedHp / hit.hitCount);
            if (hit.isLastHit) damage += result.changedHp % hit.hitCount;
            ArenaAnimationManager.showAtkeeHpReduceSplash(atkee, result, damage);
            if (hit.isLastHit && skill.category == SkillCategoryName.POW) {
                ArenaAnimationManager.createAnimation(ArenaAnimationType.POWSKILLHIT);
            }
        }

        if (hit.hitIndex == 1) {
            if (result.atkTimes > 1) ServerMessager.addMessage("连击次数为: " + result.atkTimes + "次");
            if (result.isCritical) ArenaAnimationManager.createAnimation(ArenaAnimationType.BAOJI);
            ArenaAnimationManager.environmentFeedback(atker, _scene.mapModel, _scene.arenaData.isDoubleMode);
        }
        if (!hit.isLastHit) return;

        atkee.updateInfo();
        atker.updateInfo();
        _scene.arenaUIController.updateStatusPanel();
        ArenaAnimationManager.showBuffDisabledAnimation(atkee.fighterInfo.fightBuffInfoVec, atkee.fighterSide);
    }

    private function updateMainPosition(param1:Vector.<Fighter>, param2:Function):void {
        var leftContain:Boolean = false;
        var controller:IFightController = null;
        var arenaController:IArenaUIController = null;
        var onChangeComplete:Function = null;
        var fighters:Vector.<Fighter> = param1;
        var onComplete:Function = param2;
        var updateFighterPosition:Function = function (param1:Fighter):void {
            var _loc2_:FighterTeam = null;
            var _loc3_:Boolean = false;
            leftContain = controller.leftTeam.hasFighter(param1);
            if (leftContain) {
                _loc2_ = controller.leftTeam;
            } else {
                _loc3_ = controller.rightTeam.hasFighter(param1);
                if (_loc3_) {
                    _loc2_ = controller.rightTeam;
                }
            }
            if (_loc2_ != null) {
                if (_loc2_.mainFighter != param1) {
                    _loc2_.changeMainSubPosition(onChangeComplete);
                } else {
                    onChangeComplete();
                }
                return;
            }
            throw new Error("该精灵[" + param1.name + "]不属于任何队伍!!");
        };
        onChangeComplete = function ():void {
            arenaController.updateStatusPanelInfo();
            updateMainPosition(fighters, onComplete);
        };
        leftContain = false;
        controller = this._scene.fightController;
        arenaController = this._scene.arenaUIController;
        if (fighters.length > 0) {
            updateFighterPosition(fighters.pop());
        } else {
            onComplete();
        }
    }

    private function parseBuffResult(param1:Boolean, param2:uint):void {
        var _loc5_:BuffResultInfo = null;
        var _loc6_:uint = 0;
        var _loc7_:uint = 0;
        var _loc8_:Boolean = false;
        var _loc9_:Fighter = null;
        var _loc10_:int = 0;
        var _loc11_:int = 0;
        var _loc12_:int = 0;
        var _loc13_:int = 0;
        var _loc3_:int = int(this._buffResultInfoVec.length);
        var _loc4_:uint = 0;
        while (this._buffResultInfoVec.length > 0) {
            _loc6_ = (_loc5_ = this._buffResultInfoVec.pop()).userId;
            _loc7_ = _loc5_.fighterId;
            _loc8_ = _loc5_.isDying;
            (_loc9_ = this._scene.arenaData.getFighter(_loc6_, _loc7_)).fighterBuffResultInfo = _loc5_;
            if (_loc8_) {
                _loc9_.dyingHp();
            } else {
                _loc10_ = int(_loc5_.buffNum);
                _loc11_ = 0;
                _loc12_ = 0;
                while (_loc12_ < _loc10_) {
                    _loc13_ = _loc5_.getChangeHp(_loc12_);
                    _loc9_.fighterInfo.changeHp(_loc13_);
                    _loc11_ += _loc13_;
                    _loc12_++;
                }
                if (_loc11_ > 0) {
                    ArenaAnimationManager.createAnimation(ArenaAnimationType.HPINCREASE, {
                        "fightSide": _loc9_.fighterSide,
                        "fighter": _loc9_,
                        "changedHp": _loc11_,
                        "startInterval": _loc4_
                    });
                } else if (_loc13_ < 0) {
                    ArenaAnimationManager.createAnimation(ArenaAnimationType.HPDECREASE, {
                        "reducedHp": Math.abs(_loc11_),
                        "fighter": _loc9_,
                        "fightSide": _loc9_.fighterSide,
                        "isBaoJi": param1,
                        "skillTypeRelation": param2
                    });
                }
                _loc4_ += 30;
            }
        }
    }

    private function dispatchParseEvent(param1:String):void {
        if (hasEventListener(param1)) {
            dispatchEvent(new Event(param1));
        }
    }
}
}
