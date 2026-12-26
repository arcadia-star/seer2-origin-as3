package seer2.next.fight.auto {
import com.taomee.seer2.core.cookie.SharedObjectManager;
import com.taomee.seer2.core.utils.EmbedFonts;

import flash.display.GradientType;
import flash.display.SimpleButton;
import flash.display.Sprite;
import flash.events.Event;
import flash.events.EventDispatcher;
import flash.events.MouseEvent;
import flash.filters.GlowFilter;
import flash.geom.Matrix;
import flash.net.SharedObject;
import flash.text.TextField;
import flash.text.TextFieldType;
import flash.text.TextFormat;
import flash.text.TextFormatAlign;

public class AutoFightPanel extends Sprite {
    private static var _instance:AutoFightPanel;
    public static const FightOverEvent:EventDispatcher = new EventDispatcher();
    public static const FIGHT_OVER:String = "fightOverEvent";
    private static const HELP:String =
            "野怪 1500    SPT 1046    NPC 1511\n" +
            "次数留空连战，间隔按两次开战算。\n" +
            "左侧按钮切换完整界面或脚本对战。\n" +
            "1–5 技能，脚本留空默认第一招\n" +
            "A–F 换宠，选到阵亡精灵用复活药\n" +
            "T 补血   a–e 补怒   S 捕捉   R 逃跑\n" +
            "例：2342(2,2)T3(3,-1)\n" +
            "从第 2 招再打两遍，接 T3 后从\n" +
            "第 3 招一直循环。起点只数动作。";
    public static var isYanshu:Boolean = false;

    public static function get isRunning():Boolean {
        return _instance && _instance.run.active;
    }
    private var commandId:TextField;
    private var paramId:TextField;

    public static function get simpleView():Boolean {
        return _instance && _instance.run.simpleView;
    }

    public static function instance():AutoFightPanel {
        if (!_instance) _instance = new AutoFightPanel();
        return _instance;
    }

    private var sequence:TextField;

    internal static function label(x:int, y:int, width:int, text:String, size:int = 14,
                                   color:uint = 0xD1FBFF, bold:Boolean = false):TextField {
        var field:TextField = new TextField();
        field.defaultTextFormat = new TextFormat("Microsoft YaHei", size, color, bold);
        field.x = x;
        field.y = y;
        field.width = width;
        field.height = size + 10;
        field.mouseEnabled = field.selectable = false;
        field.text = text;
        return field;
    }

    internal static function art(x:int, y:int, width:int, text:String, size:int, color:uint):TextField {
        var field:TextField = new TextField();
        field.embedFonts = true;
        field.defaultTextFormat = new TextFormat(EmbedFonts.getHuakangZhongyiFontName(), size, color,
                false, null, null, null, null, TextFormatAlign.CENTER);
        field.width = width;
        field.height = size + 8;
        field.selectable = field.mouseEnabled = false;
        field.text = text;
        field.transform.matrix = new Matrix(1, 0, -0.22, 1, x + size * 0.13, y);
        field.filters = [new GlowFilter(0x031025, 1, 2, 2, 5)];
        return field;
    }

    internal static function button(host:Sprite, x:int, y:int, width:int, text:String, click:Function,
                                    color:uint = 0x4CE8F7):SimpleButton {
        var b:SimpleButton = new SimpleButton();
        b.x = x;
        b.y = y;
        b.addEventListener(MouseEvent.CLICK, click);
        if (text) paint(b, width, text, color);
        host.addChild(b);
        return b;
    }

    internal static function paint(b:SimpleButton, width:int, text:String, color:uint):void {
        function face(over:Boolean, down:Boolean):Sprite {
            var s:Sprite = new Sprite();
            var gradient:Matrix = new Matrix();
            gradient.createGradientBox(width, 29, Math.PI / 2);
            s.graphics.lineStyle(1, over || color == 0xFFFF66 ? color : 0x267491);
            s.graphics.beginGradientFill(GradientType.LINEAR,
                    [down ? 0x071D32 : over ? 0x4897B3 : 0x32657C, 0x071D32, over ? 0x155876 : 0x0D394F],
                    [1, 1, 1], [0, 120, 255], gradient);
            s.graphics.drawRoundRect(0, 0, width, 29, 6);
            s.graphics.endFill();
            s.addChild(art(0, down ? 5 : 4, width, text, 16, over ? 0xFFFFFF : color));
            return s;
        }

        b.hitTestState = b.upState = face(false, false);
        b.overState = face(true, false);
        b.downState = face(false, true);
    }

    private static function positive(field:TextField, name:String):uint {
        var value:String = field.text;
        if (!/^\d+$/.test(value) || Number(value) < 1 || Number(value) > uint.MAX_VALUE) {
            throw new ArgumentError(name + "应为正整数");
        }
        return uint(value);
    }

    public function AutoFightPanel() {
        if (_instance) throw new Error("自动对战面板重复实例化");
        run = new AutoFightSession(report);
        graphics.beginFill(0x061729, 0.85);
        graphics.drawRect(269, 12, 250, 237);
        graphics.endFill();
        graphics.lineStyle(1, 0x19465A);
        graphics.moveTo(12, 249);
        graphics.lineTo(519, 249);
        addChild(fields);
        addChild(art(9, 14, 95, "自动对战", 21, 0x00FFFF));
        unlimited = button(fields, 140, 12, 114, "", toggleUnlimited);
        commandId = input(12, 44, 49, "协议", "1500");
        paramId = input(67, 44, 69, "参数", "");
        times = input(142, 44, 50, "次数", "");
        interval = input(198, 44, 56, "间隔秒数", String(AutoFightSession.DEFAULT_INTERVAL_SECONDS));
        interval.restrict = "0-9";
        interval.maxChars = 7;
        sequence = input(12, 101, 242, "出招脚本", "");
        mode = button(fields, 12, 160, 118, "", toggleMode);
        cure = button(fields, 136, 160, 118, "", toggleHeal);
        preferences = SharedObjectManager.getUserSharedObject("autoFightPanel");
        restorePreferences();
        updateOptions();
        start = button(this, 12, 204, 118, "开始对战", function (e:MouseEvent):void {
            startFight();
        }, 0xFFFF66);
        stop = button(this, 136, 204, 118, "停止连战", function (e:MouseEvent):void {
            stopFight();
        }, 0xFF7777);
        button(this, 275, 20, 115, "脚本说明", showHelp);
        button(this, 397, 20, 115, "运行记录", showHistory);
        details = label(275, 55, 237, "", 13);
        details.mouseEnabled = details.selectable = details.wordWrap = details.multiline = true;
        details.height = 184;
        addChild(details);
        showHelp();
        status = label(12, 260, 507, "准备就绪  ·  间隔从上次开战起算", 14, 0x66F0FF, true);
        addChild(status);
        updateControls();
    }

    private var run:AutoFightSession;
    private var preferences:SharedObject;
    private var times:TextField;
    private var interval:TextField;
    private var status:TextField;
    private var details:TextField;
    private var fields:Sprite = new Sprite();
    private var start:SimpleButton;
    private var stop:SimpleButton;
    private var mode:SimpleButton;
    private var cure:SimpleButton;
    private var unlimited:SimpleButton;
    private var compact:Boolean;
    private var heal:Boolean = true;
    private var history:Vector.<String> = new <String>[];
    private var output:Function;

    public function get session():AutoFightSession {
        return run;
    }

    public function getOperation():int {
        return run.script.next();
    }

    public function setCommand(cmd:int, id:int):void {
        commandId.text = String(cmd);
        paramId.text = String(id);
        savePreferences();
    }

    public function setTodoList(input:String):void {
        sequence.text = input;
        savePreferences();
    }

    public function setCompactMode(value:Boolean):void {
        compact = value;
        updateOptions();
        savePreferences();
    }

    public function setFightCount(count:uint):void {
        times.text = count ? String(count) : "";
        savePreferences();
    }

    public function setOutputFunc(func:Function):void {
        output = func;
    }

    public function startFight():void {
        if (run.active) return;
        try {
            run.start(AutoFightSession.commandFor(positive(commandId, "协议")), positive(paramId, "参数"),
                    times.text == "" ? 0 : positive(times, "次数"), sequence.text, heal, compact,
                    parseInterval());
        } catch (error:ArgumentError) {
            if (run.active) throw error;
            report(error.message);
        }
    }

    public function stopFight():void {
        run.stop();
    }

    private function input(x:int, y:int, width:int, title:String, value:String):TextField {
        fields.addChild(label(x, y, width, title, 13, 0x80D6EB));
        var field:TextField = label(x, y + 22, width, value, 16, 0xFFE57B);
        field.type = TextFieldType.INPUT;
        field.mouseEnabled = field.selectable = field.background = true;
        field.backgroundColor = 0x071D32;
        field.border = true;
        field.borderColor = 0x267491;
        field.addEventListener(Event.CHANGE, savePreferences);
        fields.addChild(field);
        return field;
    }

    private function restorePreferences():void {
        var saved:Object = preferences.data.settings;
        if (!saved) return;
        commandId.text = saved.commandId;
        paramId.text = saved.paramId;
        times.text = saved.times;
        interval.text = saved.interval;
        sequence.text = saved.sequence;
        compact = saved.compact;
        heal = saved.heal;
        isYanshu = saved.unlimited;
    }

    private function savePreferences(event:Event = null):void {
        preferences.data.settings = {
            commandId: commandId.text,
            paramId: paramId.text,
            times: times.text,
            interval: interval.text,
            sequence: sequence.text,
            compact: compact,
            heal: heal,
            unlimited: isYanshu
        };
        SharedObjectManager.flush(preferences);
    }

    private function updateOptions():void {
        paint(unlimited, 114, isYanshu ? "无限对战 开" : "无限对战 关", isYanshu ? 0xB9FF80 : 0x80D6EB);
        paint(mode, 118, compact ? "脚本对战" : "完整界面", 0x66F0FF);
        paint(cure, 118, heal ? "自动恢复 开" : "自动恢复 关", heal ? 0xB9FF80 : 0x80D6EB);
    }

    private function updateControls():void {
        fields.mouseChildren = start.mouseEnabled = start.enabled = !run.active;
        fields.tabChildren = !run.active;
        fields.alpha = start.alpha = run.active ? 0.55 : 1;
        stop.mouseEnabled = stop.enabled = run.active;
        stop.alpha = run.active ? 1 : 0.55;
    }

    private function report(message:String):void {
        status.text = message;
        history.push(new Date().toLocaleTimeString() + "  " + message);
        if (history.length > 60) history.shift();
        showHistory();
        updateControls();
        if (output != null) output(message);
    }

    private function parseInterval():uint {
        if (!/^\d+$/.test(interval.text)) throw new ArgumentError("开战间隔应为整数秒");
        return Number(interval.text);
    }

    private function toggleMode(event:MouseEvent):void {
        setCompactMode(!compact);
    }

    private function toggleHeal(event:MouseEvent):void {
        heal = !heal;
        updateOptions();
        savePreferences();
    }

    private function toggleUnlimited(event:MouseEvent):void {
        isYanshu = !isYanshu;
        updateOptions();
        savePreferences();
        status.text = isYanshu ? "无限对战已开启 · 沿用上局记录，挑战次数以活动为准" : "无限对战已关闭 · 每局更新战斗记录";
    }

    private function showHelp(event:MouseEvent = null):void {
        details.text = HELP;
        details.scrollV = 1;
    }

    private function showHistory(event:MouseEvent = null):void {
        details.text = history.join("\n");
        details.scrollV = details.maxScrollV;
    }
}
}
