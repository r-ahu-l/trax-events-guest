import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trax_guest_portal/controller/global_controllers/inactivity_controller.dart';

class InactivityListener extends StatelessWidget {
  const InactivityListener({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<InactivityController>();

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => controller.registerActivity(),
      onPointerMove: (_) => controller.registerActivity(),
      onPointerSignal: (_) => controller.registerActivity(),
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: (_, __) {
          controller.registerActivity();
          return KeyEventResult.ignored;
        },
        child: child,
      ),
    );
  }
}
