package com.taomee.seer2.core.loader {
import com.taomee.seer2.core.log.Logger;
import com.taomee.seer2.core.scene.LayerManager;
import com.taomee.seer2.core.ui.LoadingBar;
import flash.events.ProgressEvent;
import flash.events.SyncEvent;

public class UILoader {
    private static const _loader:QueueLoaderImpl = new QueueLoaderImpl(1);

    {
        _loader.onStart = LoadingBar.show;
        _loader.onBytes = onProgress;
        _loader.onStop = LoadingBar.hide;
    }

    public function UILoader() {
        super();
    }

    public static function load(url:String, type:String, complete:Function, error:Function = null, title:String = "", data:* = null, open:Function = null, progress:Function = null):void {
        _loader.load(url, type, complete, error, data, QueuePriority.STANDARD, open, progress, false, title);
    }

    public static function cancel(url:String, complete:Function):void {
        _loader.cancel(url, complete);
    }

    private static function onProgress(url:String, event:ProgressEvent):void {
        if (Logger.isDebug && event.bytesTotal > 2048 * 1024) {
            LayerManager.stage.dispatchEvent(new SyncEvent("OverMaxSize", false, false, [url, event.bytesTotal / 1024]));
        }
        if (event.bytesTotal > 0) LoadingBar.progress(event.bytesLoaded / event.bytesTotal);
    }
}
}
