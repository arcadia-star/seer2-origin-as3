package com.taomee.seer2.app.arena.resource {
import com.taomee.seer2.app.arena.resource.events.ResourceQueueEvent;
import com.taomee.seer2.core.cache.CacheManager;
import com.taomee.seer2.core.cache.CacheType;
import com.taomee.seer2.core.loader.ContentInfo;
import com.taomee.seer2.core.loader.QueueLoader;
import com.taomee.seer2.core.loader.QueuePriority;
import com.taomee.seer2.core.loader.resource_internal;
import flash.display.MovieClip;
import flash.events.EventDispatcher;
import flash.events.ProgressEvent;

public class ResourceQueue extends EventDispatcher {
    private const _items:Vector.<ResourceDefinition> = new Vector.<ResourceDefinition>();
    private var _started:Boolean;
    private var _cancelled:Boolean;
    private var _finished:int;
    private var _progress:Number = 0;
    internal var failure:String;

    public function ResourceQueue() {
        super();
    }

    public function addItem(type:String, url:String, complete:Function):void {
        add(new ResourceDefinition(type, url, complete, false, QueuePriority.STANDARD));
    }

    public function addCache(type:String, url:String, complete:Function):void {
        var priority:int = type == CacheType.SOUND ? QueuePriority.LOW : QueuePriority.STANDARD;
        add(new ResourceDefinition(type, url, complete, true, priority));
    }

    resource_internal function addFighter(url:String, complete:Function, active:Boolean):void {
        add(new ResourceDefinition(CacheType.PET, url, complete, true,
                active ? QueuePriority.COERCE : QueuePriority.HIGH, true));
    }

    private function add(item:ResourceDefinition):void {
        if (_started) throw new Error("战斗队列已启动: " + item.url);
        _items.push(item);
    }

    public function startLoad():void {
        if (_started) throw new Error("战斗队列重复启动");
        _started = true;
        dispatchEvent(new ResourceQueueEvent(ResourceQueueEvent.QUEUE_START));
        if (_cancelled) return;
        if (!_items.length) {
            notifyProgress();
            dispatchEvent(new ResourceQueueEvent(ResourceQueueEvent.QUEUE_COMPLETE));
            return;
        }
        // 全局队列有空位时会立即下载，因此要先收齐两队，再按优先级提交。
        for (var priority:int = QueuePriority.COERCE; priority <= QueuePriority.LOW; ++priority) {
            for each (var item:ResourceDefinition in _items) {
                if (_cancelled) return;
                if (item.priority == priority) startItem(item);
            }
        }
    }

    private function startItem(item:ResourceDefinition):void {
        // 每个订阅都有独立回调，同地址也能单独撤销、单独创建精灵实例。
        item.callback = function(info:ContentInfo):void {
            if (_cancelled || !item.callback) return;
            if (item.cached && (item.type == CacheType.PET || item.type == CacheType.EFFECT)
                    && !(info.content is MovieClip)) {
                failed(item, "缺少动画元件 " + item.type);
                return;
            }
            item.complete(info);
            finishItem(item);
        };
        var onError:Function = function(info:ContentInfo):void {
            if (!_cancelled && item.callback != null) failed(item, info.resource_internal::failureReason);
        };
        var onBytes:Function = function(event:ProgressEvent):void {
            if (!_cancelled && item.callback != null && event.bytesTotal > 0) {
                advance(item, Math.min(1, event.bytesLoaded / event.bytesTotal));
            }
        };
        if (!item.url) {
            failed(item, "资源地址为空");
        } else if (item.cached) {
            CacheManager.getContent(item.url, item.type, item.callback, onError, null, item.priority, null, onBytes);
        } else {
            QueueLoader.load(item.url, item.type, item.callback, onError, null, item.priority, null, onBytes);
        }
    }

    private function advance(item:ResourceDefinition, ratio:Number):void {
        if (ratio <= item.progress) return;
        var before:int = getLoadedPercent();
        _progress += ratio - item.progress;
        item.progress = ratio;
        if (before != getLoadedPercent()) notifyProgress();
    }

    private function notifyProgress():void {
        dispatchEvent(new ProgressEvent(ProgressEvent.PROGRESS, false, false, getLoadedPercent(), 100));
    }

    public function getLoadedPercent():int {
        if (!_started || _cancelled) return 0;
        // 收到最后一个字节时 SWF 可能还在解析。
        if (_finished == _items.length) return 100;
        return Math.min(99, int(100 * _progress / _items.length));
    }

    private function finishItem(item:ResourceDefinition):void {
        item.callback = null;
        ++_finished;
        if (_cancelled) return;
        if (_finished == _items.length) {
            notifyProgress();
            if (!_cancelled) dispatchEvent(new ResourceQueueEvent(ResourceQueueEvent.QUEUE_COMPLETE));
        } else {
            advance(item, 1);
        }
    }

    private function failed(item:ResourceDefinition, reason:String):void {
        var message:String = item.url + " [" + item.type + "] " + reason;
        trace("[Arena] " + message);
        if (!item.required) {
            dispatchEvent(new ResourceQueueEvent(ResourceQueueEvent.ITEM_ERROR));
            finishItem(item);
            return;
        }
        failure = message;
        item.callback = null;
        cancelAll();
        dispatchEvent(new ResourceQueueEvent(ResourceQueueEvent.QUEUE_ERROR));
    }

    public function cancelAll():void {
        _cancelled = true;
        for each (var item:ResourceDefinition in _items) {
            if (item.callback == null) continue;
            if (item.cached) CacheManager.cancel(item.url, item.type, item.callback);
            else QueueLoader.cancel(item.url, item.callback);
            item.callback = null;
        }
    }
}
}

class ResourceDefinition {
    public var type:String;
    public var url:String;
    public var complete:Function;
    public var cached:Boolean;
    public var priority:int;
    public var required:Boolean;
    public var callback:Function;
    public var progress:Number = 0;

    public function ResourceDefinition(type:String, url:String, complete:Function,
                                       cached:Boolean, priority:int, required:Boolean = false) {
        this.type = type;
        this.url = url;
        this.complete = complete;
        this.cached = cached;
        this.priority = priority;
        this.required = required;
    }
}
