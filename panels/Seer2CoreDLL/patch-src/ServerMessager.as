package com.taomee.seer2.app.popup
{
   import com.greensock.TweenLite;
   import com.taomee.seer2.app.config.ItemConfig;
   import flash.utils.setTimeout;
   import com.taomee.seer2.core.module.ModuleManager;
   import com.taomee.seer2.core.scene.LayerManager;
   import com.taomee.seer2.core.ui.UIManager;
   import com.taomee.seer2.core.utils.DisplayObjectUtil;
   import com.taomee.seer2.core.utils.URLUtil;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.events.TextEvent;
   import flash.text.TextField;
   import org.taomee.utils.Tick;

   public class ServerMessager extends Sprite
   {

      private static const MESSAGE_DISPEAR:String = "messageDispear";

      private static const NORMAL_DURATION:uint = 1500;

      private static const LAST_DURATION:uint = 2000;

      private static var _instance:ServerMessager;

      private static var _queue:MessagerQuene;

      private static var _isShowing:Boolean;

      private static var _stackPending:Array = [];
      private static var _stackVisible:Array = [];

      public static function isStackedItem(id:uint):Boolean
      {
         return id == 401305 || id == 17 || id == 200202 || id == 606994 || id == 1 || id == 200062 || id == 200064 || (id >= 200021 && id <= 200025) || (id >= 200011 && id <= 200019);
      }

      public static function addItemBanner(id:uint, quantity:uint, done:Function = null, custom:String = ""):Boolean
      {
         if(!isStackedItem(id) || LayerManager.stage == null || LayerManager.topLayer == null)
         {
            return false;
         }
         var clip:MovieClip = UIManager.getMovieClip("UI_ServerMessager");
         if(clip == null || !(clip["msgTxt"] is TextField))
         {
            return false;
         }
         var field:TextField = clip["msgTxt"] as TextField;
         var name:String = id == 1 ? "赛尔豆" : ItemConfig.getItemName(id);
         if(name == null || name == "")
         {
            name = id == 17 ? "星石" : "道具[" + id + "]";
         }
         field.htmlText = "<b>" + (custom != null && custom != "" ? custom : "获得了" + quantity + (id == 1 ? "" : "个") + name) + "</b>";
         clip.mouseEnabled = false;
         clip.mouseChildren = false;
         _stackPending.push({clip:clip,done:done});
         pumpStack();
         return true;
      }

      private static function layoutStacked():Number
      {
         var y:Number = _isShowing ? 290 : 130;
         var x:Number = 240 - (240 - 240 * (LayerManager.stage.stageWidth / 1200)) * 2;
         for each(var row:Object in _stackVisible)
         {
            row.clip.x = x;
            row.clip.y = y;
            y += Math.max(24,row.clip.height) + 4;
         }
         return y;
      }

      private static function pumpStack():void
      {
         if(LayerManager.stage == null || LayerManager.topLayer == null)
         {
            return;
         }
         var y:Number = layoutStacked();
         while(_stackPending.length > 0 && _stackVisible.length < 8)
         {
            var row:Object = _stackPending[0];
            if(_stackVisible.length > 0 && y + Math.max(24,row.clip.height) > LayerManager.stage.stageHeight)
            {
               break;
            }
            _stackPending.shift();
            _stackVisible.push(row);
            LayerManager.topLayer.addChild(row.clip);
            y = layoutStacked();
            setTimeout(expireStackRow,2000,row);
         }
      }

      private static function expireStackRow(row:Object):void
      {
         var i:int = _stackVisible.indexOf(row);
         if(i < 0)
         {
            return;
         }
         _stackVisible.splice(i,1);
         DisplayObjectUtil.removeFromParent(row.clip);
         var done:Function = row.done;
         row.done = null;
         pumpStack();
         if(done != null)
         {
            done();
         }
      }

      private var _ui:MovieClip;

      private var _msgTxt:TextField;

      private var _tempList:Array;

      public function ServerMessager()
      {
         super();
         this.initialize();
      }

      public static function addMessage(param1:String) : void
      {
         if(_instance == null)
         {
            _instance = new ServerMessager();
            _queue = new MessagerQuene();
            _isShowing = false;
         }
         _queue.enquene(param1);
         showNextMessage();
      }

      private static function showNextMessage() : void
      {
         var _loc1_:uint = 0;
         if(_isShowing == true || _queue.length == 0)
         {
            return;
         }
         var _loc2_:int = _queue.length;
         if(_loc2_ > 1)
         {
            _loc1_ = 1500;
         }
         else if(_loc2_ == 1)
         {
            _loc1_ = 2000;
         }
         _instance.show(_queue.dequeue(),_loc1_);
         _isShowing = true;
         pumpStack();
      }

      private static function onMessageDispear(param1:Event) : void
      {
         _isShowing = false;
         _instance.removeEventListener("messageDispear",onMessageDispear);
         showNextMessage();
      }

      private function initialize() : void
      {
         DisplayObjectUtil.disableSprite(this);
         this.createChildren();
      }

      private function createChildren() : void
      {
         this._ui = UIManager.getMovieClip("UI_ServerMessager");
         if(this._ui == null)
         {
            return;
         }
         this._msgTxt = this._ui["msgTxt"];
         this._msgTxt.addEventListener("link",this.onTextClick);
         addChild(this._ui);
      }

      private function onTimer(param1:int) : void
      {
         Tick.instance.removeRender(this.onTimer);
         this.hide();
         showNextMessage();
      }

      private function hide() : void
      {
         DisplayObjectUtil.removeFromParent(this._ui);
         _isShowing = false;
         pumpStack();
      }

      private function show(param1:String, param2:uint) : void
      {
         var message:String = param1;
         var duration:uint = param2;
         if(this._ui == null || message == null)
         {
            return;
         }
         this._tempList = message.split("|");
         if(this._tempList.length < 2)
         {
            this._msgTxt.htmlText = "<b>" + this._tempList[0] + "</b>";
         }
         else
         {
            this._msgTxt.htmlText = "<b>" + this._tempList[0] + "<font color=\'#00FFFF\'><a href=\'event:clicktext\'>【<u>" + this._tempList[1] + "</u>】</a></font></b>";
         }
         LayerManager.topLayer.addChild(this._ui);
         this._ui.x = 240 - (240 - 240 * (LayerManager.stage.stageWidth / 1200)) * 2;
         this._ui.y = 260;
         this._ui.alpha = 0.3;
         TweenLite.to(this._ui,1,{
            "y":130,
            "alpha":2,
            "onComplete":function():void
            {
               Tick.instance.addRender(onTimer,duration);
            }
         });
      }

      private function onTextClick(param1:TextEvent) : void
      {
         if(this._tempList.length > 3)
         {
            ModuleManager.toggleModule(URLUtil.getAppModule(this._tempList[2]),"正在加载面板...",this._tempList[3]);
         }
         else
         {
            ModuleManager.toggleModule(URLUtil.getAppModule(this._tempList[2]),"正在加载面板...");
         }
      }
   }
}

class MessagerQuene
{

   private var _messageVec:Vector.<String>;

   public function MessagerQuene()
   {
      super();
      this._messageVec = new Vector.<String>();
   }

   public function enquene(param1:String) : void
   {
      if(this._messageVec.length > 1)
      {
         if(param1 != this._messageVec[this._messageVec.length - 1])
         {
            this._messageVec.push(param1);
         }
      }
      else
      {
         this._messageVec.push(param1);
      }
   }

   public function dequeue() : String
   {
      if(this._messageVec.length > 0)
      {
         return this._messageVec.shift();
      }
      return null;
   }

   public function get length() : int
   {
      return this._messageVec.length;
   }
}
