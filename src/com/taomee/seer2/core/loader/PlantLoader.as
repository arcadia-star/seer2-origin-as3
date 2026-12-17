package com.taomee.seer2.core.loader {
public class PlantLoader {
    private static const _loader:QueueLoaderImpl = new QueueLoaderImpl(1);

    public function PlantLoader() {
        super();
    }

    public static function load(url:String, type:String, complete:Function, error:Function = null, title:String = "", data:* = null, open:Function = null, progress:Function = null):void {
        _loader.load(url, type, complete, error, data, QueuePriority.STANDARD, open, progress, false, title);
    }

    public static function cancel(url:String, complete:Function):void {
        _loader.cancel(url, complete);
    }
}
}
