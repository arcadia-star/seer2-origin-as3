package com.taomee.seer2.module.app.fightResultPanel
{
   import com.greensock.TweenLite;
   import com.greensock.easing.Elastic;
   import com.taomee.seer2.app.arena.data.FightResultInfo;
   import com.taomee.seer2.app.arena.data.FighterRevenueInfo;
   import com.taomee.seer2.app.arena.data.RevenueInfo;
   import com.taomee.seer2.app.arena.util.FightSide;
   import com.taomee.seer2.app.manager.PetExperenceHelper;
   import com.taomee.seer2.app.pet.data.PetInfo;
   import com.taomee.seer2.core.utils.DisplayObjectUtil;
   import flash.display.MovieClip;
   import flash.display.SimpleButton;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.MouseEvent;
   import flash.geom.Rectangle;
   import flash.utils.setTimeout;

   public class FighterRevenuePanel extends Sprite
   {

      private static const TRAINIING_END_FLAG:int = 9;

      public static const TOTAL_UNIT_NUM:uint = 6;

      public static const OPEN_SHOP:String = "OPEN_SHOP";

      public static const OPEN_SHOWCHONG:String = "OPEN_SHOWCHONG";

      private var _back:Sprite;

      private var _resultFlag:MovieClip;

      private var _revenueUnitVec:Vector.<FighterRevenueUnit>;

      private var _revenueUnitHolder:Sprite;

      private var _btn:SimpleButton;

      private var _petInfoVec:Vector.<PetInfo>;

      private var _revenueInfo:RevenueInfo;

      private var _resultInfo:FightResultInfo;

      private var _fightMode:int;

      private var _isFightEnd:Boolean;

      public function FighterRevenuePanel()
      {
         super();
         this.createChildren();
      }

      private function createChildren() : void
      {
         var revenueUnit:FighterRevenueUnit = null;
         this._back = new FightResultBack();
         addChild(this._back);
         DisplayObjectUtil.disableSprite(this._back);
         this._resultFlag = new FightResultFlag();
         this._resultFlag.gotoAndStop(1);
         this._resultFlag.visible = false;
         this._resultFlag.y = 16;
         addChild(this._resultFlag);
         DisplayObjectUtil.disableSprite(this._resultFlag);
         this._revenueUnitHolder = new Sprite();
         this._revenueUnitHolder.visible = false;
         addChild(this._revenueUnitHolder);
         this._btn = new FightResultBtn();
         this._btn.y = 281;
         addChild(this._btn);
         var backBounds:Rectangle = this._back.getBounds(this);
         var confirmBounds:Rectangle = this._btn.getBounds(this);
         this._btn.x = backBounds.x + backBounds.width / 2 - (confirmBounds.x + confirmBounds.width / 2);
         this._btn.visible = false;
         this._revenueUnitVec = new Vector.<FighterRevenueUnit>();
         for(var i:int = 0; i < TOTAL_UNIT_NUM; i++)
         {
            revenueUnit = new FighterRevenueUnit();
            this._revenueUnitVec.push(revenueUnit);
         }
         this._btn.addEventListener(MouseEvent.CLICK,this.onBtnClick);
      }

      public function present() : void
      {
         if(this._isFightEnd)
         {
            this._resultFlag.x = 142;
            this._resultFlag.visible = true;
            TweenLite.to(this._back,1,{
               "alpha":1,
               "ease":Elastic.easeOut,
               "onComplete":this.onPresentComplete
            });
         }
         else
         {
            this._back.alpha = 1;
            this._resultFlag.visible = false;
            this.onPresentComplete();
         }
      }

      private function onPresentComplete() : void
      {
         var rect:Rectangle = new Rectangle(55,54,860,230);
         this._revenueUnitHolder.x = rect.x + (rect.width - this._revenueUnitHolder.width >> 1);
         this._revenueUnitHolder.y = rect.y + (rect.height - this._revenueUnitHolder.height >> 1);
         this._revenueUnitHolder.visible = true;
         if(this.hasLevelUpPet() == true)
         {
            setTimeout(this.showBtn,1200);
         }
         else
         {
            this.showBtn();
         }
      }

      private function showBtn() : void
      {
         this._btn.visible = true;
      }

      private function hasLevelUpPet() : Boolean
      {
         var fighterRevenueInfoVec:Vector.<FighterRevenueInfo> = null;
         var len:int = 0;
         var i:int = 0;
         var fighterRevenueInfo:FighterRevenueInfo = null;
         var petInfo:PetInfo = null;
         if(this._revenueInfo != null)
         {
            fighterRevenueInfoVec = this._revenueInfo.fighterRevenueInfoVec;
            len = int(fighterRevenueInfoVec.length);
            for(i = 0; i < len; i++)
            {
               fighterRevenueInfo = fighterRevenueInfoVec[i];
               petInfo = this.findPetInfoById(fighterRevenueInfo.id);
               if(petInfo == null)
               {
                  return false;
               }
               if(fighterRevenueInfo.level != petInfo.level)
               {
                  return true;
               }
            }
         }
         return false;
      }

      public function setFightMode(fightMode:int) : void
      {
         this._fightMode = fightMode;
      }

      public function setPetInfoVec(petInfoVec:Vector.<PetInfo>) : void
      {
         this._petInfoVec = petInfoVec;
      }

      public function setResultInfo(resultInfo:FightResultInfo) : void
      {
         this._resultInfo = resultInfo;
         this._isFightEnd = resultInfo.endReason < PetExperenceHelper.SPLIT_VALUE;
         if(this._resultInfo.showWinnerSider == FightSide.LEFT)
         {
            this._resultFlag.gotoAndStop(1);
         }
         else
         {
            this._resultFlag.gotoAndStop(2);
         }
      }

      public function setRevenueInfo(revenueInfo:RevenueInfo) : void
      {
         var unitHeigth:int = 0;
         var fighterRevenueInfo:FighterRevenueInfo = null;
         var revenueUnit:FighterRevenueUnit = null;
         var koAnimation:FightKOAnimation = null;
         var unitWidth:int = 285;
         unitHeigth = 111;
         var unitNumOfRow:int = 3;
         this._revenueInfo = revenueInfo;
         var fighterRevenueInfoVec:Vector.<FighterRevenueInfo> = this._revenueInfo.fighterRevenueInfoVec;
         var len:int = int(fighterRevenueInfoVec.length);
         for(var i:int = 0; i < len; i++)
         {
            fighterRevenueInfo = fighterRevenueInfoVec[i];
            revenueUnit = this._revenueUnitVec[i];
            revenueUnit.isFightEnd = this._isFightEnd;
            revenueUnit.setPetInfo(this.findPetInfoById(fighterRevenueInfo.id));
            revenueUnit.setFightMode(this._fightMode);
            revenueUnit.updateExtraExpMC(this._revenueInfo.expRate);
            revenueUnit.setChangedPetInfo(this.findChangedPetInfoById(fighterRevenueInfo.id));
            revenueUnit.setFighterRevenue(fighterRevenueInfo);
            revenueUnit.x = i % unitNumOfRow * unitWidth;
            revenueUnit.y = int(i / unitNumOfRow) * unitHeigth;
            this._revenueUnitHolder.addChild(revenueUnit);
         }
         if(this._revenueUnitHolder.numChildren == 0 && this._resultInfo.showWinnerSider == FightSide.LEFT)
         {
            koAnimation = new FightKOAnimation();
            this._revenueUnitHolder.addChild(koAnimation);
         }
      }

      private function findPetInfoById(id:uint) : PetInfo
      {
         var petInfo:PetInfo = null;
         for each(petInfo in this._petInfoVec)
         {
            if(petInfo.catchTime == id)
            {
               return petInfo;
            }
         }
         return null;
      }

      private function findChangedPetInfoById(id:uint) : PetInfo
      {
         var petInfo:PetInfo = null;
         for each(petInfo in this._resultInfo.changedPetInfoVec)
         {
            if(petInfo.catchTime == id)
            {
               return petInfo;
            }
         }
         return null;
      }

      public function adjustRevenueUnitPosition() : void
      {
         var offsetX:int = 61;
         var offsetY:int = 64;
         this._revenueUnitHolder.x = offsetX;
         this._revenueUnitHolder.y = offsetY;
      }

      private function onBtnClick(evt:MouseEvent) : void
      {
         evt.stopImmediatePropagation();
         dispatchEvent(new Event(Event.CLOSE));
      }

      public function reset() : void
      {
         DisplayObjectUtil.removeAllChildren(this._revenueUnitHolder);
         this.resetUnit();
         this._revenueUnitHolder.visible = false;
         this._resultFlag.visible = false;
         this._btn.visible = false;
         this._back.alpha = 0;
         this._petInfoVec = null;
         this._resultInfo = null;
         this._revenueInfo = null;
      }

      private function resetUnit() : void
      {
         var unit:FighterRevenueUnit = null;
         for each(unit in this._revenueUnitVec)
         {
            unit.reset();
         }
      }
   }
}
