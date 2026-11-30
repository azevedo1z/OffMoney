import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offmoney/domain/month.dart';
import 'package:offmoney/domain/payment_card.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/shared/failure.dart';
import 'package:offmoney/presentation/shared/share_target.dart';
import 'package:offmoney/presentation/shared/share_text.dart';
import 'package:share_plus/share_plus.dart';

class ShareMonthButton extends ConsumerWidget {
  const ShareMonthButton({required this.month, required this.cards, super.key});

  final Month month;
  final Map<int, PaymentCard> cards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final target = ref.watch(shareTargetProvider);
    final (tooltip, icon) = switch (target) {
      ShareTarget.shareSheet => (l10n.share, Icons.ios_share_rounded),
      ShareTarget.clipboard => (l10n.copySummary, Icons.content_copy_rounded),
    };
    return IconButton(
      tooltip: tooltip,
      onPressed: () => _send(target, context, l10n),
      icon: Icon(icon),
    );
  }

  Future<void> _send(
    ShareTarget target,
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final text = shareText(month, cards, l10n);
    final messenger = ScaffoldMessenger.of(context);
    await guarded(messenger, l10n.actionFailed, () async {
      switch (target) {
        case ShareTarget.shareSheet:
          await SharePlus.instance.share(ShareParams(text: text));
        case ShareTarget.clipboard:
          await Clipboard.setData(ClipboardData(text: text));
          messenger.showSnackBar(SnackBar(content: Text(l10n.summaryCopied)));
      }
    });
  }
}
