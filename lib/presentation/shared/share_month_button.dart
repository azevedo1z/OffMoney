import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offmoney/domain/month.dart';
import 'package:offmoney/domain/payment_card.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/shared/failure.dart';
import 'package:offmoney/presentation/shared/share_text.dart';
import 'package:share_plus/share_plus.dart';

class ShareMonthButton extends ConsumerWidget {
  const ShareMonthButton({required this.month, required this.cards, super.key});

  final Month month;
  final Map<int, PaymentCard> cards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(shareTargetProvider)) {
      ShareTarget.shareSheet => IconButton(
        tooltip: l10n.share,
        onPressed: () => SharePlus.instance.share(
          ShareParams(text: shareText(month, cards, l10n)),
        ),
        icon: const Icon(Icons.ios_share_rounded),
      ),
      ShareTarget.clipboard => IconButton(
        tooltip: l10n.copySummary,
        onPressed: () => _copy(context, l10n),
        icon: const Icon(Icons.content_copy_rounded),
      ),
    };
  }

  Future<void> _copy(BuildContext context, AppLocalizations l10n) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Clipboard.setData(
        ClipboardData(text: shareText(month, cards, l10n)),
      );
      messenger.showSnackBar(SnackBar(content: Text(l10n.summaryCopied)));
    } on Exception catch (error, stack) {
      reportFailure(messenger, l10n.actionFailed, error, stack);
    }
  }
}
