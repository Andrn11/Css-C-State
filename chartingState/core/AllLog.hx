package states.editors.chartingState.core;

import haxe.Log;
import haxe.PosInfos;
import haxe.CallStack;
import flixel.system.debug.log.LogStyle;
import openfl.events.UncaughtErrorEvent;
import openfl.events.ErrorEvent;
#if sys
import sys.FileSystem;
import sys.io.File;
import sys.io.FileOutput;
#end

enum abstract LogLevel(String) to String
{
	var INFO = 'INFO';
	var WARN = 'WARN';
	var ERROR = 'ERROR';
	var FATAL_ERROR = 'FATAL-ERROR';
	var CRASH = 'CRASH';
}

typedef LogEntry = {
	var timestamp:String;
	var level:LogLevel;
	var module:String;
	var message:String;
	var ?pos:String;
}

/**
 * Per-module log collector that buffers local traces and flushes them into AllLog.
 */
class ModuleLogger
{
	public var moduleName:String;
	private var localBuffer:Array<LogEntry> = [];

	public function new(moduleName:String)
	{
		this.moduleName = moduleName;
	}

	public inline function info(msg:Dynamic, ?pos:PosInfos):Void
	{
		record(INFO, msg, pos);
	}

	public inline function warn(msg:Dynamic, ?pos:PosInfos):Void
	{
		record(WARN, msg, pos);
	}

	public inline function error(msg:Dynamic, ?pos:PosInfos):Void
	{
		record(ERROR, msg, pos);
	}

	public inline function fatal(msg:Dynamic, ?pos:PosInfos):Void
	{
		record(FATAL_ERROR, msg, pos);
	}

	public inline function crash(msg:Dynamic, ?pos:PosInfos):Void
	{
		record(CRASH, msg, pos);
	}

	public function record(level:LogLevel, msg:Dynamic, ?pos:PosInfos):Void
	{
		var posStr:String = (pos != null) ? '${pos.fileName}:${pos.lineNumber}' : '';
		var entry:LogEntry = {
			timestamp: AllLog.formatNow(),
			level: level,
			module: moduleName,
			message: Std.string(msg),
			pos: posStr
		};
		localBuffer.push(entry);
		flush();
	}

	public function flush():Void
	{
		if (localBuffer.length == 0) return;
		AllLog.ingestBatch(localBuffer);
		localBuffer = [];
	}
}

/**
 * Central logger for ChartingState. Aggregates traces from all modules,
 * classifies severity levels, hooks uncaught errors, and writes .log files into logs/.
 */
class AllLog
{
	public static var isActive:Bool = false;
	public static var entries:Array<LogEntry> = [];
	public static var logFilePath:String = '';

	private static var prevTrace:Dynamic->?PosInfos->Void = null;
	private static var isWriting:Bool = false;
	private static var uncaughtHooked:Bool = false;
	#if sys
	private static var fileOut:FileOutput = null;
	#end

	public static function init():Void
	{
		if (isActive) return;
		isActive = true;
		entries = [];

		#if sys
		var dirCandidates:Array<String> = [
			'source/states/editors/chartingState/logs',
			'chartingState/logs',
			'logs'
		];
		var targetDir:String = 'logs';
		for (candidate in dirCandidates)
		{
			var parent:String = candidate.substr(0, candidate.lastIndexOf('/'));
			if (parent == '' || FileSystem.exists(parent))
			{
				targetDir = candidate;
				break;
			}
		}

		try
		{
			if (!FileSystem.exists(targetDir))
				FileSystem.createDirectory(targetDir);

			var stamp:String = DateTools.format(Date.now(), '%Y-%m-%d_%H-%M-%S');
			logFilePath = '$targetDir/charting_$stamp.log';
			fileOut = File.write(logFilePath, false);
		}
		catch (e:Dynamic)
		{
			logFilePath = '';
			fileOut = null;
		}
		#end

		prevTrace = Log.trace;
		Log.trace = onGlobalTrace;

		LogStyle.WARNING.onLog.add(onFlixelWarn);
		LogStyle.ERROR.onLog.add(onFlixelError);

		try
		{
			if (!uncaughtHooked && FlxG.stage != null && FlxG.stage.loaderInfo != null && FlxG.stage.loaderInfo.uncaughtErrorEvents != null)
			{
				FlxG.stage.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaughtCrash);
				uncaughtHooked = true;
			}
		}
		catch (e:Dynamic) {}

		writeRawLine('=== ChartingState Log Session Started at ${formatNow()} ===');
	}

	public static function shutdown():Void
	{
		if (!isActive) return;
		writeRawLine('=== ChartingState Log Session Ended at ${formatNow()} ===');

		if (prevTrace != null)
		{
			Log.trace = prevTrace;
			prevTrace = null;
		}

		try
		{
			LogStyle.WARNING.onLog.remove(onFlixelWarn);
			LogStyle.ERROR.onLog.remove(onFlixelError);
		}
		catch (e:Dynamic) {}

		try
		{
			if (uncaughtHooked && FlxG.stage != null && FlxG.stage.loaderInfo != null && FlxG.stage.loaderInfo.uncaughtErrorEvents != null)
			{
				FlxG.stage.loaderInfo.uncaughtErrorEvents.removeEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaughtCrash);
			}
		}
		catch (e:Dynamic) {}
		uncaughtHooked = false;

		#if sys
		if (fileOut != null)
		{
			try
			{
				fileOut.flush();
				fileOut.close();
			}
			catch (e:Dynamic) {}
			fileOut = null;
		}
		#end

		isActive = false;
	}

	public static function createModule(moduleName:String):ModuleLogger
	{
		return new ModuleLogger(moduleName);
	}

	public static function ingestBatch(batch:Array<LogEntry>):Void
	{
		if (batch == null || batch.length == 0) return;
		for (entry in batch)
		{
			entries.push(entry);
			var formatted:String = formatEntry(entry);
			writeRawLine(formatted);
			if (prevTrace != null && !isWriting)
			{
				isWriting = true;
				prevTrace(formatted, null);
				isWriting = false;
			}
		}
	}

	public static function log(level:LogLevel, module:String, msg:Dynamic, ?pos:PosInfos):Void
	{
		var posStr:String = (pos != null) ? '${pos.fileName}:${pos.lineNumber}' : '';
		ingestBatch([{
			timestamp: formatNow(),
			level: level,
			module: module,
			message: Std.string(msg),
			pos: posStr
		}]);
	}

	public static function classifyMessage(raw:String):LogLevel
	{
		var lower:String = raw.toLowerCase();
		if (lower.contains('crash') || lower.contains('uncaught') || lower.contains('segfault') || lower.contains('null object reference'))
			return CRASH;
		if (lower.contains('fatal'))
			return FATAL_ERROR;
		if (lower.contains('error') || lower.contains('exception') || lower.contains('failed'))
			return ERROR;
		if (lower.contains('warn') || lower.contains('locked') || lower.contains('invalid'))
			return WARN;
		return INFO;
	}

	private static function onGlobalTrace(v:Dynamic, ?infos:PosInfos):Void
	{
		if (isWriting) return;
		var msgStr:String = Std.string(v);
		var modName:String = 'Global';
		if (infos != null && infos.className != null)
		{
			var parts:Array<String> = infos.className.split('.');
			modName = parts[parts.length - 1];
		}
		var lvl:LogLevel = classifyMessage(msgStr);
		var posStr:String = (infos != null) ? '${infos.fileName}:${infos.lineNumber}' : '';

		entries.push({
			timestamp: formatNow(),
			level: lvl,
			module: modName,
			message: msgStr,
			pos: posStr
		});

		var formatted:String = formatEntry(entries[entries.length - 1]);
		writeRawLine(formatted);

		if (prevTrace != null)
		{
			isWriting = true;
			prevTrace(v, infos);
			isWriting = false;
		}
	}

	private static function onFlixelWarn(v:Dynamic, ?infos:PosInfos):Void
	{
		log(WARN, 'Flixel', v, infos);
	}

	private static function onFlixelError(v:Dynamic, ?infos:PosInfos):Void
	{
		log(ERROR, 'Flixel', v, infos);
	}

	private static function onUncaughtCrash(event:UncaughtErrorEvent):Void
	{
		var errMsg:String = 'Unknown Uncaught Crash';
		if (Std.isOfType(event.error, haxe.Exception))
		{
			var ex:haxe.Exception = cast event.error;
			errMsg = '${ex.message}\n${ex.stack.toString()}';
		}
		else if (Std.isOfType(event.error, ErrorEvent))
		{
			errMsg = cast(event.error, ErrorEvent).text;
		}
		else if (event.error != null)
		{
			errMsg = Std.string(event.error);
		}

		var stackDump:String = CallStack.toString(CallStack.exceptionStack());
		log(CRASH, 'Runtime', '$errMsg\nStack:\n$stackDump');
	}

	public static function formatNow():String
	{
		return DateTools.format(Date.now(), '%H:%M:%S');
	}

	private static function formatEntry(entry:LogEntry):String
	{
		var loc:String = (entry.pos != null && entry.pos.length > 0) ? ' (${entry.pos})' : '';
		return '[${entry.timestamp}] [${entry.level}] [${entry.module}]$loc: ${entry.message}';
	}

	private static function writeRawLine(line:String):Void
	{
		#if sys
		if (fileOut != null)
		{
			try
			{
				fileOut.writeString(line + '\n');
				fileOut.flush();
			}
			catch (e:Dynamic) {}
		}
		#end
	}
}