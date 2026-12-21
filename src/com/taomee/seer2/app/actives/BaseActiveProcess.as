package com.taomee.seer2.app.actives {
import com.taomee.seer2.core.loader.ContentInfo;
import com.taomee.seer2.core.loader.LoadType;
import com.taomee.seer2.core.loader.QueueLoader;
import com.taomee.seer2.core.map.ResourceLibrary;
import com.taomee.seer2.core.utils.URLUtil;

import flash.display.Loader;

public class BaseActiveProcess implements IActiveProcess {


    protected var _loader:Loader;

    protected var _resLib:ResourceLibrary;

    public function BaseActiveProcess() {
        super();
    }

    public function start():void {
    }

    protected function loadResouse(id:int, onLoad:Function):Function {
        var url:String = URLUtil.getRes("active/resource/" + id + ".swf");
        var complete:Function = function (info:ContentInfo):void {
            _resLib = new ResourceLibrary(info.content);
            onLoad();
        };
        QueueLoader.load(url, LoadType.DOMAIN, complete);
        return function ():void {
            QueueLoader.cancel(url, complete);
        };
    }
}
}
