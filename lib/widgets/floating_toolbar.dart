import 'package:flutter/material.dart';

import '../theme/sensus_tokens.dart';
import 'floating_pill.dart';

/// Unified shell for all floating pill toolbars.
///
/// Guarantees identical dimensions, decoration, and show/hide animation
/// across every floating toolbar so they never drift apart.
class FloatingToolbar extends StatelessWidget {
  final bool isVisible;
  final Widget child;

  const FloatingToolbar({
    super.key,
    this.isVisible = true,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !isVisible,
      child: AnimatedSlide(
        duration: SensusMotion.moderate,
        curve: Curves.fastOutSlowIn,
        offset: isVisible ? Offset.zero : const Offset(0, SensusLayout.toolbarSlideOffset),
        child: AnimatedScale(
          duration: SensusMotion.moderate,
          curve: Curves.fastOutSlowIn,
          scale: isVisible ? SensusOpacity.opaque : SensusOpacity.nearOpaque,
          child: AnimatedOpacity(
            duration: SensusMotion.standard,
            curve: Curves.fastOutSlowIn,
            opacity: isVisible ? SensusOpacity.opaque : SensusOpacity.transparent,
            child: FloatingPill(
              child: SizedBox(
                height: SensusMetrics.floatingBarHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: SensusSpacing.xs),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
