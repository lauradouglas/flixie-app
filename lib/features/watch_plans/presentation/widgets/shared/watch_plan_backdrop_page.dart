import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Uses spare page height for artwork while preserving the body's natural size.
/// Lives inside the plan's vertical scroll view; long content remains scrollable.
class WatchPlanBackdropPage extends MultiChildRenderObjectWidget {
  WatchPlanBackdropPage({
    super.key,
    required this.minimumHeight,
    required Widget header,
    required Widget body,
  })  : assert(minimumHeight >= 0 && minimumHeight.isFinite),
        super(children: [header, body]);

  final double minimumHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBackdropPage(minimumHeight);

  @override
  void updateRenderObject(
      BuildContext context, covariant RenderObject renderObject) {
    (renderObject as _RenderBackdropPage).minimumHeight = minimumHeight;
  }
}

class _BackdropParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderBackdropPage extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BackdropParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BackdropParentData> {
  _RenderBackdropPage(this._minimumHeight);
  double _minimumHeight;
  set minimumHeight(double value) {
    if (value == _minimumHeight) return;
    _minimumHeight = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BackdropParentData) {
      child.parentData = _BackdropParentData();
    }
  }

  @override
  void performLayout() {
    assert(constraints.hasBoundedWidth);
    final header = firstChild!;
    final body = lastChild!;
    final natural = BoxConstraints.tightFor(width: constraints.maxWidth);
    header.layout(natural, parentUsesSize: true);
    body.layout(natural, parentUsesSize: true);
    final headerHeight =
        math.max(header.size.height, _minimumHeight - body.size.height);
    if (headerHeight > header.size.height) {
      header.layout(
          BoxConstraints.tightFor(
              width: constraints.maxWidth, height: headerHeight),
          parentUsesSize: true);
    }
    (header.parentData! as ContainerBoxParentData<RenderBox>).offset =
        Offset.zero;
    (body.parentData! as ContainerBoxParentData<RenderBox>).offset =
        Offset(0, headerHeight);
    size = constraints
        .constrain(Size(constraints.maxWidth, headerHeight + body.size.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
