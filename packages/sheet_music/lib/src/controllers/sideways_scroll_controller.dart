import 'package:flutter/widgets.dart';

class SidewaysScrollController extends ScrollController {
  SidewaysScrollController() : super(keepScrollOffset: false);

  double _left = 0;

  @override
  double get initialScrollOffset => _left;

  @override
  void detach(ScrollPosition position) {
    if (position.hasPixels) {
      _left = position.pixels;
    }

    super.detach(position);
  }
}
