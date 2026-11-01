import 'package:flutter/material.dart';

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
        final defaultClosedColor = theme.colorScheme.surfaceContainerLow;
        const defaultClosedShape = RoundedRectangleBorder();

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
          curve: Easing.emphasizedDecelerate,
          reverseCurve: Easing.emphasizedAccelerate,
        );
        final t = curvedAnimation.value;

        final currentRect = Rect.lerp(targetClosedRect, fullRect, t)!;
        final currentShape = ShapeBorder.lerp(
          targetClosedShape,
          const RoundedRectangleBorder(),
          t,
        )!;
        final currentColor = Color.lerp(targetClosedColor, targetOpenColor, t)!;
        final openOpacity = t;
        final closedOpacity = 1 - t;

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
              child: Material(
                color: currentColor,
                shape: currentShape,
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
                    if (openOpacity > 0)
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
          ],
        );
      },
    );
  }
}
