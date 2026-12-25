package com.taomee.seer2.module.app
{
   import com.taomee.seer2.app.component.PetDemoDisplayer;
   import com.taomee.seer2.app.config.ItemConfig;
   import com.taomee.seer2.app.config.PetConfig;
   import com.taomee.seer2.app.config.PetEvolveConfig;
   import com.taomee.seer2.app.config.info.PetEvolveInfo;
   import com.taomee.seer2.app.config.info.PetEvolveNeedInfo;
   import com.taomee.seer2.app.config.info.PetEvolveStarInfo;
   import com.taomee.seer2.app.info.PetSelectInfo;
   import com.taomee.seer2.app.inventory.ItemManager;
   import com.taomee.seer2.app.inventory.events.ItemEvent;
   import com.taomee.seer2.app.manager.StatisticsManager;
   import com.taomee.seer2.app.net.CommandSet;
   import com.taomee.seer2.app.net.Connection;
   import com.taomee.seer2.app.net.ErrorMap;
   import com.taomee.seer2.app.net.parser.Parser_1544;
   import com.taomee.seer2.app.pet.data.PetInfo;
   import com.taomee.seer2.app.pet.data.PetInfoManager;
   import com.taomee.seer2.app.popup.AlertManager;
   import com.taomee.seer2.app.utils.MovieClipUtil;
   import com.taomee.seer2.core.module.ModuleEvent;
   import com.taomee.seer2.core.module.ModuleManager;
   import com.taomee.seer2.core.net.LittleEndianByteArray;
   import com.taomee.seer2.core.net.MessageEvent;
   import com.taomee.seer2.core.ui.WaitIndicator;
   import com.taomee.seer2.core.ui.toolTip.TooltipManager;
   import com.taomee.seer2.core.utils.DisplayObjectUtil;
   import com.taomee.seer2.core.utils.URLUtil;
   import com.taomee.seer2.module.core.TopModule;
   import flash.display.MovieClip;
   import flash.events.MouseEvent;

   public class PetEvolvePanel extends TopModule
   {

      private const NEED_ITEM_ID:Vector.<uint> = Vector.<uint>([400350,208299,208300,208303,208304]);

      private var currenStarList:Vector.<MovieClip>;

      private var resultStarList:Vector.<MovieClip>;

      private var currentDemo:PetDemoDisplayer;

      private var nextDemo:PetDemoDisplayer;

      private var materialList:Vector.<MovieClip>;

      protected var maxLevel:uint;

      protected var evolveName:String;

      private var evolvePetInfo:PetInfo;

      private var materialIdList:Array = [0,0,0,0];

      private var materialNumList:Array = [0,0,0,0];

      private var conditionInfo:PetEvolveInfo;

      private var selectIndex:int;

      private var petSelectInfo:PetSelectInfo;

      private var needPetInfo:PetEvolveNeedInfo;

      private var petMaterialList:Vector.<uint>;

      private var addInfo:PetEvolveStarInfo;

      private var evolveType:uint;

      private var _busyIndicator:WaitIndicator;

      private var listName:String;

      private const YJCounts:Array = [100,133,177,237,316,421,561,749];

      private const Y1Counts:Array = [20,32,51,82,115,161,225,315];

      private const Y2Counts:Array = [0,0,0,0,1,3,6,10];

      public function PetEvolvePanel()
      {
         super();
      }

      override public function setup() : void
      {
         var i:int = 0;
         if(this.evolveName == "神化")
         {
            this.evolveType = 0;
            this.listName = "PetDeityListPanel";
         }
         else
         {
            this.setMainUI(new PetEvilUI());
            this.evolveType = 1;
            this.listName = "PetEvilListPanel";
         }
         this.materialList = new Vector.<MovieClip>();
         this.currenStarList = new Vector.<MovieClip>();
         this.resultStarList = new Vector.<MovieClip>();
         for(i = 0; i < 4; )
         {
            this.materialList.push(_mainUI["materialMc" + i]);
            this.materialList[i].visible = false;
            this.currenStarList.push(_mainUI["currentStar" + i]);
            this.resultStarList.push(_mainUI["nextStar" + i]);
            if(this.evolveType == 0)
            {
               this.currenStarList[i].gotoAndStop(1);
               this.resultStarList[i].gotoAndStop(1);
            }
            else
            {
               this.currenStarList[i].gotoAndStop(5);
               this.resultStarList[i].gotoAndStop(5);
            }
            i++;
         }
         this.mainUI.selectTipsMc.mouseChildren = this.mainUI.selectTipsMc.mouseEnabled = false;
         this.mainUI.selectMc.mouseChildren = false;
         this.mainUI.selectMc.buttonMode = true;
         this.currentDemo = new PetDemoDisplayer();
         this.currentDemo.x = 89;
         this.currentDemo.y = 113;
         this.nextDemo = new PetDemoDisplayer();
         this.nextDemo.x = 125;
         this.nextDemo.y = 169;
         this.mainUI.selectMc.addChildAt(this.currentDemo,1);
         this.mainUI.nextMc.addChildAt(this.nextDemo,1);
         this.currentDemo.mask = this.mainUI.selectMc.maskMc;
         this.nextDemo.mask = this.mainUI.nextMc.maskMc;
         this.petSelectInfo = new PetSelectInfo();
         this.mainUI.upLevelEffect.visible = false;
         (this.mainUI.canEvolveEffect as MovieClip).visible = (this.mainUI.canEvolveEffect as MovieClip).mouseEnabled = (this.mainUI.canEvolveEffect as MovieClip).mouseChildren = false;
      }

      private function resetStarTip() : void
      {
         var i:int = 0;
         this.removeStarTip();
         for(i = 0; i < 4; )
         {
            TooltipManager.addCommonTip(this.currenStarList[i],this.getCurStarOverStr());
            TooltipManager.addCommonTip(this.resultStarList[i],this.getResultStarOverStr());
            i++;
         }
      }

      private function removeStarTip() : void
      {
         var i:int = 0;
         for(i = 0; i < 4; )
         {
            TooltipManager.remove(this.currenStarList[i]);
            TooltipManager.remove(this.resultStarList[i]);
            i++;
         }
      }

      private function getResultStarOverStr() : String
      {
         var result:String = "";
         var starId:uint = uint(this.evolvePetInfo.evolveLevel);
         if(this.evolveName == "神化")
         {
            if(starId == 0)
            {
               result = "神化1级";
            }
            else if(starId < 1000)
            {
               if(starId <= 3)
               {
                  result = "神化" + (starId + 1) + "级";
               }
               else
               {
                  result = "圣化" + (starId + 1 - 4) + "级";
               }
            }
            else
            {
               result = "神化1级";
            }
         }
         else if(this.evolveName == "魔化")
         {
            if(starId == 0)
            {
               result = "魔化1级";
            }
            else if(starId >= 1000)
            {
               if(starId <= 1003)
               {
                  result = "魔化" + (starId + 1 - 1000) + "级";
               }
               else
               {
                  result = "冥化" + (starId + 1 - 1004) + "级";
               }
            }
            else
            {
               result = "魔化1级";
            }
         }
         return result;
      }

      private function getCurStarOverStr() : String
      {
         var result:String = "";
         var starId:uint = uint(this.evolvePetInfo.evolveLevel);
         if(this.evolveName == "神化")
         {
            if(starId == 0)
            {
               result = "神化0级";
            }
            else if(starId < 1000)
            {
               if(starId <= 4)
               {
                  result = "神化" + starId + "级";
               }
               else
               {
                  result = "圣化" + (starId - 4) + "级";
               }
            }
            else
            {
               result = "神化0级";
            }
         }
         else if(this.evolveName == "魔化")
         {
            if(starId == 0)
            {
               result = "魔化0级";
            }
            else if(starId >= 1000)
            {
               if(starId <= 1004)
               {
                  result = "魔化" + (starId - 1000) + "级";
               }
               else
               {
                  result = "冥化" + (starId - 1004) + "级";
               }
            }
            else
            {
               result = "魔化0级";
            }
         }
         return result;
      }

      protected function get mainUI() : MovieClip
      {
         return this._mainUI;
      }

      override public function init(data:Object) : void
      {
         this.initEvent();
         this.clearEvolveInfo();
         if(data != null && data.hasOwnProperty("catchTime"))
         {
            var pet:PetInfo = PetInfoManager.getPetInfoFromAllBag(uint(data.catchTime));
            if(pet == null)
            {
               AlertManager.showAlert("该精灵已不在背包中，请重新选择！");
               return;
            }
            if(pet.level != 100)
            {
               AlertManager.showAlert("必须满级精灵才可以" + this.evolveName + "!");
               return;
            }
            if(pet.evolveLevel == this.maxLevel)
            {
               AlertManager.showAlert("该精灵已经达到" + this.evolveName + "最大等级了!");
               return;
            }
            if(this.checkEvolveFun(pet))
            {
               AlertManager.showAlert("该精灵暂不符合" + this.evolveName + "条件！");
               return;
            }
            var level:uint = uint(pet.evolveLevel);
            if(this.maxLevel - level >= 1000 || this.maxLevel - level < 0)
            {
               level = 0;
            }
            var nextStar:uint = level == 0 ? (this.evolveName == "神化" ? 1 : 1001) : level + 1;
            if(PetEvolveConfig.getStarInfo(nextStar) == null)
            {
               AlertManager.showAlert("该精灵暂不符合" + this.evolveName + "条件！");
               return;
            }
            this.selectEvolveComplete(pet);
         }
      }

      private function initData() : void
      {
         ItemManager.requestItemList(function():void
         {
            ItemManager.addEventListener1("requestSpecialItemSuccess",onSpe);
            ItemManager.requestSpecialItemList();
         });
      }

      private function onSpe(event:ItemEvent) : void
      {
         var i:int = 0;
         var count:int = 0;
         ItemManager.removeEventListener1("requestSpecialItemSuccess",this.onSpe);
         if(this.evolvePetInfo == null || this.conditionInfo == null)
         {
            return;
         }
         if(Boolean(this.conditionInfo.itemList))
         {
            i = this.conditionInfo.petList ? int(this.conditionInfo.petList.length) : 0;
            count = 0;
            if(this.conditionInfo.itemList.length > 0)
            {
               while(i < 4)
               {
                  if(this.conditionInfo.itemList[count].id < 500501)
                  {
                     this.materialIdList[i] = this.conditionInfo.itemList[count].id;
                     this.materialNumList[i] = ItemManager.getItemQuantityByReferenceId(this.conditionInfo.itemList[count].id);
                  }
                  else
                  {
                     this.materialIdList[i] = this.conditionInfo.itemList[count].id;
                     this.materialNumList[i] = ItemManager.getSpecialItem(this.conditionInfo.itemList[count].id) != null ? ItemManager.getSpecialItem(this.conditionInfo.itemList[count].id).quantity : 0;
                  }
                  if(++count >= this.conditionInfo.itemList.length)
                  {
                     break;
                  }
                  i++;
               }
            }
         }
         this.updateDisplay();
      }

      override public function hide() : void
      {
         super.hide();
         this.removeStarTip();
         this.mainUI.selectMc.removeEventListener("click",this.toSelectEvolvePet);
         this.mainUI.startEvolveBtn.removeEventListener("click",this.toEvolve);
         TooltipManager.remove(this.mainUI.selectMc);
         this.evolvePetInfo = null;
         this.mainUI.getStoneBtn.removeEventListener("click",this.getStonePanel);
      }

      private function initEvent() : void
      {
         this.mainUI.selectMc.addEventListener("click",this.toSelectEvolvePet);
         this.mainUI.startEvolveBtn.addEventListener("click",this.toEvolve);
         TooltipManager.addCommonTip(this.mainUI.selectMc,"点击我选择或者替换要" + this.evolveName + "的精灵");
         this.mainUI.getStoneBtn.addEventListener("click",this.getStonePanel);
      }

      private function getStonePanel(event:MouseEvent) : void
      {
         ModuleManager.addEventListener("PetDeityEvilStonePanel","hide",(function():*
         {
            var onBuyHide:Function;
            return onBuyHide = function(evt:ModuleEvent):void
            {
               ModuleManager.removeEventListener("PetDeityEvilStonePanel","hide",onBuyHide);
               if(Boolean(evolvePetInfo))
               {
                  updateInfo();
               }
            };
         })());
         ModuleManager.toggleModule(URLUtil.getAppModule("PetDeityEvilStonePanel"));
      }

      protected function toEvolve(event:MouseEvent) : void
      {
         var i:int = 0;
         var petCount:uint = 0;
         if(this.evolveType == 0)
         {
            StatisticsManager.sendNovice("0x1003423B");
         }
         else
         {
            StatisticsManager.sendNovice("0x1003423C");
         }
         Connection.addCommandListener(CommandSet.PET_EVOLVE_1544,this.completeEvolve);
         Connection.addErrorHandler(CommandSet.PET_EVOLVE_1544,this.errorEvolve);
         var data:LittleEndianByteArray = new LittleEndianByteArray();
         data.writeUnsignedInt(this.evolvePetInfo.catchTime);
         data.writeByte(this.evolveType);
         if(this.petMaterialList == null)
         {
            petCount = 0;
         }
         else
         {
            petCount = this.petMaterialList.length;
         }
         data.writeUnsignedInt(petCount);
         for(i = 0; i < petCount; )
         {
            data.writeUnsignedInt(this.petMaterialList[i]);
            i++;
         }
         Connection.send(CommandSet.PET_EVOLVE_1544,data);
         this.mainUI.startEvolveBtn.mouseEnabled = false;
      }

      private function errorEvolve(event:MessageEvent) : void
      {
         Connection.removeCommandListener(CommandSet.PET_EVOLVE_1544,this.completeEvolve);
         Connection.removeErrorHandler(CommandSet.PET_EVOLVE_1544,this.errorEvolve);
         ErrorMap.parseStatusCode(event.message.statusCode);
      }

      private function completeEvolve(event:MessageEvent) : void
      {
         Connection.removeCommandListener(CommandSet.PET_EVOLVE_1544,this.completeEvolve);
         Connection.removeErrorHandler(CommandSet.PET_EVOLVE_1544,this.errorEvolve);
         this.mainUI.startEvolveBtn.mouseEnabled = true;
         var par:Parser_1544 = new Parser_1544(event.message.getRawData());
         this.evolvePetInfo.evolveLevel = par.evolveLevel;
         if(this.evolvePetInfo.isStarting)
         {
            PetInfoManager.setFirst(this.evolvePetInfo.catchTime);
         }
         this.deletePet();
         if(this.evolvePetInfo.evolveLevel == this.maxLevel)
         {
            AlertManager.showAlert("恭喜你，你的" + this.evolvePetInfo.name + "已经" + this.evolveName + "到最高级,赶紧点击确定取回吧!",this.clearEvolveInfo);
         }
         else
         {
            this.clearMaterialData();
            this.updateInfo();
            this.playUpLevel();
         }
      }

      private function playUpLevel() : void
      {
         this.mainUI.upLevelEffect.visible = true;
         MovieClipUtil.playMc(this.mainUI.upLevelEffect as MovieClip,2,(this.mainUI.upLevelEffect as MovieClip).totalFrames,function():void
         {
            (mainUI.upLevelEffect as MovieClip).gotoAndStop(1);
            mainUI.upLevelEffect.visible = false;
         });
      }

      private function deleteItem() : void
      {
         var i:int = 0;
         var len:int = int(this.conditionInfo.itemList.length);
         for(i = 0; i < len; )
         {
            ItemManager.reduceItemQuantity(this.conditionInfo.itemList[i].id,this.conditionInfo.itemList[i].count);
            i++;
         }
      }

      private function deletePet() : void
      {
         var i:int = 0;
         if(this.petMaterialList == null)
         {
            return;
         }
         i = 0;
         while(i < this.petMaterialList.length)
         {
            PetInfoManager.deletePet(this.petMaterialList[i]);
            i++;
         }
      }

      private function clearMaterialData() : void
      {
         var i:int = 0;
         for(i = 0; i < 4; )
         {
            this.materialIdList[i] = 0;
            this.materialNumList[i] = 0;
            i++;
         }
         this.petMaterialList = null;
      }

      private function clearEvolveInfo() : void
      {
         this.evolvePetInfo = null;
         this.initUI();
      }

      private function checkPetFun(petInfo:PetInfo) : Boolean
      {
         if(petInfo.catchTime == this.evolvePetInfo.catchTime)
         {
            return true;
         }
         if(Boolean(this.petMaterialList) && this.petMaterialList.indexOf(petInfo.catchTime) != -1)
         {
            return true;
         }
         if(this.needPetInfo.id == petInfo.resourceId && petInfo.level == this.needPetInfo.level && petInfo.evolveLevel == this.needPetInfo.evolveLevel)
         {
            return false;
         }
         return true;
      }

      private function updateNum(petInfo:PetInfo) : void
      {
         if(petInfo.level < this.needPetInfo.level)
         {
            AlertManager.showAlert("必须是" + this.needPetInfo.level + "以上的精灵才可以被作为进化材料哦！");
            return;
         }
         if(petInfo.evolveLevel != this.needPetInfo.evolveLevel)
         {
            AlertManager.showAlert("这只精灵的" + this.evolveName + "等级不符合条件，不能作为材料哦！");
            return;
         }
         ++this.materialNumList[this.selectIndex];
         if(!this.petMaterialList)
         {
            this.petMaterialList = new Vector.<uint>();
         }
         this.petMaterialList.push(petInfo.catchTime);
         this.updateConditionTxt();
      }

      private function toSelectEvolvePet(event:MouseEvent) : void
      {
         this.clearEvolveInfo();
         this.petSelectInfo.selectComplete = this.selectEvolveComplete;
         this.petSelectInfo.filterFunc = this.checkEvolveFun;
         ModuleManager.toggleModule(URLUtil.getAppModule("PetStoragePanel"),"",this.petSelectInfo);
      }

      private function checkEvolveFun(petInfo:PetInfo) : Boolean
      {
         if(Boolean(this.evolvePetInfo) && petInfo.catchTime == this.evolvePetInfo.catchTime)
         {
            return true;
         }
         if(petInfo.level != 100)
         {
            return true;
         }
         var starId:uint = uint(petInfo.evolveLevel);
         while(true)
         {
            if(starId == 1008)
            {
               if(this.evolveName == "神化")
               {
                  starId = 0;
                  break;
               }
            }
            if(starId == 8)
            {
               if(this.evolveName == "魔化")
               {
                  starId = 0;
               }
            }
            break;
         }
         if(starId == 0)
         {
            if(this.evolveName == "神化")
            {
               starId = 0;
            }
            else
            {
               starId = 1000;
            }
         }
         starId++;
         var key:String = petInfo.resourceId + "_" + starId;
         return !PetEvolveConfig.canEvolve(key);
      }

      private function canEvolve() : Boolean
      {
         return true;
      }

      private function selectEvolveComplete(petInfo:PetInfo) : void
      {
         if(petInfo.level < 100)
         {
            AlertManager.showAlert("必须满级精灵才可以" + this.evolveName + "!");
            return;
         }
         if(petInfo.evolveLevel == this.maxLevel)
         {
            AlertManager.showAlert("该精灵已经达到" + this.evolveName + "最大等级了!");
            return;
         }
         if(this.evolveName == "神化")
         {
            if(petInfo.evolveLevel > this.maxLevel)
            {
               AlertManager.showConfirm("该精灵已经魔化过,继续神化将清除魔化等级,是否继续神化",function():void
               {
                  mainUI.selectTipsMc.visible = false;
                  evolvePetInfo = petInfo;
                  updateInfo();
               });
               return;
            }
         }
         if(this.evolveName == "魔化")
         {
            if(petInfo.evolveLevel > 0 && petInfo.evolveLevel <= 8)
            {
               AlertManager.showConfirm("该精灵已经神化过,继续魔化将清除神化等级,是否继续魔化",function():void
               {
                  mainUI.selectTipsMc.visible = false;
                  evolvePetInfo = petInfo;
                  updateInfo();
               });
               return;
            }
         }
         this.mainUI.selectTipsMc.visible = false;
         this.evolvePetInfo = petInfo;
         this.updateInfo();
      }

      private function updateInfo() : void
      {
         var i:int = 0;
         var _loc11_:PetEvolveNeedInfo = null;
         var starId:uint = uint(this.evolvePetInfo.evolveLevel);
         if(this.maxLevel - starId >= 1000 || this.maxLevel - starId < 0)
         {
            starId = 0;
         }
         if(starId == 0)
         {
            if(this.evolveName == "神化")
            {
               starId = 1;
            }
            else
            {
               starId = 1001;
            }
         }
         else
         {
            starId++;
         }
         this.addInfo = PetEvolveConfig.getStarInfo(starId);
         this.conditionInfo = new PetEvolveInfo();
         starId = uint(starId >= 1000 ? starId - 1000 : starId);
         var _loc8_:Vector.<PetEvolveNeedInfo> = new Vector.<PetEvolveNeedInfo>();
         for(i = 0; i < 3; )
         {
            if(i == 2 && starId < 5)
            {
               break;
            }
            _loc11_ = new PetEvolveNeedInfo();
            if(i == 0)
            {
               _loc11_.id = 400350;
               _loc11_.count = this.YJCounts[starId - 1];
            }
            else if(i == 1)
            {
               _loc11_.id = this.evolveName == "神化" ? 208299 : 208300;
               _loc11_.count = this.Y1Counts[starId - 1];
            }
            else if(i == 2)
            {
               _loc11_.id = this.evolveName == "神化" ? 208303 : 208304;
               _loc11_.count = this.Y2Counts[starId - 1];
            }
            _loc11_.name = ItemConfig.getItemName(_loc11_.id);
            _loc11_.level = 0;
            _loc11_.evolveLevel = 0;
            _loc8_.push(_loc11_);
            i++;
         }
         this.conditionInfo.itemList = _loc8_;
         this.initData();
      }

      private function updateDisplay(updateDemo:Boolean = true) : void
      {
         if(updateDemo)
         {
            this.updatePetDemo();
         }
         this.updateStar();
         this.updateProTxt();
         this.updateConditionTxt();
         this.resetStarTip();
      }

      private function updateConditionTxt() : void
      {
         var canEvolve:Boolean = false;
         var i:int = 0;
         for(canEvolve = true; i < 4; )
         {
            this.materialList[i].visible = false;
            TooltipManager.remove(this.materialList[i]);
            if(Boolean(this.conditionInfo.itemList) && i < this.conditionInfo.itemList.length)
            {
               this.materialList[i].visible = true;
               this.materialList[i]["needNum"].text = "";
               this.materialList[i]["needNum"].text = this.materialNumList[i] + "/" + this.conditionInfo.itemList[i].count;
               if(this.materialNumList[i] < this.conditionInfo.itemList[i].count)
               {
                  canEvolve = false;
               }
               (this.materialList[i]["itemIcon"] as MovieClip).gotoAndStop(this.NEED_ITEM_ID.indexOf(this.conditionInfo.itemList[i].id) + 1);
               TooltipManager.addCommonTip(this.materialList[i]["itemIcon"],ItemConfig.getItemDefinition(this.conditionInfo.itemList[i].id).name + ":" + ItemConfig.getItemDefinition(this.conditionInfo.itemList[i].id).tip);
            }
            i++;
         }
         if(canEvolve)
         {
            DisplayObjectUtil.enableButton(this.mainUI.startEvolveBtn);
            (this.mainUI.canEvolveEffect as MovieClip).visible = true;
            (this.mainUI.canEvolveEffect as MovieClip).gotoAndStop(2);
         }
         else
         {
            DisplayObjectUtil.disableButton(this.mainUI.startEvolveBtn);
            (this.mainUI.canEvolveEffect as MovieClip).visible = false;
            (this.mainUI.canEvolveEffect as MovieClip).gotoAndStop(1);
         }
      }

      private function updateStar() : void
      {
         var i:int = 0;
         var starId:uint = uint(this.evolvePetInfo.evolveLevel);
         if(this.maxLevel - starId >= 1000 || this.maxLevel - starId < 0)
         {
            if(this.evolveName == "神化")
            {
               starId = 0;
            }
            else
            {
               starId = 1000;
            }
         }
         var starNum:uint = uint(PetEvolveConfig.getStarNum(starId));
         for(i = 0; i < 4; )
         {
            this.currenStarList[i].visible = true;
            if(i < starNum)
            {
               if(this.evolvePetInfo.evolveLevel <= 4)
               {
                  this.currenStarList[i].gotoAndStop(2);
               }
               else if(this.evolvePetInfo.evolveLevel <= 8)
               {
                  this.currenStarList[i].gotoAndStop(4);
               }
               else if(this.evolvePetInfo.evolveLevel <= 1004)
               {
                  this.currenStarList[i].gotoAndStop(6);
               }
               else
               {
                  this.currenStarList[i].gotoAndStop(8);
               }
            }
            else if(starId <= 4)
            {
               this.currenStarList[i].gotoAndStop(1);
            }
            else if(starId <= 8)
            {
               this.currenStarList[i].gotoAndStop(3);
            }
            else if(starId <= 1004)
            {
               this.currenStarList[i].gotoAndStop(5);
            }
            else
            {
               this.currenStarList[i].gotoAndStop(7);
            }
            i++;
         }
         starNum = uint(PetEvolveConfig.getStarNum(this.addInfo.ID));
         for(i = 0; i < 4; )
         {
            this.resultStarList[i].visible = true;
            if(i < starNum)
            {
               if(this.addInfo.ID <= 4)
               {
                  this.resultStarList[i].gotoAndStop(2);
               }
               else if(this.addInfo.ID <= 8)
               {
                  this.resultStarList[i].gotoAndStop(4);
               }
               else if(this.addInfo.ID <= 1004)
               {
                  this.resultStarList[i].gotoAndStop(6);
               }
               else
               {
                  this.resultStarList[i].gotoAndStop(8);
               }
            }
            else if(this.addInfo.ID <= 4)
            {
               this.resultStarList[i].gotoAndStop(1);
            }
            else if(this.addInfo.ID <= 8)
            {
               this.resultStarList[i].gotoAndStop(3);
            }
            else if(this.addInfo.ID <= 1004)
            {
               this.resultStarList[i].gotoAndStop(5);
            }
            else
            {
               this.resultStarList[i].gotoAndStop(7);
            }
            i++;
         }
      }

      private function updatePetDemo() : void
      {
         this.currentDemo.newSetUrl(URLUtil.getPetDemo(this.evolvePetInfo.resourceId),135,164);
         this.nextDemo.newSetUrl(URLUtil.getPetDemo(this.evolvePetInfo.resourceId),218,226);
      }

      private function updateProTxt() : void
      {
         this.mainUI.hpTxt1.text = this.mainUI.hpTxt0.text = this.evolvePetInfo.maxHp;
         this.mainUI.attTxt1.text = this.mainUI.attTxt0.text = this.evolvePetInfo.atk;
         this.mainUI.defTxt1.text = this.mainUI.defTxt0.text = this.evolvePetInfo.defence;
         this.mainUI.speAttTxt1.text = this.mainUI.speAttTxt0.text = this.evolvePetInfo.specialAtk;
         this.mainUI.speDefTxt1.text = this.mainUI.speDefTxt0.text = this.evolvePetInfo.specialDefence;
         this.mainUI.speedTxt1.text = this.mainUI.speedTxt0.text = this.evolvePetInfo.speed;
         var starId:uint = uint(this.evolvePetInfo.evolveLevel);
         this.mainUI.currentName.text = this.evolvePetInfo.name;
         if(this.maxLevel - starId >= 1000 || this.maxLevel - starId < 0)
         {
            starId = 0;
         }
         if(starId == 0)
         {
            if(this.evolveName == "神化")
            {
               starId = 1;
            }
            else
            {
               starId = 1001;
            }
         }
         else
         {
            starId++;
         }
         this.mainUI.nextName.text = PetEvolveConfig.getPrefix(starId) + PetConfig.getPetDefinition(this.evolvePetInfo.resourceId).name;
         var currentAdd:PetEvolveStarInfo = PetEvolveConfig.getStarInfo(this.evolvePetInfo.evolveLevel);
         this.mainUI.addHpTxt0.text = currentAdd != null ? "+" + currentAdd.Hp : "";
         this.mainUI.addAttTxt0.text = currentAdd != null ? "+" + currentAdd.Atk : "";
         this.mainUI.addDefTxt0.text = currentAdd != null ? "+" + currentAdd.Def : "";
         this.mainUI.addSpeAttTxt0.text = currentAdd != null ? "+" + currentAdd.SpAtk : "";
         this.mainUI.addSpeDefTxt0.text = currentAdd != null ? "+" + currentAdd.SpDef : "";
         this.mainUI.addSpeedTxt0.text = currentAdd != null ? "+" + currentAdd.Spd : "";
         this.mainUI.addHpTxt1.text = "+" + this.addInfo.Hp;
         this.mainUI.addAttTxt1.text = "+" + this.addInfo.Atk;
         this.mainUI.addDefTxt1.text = "+" + this.addInfo.Def;
         this.mainUI.addSpeAttTxt1.text = "+" + this.addInfo.SpAtk;
         this.mainUI.addSpeDefTxt1.text = "+" + this.addInfo.SpDef;
         this.mainUI.addSpeedTxt1.text = "+" + this.addInfo.Spd;
      }

      private function initUI() : void
      {
         var i:int = 0;
         this.mainUI.hpTxt0.text = this.mainUI.hpTxt1.text = "";
         this.mainUI.attTxt0.text = this.mainUI.attTxt1.text = "";
         this.mainUI.defTxt0.text = this.mainUI.defTxt1.text = "";
         this.mainUI.speAttTxt0.text = this.mainUI.speAttTxt1.text = "";
         this.mainUI.speDefTxt0.text = this.mainUI.speDefTxt1.text = "";
         this.mainUI.speedTxt0.text = this.mainUI.speedTxt1.text = "";
         this.mainUI.currentName.text = "";
         this.mainUI.nextName.text = "";
         this.mainUI.addHpTxt0.text = this.mainUI.addHpTxt1.text = "";
         this.mainUI.addAttTxt0.text = this.mainUI.addAttTxt1.text = "";
         this.mainUI.addDefTxt0.text = this.mainUI.addDefTxt1.text = "";
         this.mainUI.addSpeAttTxt0.text = this.mainUI.addSpeAttTxt1.text = "";
         this.mainUI.addSpeDefTxt0.text = this.mainUI.addSpeDefTxt1.text = "";
         this.mainUI.addSpeedTxt0.text = this.mainUI.addSpeedTxt1.text = "";
         for(i = 0; i < 4; )
         {
            this.materialList[i].visible = false;
            if(this.evolveType == 0)
            {
               this.currenStarList[i].gotoAndStop(1);
               this.resultStarList[i].gotoAndStop(1);
            }
            else
            {
               this.currenStarList[i].gotoAndStop(5);
               this.resultStarList[i].gotoAndStop(5);
            }
            i++;
         }
         this.mainUI.currentName.text = "";
         this.mainUI.nextName.text = "";
         DisplayObjectUtil.disableButton(this.mainUI.startEvolveBtn);
         this.mainUI.selectTipsMc.visible = true;
         this.currentDemo.clearDemo();
         this.nextDemo.clearDemo();
         this.clearMaterialData();
         this.mainUI.canEvolveEffect.visible = false;
         (this.mainUI.canEvolveEffect as MovieClip).gotoAndStop(1);
      }
   }
}
