package com.taomee.seer2.module.app.versionOnePetBagPanel
{
   import com.greensock.TweenNano;
   import com.taomee.seer2.app.config.PetConfig;
   import com.taomee.seer2.app.config.skill.PetSkillSettingDefinition;
   import com.taomee.seer2.app.controls.MapTitlePanel;
   import com.taomee.seer2.app.inventory.ItemManager;
   import com.taomee.seer2.app.inventory.events.ItemEvent;
   import com.taomee.seer2.app.net.Command;
   import com.taomee.seer2.app.net.CommandSet;
   import com.taomee.seer2.app.net.Connection;
   import com.taomee.seer2.app.pet.data.PetInfo;
   import com.taomee.seer2.app.pet.data.PetInfoManager;
   import com.taomee.seer2.app.pet.data.PetItemInfo;
   import com.taomee.seer2.app.pet.events.PetInfoEvent;
   import com.taomee.seer2.app.serverBuffer.ServerBuffer;
   import com.taomee.seer2.app.serverBuffer.ServerBufferManager;
   import com.taomee.seer2.app.utils.PetUtil;
   import com.taomee.seer2.core.module.Module;
   import com.taomee.seer2.core.net.MessageEvent;
   import com.taomee.seer2.core.scene.LayerManager;
   import com.taomee.seer2.module.app.petBag.data.PetBagDataService;
   import com.taomee.seer2.module.app.petBag.event.PetBagEvent;
   import com.taomee.seer2.module.app.versionOnePetBagPanel.petSkillPanel.selectSkillPanel.GraspHideSkillPanel;
   import flash.events.Event;
   import flash.utils.IDataInput;

   [SWF(width="500",height="375",backgroundColor="#ffffff",frameRate="24")]
   public class PetBagPanel extends Module
   {

      private var _petDemoPanel:PetDemoPanel;

      private var _petListPanel:PetListPanel;

      private var _petTabPanel:PetTabPanel;

      private var _dataService:PetBagDataService;

      private var _currPetInfo:PetInfo;

      public function PetBagPanel()
      {
         super();
         this._lifecycleType = "global";
      }

      public function get selectedEvolutionPet():PetInfo
      {
         return this._currPetInfo;
      }

      override public function setup() : void
      {
         this.setMainUI(new PetBagBgUI());
         this.initSet();
         this.initEvent();
      }

      override public function init(data:Object) : void
      {
         var Type:int = 0;
         var subType:int = 0;
         if(data)
         {
            Type = int(data.type);
            subType = int(data.subType);
            this._petTabPanel.changeTab(Type);
            TweenNano.delayedCall(0.1,function():void
            {
               _petTabPanel.changeCurPanelTab(Type,subType);
            });
         }
      }

      override public function show() : void
      {
         super.show();
         ItemManager.addEventListener1("requestSpecialItemSuccess",this.onSeer);
         ItemManager.requestSpecialItemList();
      }

      override public function hide() : void
      {
         PetInfoManager.removeEventListener("petFightItem",this.petFightItem);
         this._dataService.clearEventListener();
         MapTitlePanel.show();
         super.hide();
         LayerManager.resetOperation();
      }

      private function initSet() : void
      {
         this._petDemoPanel = new PetDemoPanel();
         this.addChild(this._petDemoPanel);
         this._petDemoPanel.x = 240;
         this._petDemoPanel.y = 80;
         this._petListPanel = new PetListPanel();
         this.addChild(this._petListPanel);
         this._petListPanel.x = 0;
         this._petListPanel.y = 40;
         this._petTabPanel = new PetTabPanel(this);
         this.addChild(this._petTabPanel);
         this._dataService = new PetBagDataService();
      }

      private function initEvent() : void
      {
         this._petListPanel.addEventListener("petSelected",this.onPetSelected);
         this._petDemoPanel.addEventListener("requestRecover",this.onRequestRecover);
         this._dataService.addEventListener("petAddedHp",this.onPetAddedHp);
         Connection.addCommandListener(Command.getCommand(1215),this.onPetAddedHp2);
         this._dataService.addEventListener("petDataChange",this.onPetDataChange);
         this._dataService.addEventListener("petTrainingError",this.onPetTrainingError);
      }

      private function onRequestRecover(e:Event = null) : void
      {
         e.stopPropagation();
         this._petListPanel.requestAddAllPetBlood();
      }

      private function onPetAddedHp(e:PetBagEvent) : void
      {
         e.stopPropagation();
         this._petListPanel.updateDisplay();
         this._petDemoPanel.showHpAnimation(e.petInfo);
      }

      private function onPetAddedHp2(e:MessageEvent) : void
      {
         this._petListPanel.updateDisplay();
         this._petDemoPanel.showHpAnimation();
      }

      private function onPetDataChange(e:PetBagEvent) : void
      {
         this.updatePanel();
      }

      private function onPetTrainingError(e:PetBagEvent) : void
      {
         e.stopPropagation();
         this._petDemoPanel.updateButtonStatus();
      }

      private function onPetSelected(e:PetBagEvent) : void
      {
         e.stopPropagation();
         this._currPetInfo = e.petInfo;
         if(this._currPetInfo.level >= 60 && this.getPetHideSkillCount(this._currPetInfo) && this._currPetInfo.resourceId != 91 && this.getPetHideCount(this._currPetInfo) > 0)
         {
            this.checkBuff();
         }
         else
         {
            this._petDemoPanel.setData(this._currPetInfo);
            this._petTabPanel.setData(this._currPetInfo);
         }
      }

      private function getPetHideSkillCount(petInfo:PetInfo) : Boolean
      {
         return PetUtil.getMaxStatusPet(petInfo.bunchId).resId == petInfo.resourceId;
      }

      private function getPetHideCount(petInfo:PetInfo) : uint
      {
         var skillInfo:PetSkillSettingDefinition = null;
         var count:uint = 0;
         for each(skillInfo in PetConfig.getPetSkillSettingDefinitionVec(petInfo.bunchId))
         {
            if(skillInfo.learningLv > 100)
            {
               count++;
            }
         }
         return count;
      }

      private function checkBuff() : void
      {
         ServerBufferManager.getServerBuffer(76,this.onUpdateServerBuf);
      }

      private function onUpdateServerBuf(ser:ServerBuffer) : void
      {
         GraspHideSkillPanel.newGuideOpen = false;
         this._petDemoPanel.setData(this._currPetInfo);
         this._petTabPanel.setData(this._currPetInfo);
      }

      public function updatePetInfoByPetInfoChange(curPetInfo:PetInfo) : void
      {
         this._currPetInfo = curPetInfo;
         this.updatePanel();
      }

      private function updatePanel() : void
      {
         this._petListPanel.setData(this._dataService.petInfoVec,this._dataService.petInfoStorageVec);
         this._petDemoPanel.setData(this._currPetInfo);
         if(Boolean(this._currPetInfo))
         {
            this._petTabPanel.setData(this._currPetInfo);
         }
      }

      private function onSeer(e:ItemEvent) : void
      {
         ItemManager.removeEventListener1("requestSpecialItemSuccess",this.onSeer);
         this.getPetItemList();
         PetInfoManager.addEventListener("petFightItem",this.petFightItem);
         LayerManager.focusOnUILayer();
      }

      private function getPetItemList() : void
      {
         Connection.addCommandListener(CommandSet.GET_PET_ITEM_INFO_1234,this.onGetPetItemList);
         Connection.send(CommandSet.GET_PET_ITEM_INFO_1234);
      }

      private function petFightItem(e:PetInfoEvent) : void
      {
         if(this._petDemoPanel.petInfo.catchTime == e.info.catchTime)
         {
            this._petDemoPanel.setData(e.info);
         }
      }

      private function onGetPetItemList(e:MessageEvent) : void
      {
         var i:int = 0;
         var petInfo:PetInfo = null;
         Connection.removeCommandListener(CommandSet.GET_PET_ITEM_INFO_1234,this.onGetPetItemList);
         var data:IDataInput = e.message.getRawData();
         var petList:Vector.<PetInfo> = PetInfoManager.getAllBagPetInfo();
         for each(petInfo in petList)
         {
            petInfo.itemList = new Vector.<PetItemInfo>();
         }
         var count:uint = data.readUnsignedInt();
         for(i = 0; i < count; )
         {
            this.updatePetItem(data);
            i++;
         }
         this.reset();
         this.updatePanel();
      }

      private function updatePetItem(data:IDataInput) : void
      {
         var petInfo:PetInfo = null;
         var count:uint = 0;
         var petItemInfo:PetItemInfo = null;
         var i:int = 0;
         var petId:uint = data.readUnsignedInt();
         var petList:Vector.<PetInfo> = PetInfoManager.getAllBagPetInfo();
         for each(petInfo in petList)
         {
            if(petInfo.catchTime == petId)
            {
               count = data.readUnsignedInt();
               for(i = 0; i < count; )
               {
                  petItemInfo = new PetItemInfo();
                  petItemInfo.itemId = data.readUnsignedInt();
                  petItemInfo.itemCurrCount = data.readUnsignedInt();
                  petInfo.itemList.push(petItemInfo);
                  i++;
               }
               return;
            }
         }
      }

      public function reset() : void
      {
         this._petListPanel.reset();
         this._petDemoPanel.reset();
         this._dataService.reloadEventListener();
      }

      public function updateSelectedPet() : void
      {
         this._petDemoPanel.updateDisplay();
         this._petListPanel.updateDisplay();
      }
   }
}
