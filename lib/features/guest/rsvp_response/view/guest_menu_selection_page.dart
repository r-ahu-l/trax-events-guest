import 'package:flutter/material.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/theme/styled_app_text.dart';
import 'package:trax_guest_portal/utils/navigation/app_routes.dart';
import 'package:trax_guest_portal/utils/navigation/routes.dart';
import 'package:trax_guest_portal/widgets/app_primary_button.dart';

/// Guest Menu Selection Page for RSVP flow
/// Allows guests to select menu items for the event
class GuestMenuSelectionPage extends StatelessWidget {
  final String invitationId;
  final int? companionIndex;
  final String? companionName;

  const GuestMenuSelectionPage({
    super.key,
    required this.invitationId,
    this.companionIndex,
    this.companionName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(companionName != null
            ? 'Menu Selection for $companionName'
            : 'Menu Selection'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.restaurant_menu,
                size: 64,
                color: AppColors.primary,
              ),
              const SizedBox(height: 24),
              AppText.styledHeadingMedium(
                context,
                'Menu Selection',
              ),
              const SizedBox(height: 8),
              AppText.styledBodyMedium(
                context,
                'This page will allow menu item selection.',
                color: AppColors.textMuted,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              AppPrimaryButton(
                text: 'Complete RSVP',
                onPressed: () {
                  pushAndRemoveAllRoute(
                    AppRoute.thankYou,
                    context,
                    queryParams: {
                      'invitationId': invitationId,
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
