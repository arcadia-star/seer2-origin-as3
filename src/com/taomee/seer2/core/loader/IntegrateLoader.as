package com.taomee.seer2.core.loader {
import flash.display.Bitmap;
import flash.display.Loader;
import flash.events.ErrorEvent;
import flash.events.Event;
import flash.events.EventDispatcher;
import flash.events.HTTPStatusEvent;
import flash.events.IEventDispatcher;
import flash.events.IOErrorEvent;
import flash.events.ProgressEvent;
import flash.events.SecurityErrorEvent;
import flash.media.Sound;
import flash.net.URLLoader;
import flash.net.URLRequest;
import flash.system.ApplicationDomain;
import flash.system.LoaderContext;
import flash.utils.ByteArray;
import flash.utils.clearTimeout;
import flash.utils.setTimeout;

// 每次尝试使用独立实例。计时器、监听和传输生命周期完全一致。
internal final class IntegrateLoader extends EventDispatcher {
    private static const CONNECT_MS:int = 8000;
    private static const DOMAIN_FIRST_BYTE_MS:int = 30000;
    private static const IDLE_MS:int = 10000;
    private static const DECODE_MS:int = 10000;

    public const results:Vector.<ContentInfo> = new Vector.<ContentInfo>();
    public var task:LoadTask;
    public var retryable:Boolean;
    private var _source:IEventDispatcher;
    private var _url:URLLoader;
    private var _display:Loader;
    private var _swf:AirLoader;
    private var _sound:Sound;
    private var _phase:String;
    private var _timer:uint;
    private var _received:Number = 0;
    private var _status:int;

    public function IntegrateLoader(task:LoadTask) {
        this.task = task;
    }

    public function load():void {
        // 缓冲代理在 SWF 下载完成后才交付首字节。不要反复中止同一笔冷加载。
        if (task.type == LoadType.DOMAIN) watch("first byte", DOMAIN_FIRST_BYTE_MS);
        else watch("connect", CONNECT_MS);
        try {
            var request:URLRequest = new URLRequest(task.url);
            switch (task.type) {
                case LoadType.TEXT:
                case LoadType.BINARY:
                    _url = new URLLoader();
                    _url.dataFormat = task.type;
                    listen(_url);
                    _url.load(request);
                    break;
                case LoadType.IMAGE:
                case LoadType.DLL:
                    _display = new Loader();
                    listen(_display.contentLoaderInfo);
                    var context:LoaderContext = task.type == LoadType.DLL ?
                        new LoaderContext(false, ApplicationDomain.currentDomain) : null;
                    _display.load(request, context);
                    break;
                case LoadType.SOUND:
                    _sound = new Sound();
                    listen(_sound);
                    _sound.load(request);
                    break;
                case LoadType.MODULE:
                case LoadType.SWF:
                case LoadType.DOMAIN:
                    _swf = new AirLoader();
                    listen(_swf);
                    _swf.load(request, task.type == LoadType.MODULE ? null : childContext());
                    break;
                default:
                    throw new ArgumentError("Unknown LoadType: " + task.type);
            }
        } catch (e:Error) {
            fail(e.toString(), false);
        }
    }

    private function childContext():LoaderContext {
        return new LoaderContext(false, new ApplicationDomain(ApplicationDomain.currentDomain));
    }

    private function listen(source:IEventDispatcher):void {
        _source = source;
        source.addEventListener(Event.OPEN, onOpen);
        source.addEventListener(HTTPStatusEvent.HTTP_STATUS, onStatus);
        source.addEventListener(ProgressEvent.PROGRESS, onProgress);
        source.addEventListener(AirLoader.DECODE, onDecode);
        source.addEventListener(Event.COMPLETE, onComplete);
        source.addEventListener(IOErrorEvent.IO_ERROR, onError);
        source.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onError);
    }

    private function detach():void {
        if (!_source) return;
        _source.removeEventListener(Event.OPEN, onOpen);
        _source.removeEventListener(HTTPStatusEvent.HTTP_STATUS, onStatus);
        _source.removeEventListener(ProgressEvent.PROGRESS, onProgress);
        _source.removeEventListener(AirLoader.DECODE, onDecode);
        _source.removeEventListener(Event.COMPLETE, onComplete);
        _source.removeEventListener(IOErrorEvent.IO_ERROR, onError);
        _source.removeEventListener(SecurityErrorEvent.SECURITY_ERROR, onError);
        _source = null;
    }

    private function watch(phase:String, ms:int):void {
        _phase = phase;
        clearTimeout(_timer);
        _timer = setTimeout(onTimeout, ms);
    }

    private function onOpen(event:Event):void {
        if (_phase != "first byte") watch("download", IDLE_MS);
    }

    private function onDecode(event:Event):void {
        watch("decode", DECODE_MS);
    }

    private function onStatus(event:HTTPStatusEvent):void {
        _status = event.status;
    }

    private function onProgress(event:ProgressEvent):void {
        if (event.bytesLoaded > _received) {
            _received = event.bytesLoaded;
            watch("download", IDLE_MS);
        }
        dispatchEvent(event);
    }

    private function onTimeout():void {
        retryable = _phase == "connect" || _phase == "download";
        dispatchEvent(new ErrorEvent(ErrorEvent.ERROR, false, false, _phase + " timeout"));
    }

    private function onError(event:ErrorEvent):void {
        fail(event.text, _status >= 500 && _phase != "decode" && event is IOErrorEvent);
    }

    private function fail(message:String, retry:Boolean):void {
        retryable = retry;
        var reason:String = _phase + " " + _status + " " + message;
        _phase = null;
        dispatchEvent(new ErrorEvent(ErrorEvent.ERROR, false, false, reason));
    }

    private function onComplete(event:Event):void {
        if (_status >= 400) {
            fail("HTTP " + _status, _status >= 500);
            return;
        }
        var content:*;
        var domain:ApplicationDomain;
        switch (task.type) {
            case LoadType.TEXT:
            case LoadType.BINARY:
                content = _url.data;
                break;
            case LoadType.IMAGE:
                if (!(_display.content is Bitmap)) {
                    fail("Expected bitmap", false);
                    return;
                }
                content = Bitmap(_display.content).bitmapData;
                domain = _display.contentLoaderInfo.applicationDomain;
                break;
            case LoadType.SOUND:
                content = _sound;
                break;
            case LoadType.MODULE:
                content = _swf.content;
                _swf.unload();
                break;
            case LoadType.DLL:
                // DLL 先注册到当前域，再返回原接口要求的子域。
                if (!_swf) {
                    var bytes:ByteArray = _display.contentLoaderInfo.bytes;
                    detach();
                    _display.unload();
                    _display = null;
                    _swf = new AirLoader();
                    listen(_swf);
                    _swf.decode(bytes, childContext());
                    return;
                }
                content = null;
                domain = _swf.domain;
                break;
            case LoadType.SWF:
                content = _swf.content;
                domain = _swf.domain;
                break;
            case LoadType.DOMAIN:
                domain = _swf.domain;
                content = domain;
                break;
        }
        results.push(new ContentInfo(task.url, task.type, content, domain));
        // 共享原始字节，但每个面板必须独占一个根显示对象。
        if ((task.type == LoadType.SWF || task.type == LoadType.MODULE) &&
            results.length < task.requests.length) {
            _swf.nextInstance(task.type == LoadType.MODULE ? null : childContext());
            return;
        }
        _phase = null;
        dispatchEvent(new Event(Event.COMPLETE));
    }

    public function close():void {
        clearTimeout(_timer);
        detach();
        if (_swf) _swf.dispose();
        if (_phase != null) {
            if (_url) _url.close();
            if (_sound) _sound.close();
            if (_display) _display.unloadAndStop(false);
        }
        _phase = null;
        task = null;
    }
}
}
