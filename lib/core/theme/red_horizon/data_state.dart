import 'package:flutter/material.dart';

import 'red_horizon.dart';

/// Compact in-flow status treatment from the approved Application States.
class HorizonDataNotice extends StatelessWidget {
  const HorizonDataNotice({
    super.key,
    required this.icon,
    required this.message,
    this.onDetails,
    this.detailsLabel,
    this.onRetry,
    this.retryLabel,
  });

  final IconData icon;
  final String message;
  final VoidCallback? onDetails, onRetry;
  final String? detailsLabel, retryLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Panel(
      color: context.palette.surface,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final separateActions =
                  MediaQuery.textScalerOf(context).scale(14) > 20 ||
                  constraints.maxWidth < 260;
              final actions = [
                if (onDetails != null)
                  IconButton(
                    tooltip: detailsLabel,
                    onPressed: onDetails,
                    icon: const Icon(Icons.info_outline, size: 18),
                  ),
                if (onRetry != null && retryLabel != null)
                  TextButton(onPressed: onRetry, child: Text(retryLabel!)),
              ];
              final line = Row(
                children: [
                  Icon(icon, size: 17, color: context.palette.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text(message, style: context.type.body(12)),
                    ),
                  ),
                  if (!separateActions) ...actions,
                ],
              );
              if (!separateActions || actions.isEmpty) return line;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  line,
                  Wrap(alignment: WrapAlignment.end, children: actions),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class HorizonDataMessage extends StatelessWidget {
  const HorizonDataMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Panel(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 13, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: 20, color: context.palette.muted),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.type.body(15, bold: true)),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: context.type.body(13, color: context.palette.muted),
                  ),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class HorizonSkeleton extends StatelessWidget {
  const HorizonSkeleton({super.key, required this.height, this.width});

  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: context.palette.line.withValues(alpha: .24),
      borderRadius: SurfaceCorner.panel.circular,
    ),
  );
}
