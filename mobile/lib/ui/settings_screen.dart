import 'package:flutter/material.dart';

import '../gestures/trackpad_gestures.dart';
import '../l10n/app_localizations.dart';
import '../services/settings_service.dart';
import 'pad_orientation_labels.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsService settings;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _name = TextEditingController(text: widget.settings.deviceName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _Group(title: l.settingsCursor, children: [
              _SliderRow(
                label: l.settingsSensitivity,
                value: s.sensitivity,
                min: 0.5,
                max: 4,
                divisions: 35,
                onChanged: (v) => s.sensitivity = v,
              ),
            ]),
            _Group(title: l.settingsScrolling, children: [
              _SliderRow(
                label: l.settingsSpeed,
                value: s.scrollSpeed,
                min: 0.25,
                max: 4,
                divisions: 15,
                onChanged: (v) => s.scrollSpeed = v,
              ),
              const Divider(height: 1, indent: 16),
              SwitchListTile(
                title: Text(l.settingsNaturalScroll),
                subtitle: Text(l.settingsNaturalScrollHint),
                value: s.naturalScroll,
                onChanged: (v) => s.naturalScroll = v,
              ),
            ]),
            _Group(title: l.settingsPadOrientation, children: [
              RadioGroup<PadOrientation>(
                groupValue: s.padOrientation,
                onChanged: (v) => s.padOrientation = v!,
                child: Column(children: [
                  for (final o in PadOrientation.values)
                    RadioListTile<PadOrientation>(
                      value: o,
                      secondary: Icon(padOrientationIcon(o)),
                      title: Text(padOrientationLabel(l, o)),
                    ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Text(
                  l.settingsPadOrientationHint,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
            ]),
            _Group(title: l.settingsDevice, children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _name,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l.settingsDeviceName,
                    helperText: l.settingsDeviceNameHint,
                    helperMaxLines: 2,
                  ),
                  onChanged: (v) => s.deviceName = v.trim().isEmpty ? 'iPhone' : v.trim(),
                ),
              ),
            ]),
            _Group(title: l.settingsGestures, children: [
              _GestureRow(Icons.swipe_rounded, l.gestureOneFingerSlide, l.gestureOneFingerSlideHint),
              _GestureRow(Icons.touch_app_rounded, l.gestureOneFingerTap, l.gestureOneFingerTapHint),
              _GestureRow(Icons.back_hand_rounded, l.gestureTwoFingerTap, l.gestureTwoFingerTapHint),
              _GestureRow(Icons.unfold_more_rounded, l.gestureTwoFingerSlide, l.gestureTwoFingerSlideHint),
              _GestureRow(Icons.pan_tool_alt_rounded, l.gestureDrag, l.gestureDragHint),
              _GestureRow(Icons.north_rounded, l.gestureThreeUp, 'Mission Control'),
              _GestureRow(Icons.south_rounded, l.gestureThreeDown, l.gestureThreeDownHint),
              _GestureRow(Icons.swap_horiz_rounded, l.gestureThreeSideways, l.gestureThreeSidewaysHint),
            ]),
          ],
        ),
      ),
    );
  }
}

/// iOS ayarlarındaki gibi başlıklı, yuvarlatılmış grup.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Semantics(
            header: true,
            child: Text(title,
                style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        ),
        Material(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ]),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final double value, min, max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = '${value.toStringAsFixed(value < 1 ? 2 : 1)}×';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text(label, style: theme.textTheme.bodyLarge),
          const Spacer(),
          Text(shown,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              )),
        ]),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          label: shown,
          semanticFormatterCallback: (_) => '$label $shown',
          padding: const EdgeInsets.symmetric(vertical: 12),
          onChanged: onChanged,
        ),
      ]),
    );
  }
}

class _GestureRow extends StatelessWidget {
  const _GestureRow(this.icon, this.title, this.subtitle);

  final IconData icon;
  final String title, subtitle;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
      );
}
