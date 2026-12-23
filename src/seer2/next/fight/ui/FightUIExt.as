package seer2.next.fight.ui {
import com.taomee.seer2.app.arena.data.ArenaDataInfo;
import com.taomee.seer2.app.arena.data.FighterInfo;
import com.taomee.seer2.app.config.ItemConfig;
import com.taomee.seer2.app.config.PetConfig;
import com.taomee.seer2.app.config.info.PetDictionaryInfo;
import com.taomee.seer2.app.config.item.EmblemItemDefinition;
import com.taomee.seer2.app.config.pet.PetDefinition;
import com.taomee.seer2.app.pet.data.PetInfo;
import com.taomee.seer2.app.pet.data.PetInfoManager;

import flash.display.Sprite;

import seer2.next.fight.auto.ScriptAction;
import seer2.next.fight.ui.data.ArenaData;
import seer2.next.fight.ui.data.PetData;
import seer2.next.fight.ui.data.PetExtData;

public class FightUIExt extends Sprite {
    public static var isDeposit:Boolean = false;
    public static var callbackWhenDepositBtn:Function;

    public static function onDeposit2():void {
        isDeposit = !isDeposit;
        if (isDeposit) {
            if (FightUIExt.callbackWhenDepositBtn) {
                FightUIExt.callbackWhenDepositBtn();
            }
        }
    }

    public static function fish(arena:ArenaData, send:Function, forceSwitch:Boolean = false):void {
        ScriptAction.send(ScriptAction.choose(arena.left.master, arena.left.pets, forceSwitch), send);
    }

    public static function append(arenaData:ArenaData, _rawArenaData:ArenaDataInfo):void {
        var pets:Vector.<PetData> = arenaData.left.pets;
        var leftUid:int = _rawArenaData.leftTeam.teamInfo.leaderId;
        for (var i:int = 0; i < pets.length; i++) {
            var pet:PetData = pets[i];
            var rawFighter:FighterInfo = _rawArenaData.fighterInfo(leftUid, pet.pid);
            if (!rawFighter) {
                continue;
            }
            var petDefinition:PetDefinition = PetConfig.getPetDefinition(rawFighter.resourceId);
            var petDefinitionInfo:PetDictionaryInfo = PetConfig.getPetDefinitionInfo(rawFighter.resourceId);
            var rawPet:PetInfo = PetInfoManager.getPetInfoFromAllBag(pet.pid);

            var petExtData:PetExtData = pet.ext;
            petExtData.sex = rawPet ? rawPet.sex : 0;
            var featureId:int = rawPet ? rawPet.featureId : 0;
            if (featureId > 0) {
                petExtData.featureTips = rawPet.featureDescription;
            }
            var emblemId:int = rawPet ? rawPet.emblemId : 0;
            if (emblemId > 0) {
                petExtData.emblem1 = emblemId;
                petExtData.emblem1Tips = getEmblemDefinitionTips(emblemId);
            } else if (petDefinition && petDefinition.emblemId > 0) {
                petExtData.emblem1Tips = getEmblemDefinitionTips(petDefinition.emblemId);
            }
            var decorationId:int = rawPet ? rawPet.decorationId : 0;
            if (decorationId > 0) {
                petExtData.emblem2 = decorationId;
                petExtData.emblem2Tips = getEmblemDefinitionTips(decorationId);
            } else if (petDefinition && petDefinition.emblem2Id > 0) {
                petExtData.emblem2Tips = getEmblemDefinitionTips(petDefinition.emblem2Id);
            }
            petExtData.fetterTips = petDefinitionInfo ? petDefinitionInfo.fetter : null;
            petExtData.morphTips = petDefinitionInfo ? petDefinitionInfo.changeTip : null;
        }
    }

    private static function getEmblemDefinitionTips(param1:int):String {
        var emblemDefinition:EmblemItemDefinition = ItemConfig.getEmblemDefinition(param1);
        if (emblemDefinition) {
            return emblemDefinition.tip;
        }
        return null;
    }

}
}
