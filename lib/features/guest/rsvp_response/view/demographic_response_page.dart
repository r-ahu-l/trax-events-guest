import 'package:flutter/material.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/theme/styled_app_text.dart';
import 'package:trax_guest_portal/utils/navigation/app_routes.dart';
import 'package:trax_guest_portal/utils/navigation/routes.dart';
import 'package:trax_guest_portal/widgets/app_primary_button.dart';

/// Demographic Response Page for RSVP flow
/// Collects demographic information from guests
class DemographicResponsePage extends StatelessWidget {
  final String invitationId;
  final String? token;
  final bool embedded;
  final bool showInvitationInput;
  final int? companionIndex;
  final String? companionName;

  const DemographicResponsePage({
    super.key,
    required this.invitationId,
    this.token,
    this.embedded = false,
    this.showInvitationInput = false,
    this.companionIndex,
    this.companionName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: embedded
          ? null
          : AppBar(
              title: Text(companionName != null
                  ? 'Demographics for $companionName'
                  : 'Your Demographics'),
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
                Icons.person_outline,
                size: 64,
                color: AppColors.primary,
              ),
              const SizedBox(height: 24),
              AppText.styledHeadingMedium(
                context,
                'Demographics Survey',
              ),
              const SizedBox(height: 8),
              AppText.styledBodyMedium(
                context,
                'This page will collect demographic information.',
                color: AppColors.textMuted,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              AppPrimaryButton(
                text: 'Continue to Menu Selection',
                onPressed: () {
                  pushAndRemoveAllRoute(
                    AppRoute.menuSelection,
                    context,
                    queryParams: {
                      'invitationId': invitationId,
                      if (token != null) 'token': token!,
                      if (companionIndex != null)
                        'companionIndex': companionIndex.toString(),
                      if (companionName != null) 'companionName': companionName!,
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
