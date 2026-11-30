import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/connection_service.dart';

/// Görünmez bir TextField ile sistem klavyesini açar ve her değişikliği Mac'e iletir.
///
/// Alan her zaman tek bir sıfır-genişlikli karakter ([_sentinel]) içerir; böylece
/// alan "boşken" basılan backspace de algılanır. Her değişiklikten sonra alan
/// sentinele sıfırlanır, eklenen metin "text", silinen karakterler "backspace" olur.
class KeyboardInput extends StatefulWidget {
  const KeyboardInput({super.key, required this.connection, required this.focusNode});

  final ConnectionService connection;
  final FocusNode focusNode;

  @override
  State<KeyboardInput> createState() => _KeyboardInputState();
}

class _KeyboardInputState extends State<KeyboardInput> {
  static const _sentinel = '​';
  final _controller = TextEditingController(text: _sentinel);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    // iOS çok aşamalı (IME) girişte metni "composing" olarak tutar; bitince gönder.
    if (_controller.value.composing.isValid && !_controller.value.composing.isCollapsed) return;

    if (value.startsWith(_sentinel)) {
      final added = value.substring(_sentinel.length);
      if (added.isNotEmpty) widget.connection.text(added);
    } else {
      final deleted = _sentinel.length - value.length;
      for (var i = 0; i < (deleted < 1 ? 1 : deleted); i++) {
        widget.connection.key('backspace');
      }
    }
    _reset();
  }

  void _reset() {
    _controller.value = const TextEditingValue(
      text: _sentinel,
      selection: TextSelection.collapsed(offset: _sentinel.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 1,
      height: 1,
      child: Opacity(
        opacity: 0,
        child: TextField(
          controller: _controller,
          focusNode: widget.focusNode,
          autocorrect: false,
          enableSuggestions: false,
          smartDashesType: SmartDashesType.disabled,
          smartQuotesType: SmartQuotesType.disabled,
          textCapitalization: TextCapitalization.none,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.send,
          onChanged: _onChanged,
          // Boş bırakılınca TextField enter'da klavyeyi kapatmaz.
          onEditingComplete: () {},
          onSubmitted: (_) => widget.connection.key('enter'),
          enableInteractiveSelection: false,
          showCursor: false,
        ),
      ),
    );
  }
}

/// Klavye açıkken üstünde görünen, sistem klavyesinde olmayan tuşlar.
class KeyboardToolbar extends StatelessWidget {
  const KeyboardToolbar({super.key, required this.connection, required this.onClose});

  final ConnectionService connection;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget key(String label, String code) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: OutlinedButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              connection.key(code);
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(64, 40),
              foregroundColor: scheme.onSurface,
              side: BorderSide(color: scheme.outlineVariant),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(label),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        border: Border(top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5))),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        child: Row(children: [
          key('Tab', 'tab'),
          key('Esc', 'esc'),
          const Spacer(),
          IconButton(
            tooltip: AppLocalizations.of(context).hideKeyboard,
            icon: Icon(Icons.keyboard_hide_outlined, color: scheme.onSurfaceVariant),
            onPressed: onClose,
          ),
        ]),
      ),
    );
  }
}
