package com.taomee.seer2.app.arena.controller {
import com.taomee.seer2.app.arena.ArenaScene;
import com.taomee.seer2.app.arena.Fighter;
import com.taomee.seer2.app.arena.animation.ArenaAnimationManager;
import com.taomee.seer2.app.arena.events.FighterEvent;
import com.taomee.seer2.app.arena.processor.Processor_19;
import com.taomee.seer2.app.arena.util.FightMode;
import com.taomee.seer2.app.arena.util.FightPostion;
import com.taomee.seer2.app.arena.util.FightSide;
import com.taomee.seer2.app.arena.util.FightState;
import com.taomee.seer2.app.config.FitConfig;

import org.taomee.utils.Tick;

internal class SingleModeChange extends BaseModeChange {
    private static const MORPH_ANIMATION_TIMEOUT:int = 8000;
    private var cancelMorph:Function;

    public function SingleModeChange(param1:ArenaScene) {
        super(param1);
    }

    internal function get isMorphPending():Boolean {
        return cancelMorph != null;
    }

    override public function dispose():void {
        if (cancelMorph != null) {
            cancelMorph();
            Processor_19.isChangeIng = false;
        }
        super.dispose();
    }

    override public function changeLeftMainFighter(fighter:Fighter, anger:uint):void {
        fighter.fighterInfo.fightAnger = anger;
        if (FitConfig.isPetFit(fighter.fighterInfo.bunchId)) return;

        var previous:Fighter = leftMainFighter;
        if (previous.fighterInfo.isChangeStatus == 1) {
            playMorph(previous, fighter);
            return;
        }

        var parseAfterArrival:Boolean = hasDeadFighter() || !FightMode.isPVPMode(_scene.arenaData.fightMode);
        previous.disappear(FightSide.LEFT);
        placeLeftMain(fighter);
        fightController.changeFighterState(parseAfterArrival ? FightState.CHANGE_LEFT_FIGHTER : FightState.FIGHTING);
        if (!parseAfterArrival) ArenaAnimationManager.hideWaiting();
        ArenaAnimationManager.fighterPresentAnimation(fighter, _scene.arenaData, function ():void {
            if (parseAfterArrival && fightController.state == FightState.CHANGE_LEFT_FIGHTER) {
                fightController.parseTurnResult();
            }
            _scene.sortAllFighters();
        });
    }

    private function playMorph(previous:Fighter, fighter:Fighter):void {
        // 原形态退场与动画超时共用一次完成回调。
        function finishMorph(signal:Object):void {
            cancelMorph();
            placeLeftMain(fighter);
            fighter.visible = true;
            fightController.parseTurnResult();
            _scene.sortAllFighters();
        }

        cancelMorph = function ():void {
            previous.removeEventListener(FighterEvent.ACTION_END, finishMorph);
            Tick.instance.removeRender(finishMorph);
            cancelMorph = null;
        };
        fightController.changeFighterState(FightState.CHANGE_LEFT_FIGHTER);
        previous.addEventListener(FighterEvent.ACTION_END, finishMorph);
        Tick.instance.addRender(finishMorph, MORPH_ANIMATION_TIMEOUT);
        previous.disappear(FightSide.LEFT);
    }

    private function placeLeftMain(fighter:Fighter):void {
        leftTeam.replaceFighterPositionWithActive(FightPostion.MAIN, fighter);
        fighter.updatePosition();
        fighter.visible = false;
        _scene.mapModel.content.addChild(fighter);
        Processor_19.isChangeIng = false;
        arenaUIController.updateStatusPanelInfo();
        arenaUIController.updateControlledFighter(fighter);
        arenaUIController.showSkillPanel();
    }

    override public function changeLeftSubFighter(param1:Fighter, param2:uint):void {
        var isDoubleMode:Boolean;
        var onAnimationEnd:Function = null;
        var fighter:Fighter = param1;
        var angerVaule:uint = param2;
        onAnimationEnd = function ():void {
            _scene.sortAllFighters();
        };
        fighter.fighterInfo.fightAnger = angerVaule;
        isDoubleMode = _scene.arenaData.isDoubleMode;
        leftSubFighter.disappear(FightSide.LEFT);
        leftTeam.replaceFighterPositionWithActive(FightPostion.SUB, fighter);
        fighter.updatePosition();
        fighter.visible = false;
        _scene.mapModel.content.addChild(leftSubFighter);
        ArenaAnimationManager.fighterPresentAnimation(leftSubFighter, _scene.arenaData, onAnimationEnd);
    }
}
}
