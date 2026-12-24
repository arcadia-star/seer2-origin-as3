package com.taomee.seer2.module.app.fightResultPanel
{
   import flash.display.DisplayObjectContainer;
   import flash.events.Event;

   public class FightRevenuePanelSupport
   {

      private var _fightResultPanel:DisplayObjectContainer;

      private var _fighterRevenuePanel:FighterRevenuePanel;

      private var _closeHandler:Function;

      public function FightRevenuePanelSupport(fightResultPanel:DisplayObjectContainer, closeHandler:Function)
      {
         super();
         this._fightResultPanel = fightResultPanel;
         this._closeHandler = closeHandler;
      }

      public function show() : void
      {
         if(this._fighterRevenuePanel == null)
         {
            this._fighterRevenuePanel = new FighterRevenuePanel();
            this._fighterRevenuePanel.addEventListener(Event.CLOSE,this.onRevenuePanelClose);
         }
         this._fightResultPanel.addChild(this._fighterRevenuePanel);
      }

      public function init(fightResultData:FightResultData) : void
      {
         this._fighterRevenuePanel.setFightMode(fightResultData.fightMode);
         this._fighterRevenuePanel.setPetInfoVec(fightResultData.petInfoVec);
         this._fighterRevenuePanel.setResultInfo(fightResultData.resultInfo);
         this._fighterRevenuePanel.setRevenueInfo(fightResultData.revenueInfo);
      }

      private function onRevenuePanelClose(evt:Event = null) : void
      {
         this.resetPanel();
         this._fighterRevenuePanel.alpha = 0;
         this._closeHandler();
      }

      public function showFighterRevenuePanel() : void
      {
         this._fighterRevenuePanel.alpha = 1;
         this._fighterRevenuePanel.present();
      }

      public function resetPanel() : void
      {
         this._fighterRevenuePanel.reset();
      }
   }
}
