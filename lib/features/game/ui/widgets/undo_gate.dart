import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/ads/ads_service.dart';
import '../../../../app/router.dart';
import '../../../../l10n/strings.dart';
import '../../game_session.dart';

/// Số lượt đi lại miễn phí mỗi ván và số lượt nhận thêm sau khi xem quảng cáo.
const freeUndos = 3;

/// Đếm lượt đi lại còn lại của ván; hết thì hỏi xem quảng cáo để nhận thêm.
class UndoQuota {
  int _left = freeUndos;

  Future<void> run(BuildContext context, VoidCallback undo) async {
    if (_left <= 0) {
      if (!await askUndoWithAd(context) || !context.mounted) return;
      _left = freeUndos;
    }
    _left--;
    undo();
  }

  bool _undoInProgress = false;

  /// Đi lại: chơi với người dùng quota; với máy dùng lượt `aiUndosLeft`,
  /// hết thì xem quảng cáo có thưởng.
  Future<void> undoSession(BuildContext context, WidgetRef ref) async {
    if (_undoInProgress) return;
    final session = ref.read(gameSessionProvider);
    if (session == null || !session.canUndo) return;
    final notifier = ref.read(gameSessionProvider.notifier);
    _undoInProgress = true;
    try {
      if (!session.current.players.any((p) => p.isAi)) {
        await run(context, notifier.undo);
      } else if (session.aiUndosLeft > 0) {
        notifier.undo();
      } else {
        final rewarded = await askUndoWithAd(context);
        if (!context.mounted || !rewarded) return;
        final now = ref.read(gameSessionProvider);
        if (now?.initial != session.initial ||
            now?.current != session.current) {
          return;
        }
        notifier.undo(rewarded: true);
      }
    } finally {
      _undoInProgress = false;
    }
  }
}

/// Hiện interstitial (nếu có) rồi sang màn kết quả.
void showResultAfterAd(BuildContext context, {required bool force}) {
  final router = GoRouter.of(context);
  AdsService.maybeShowInterstitial(() {
    if (context.mounted) router.pushReplacement(Routes.result);
  }, force: force);
}

/// Hỏi xem quảng cáo để nhận thêm lượt đi lại; `true` nếu được thưởng.
Future<bool> askUndoWithAd(BuildContext context) async {
  final watch = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(Strings.undoOutTitle),
      content: Text(Strings.undoOutBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(Strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(Strings.undoWatchAd),
        ),
      ],
    ),
  );
  if (watch != true) return false;
  return AdsService.showRewarded();
}
