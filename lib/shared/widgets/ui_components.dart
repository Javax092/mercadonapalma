import 'package:flutter/material.dart';

class PageContent extends StatelessWidget {
  const PageContent({required this.child, this.maxWidth = 1440, super.key});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        ),
      );
}

class ResponsivePageHeader extends StatelessWidget {
  const ResponsivePageHeader({
    required this.title,
    required this.subtitle,
    this.actions = const [],
    this.eyebrow,
    super.key,
  });

  final String title;
  final String subtitle;
  final String? eyebrow;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final heading = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 7),
              ],
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          );
          if (actions.isEmpty) return heading;
          if (constraints.maxWidth < 720) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                const SizedBox(height: 18),
                for (var index = 0; index < actions.length; index++) ...[
                  SizedBox(width: double.infinity, child: actions[index]),
                  if (index < actions.length - 1) const SizedBox(height: 10),
                ],
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: heading),
              const SizedBox(width: 24),
              Wrap(spacing: 10, runSpacing: 10, children: actions),
            ],
          );
        },
      );
}

enum ActionButtonStyle { primary, secondary, subtle }

class ActionButton extends StatelessWidget {
  const ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.style = ActionButtonStyle.primary,
    this.loading = false,
    this.compact = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final ActionButtonStyle style;
  final bool loading;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final action = loading ? null : onPressed;
    final leading = loading
        ? const SizedBox.square(
            dimension: 17,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon, size: compact ? 18 : 20);
    final text = Text(loading ? 'Salvando...' : label);
    final button = switch (style) {
      ActionButtonStyle.primary => FilledButton.icon(
          onPressed: action,
          icon: leading,
          label: text,
        ),
      ActionButtonStyle.secondary => OutlinedButton.icon(
          onPressed: action,
          icon: leading,
          label: text,
        ),
      ActionButtonStyle.subtle => TextButton.icon(
          onPressed: action,
          icon: leading,
          label: text,
        ),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: button,
    );
  }
}

class PrimaryActionButton extends ActionButton {
  const PrimaryActionButton({
    required super.label,
    required super.icon,
    required super.onPressed,
    super.loading,
    super.key,
  });
}

enum StockStatus { ok, low, empty, inactive }

class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.status, super.key});

  final StockStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (status) {
      StockStatus.ok => ('OK', const Color(0xff157347), Icons.check_circle),
      StockStatus.low => (
          'Baixo estoque',
          const Color(0xffa45a00),
          Icons.warning_amber_rounded,
        ),
      StockStatus.empty => (
          'Sem estoque',
          const Color(0xffc13c35),
          Icons.error_outline,
        ),
      StockStatus.inactive => (
          'Inativo',
          const Color(0xff66736d),
          Icons.pause_circle_outline,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        border: Border.all(color: color.withValues(alpha: .18)),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    this.description,
    this.trend,
    this.emphasis = false,
    this.color,
    super.key,
  });

  final String title;
  final String value;
  final IconData icon;
  final String? description;
  final String? trend;
  final bool emphasis;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent =
        color ?? (emphasis ? const Color(0xffc13c35) : colors.primary);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: accent, size: 21),
                ),
                const Spacer(),
                if (trend != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      trend!,
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 15),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 25,
                  ),
            ),
            const SizedBox(height: 3),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (description != null) ...[
              const SizedBox(height: 4),
              Text(
                description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    required this.subtitle,
    this.action,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final heading = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          );
          if (action == null) return heading;
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                const SizedBox(height: 8),
                action!,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: heading),
              const SizedBox(width: 12),
              action!,
            ],
          );
        },
      );
}

enum AlertTone { success, warning, danger, info }

class AlertCard extends StatelessWidget {
  const AlertCard({
    required this.title,
    required this.message,
    required this.icon,
    this.tone = AlertTone.info,
    this.action,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final AlertTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      AlertTone.success => const Color(0xff157347),
      AlertTone.warning => const Color(0xffa45a00),
      AlertTone.danger => const Color(0xffc13c35),
      AlertTone.info => const Color(0xff296a8a),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .055),
        border: Border.all(color: color.withValues(alpha: .18)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(message, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 10), action!],
        ],
      ),
    );
  }
}

class AppDataTable extends StatelessWidget {
  const AppDataTable({required this.header, required this.rows, super.key});

  final Widget header;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(color: Color(0xfff6f8f7)),
              child: header,
            ),
            for (var index = 0; index < rows.length; index++) ...[
              if (index > 0) const Divider(height: 1),
              rows[index],
            ],
          ],
        ),
      );
}
