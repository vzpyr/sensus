import 'package:flutter/material.dart';

import 'note_card_registry.dart';
import '../theme/sensus_tokens.dart';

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

  DualOriginPageRoute({
    required this.builder,
    required this.startRect,
    this.startClosedChild,
    this.startShape,
    this.endShape,
    this.startColor,
    this.endColor,
    this.transitionDuration = SensusMotion.slower,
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
    animation?.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) {
        NoteCardRegistry.instance.showAll();
      }
    });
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
    if (animation.isCompleted) {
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
        final defaultClosedColor =
            theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow;
        final defaultClosedShape =
            theme.cardTheme.shape ?? const RoundedRectangleBorder();

        final isReversing = animation.status == AnimationStatus.reverse;
        final targetClosedRect = (isReversing && _popRect != null)
            ? _popRect!
            : startRect;
        final targetClosedShape = (isReversing && _popShape != null)
            ? _popShape!
            : (isReversing
                  ? (endShape ?? defaultClosedShape)
                  : (startShape ?? defaultClosedShape));
        final targetClosedColor = (isReversing && _popColor != null)
            ? _popColor!
            : (isReversing
                  ? (endColor ?? defaultClosedColor)
                  : (startColor ?? defaultClosedColor));
        final targetClosedChild = (isReversing && _popClosedChild != null)
            ? _popClosedChild
            : startClosedChild;
        final targetOpenColor = theme.colorScheme.surface;

        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.fastOutSlowIn,
          reverseCurve: Curves.fastOutSlowIn.flipped,
        );
        final t = curvedAnimation.value;

        final currentRect = Rect.lerp(targetClosedRect, fullRect, t)!;

        final double shapeT;
        final double openOpacity;
        final double closedOpacity;

        if (!isReversing) {
          shapeT = ((t - SensusOpacity.faint) / SensusOpacity.veryHigh).clamp(SensusOpacity.transparent, SensusOpacity.opaque);
          openOpacity = ((t - SensusOpacity.subtle) / SensusOpacity.strong).clamp(SensusOpacity.transparent, SensusOpacity.opaque);
          closedOpacity = (SensusOpacity.opaque - (t / SensusOpacity.mediumLight)).clamp(SensusOpacity.transparent, SensusOpacity.opaque);
        } else {
          shapeT = ((t - SensusOpacity.subtle) / SensusOpacity.higher).clamp(SensusOpacity.transparent, SensusOpacity.opaque);
          openOpacity = ((t - SensusOpacity.light) / SensusOpacity.half).clamp(SensusOpacity.transparent, SensusOpacity.opaque);
          closedOpacity = (SensusOpacity.opaque - (t / SensusOpacity.half)).clamp(SensusOpacity.transparent, SensusOpacity.opaque);
        }

        final currentShape = ShapeBorder.lerp(
          targetClosedShape,
          const RoundedRectangleBorder(),
          shapeT,
        )!;
        final currentColor = Color.lerp(targetClosedColor, targetOpenColor, t)!;
        final currentElevation = (SensusOpacity.opaque - t) * SensusStroke.medium;
        final scrimOpacity = (t * SensusOpacity.mediumLight).clamp(SensusOpacity.transparent, SensusOpacity.mediumLight);

        return Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: Theme.of(context).colorScheme.scrim
                  .withValues(alpha: scrimOpacity),
            ),
            Positioned(
              left: currentRect.left,
              top: currentRect.top,
              width: currentRect.width > 0 ? currentRect.width : SensusOpacity.opaque,
              height: currentRect.height > 0 ? currentRect.height : SensusOpacity.opaque,
              child: Material(
                animationDuration: SensusMotion.instant,
                color: currentColor,
                elevation: currentElevation,
                shape: currentShape,
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (targetClosedChild != null && closedOpacity > SensusOpacity.transparent)
                      Opacity(
                        opacity: closedOpacity,
                        child: FittedBox(
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: targetClosedRect.width > 0
                                ? targetClosedRect.width
                                : SensusOpacity.opaque,
                            height: targetClosedRect.height > 0
                                ? targetClosedRect.height
                                : SensusOpacity.opaque,
                            child: OverflowBox(
                              alignment: Alignment.topLeft,
                              minWidth: 0,
                              maxWidth: targetClosedRect.width > 0
                                  ? targetClosedRect.width
                                  : SensusOpacity.opaque,
                              minHeight: 0,
                              maxHeight: double.infinity,
                              child: IgnorePointer(child: targetClosedChild),
                            ),
                          ),
                        ),
                      ),
                    if (openOpacity > SensusOpacity.transparent)
                      Opacity(
                        opacity: openOpacity,
                        child: FittedBox(
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: fullRect.width > 0 ? fullRect.width : SensusOpacity.opaque,
                            height: fullRect.height > 0 ? fullRect.height : SensusOpacity.opaque,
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
          ],
        );
      },
    );
  }
}
