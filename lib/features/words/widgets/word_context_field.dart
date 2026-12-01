import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hidden_field_text.dart';
import '../../../core/widgets/synced_text_field_row.dart';
import 'dashed_add_button.dart';

/// The row's context under the Word and Translation fields (Words: word
/// context field, owner 2026-11-03). Three looks:
/// - a context: its text with the edit pencil right after it;
/// - none: the dashed "+add context" button (the Notes dialog's
///   [DashedAddButton]);
/// - editing: a field styled like the Word and Translation fields, with an
///   OK tick in a violet circle on its right.
///
/// Editing ends on the OK tick, submit or focus loss and hands the trimmed text to
/// [onSave]; '' clears the context and brings "+add context" back. The
/// controller, the focus node and the editing flag live here.
///
/// Autofill with AI (owner, 2026-12-01): while editing, a sparkle button sits
/// above the OK tick. It hands the typed text to [onGenerate], which writes and
/// saves a new sentence and returns how to undo it; the field then leaves
/// editing, glowing violet for a moment. When there was a sentence before, it
/// stays under the context in red, struck through, with a 10 → 1 countdown,
/// Redo and a draining timer line (variant C); a tap calls the undo, otherwise
/// the block goes away after 10 seconds.
class WordContextField extends StatefulWidget {
  const WordContextField({
    super.key,
    required this.contextText,
    required this.onSave,
    this.onGenerate,
  });

  final String contextText;
  final ValueChanged<String> onSave;

  /// Writes a new sentence for the row from the typed [current] one, saves it
  /// and returns what puts the old one back; null when nothing was written.
  final Future<VoidCallback?> Function(String current)? onGenerate;

  /// How long the old sentence and Redo stay (owner, 2026-12-01).
  static const undoSeconds = 10;

  static const addKey = Key('word-context-add');
  static const editKey = Key('word-context-edit');
  static const textKey = Key('word-context-text');
  static const fieldKey = Key('word-context-field');
  static const okKey = Key('word-context-ok');
  static const aiKey = Key('word-context-ai');
  static const oldKey = Key('word-context-old');
  static const redoKey = Key('word-context-redo');

  @override
  State<WordContextField> createState() => _WordContextFieldState();
}

class _WordContextFieldState extends State<WordContextField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _editing = false;
  bool _generating = false;

  /// The sentence the last AI fill replaced, while Redo is offered.
  String? _old;
  VoidCallback? _undo;
  int _secondsLeft = 0;
  Timer? _countdown;

  /// Restarts the timer line for each new AI fill.
  int _oldRun = 0;

  /// The new sentence's short violet glow.
  bool _glow = false;
  Timer? _glowTimer;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _glowTimer?.cancel();
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus && _editing && !_generating) _finish();
  }

  Future<void> _generate() async {
    final generate = widget.onGenerate;
    if (generate == null || _generating) return;
    final current = _controller.text.trim();
    setState(() => _generating = true);
    VoidCallback? undo;
    try {
      undo = await generate(current);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
    if (!mounted || undo == null) return;
    _countdown?.cancel();
    _glowTimer?.cancel();
    _glowTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _glow = false);
    });
    setState(() {
      _editing = false;
      _glow = true;
      if (current.isEmpty) {
        _clearOld();
      } else {
        _old = current;
        _oldRun++;
        _undo = undo;
        _secondsLeft = WordContextField.undoSeconds;
        _countdown = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      }
    });
    _focusNode.unfocus();
  }

  void _tick() {
    if (!mounted) return;
    setState(() {
      _secondsLeft--;
      if (_secondsLeft <= 0) _clearOld();
    });
  }

  void _clearOld() {
    _countdown?.cancel();
    _countdown = null;
    _old = null;
    _undo = null;
    _secondsLeft = 0;
  }

  void _redo() {
    final undo = _undo;
    setState(_clearOld);
    undo?.call();
  }

  void _startEditing() {
    if (_old != null) setState(_clearOld);
    _controller.text = widget.contextText;
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editing) _focusNode.requestFocus();
    });
  }

  void _finish() {
    if (!_editing) return;
    final text = _controller.text.trim();
    setState(() => _editing = false);
    if (text != widget.contextText.trim()) widget.onSave(text);
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) return _field(context);
    // The new sentence glows violet for a moment after the AI wrote it.
    final shown = AnimatedContainer(
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: _glow
            ? AppDecor.of(context).contextAccent.withValues(alpha: 0.16)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: _shown(context),
    );
    final old = _old;
    if (old == null) return shown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [shown, const SizedBox(height: 8), _oldBlock(context, old)],
    );
  }

  /// Variant C (owner, 2026-12-01): the replaced sentence in full, struck
  /// through, in [AppDecor.contextUndo]; the seconds left in a ring, the undo
  /// icon and "Redo" follow its last word like one more word (on its last
  /// line when there is room, else on a line of their own); under it a timer
  /// line drains over [WordContextField.undoSeconds]. A tap anywhere on the
  /// block brings the old sentence back.
  Widget _oldBlock(BuildContext context, String old) {
    final red = AppDecor.of(context).contextUndo;
    final style = Theme.of(context)
        .textTheme
        .bodyMedium
        ?.copyWith(fontSize: 14, height: 1.5, color: red);
    final label = Theme.of(context)
        .textTheme
        .labelMedium
        ?.copyWith(color: red, fontWeight: FontWeight.w800);
    return InkWell(
      key: WordContextField.redoKey,
      onTap: _redo,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        key: WordContextField.oldKey,
        padding: const EdgeInsets.fromLTRB(12, 2, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: old,
                  style: TextStyle(
                    color: red.withValues(alpha: 0.8),
                    decoration: TextDecoration.lineThrough,
                    decorationColor: red.withValues(alpha: 0.8),
                  ),
                ),
                // Two spaces: a gap on the same line, nothing when it wraps.
                const TextSpan(text: '  '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: red, width: 1.5),
                        ),
                        child: Text('$_secondsLeft',
                            style: label?.copyWith(fontSize: 11)),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.undo_rounded, size: 16, color: red),
                      const SizedBox(width: 2),
                      Text('Redo', style: label),
                    ],
                  ),
                ),
              ]),
              style: style,
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: SizedBox(
                height: 2,
                child: ColoredBox(
                  color: red.withValues(alpha: 0.2),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_oldRun),
                    tween: Tween(begin: 1, end: 0),
                    duration: const Duration(seconds: WordContextField.undoSeconds),
                    builder: (context, left, _) => Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: left,
                        heightFactor: 1,
                        child: ColoredBox(color: red),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shown(BuildContext context) {
    final text = widget.contextText.trim();
    if (text.isEmpty) {
      return DashedAddButton(
        key: WordContextField.addKey,
        label: '+add context',
        color: _pencilColor(context),
        onPressed: _startEditing,
      );
    }
    // Variant B (owner, 2026-11-03): the sentence as plain text with the
    // edit pencil right after its last word.
    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 8),
      child: Text.rich(
        key: WordContextField.textKey,
        TextSpan(
          children: [
            TextSpan(text: text),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Tooltip(
                message: 'Edit context',
                child: InkWell(
                  key: WordContextField.editKey,
                  onTap: _startEditing,
                  customBorder: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 4, 4, 4),
                    child: Icon(Icons.edit_outlined,
                        size: 18, color: _pencilColor(context)),
                  ),
                ),
              ),
            ),
          ],
        ),
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(fontSize: 15, height: 1.35),
      ),
    );
  }

  /// Styled exactly like the Word and Translation fields
  /// (`SyncedTextFieldRow`): outline border, 12/16 padding, bodyLarge with a
  /// forced strut.
  Widget _field(BuildContext context) {
    final style =
        Theme.of(context).textTheme.bodyLarge ?? const TextStyle(fontSize: 16);
    return TextField(
      key: WordContextField.fieldKey,
      controller: _controller,
      focusNode: _focusNode,
      scrollPadding: rowFieldScrollPadding,
      style: HiddenFieldText.styleFor(context, _controller, style),
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
      minLines: 1,
      maxLines: null,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
      textAlignVertical: TextAlignVertical.top,
      onSubmitted: (_) => _finish(),
      decoration: InputDecoration(
        labelText: 'Context',
        labelStyle: emptyFieldLabelStyle(context),
        floatingLabelStyle: const TextStyle(),
        border: const OutlineInputBorder(borderSide: BorderSide(width: 1)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        isDense: false,
        // Autofill with AI above OK (owner, 2026-12-01); OK saves the
        // context, like Done on the keyboard.
        suffixIcon: Padding(
          padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.onGenerate != null) ...[
                _generating
                    ? SizedBox.square(
                        dimension: _CircleIconButton.size,
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: CircularProgressIndicator(strokeWidth: 2, color: _pencilColor(context)),
                        ),
                      )
                    : _CircleIconButton(
                        key: WordContextField.aiKey,
                        icon: Icons.auto_awesome,
                        tooltip: 'Autofill with AI',
                        onPressed: _generate,
                      ),
                const SizedBox(height: 8),
              ],
              _CircleIconButton(
                key: WordContextField.okKey,
                icon: Icons.check_rounded,
                tooltip: 'Save context',
                onPressed: _finish,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "+add context", the edit pencil and the OK tick with its circle: halfway
/// between the title's rename pencil ([AppDecor.onBarButtonOf]) and
/// [AppDecor.contextAccent] (owner, 2026-11-03).
Color _pencilColor(BuildContext context) {
  final decor = AppDecor.of(context);
  return Color.lerp(decor.onBarButtonOf(context), decor.contextAccent, 0.5)!;
}

/// A 32 px circle of [_pencilColor] at 18% opacity holding an
/// 18 px icon in that colour: the context field's OK tick.
class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  static const size = 32.0;

  @override
  Widget build(BuildContext context) {
    final accent = _pencilColor(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: accent.withValues(alpha: 0.18),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: 18, color: accent),
          ),
        ),
      ),
    );
  }
}
