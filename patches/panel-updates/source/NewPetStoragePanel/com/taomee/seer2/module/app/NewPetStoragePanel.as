package com.taomee.seer2.module.app
{
   import com.taomee.seer2.app.pet.data.PetInfoManager;
   import com.taomee.seer2.app.serverBuffer.ServerBufferManager;
   import com.taomee.seer2.core.module.Module;
   import com.taomee.seer2.core.module.ModuleManager;
   import com.taomee.seer2.module.app.newPetStorage.data.StorageData;
   import com.taomee.seer2.module.app.newPetStorage.view.PetInfoPanel;
   import com.taomee.seer2.module.app.newPetStorage.view.bagList.BagPets;
   import com.taomee.seer2.module.app.newPetStorage.view.storage.StorageMainPanel;
   import flash.events.MouseEvent;
   
   [SWF(width="500",height="375",backgroundColor="#ffffff",frameRate="24")]
   public class NewPetStoragePanel extends Module
   {
      
      private var _moduleData:StorageData;
      
      private var _subPanels:Array = [];
      
      public function NewPetStoragePanel()
      {
         super();
         this._lifecycleType = "global";
         this._moduleData = new StorageData();
      }
      
      override public function setup() : void
      {
         this.setMainUI(new NewPetStorageUI());
         this.initSet();
         this.initEvent();
      }
      
      private function initSet() : void
      {
         this._subPanels.push(new BagPets(this._mainUI["bagPets"]));
         this._subPanels.push(new PetInfoPanel(this._mainUI["petInfo"]));
         this._subPanels.push(new StorageMainPanel(this._mainUI["storage"]));
         this._moduleData.setData("focus_pet",PetInfoManager.getFirstPetInfo());
      }
      
      private function initEvent() : void
      {
         this._mainUI["petBagBtn"].addEventListener("click",this.onPanelClick);
         this._mainUI["oldPetStorageBtn"].addEventListener("click",this.onPanelClick);
      }
      
      private function onPanelClick(e:MouseEvent) : void
      {
         switch(e.target.name)
         {
            case "petBagBtn":
               this.onClose(null);
               ModuleManager.showAppModule("PetBagPanel");
               break;
            case "oldPetStorageBtn":
               this.onClose(null);
               ServerBufferManager.updateServerBuffer(461,8,0);
               ModuleManager.showAppModule("PetStoragePanel");
         }
      }
      
      public function get moduleData() : StorageData
      {
         return this._moduleData;
      }
      
      override public function dispose() : void
      {
         this._moduleData.destory();
         super.dispose();
      }
      
      override public function show() : void
      {
         var i:int = 0;
         super.show();
         this.moduleData.resetDataService();
         this._moduleData.setData("focus_pet",PetInfoManager.getFirstPetInfo());
         for(i = 0; i < this._subPanels.length; )
         {
            this._subPanels[i].update();
            i++;
         }
      }
      
      override public function hide() : void
      {
         super.hide();
      }
   }
}

