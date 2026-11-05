import 'package:flutter/material.dart';

import '../theme/sensus_tokens.dart';
import 'note_card_registry.dart';

class DualOriginPopConfig {
  final Rect endRect;
  final Widget? endClosedChild;
  final ShapeBorder? endShape;
  final Color? endColor;

  const DualOriginPopConfig({
    required this.endRect,
    this.endClosedChild,
    this.endShape,
    this.endColor,
  });
}

class DualOriginPageRoute<T> extends PageRoute<T> {
  final WidgetBuilder builder;
  final Rect startRect;
  final ShapeBorder? startShape;
  final ShapeBorder? endShape;
  final Color? startColor;
  final Color? endColor;
  final Widget? startClosedChild;

  Rect? _popRect;
  Widget? _popClosedChild;
  ShapeBorder? _popShape;
  Color? _popColor;
  bool _cardRevealed = false;

  DualOriginPageRoute({
    required this.builder,
    required this.startRect,
    this.startClosedChild,
    this.startShape,
    this.endShape,
    this.startColor,
    this.endColor,
    this.transitionDuration = Durations.medium2,
    super.settings,
  });

  @override
  final Duration transitionDuration;

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool didPop(T? result) {
    if (result is DualOriginPopConfig) {
      _popRect = result.endRect;
      _popClosedChild = result.endClosedChild;
      _popShape = result.endShape;
      _popColor = result.endColor;
    }
    return super.didPop(result);
  }

  @override
  TickerFuture didPush() {
    return super.didPush();
  }

  @override
  void dispose() {
    NoteCardRegistry.instance.showAll();
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (animation.isCompleted && secondaryAnimation.isDismissed) {
      return child;
    }

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final navigator =
            Navigator.maybeOf(context)?.context.findRenderObject()
                as RenderBox?;
        final navSize = navigator != null && navigator.hasSize
            ? navigator.size
            : MediaQuery.sizeOf(context);
        final fullRect = Offset.zero & navSize;

        final theme = Theme.of(context);
        final defaultClosedColor = theme.colorScheme.surfaceContainerLow;

        final isReversing = animation.status == AnimationStatus.reverse;
        final targetClosedRect = (isReversing && _popRect != null)
            ? _popRect!
            : startRect;
        final targetClosedColor = (isReversing && _popColor != null)
            ? _popColor!
            : (isReversing
                  ? (endColor ?? startColor ?? defaultClosedColor)
                  : (startColor ?? defaultClosedColor));
        final targetClosedChild = (isReversing && _popClosedChild != null)
            ? _popClosedChild
            : startClosedChild;
        final targetOpenColor = theme.colorScheme.surface;

        final rawShape = isReversing
            ? (_popShape ?? endShape ?? startShape)
            : startShape;
        final closedRadius = rawShape is RoundedRectangleBorder
            ? rawShape.borderRadius.resolve(TextDirection.ltr)
            : BorderRadius.circular(SensusSpacing.md);

        final geoCurve = isReversing
            ? Easing.emphasizedAccelerate
            : Easing.emphasizedDecelerate;
        final t = geoCurve.transform(animation.value);

        final s = Curves.easeInOut.transform(animation.value);

        final currentRect = Rect.lerp(targetClosedRect, fullRect, t)!;
        final currentRadius = BorderRadius.lerp(
          closedRadius,
          BorderRadius.zero,
          s,
        )!;
        final currentColor = Color.lerp(targetClosedColor, targetOpenColor, s)!;
        final openOpacity = ((t - 0.2) / 0.8).clamp(0.0, 1.0);
        final closedOpacity = ((0.35 - t) / 0.35).clamp(0.0, 1.0);
        final routeFade = isReversing && _popRect == null
            ? (t / 0.15).clamp(0.0, 1.0)
            : 1.0;

        if (isReversing && animation.value < 0.08 && !_cardRevealed) {
          _cardRevealed = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            NoteCardRegistry.instance.showAll();
          });
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: t,
              child: ColoredBox(color: theme.colorScheme.scrim),
            ),
            Positioned(
              left: currentRect.left,
              top: currentRect.top,
              width: currentRect.width > 0 ? currentRect.width : 1,
              height: currentRect.height > 0 ? currentRect.height : 1,
              child: Opacity(
                opacity: routeFade,
                child: Material(
                  animationDuration: Duration.zero,
                  color: currentColor,
                  shape: RoundedRectangleBorder(borderRadius: currentRadius),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (targetClosedChild != null && closedOpacity > 0)
                        Opacity(
                          opacity: closedOpacity,
                          child: FittedBox(
                            fit: BoxFit.fitWidth,
                            alignment: Alignment.topLeft,
                            child: SizedBox(
                              width: targetClosedRect.width > 0
                                  ? targetClosedRect.width
                                  : 1,
                              height: targetClosedRect.height > 0
                                  ? targetClosedRect.height
                                  : 1,
                              child: OverflowBox(
                                alignment: Alignment.topLeft,
                                minWidth: 0,
                                maxWidth: targetClosedRect.width > 0
                                    ? targetClosedRect.width
                                    : 1,
                                minHeight: 0,
                                maxHeight: double.infinity,
                                child: IgnorePointer(child: targetClosedChild),
                              ),
                            ),
                          ),
                        ),
                      Opacity(
                        opacity: openOpacity,
                        child: FittedBox(
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: fullRect.width > 0 ? fullRect.width : 1,
                            height: fullRect.height > 0 ? fullRect.height : 1,
                            child: IgnorePointer(
                              ignoring: !animation.isCompleted,
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
