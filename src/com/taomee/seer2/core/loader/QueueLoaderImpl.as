package com.taomee.seer2.core.loader {
import flash.events.ErrorEvent;
import flash.events.Event;
import flash.events.ProgressEvent;
import flash.utils.Dictionary;

internal final class QueueLoaderImpl {
    private static const MAX_RETRIES:int = 2;
    private const _tasks:Dictionary = new Dictionary();
    private const _pending:Vector.<LoadTask> = new Vector.<LoadTask>();
    private const _running:Vector.<LoadTask> = new Vector.<LoadTask>();
    private var _limit:int;
    private var _paused:Boolean;
    private var _pumping:Boolean;

    // 串行 UI 队列的进度条跟随实际任务，而不是某一个订阅者。
    public var onStart:Function;
    public var onBytes:Function;
    public var onStop:Function;

    public function QueueLoaderImpl(limit:int = 1) {
        _limit = limit;
    }

    public function get currentInfo():QueueInfo {
        return _running.length ? _running[0].requests[0] : null;
    }

    public function get waitList():Array {
        var result:Array = [];
        for each (var task:LoadTask in _running.concat(_pending)) {
            for each (var q:QueueInfo in task.requests) result.push(q);
        }
        return result;
    }

    public function load(url:String, type:String, complete:Function, error:Function = null,
                         data:* = null, priority:int = 2, open:Function = null, progress:Function = null,
                         front:Boolean = false, title:String = "", store:Function = null, output:Function = null):void {
        var q:QueueInfo = new QueueInfo();
        q.url = url;
        q.type = type;
        q.completeHandler = complete;
        q.errorHandler = error;
        q.data = data;
        q.priority = priority;
        q.openHandler = open;
        q.progressHandler = progress;
        q.title = title;
        q.store = store;
        q.output = output;

        var key:String = type + ":" + url;
        var task:LoadTask = _tasks[key];
        if (task) {
            var oldPriority:int = task.priority;
            var added:Boolean = task.subscribe(q);
            if (task.loader) {
                if (added) task.open(q);
                return;
            }
            if (!front && priority >= oldPriority) return;
            _pending.splice(_pending.indexOf(task), 1);
        } else {
            task = new LoadTask(q, key);
            _tasks[key] = task;
        }

        enqueue(task, front);
        if (priority == QueuePriority.COERCE && _running.length == _limit) {
            var victim:LoadTask;
            for each (var active:LoadTask in _running) {
                if (active.priority > priority && (!victim || active.priority > victim.priority)) victim = active;
            }
            if (victim) {
                stop(victim);
                enqueue(victim);
            }
        }
        pump();
    }

    public function addBef(url:String, type:String):void {
        for each (var q:QueueInfo in waitList) {
            if (q.url == url && q.type == type) return;
        }
        load(url, type, null, null, null, QueuePriority.LOW);
    }

    private function enqueue(task:LoadTask, front:Boolean = false):void {
        var i:int = 0;
        var priority:int = task.priority;
        if (!front) {
            while (i < _pending.length && _pending[i].priority <= priority) ++i;
        }
        _pending.splice(i, 0, task);
    }

    private function pump():void {
        if (_pumping) return;
        _pumping = true;
        try {
            while (!_paused && _running.length < _limit && _pending.length) {
                var task:LoadTask = _pending.shift();
                var loader:IntegrateLoader = new IntegrateLoader(task);
                task.loader = loader;
                _running.push(task);
                loader.addEventListener(Event.COMPLETE, onComplete);
                loader.addEventListener(ErrorEvent.ERROR, onError);
                loader.addEventListener(ProgressEvent.PROGRESS, onProgress);
                if (onStart != null) onStart(task.requests[0].title);
                loader.load();
                for each (var q:QueueInfo in task.requests.concat()) {
                    if (task.loader != loader) break;
                    task.open(q);
                }
            }
        } finally {
            _pumping = false;
        }
    }

    private function stop(task:LoadTask):void {
        var loader:IntegrateLoader = task.loader;
        task.loader = null;
        _running.splice(_running.indexOf(task), 1);
        loader.removeEventListener(Event.COMPLETE, onComplete);
        loader.removeEventListener(ErrorEvent.ERROR, onError);
        loader.removeEventListener(ProgressEvent.PROGRESS, onProgress);
        loader.close();
        if (onStop != null) onStop();
    }

    private function finish(task:LoadTask, results:Vector.<ContentInfo>, failure:String = null):void {
        delete _tasks[task.key];
        stop(task);
        try {
            task.finish(results, failure);
        } finally {
            pump();
        }
    }

    private function onComplete(event:Event):void {
        var loader:IntegrateLoader = IntegrateLoader(event.currentTarget);
        finish(loader.task, loader.results);
    }

    private function onProgress(event:ProgressEvent):void {
        var task:LoadTask = IntegrateLoader(event.currentTarget).task;
        if (onBytes != null) onBytes(task.url, event);
        task.progress(event);
    }

    private function onError(event:ErrorEvent):void {
        var loader:IntegrateLoader = IntegrateLoader(event.currentTarget);
        var task:LoadTask = loader.task;
        var reason:String = task.url + " [" + task.type + "] " + event.text;
        if (loader.retryable && task.retries < MAX_RETRIES) {
            ++task.retries;
            trace("[QueueLoader] " + reason + " retry " + task.retries);
            stop(task);
            for each (var q:QueueInfo in task.requests) q.timeCount = task.retries;
            enqueue(task);
            pump();
        } else {
            trace("[QueueLoader] " + reason);
            finish(task, null, event.text);
        }
    }

    public function pause():void {
        _paused = true;
        for each (var task:LoadTask in _running.concat()) {
            stop(task);
            enqueue(task);
        }
    }

    public function resume():void {
        _paused = false;
        pump();
    }

    private function removeWhere(matches:Function, key:String = null):void {
        var list:Vector.<LoadTask>;
        if (key == null) {
            list = _running.concat(_pending);
        } else {
            var target:LoadTask = _tasks[key];
            if (!target) return;
            list = new <LoadTask>[target];
        }
        for each (var task:LoadTask in list) {
            var oldPriority:int = task.priority;
            for (var i:int = task.requests.length - 1; i >= 0; --i) {
                var q:QueueInfo = task.requests[i];
                if (matches(q)) {
                    task.requests.splice(i, 1);
                    q.dispose();
                }
            }
            if (!task.requests.length) {
                delete _tasks[task.key];
                if (task.loader) stop(task);
                else _pending.splice(_pending.indexOf(task), 1);
            } else if (!task.loader && oldPriority != task.priority) {
                _pending.splice(_pending.indexOf(task), 1);
                enqueue(task);
            }
        }
        pump();
    }

    public function cancelAll():void {
        removeWhere(function(q:QueueInfo):Boolean { return true; });
    }

    public function cancel(url:String, handler:Function):void {
        if (handler == null) return;
        removeWhere(function(q:QueueInfo):Boolean {
            return q.url == url && q.completeHandler == handler && q.store == null;
        });
    }

    public function cancelCached(store:Function, type:String, url:String, handler:Function):void {
        removeWhere(function(q:QueueInfo):Boolean {
            return q.store == store && (url == null || q.completeHandler == handler);
        }, url == null ? null : type + ":" + url);
    }

    public function cancelURL(url:String):void {
        removeWhere(function(q:QueueInfo):Boolean { return q.url == url; });
    }

    public function cancelHandler(handler:Function):void {
        if (handler == null) return;
        removeWhere(function(q:QueueInfo):Boolean { return q.completeHandler == handler; });
    }

    public function cancelData(field:String, value:*, url:String = null):void {
        if (!field) return;
        removeWhere(function(q:QueueInfo):Boolean {
            return (url == null || q.url == url) && q.data != null && field in q.data && q.data[field] == value;
        });
    }

    public function hasCompleteHandlerFromData(url:String, field:String, handler:Function):Boolean {
        for each (var q:QueueInfo in waitList) {
            if (q.url == url && q.data != null && field in q.data && q.data[field] == handler) return true;
        }
        return false;
    }
}
}
