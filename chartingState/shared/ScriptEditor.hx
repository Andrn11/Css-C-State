package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * In-chart HScript (.hx) and Lua (.lua) native OpenFL code editor overlay
 * with line numbers, regex syntax highlighting, and Tab/Ctrl+Space autocomplete.
 */
class ScriptEditor
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ScriptEditor');

	public var isScriptingViewActive:Bool = false;
	public var scriptLangMode:String = 'HX'; // 'HX' | 'LUA'
	public var scriptOverlayGroup:FlxSpriteGroup;
	public var scriptEditorBg:FlxSprite;
	public var scriptFileNameInput:UIInputText;
	public var scriptLangButton:UIButton;
	public var scriptNativeField:OpenFLTextField;
	public var scriptLineNumbersText:FlxText;
	public var scriptSuggestField:OpenFLTextField;
	public var scriptSuggestItems:Array<String> = [];
	public var scriptSuggestIndex:Int = 0;

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function isTypingInScriptField():Bool
	{
		return (isScriptingViewActive && scriptNativeField != null && FlxG.stage != null && FlxG.stage.focus == scriptNativeField);
	}

	public function updateFrame():Void
	{
		setScriptingEditorVisible(ctx.mainBox != null && ctx.mainBox.selectedName == 'Script');
		if (!isScriptingViewActive) return;

		syncNativeScriptFieldBounds();
		if (FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.SPACE)
		{
			updateScriptAutocomplete(true);
		}
		else if (FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.S)
		{
			saveScriptToSongFolder();
		}
		else if (scriptSuggestField != null && scriptSuggestField.visible)
		{
			if (FlxG.keys.justPressed.DOWN)
			{
				scriptSuggestIndex = (scriptSuggestIndex + 1) % scriptSuggestItems.length;
				updateScriptAutocomplete(true);
			}
			else if (FlxG.keys.justPressed.UP)
			{
				scriptSuggestIndex = (scriptSuggestIndex - 1 + scriptSuggestItems.length) % scriptSuggestItems.length;
				updateScriptAutocomplete(true);
			}
			else if (FlxG.keys.justPressed.TAB)
			{
				applySelectedScriptSuggestion();
			}
			else if (FlxG.keys.justPressed.SPACE || FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.ESCAPE)
			{
				hideScriptSuggestPopup();
			}
		}
	}

	public function syncNativeScriptFieldBounds():Void
	{
		if (scriptNativeField == null || FlxG.stage == null) return;
		var sx:Float = FlxG.scaleMode.scale.x;
		var sy:Float = FlxG.scaleMode.scale.y;
		var ox:Float = FlxG.game.x;
		var oy:Float = FlxG.game.y;

		scriptNativeField.x = ox + (45 + 44) * sx;
		scriptNativeField.y = oy + (85 + 6) * sy;
		scriptNativeField.width = (745 - 52) * sx;
		scriptNativeField.height = (590 - 12) * sy;
	}

	public function setScriptingEditorVisible(show:Bool):Void
	{
		if (isScriptingViewActive == show) return;
		isScriptingViewActive = show;

		if (ctx.gridBg != null) ctx.gridBg.visible = !show;
		if (ctx.prevGridBg != null) ctx.prevGridBg.visible = !show && (ctx.curSec > 0 && ctx.showPreviousSection);
		if (ctx.nextGridBg != null) ctx.nextGridBg.visible = !show && (ctx.curSec < ImportAll.PlayState.SONG.notes.length - 1 && ctx.showNextSection);
		if (ctx.timeLine != null) ctx.timeLine.visible = !show;
		if (ctx.mustHitIndicator != null) ctx.mustHitIndicator.visible = !show;
		if (ctx.eventIcon != null) ctx.eventIcon.visible = !show;
		if (ctx.osuCurvesOverlay != null) ctx.osuCurvesOverlay.visible = !show;
		ctx.behindRenderedNotes.visible = !show;
		ctx.curRenderedNotes.visible = !show;
		ctx.movingNotes.visible = !show;
		for (ic in ctx.icons) if (ic != null) ic.visible = !show;

		if (scriptOverlayGroup != null)
		{
			scriptOverlayGroup.visible = scriptOverlayGroup.active = show;
		}
		hideScriptSuggestPopup();
		if (scriptNativeField != null)
		{
			scriptNativeField.visible = show;
			if (show)
			{
				syncNativeScriptFieldBounds();
				if (FlxG.stage != null) FlxG.stage.focus = scriptNativeField;
				refreshScriptSyntaxHighlight();
			}
			else if (FlxG.stage != null && FlxG.stage.focus == scriptNativeField)
			{
				FlxG.stage.focus = null;
			}
		}
		if (show)
		{
			ctx.dummyArrow.visible = false;
			hideScriptSuggestPopup();
		}
		else
		{
			hideScriptSuggestPopup();
			ctx.arrowGrid.rebuildGridLayout();
		}
		log.info('Script editor visibility changed: $show');
	}

	public function addScriptingTab():Void
	{
		var tab_group = ctx.mainBox.getTab('Script').menu;
		var objX = 10;
		var objY = 12;

		var titleTxt = new FlxText(objX, objY, 410, "In-Chart Script IDE (HScript & Lua):");
		tab_group.add(titleTxt);

		objY += 28;
		scriptLangButton = new UIButton(objX, objY, 'Type: HScript (.hx)', function()
		{
			scriptLangMode = (scriptLangMode == 'HX') ? 'LUA' : 'HX';
			scriptLangButton.text.text = (scriptLangMode == 'HX') ? 'Type: HScript (.hx)' : 'Type: Lua (.lua)';
			if (scriptFileNameInput != null)
			{
				var baseName:String = scriptFileNameInput.text.trim();
				if (baseName.endsWith('.hx')) baseName = baseName.substr(0, baseName.length - 3);
				else if (baseName.endsWith('.lua')) baseName = baseName.substr(0, baseName.length - 4);
				if (baseName.length < 1) baseName = 'custom_script';
				scriptFileNameInput.text = baseName + (scriptLangMode == 'HX' ? '.hx' : '.lua');
			}
			loadScriptFromSongFolder();
		}, 180);
		tab_group.add(scriptLangButton);

		scriptFileNameInput = new UIInputText(objX + 195, objY + 2, 220, 'custom_script.hx', 12);
		tab_group.add(scriptFileNameInput);

		objY += 36;
		var btnLoadScript:UIButton = new UIButton(objX, objY, 'Load File', function()
		{
			loadScriptFromSongFolder();
		}, 195);
		var btnSaveScript:UIButton = new UIButton(objX + 215, objY, 'Save to Song', function()
		{
			saveScriptToSongFolder();
		}, 200);
		btnSaveScript.normalStyle.bgColor = 0xFF16A34A;
		btnSaveScript.normalStyle.textColor = FlxColor.WHITE;
		tab_group.add(btnLoadScript);
		tab_group.add(btnSaveScript);

		objY += 40;
		var shortcutsTxt = new FlxText(objX, objY, 415,
			"Hotkeys in Editor:\n" +
			"• Click any line directly to edit / Enter for new line\n" +
			"• Ctrl + Space: Open Autocomplete Popup\n" +
			"• Tab: Insert Selected Suggestion\n" +
			"• Ctrl + S: Save Script File\n" +
			"• Type 'import ' for instant package list!"
		);
		tab_group.add(shortcutsTxt);

		scriptOverlayGroup = new FlxSpriteGroup();
		scriptOverlayGroup.cameras = [ctx.camUI];
		scriptOverlayGroup.scrollFactor.set();
		scriptOverlayGroup.visible = scriptOverlayGroup.active = false;
		ctx.state.add(scriptOverlayGroup);

		var editorX:Float = 45;
		var editorY:Float = 85;
		var editorW:Int = 745;
		var editorH:Int = 590;

		scriptEditorBg = new FlxSprite(editorX, editorY).makeGraphic(editorW, editorH, 0xF512151E);
		scriptEditorBg.scrollFactor.set();
		scriptOverlayGroup.add(scriptEditorBg);

		var headerBar:FlxSprite = new FlxSprite(editorX, editorY - 26).makeGraphic(editorW, 26, 0xFF1E2433);
		headerBar.scrollFactor.set();
		scriptOverlayGroup.add(headerBar);

		var headerLabel:FlxText = new FlxText(editorX + 12, editorY - 23, editorW - 24, "SCRIPT EDITOR  |  Ctrl+Space: Autocomplete  |  Ctrl+S: Save", 13);
		headerLabel.setFormat(ImportAll.Paths.font(ChartingState.EDITOR_FONT), 13, 0xFF93C5FD, LEFT);
		headerLabel.antialiasing = true;
		headerLabel.scrollFactor.set();
		scriptOverlayGroup.add(headerLabel);

		scriptLineNumbersText = new FlxText(editorX + 4, editorY + 8, 36, "1", 15);
		scriptLineNumbersText.setFormat(ImportAll.Paths.font(ChartingState.EDITOR_FONT), 15, 0xFF64748B, RIGHT);
		scriptLineNumbersText.antialiasing = true;
		scriptLineNumbersText.scrollFactor.set();
		scriptOverlayGroup.add(scriptLineNumbersText);

		var starterCode:String =
			"import states.PlayState;\n" +
			"import flixel.FlxG;\n" +
			"\n" +
			"function onCreatePost()\n" +
			"{\n" +
			"\t// Write your HScript code here!\n" +
			"}\n";

		scriptNativeField = new OpenFLTextField();
		scriptNativeField.type = OpenFLTextFieldType.INPUT;
		scriptNativeField.multiline = true;
		scriptNativeField.wordWrap = false;
		scriptNativeField.background = false;
		scriptNativeField.border = false;
		scriptNativeField.textColor = 0xFFE2E8F0;
		scriptNativeField.defaultTextFormat = new OpenFLTextFormat(ImportAll.Paths.font(ChartingState.EDITOR_FONT), 16, 0xFFE2E8F0);
		scriptNativeField.text = starterCode;
		scriptNativeField.visible = false;
		scriptNativeField.addEventListener(OpenFLEvent.CHANGE, function(_)
		{
			refreshScriptSyntaxHighlight();
			updateScriptAutocomplete(false);
		});
		scriptNativeField.addEventListener(OpenFLKeyboardEvent.KEY_DOWN, function(e:OpenFLKeyboardEvent)
		{
			if (scriptSuggestField != null && scriptSuggestField.visible && scriptSuggestItems.length > 0)
			{
				if (e.keyCode == 40) // DOWN
				{
					e.preventDefault();
					e.stopImmediatePropagation();
					scriptSuggestIndex = (scriptSuggestIndex + 1) % scriptSuggestItems.length;
					updateScriptAutocomplete(true);
				}
				else if (e.keyCode == 38) // UP
				{
					e.preventDefault();
					e.stopImmediatePropagation();
					scriptSuggestIndex = (scriptSuggestIndex - 1 + scriptSuggestItems.length) % scriptSuggestItems.length;
					updateScriptAutocomplete(true);
				}
				else if (e.keyCode == 9) // TAB
				{
					e.preventDefault();
					e.stopImmediatePropagation();
					applySelectedScriptSuggestion();
				}
				else if (e.keyCode == 27) // ESCAPE
				{
					e.preventDefault();
					e.stopImmediatePropagation();
					hideScriptSuggestPopup();
				}
			}
		}, false, 100);
		if (FlxG.stage != null)
			FlxG.stage.addChild(scriptNativeField);
		syncNativeScriptFieldBounds();

		scriptSuggestField = new OpenFLTextField();
		scriptSuggestField.type = OpenFLTextFieldType.DYNAMIC;
		scriptSuggestField.selectable = false;
		scriptSuggestField.multiline = true;
		scriptSuggestField.wordWrap = false;
		scriptSuggestField.background = true;
		scriptSuggestField.backgroundColor = 0x1E293B;
		scriptSuggestField.border = true;
		scriptSuggestField.borderColor = 0x38BDF8;
		scriptSuggestField.textColor = 0xF8FAFC;
		scriptSuggestField.defaultTextFormat = new OpenFLTextFormat(ImportAll.Paths.font(ChartingState.EDITOR_FONT), 14, 0xF8FAFC);
		scriptSuggestField.visible = false;
		if (FlxG.stage != null)
			FlxG.stage.addChild(scriptSuggestField);

		refreshScriptSyntaxHighlight();
	}

	public function hideScriptSuggestPopup():Void
	{
		scriptSuggestItems = [];
		if (scriptSuggestField != null)
			scriptSuggestField.visible = false;
	}

	public function loadScriptFromSongFolder():Void
	{
		#if sys
		var dir:String = ctx.panels.resolveChartFolderDir();
		var fname:String = (scriptFileNameInput != null) ? scriptFileNameInput.text.trim() : 'custom_script.hx';
		if (fname.length < 1) return;

		var fullPath:String = dir + fname;
		if (ImportAll.NativeFileSystem.exists(fullPath))
		{
			var content:String = ImportAll.NativeFileSystem.getContent(fullPath);
			if (scriptNativeField != null) scriptNativeField.text = content.replace('\r\n', '\n');
			scriptLangMode = fname.toLowerCase().endsWith('.lua') ? 'LUA' : 'HX';
			if (scriptLangButton != null)
				scriptLangButton.text.text = (scriptLangMode == 'HX') ? 'Type: HScript (.hx)' : 'Type: Lua (.lua)';
			refreshScriptSyntaxHighlight();
			log.info('Loaded script file: $fullPath');
			ctx.showOutput('Loaded script: $fname');
		}
		else
		{
			ctx.showOutput('New script buffer: $fname (not saved yet)');
		}
		#end
	}

	public function saveScriptToSongFolder():Void
	{
		#if sys
		var dir:String = ctx.panels.resolveChartFolderDir();
		if (!FileSystem.isDirectory(dir))
			ImportAll.NativeFileSystem.createDirectory(dir);

		var fname:String = (scriptFileNameInput != null) ? scriptFileNameInput.text.trim() : 'custom_script.hx';
		if (fname.length < 1) fname = (scriptLangMode == 'HX') ? 'custom_script.hx' : 'custom_script.lua';

		var code:String = (scriptNativeField != null) ? scriptNativeField.text.replace('\r', '\n') : '';
		File.saveContent(dir + fname, code);
		ctx.panels.refreshChartScriptCheckboxes();
		log.info('Saved script to: ${dir + fname}');
		ctx.showOutput('Saved script to: ${dir + fname}');
		#end
	}

	public function refreshScriptSyntaxHighlight():Void
	{
		if (scriptNativeField == null) return;
		var code:String = scriptNativeField.text.replace('\r', '\n');

		var lines:Array<String> = code.split('\n');
		if (scriptLineNumbersText != null)
		{
			var nums:Array<String> = [];
			for (i in 0...lines.length) nums.push(Std.string(i + 1));
			scriptLineNumbersText.text = nums.join('\n');
		}

		var fontPath:String = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
		var fmtBase = new OpenFLTextFormat(fontPath, 16, 0xFFE2E8F0);
		var fmtKeyword = new OpenFLTextFormat(fontPath, 16, 0xFFC084FC, true);
		var fmtType = new OpenFLTextFormat(fontPath, 16, 0xFF38BDF8);
		var fmtString = new OpenFLTextFormat(fontPath, 16, 0xFF4ADE80);
		var fmtComment = new OpenFLTextFormat(fontPath, 16, 0xFF64748B, null, true);
		var fmtNumber = new OpenFLTextFormat(fontPath, 16, 0xFFFB923C);

		if (code.length > 0)
			scriptNativeField.setTextFormat(fmtBase, 0, code.length);

		var kwRegex:EReg = (scriptLangMode == 'HX')
			? ~/\b(import|package|class|function|var|final|if|else|for|while|return|switch|case|default|true|false|null|new)\b/g
			: ~/\b(function|local|if|then|else|elseif|end|for|while|do|return|and|or|not|true|false|nil)\b/g;

		kwRegex.map(code, function(r:EReg):String
		{
			var pos = r.matchedPos();
			scriptNativeField.setTextFormat(fmtKeyword, pos.pos, pos.pos + pos.len);
			return r.matched(0);
		});

		var typeRegex:EReg = ~/\b(PlayState|FlxG|FlxTween|FlxEase|FlxSprite|FlxTimer|Conductor|Paths|FazbearHub|game|boyfriend|dad|gf|camGame|camHUD)\b/g;
		typeRegex.map(code, function(r:EReg):String
		{
			var pos = r.matchedPos();
			scriptNativeField.setTextFormat(fmtType, pos.pos, pos.pos + pos.len);
			return r.matched(0);
		});

		var numRegex:EReg = ~/\b[0-9]+(\.[0-9]+)?\b/g;
		numRegex.map(code, function(r:EReg):String
		{
			var pos = r.matchedPos();
			scriptNativeField.setTextFormat(fmtNumber, pos.pos, pos.pos + pos.len);
			return r.matched(0);
		});

		var strRegex:EReg = ~/("[^"\n]*"|'[^'\n]*')/g;
		strRegex.map(code, function(r:EReg):String
		{
			var pos = r.matchedPos();
			scriptNativeField.setTextFormat(fmtString, pos.pos, pos.pos + pos.len);
			return r.matched(0);
		});

		var commentRegex:EReg = (scriptLangMode == 'HX') ? ~/\/\/[^\n]*/g : ~/--[^\n]*/g;
		commentRegex.map(code, function(r:EReg):String
		{
			var pos = r.matchedPos();
			scriptNativeField.setTextFormat(fmtComment, pos.pos, pos.pos + pos.len);
			return r.matched(0);
		});
	}

	public function updateScriptAutocomplete(forceOpen:Bool):Void
	{
		if (scriptNativeField == null || scriptSuggestField == null) return;
		var code:String = scriptNativeField.text.replace('\r', '\n');
		var caret:Int = scriptNativeField.caretIndex;
		if (caret < 0) caret = code.length;

		var beforeCaret:String = code.substr(0, caret);
		var lastNl:Int = beforeCaret.lastIndexOf('\n');
		var curLine:String = (lastNl >= 0) ? beforeCaret.substr(lastNl + 1) : beforeCaret;
		var trimmed:String = curLine.trim();

		if (!forceOpen && (curLine.endsWith('  ') || (trimmed == 'import' && curLine.endsWith(' '))))
		{
			hideScriptSuggestPopup();
			return;
		}

		scriptSuggestItems = [];
		if (scriptLangMode == 'HX')
		{
			if (trimmed.startsWith('import'))
			{
				var query:String = trimmed.substr(6).trim().toLowerCase();
				var allImports:Array<String> = [
					'states.PlayState;',
					'backend.Conductor;',
					'backend.Paths;',
					'backend.ClientPrefs;',
					'fazbear_en.FazbearHub;',
					'flixel.FlxG;',
					'flixel.FlxSprite;',
					'flixel.tweens.FlxTween;',
					'flixel.tweens.FlxEase;',
					'flixel.util.FlxTimer;',
					'openfl.Lib;'
				];
				for (imp in allImports)
					if (query.length == 0 || imp.toLowerCase().contains(query))
						scriptSuggestItems.push(imp);
			}
			else if (forceOpen)
			{
				scriptSuggestItems = [
					'function onCreatePost() {\n\t\n}',
					'function onUpdate(elapsed:Float) {\n\t\n}',
					'function onBeatHit() {\n\t\n}',
					'function onStepHit() {\n\t\n}',
					'function onEvent(name:String, v1:String, v2:String, time:Float) {\n\t\n}',
					'game.enableFazCam(true, 40);',
					'game.fazCam.enableWindowGo(0.15);',
					'FlxTween.tween(camHUD, {alpha: 1}, 0.5);'
				];
			}
		}
		else
		{
			if (forceOpen || trimmed.startsWith('function') || trimmed.startsWith('on'))
			{
				scriptSuggestItems = [
					'function onCreatePost()\n\t\nend',
					'function onUpdate(elapsed)\n\t\nend',
					'function onBeatHit()\n\t\nend',
					'function onStepHit()\n\t\nend',
					'function onEvent(name, value1, value2)\n\t\nend',
					'setProperty("camHUD.alpha", 1)',
					'doTweenAlpha("hudFade", "camHUD", 0, 0.5, "linear")'
				];
			}
		}

		if (scriptSuggestItems.length > 0)
		{
			scriptSuggestIndex = Std.int(ImportAll.FlxMath.bound(scriptSuggestIndex, 0, scriptSuggestItems.length - 1));
			var linesOut:Array<String> = [' [Tab: insert | Space/Esc: close]'];
			for (idx in 0...scriptSuggestItems.length)
			{
				var prefix:String = (idx == scriptSuggestIndex) ? ' > ' : '   ';
				var preview:String = scriptSuggestItems[idx].split('\n')[0];
				linesOut.push(prefix + preview + ' ');
			}
			scriptSuggestField.text = linesOut.join('\n');
			scriptSuggestField.setTextFormat(new OpenFLTextFormat(ImportAll.Paths.font(ChartingState.EDITOR_FONT), 14, 0xF8FAFC));

			var lineNum:Int = beforeCaret.split('\n').length - 1;
			var sx:Float = FlxG.scaleMode.scale.x;
			var sy:Float = FlxG.scaleMode.scale.y;
			scriptSuggestField.x = scriptNativeField.x + 24 * sx;
			scriptSuggestField.y = Math.min(
				scriptNativeField.y + scriptNativeField.height - (scriptSuggestField.textHeight + 14),
				scriptNativeField.y + (lineNum + 1) * 22 * sy
			);
			scriptSuggestField.width = Math.max(260, scriptSuggestField.textWidth + 18);
			scriptSuggestField.height = scriptSuggestField.textHeight + 12;
			scriptSuggestField.visible = true;
		}
		else
		{
			hideScriptSuggestPopup();
		}
	}

	public function applySelectedScriptSuggestion():Void
	{
		if (scriptSuggestItems.length < 1 || scriptNativeField == null) return;
		var chosen:String = scriptSuggestItems[scriptSuggestIndex];
		var code:String = scriptNativeField.text.replace('\r', '\n');
		var caret:Int = scriptNativeField.caretIndex;
		if (caret < 0) caret = code.length;

		var before:String = code.substr(0, caret);
		var after:String = code.substr(caret);
		var lastNl:Int = before.lastIndexOf('\n');
		var lineStart:Int = (lastNl >= 0) ? (lastNl + 1) : 0;
		var curLine:String = before.substr(lineStart);

		var replacement:String = curLine.trim().startsWith('import') ? ('import ' + chosen) : chosen;
		scriptNativeField.text = code.substr(0, lineStart) + replacement + after;
		var newCaret:Int = lineStart + replacement.length;
		scriptNativeField.setSelection(newCaret, newCaret);
		hideScriptSuggestPopup();
		refreshScriptSyntaxHighlight();
	}

	public function destroy():Void
	{
		if (scriptNativeField != null && FlxG.stage != null && FlxG.stage.contains(scriptNativeField))
		{
			FlxG.stage.removeChild(scriptNativeField);
			scriptNativeField = null;
		}
		if (scriptSuggestField != null && FlxG.stage != null && FlxG.stage.contains(scriptSuggestField))
		{
			FlxG.stage.removeChild(scriptSuggestField);
			scriptSuggestField = null;
		}
	}
}