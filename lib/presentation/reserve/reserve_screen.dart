import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/reserve/reserve_dialog.dart';
import 'package:offmoney/presentation/shared/action_row.dart';
import 'package:offmoney/presentation/shared/formatters.dart';
import 'package:offmoney/presentation/shared/grouped_section.dart';
import 'package:offmoney/presentation/theme/metrics.dart';

class ReserveScreen extends ConsumerWidget {
  const ReserveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reserveTitle)),
      body: switch (ref.watch(reserveProvider)) {
        AsyncData(value: final reserve) => _ReserveView(
          reserve: reserve,
          editable: !ref.watch(readOnlyProvider),
        ),
        AsyncError() => Center(child: Text(l10n.loadFailed)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _ReserveView extends StatelessWidget {
  const _ReserveView({required this.reserve, required this.editable});

  final Money reserve;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.only(top: Metrics.inset),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Metrics.inset * 2,
            0,
            Metrics.inset * 2,
            Metrics.sectionGap,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.reserveCaption,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(formatMoney(reserve), style: theme.textTheme.headlineLarge),
            ],
          ),
        ),
        GroupedSection(
          footer: Text(l10n.reserveExplanation),
          children: [
            if (editable)
              ActionRow(
                label: l10n.reserveEdit,
                onTap: () => editReserve(context, current: reserve),
              ),
          ],
        ),
      ],
    );
  }
}
