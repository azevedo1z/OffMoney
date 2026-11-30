import 'package:flutter/material.dart';
import 'package:offmoney/presentation/theme/metrics.dart';

final PageTransitionsTheme centeredPageTransitions = PageTransitionsTheme(
  builders: {
    for (final MapEntry(key: platform, value: builder)
        in const PageTransitionsTheme().builders.entries)
      platform: CenteredPageTransitionsBuilder(builder),
  },
);

class CenteredPageTransitionsBuilder extends PageTransitionsBuilder {
  const CenteredPageTransitionsBuilder(this._transition);

  final PageTransitionsBuilder _transition;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _transition.delegatedTransition;

  @override
  Duration get transitionDuration => _transition.transitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      _transition.reverseTransitionDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _transition.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    ContentWidth(child: child),
  );
}

class ContentWidth extends StatelessWidget {
  const ContentWidth({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Metrics.maxContentWidth),
        child: LayoutBuilder(
          builder: (context, constraints) => MediaQuery(
            data: MediaQuery.of(context).copyWith(size: constraints.biggest),
            child: child,
          ),
        ),
      ),
    ),
  );
}
