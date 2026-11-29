import 'package:flutter/material.dart';

import '../services/connection_service.dart';
import 'theme.dart';

/// Üst bardaki bağlantı durumu rozeti. Dokununca bağlantı sayfasını açar.
class StatusIndicator extends StatelessWidget {
  const StatusIndicator({super.key, required this.connection, required this.onTap});

  final ConnectionService connection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: connection,
      builder: (context, _) {
        final (color, label) = switch (connection.status) {
          LinkStatus.connected => (StatusColors.ok, connection.macName ?? 'Bağlı'),
          LinkStatus.connecting => (StatusColors.pending, 'Bağlanıyor…'),
          LinkStatus.searching => (StatusColors.pending, 'Mac seçilmedi'),
          LinkStatus.lost => (StatusColors.error, 'Bağlantı koptu'),
          LinkStatus.wrongPin => (StatusColors.error, 'PIN yanlış'),
        };
        return Semantics(
          button: true,
          label: 'Bağlantı: $label. Bağlantı ayarlarını açar.',
          excludeSemantics: true,
          child: Material(
            color: scheme.surfaceContainerHigh,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 10, 0),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.expand_more_rounded, size: 20, color: scheme.onSurfaceVariant),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
