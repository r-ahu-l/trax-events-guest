import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:get/get.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/rsvp_response/controller/rsvp_response_controller.dart';
import 'package:trax_guest_portal/features/guest/rsvp_response/view/compaignons_info_page.dart';
import 'package:trax_guest_portal/features/guest/rsvp_response/view/guest_count_page.dart';
import 'package:trax_guest_portal/features/guest/rsvp_response/view/guest_thank_you_page.dart';
import 'package:trax_guest_portal/features/guest/rsvp_response/view/demographic_response_page.dart';
import 'package:trax_guest_portal/features/guest/rsvp_response/view/guest_menu_selection_page.dart';
import 'package:trax_guest_portal/layout/guest_layout/controllers/guest_layout_controller.dart';
import 'package:trax_guest_portal/layout/guest_layout/guest_navigation_rail_wrapper.dart';
import 'package:trax_guest_portal/utils/navigation/app_routes.dart';
import 'package:trax_guest_portal/utils/navigation/custom_error_page.dart';
import 'package:trax_guest_portal/features/guest/rsvp_response/view/rsvp_response_page.dart';
import 'package:trax_guest_portal/widgets/content_wrapper.dart';
import 'package:trax_guest_portal/layout/guest_layout/guest_page_wrapper.dart';
import 'package:trax_guest_portal/features/guest/guest_login/view/guest_login_page.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/view/guest_responses_preview_page.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/view/guest_demographics_view_page.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/view/guest_menu_selection_view_page.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/view/guest_demographics_edit_page.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/view/guest_menu_selection_edit_page.dart';
import 'package:trax_guest_portal/features/guest/guest_feed_page/view/guest_feed_page.dart';
import 'package:trax_guest_portal/features/guest/photo_booth/view/guest_photo_booth_page.dart';

/// Router setup for the Traxx Guest Portal.
/// Guest-only navigation structure with go_router.

final GlobalKey<NavigatorState> guestNavigationKey =
    GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> guestAuthNavigatorKey =
    GlobalKey<NavigatorState>();
const double kNavCollapseWidth = 900;

/// Builds the guest-only router
GoRouter buildRouter() {
  late final GoRouter router;
  router = GoRouter(
    debugLogDiagnostics: true,
    initialLocation: AppRoute.guestLogin.path,
    routes: <RouteBase>[
      // ─────────────────────────────────────────────
      // ✅ ROOT ROUTE - handles direct link with credentials
      // Accepts: /?invitationCode=ABC&batchId=xyz
      // ─────────────────────────────────────────────
      GoRoute(
        path: '/',
        redirect: (context, state) {
          final invitationCode =
              (state.uri.queryParameters['invitationCode'] ?? '').trim();
          final batchId = (state.uri.queryParameters['batchId'] ?? '').trim();

          if (invitationCode.isNotEmpty && batchId.isNotEmpty) {
            final guestSession = Get.find<GuestSessionController>();

            // Already authenticated with these credentials — go straight in
            if (guestSession.isAuthenticated) {
              return AppRoute.guestResponsesPreview.path;
            }

            // Fire-and-forget: start auth, redirect to preview shell
            // which will show a loading indicator via isInitializing
            guestSession.triggerAutoLogin(
              invitationCode: invitationCode,
              batchId: batchId,
              onDone: (success) {
                if (success) {
                  router.go(AppRoute.guestResponsesPreview.path);
                } else {
                  router.go(AppRoute.guestLogin.path);
                }
              },
            );

            // Immediately navigate into the shell — Obx will show spinner
            return AppRoute.guestResponsesPreview.path;
          }

          // No credentials in URL, redirect to login page
          return AppRoute.guestLogin.path;
        },
        builder: (context, state) => const GuestLoginPage(),
      ),

      // Thank You page (standalone route)
      GoRoute(
        path: AppRoute.thankYou.path,
        builder: (context, state) {
          final invId =
              (state.uri.queryParameters['invitationId'] ?? '').trim();
          final token = (state.uri.queryParameters['token'] ?? '').trim();
          return GuestThankYouPage(invitationId: invId, token: token);
        },
      ),

      // GUEST AUTHENTICATED SHELL ROUTE
      // Handles guest authentication and session management
      // All guest routes that require authentication go here
      ShellRoute(
        navigatorKey: guestAuthNavigatorKey,
        redirect: (context, state) {
          final guestSession = Get.find<GuestSessionController>();

          // While initializing (session restore / auto-login in progress)
          // let the user through — the shell builder will show a spinner.
          if (guestSession.isInitializing.value) {
            return null;
          }

          // ── Login page logic ──
          if (state.matchedLocation == AppRoute.guestLogin.path) {
            final invitationCode =
                (state.uri.queryParameters['invitationCode'] ?? '').trim();
            final batchId = (state.uri.queryParameters['batchId'] ?? '').trim();

            // URL credentials → kick off auto-login (fire-and-forget)
            if (invitationCode.isNotEmpty && batchId.isNotEmpty) {
              guestSession.triggerAutoLogin(
                invitationCode: invitationCode,
                batchId: batchId,
                onDone: (success) {
                  if (success) {
                    router.go(AppRoute.guestResponsesPreview.path);
                  }
                  // On failure the user stays on login
                },
              );
              // Return null — shell builder shows spinner via isInitializing
              return null;
            }

            // Already authenticated → go to preview
            if (guestSession.isAuthenticated) {
              return AppRoute.guestResponsesPreview.path;
            }

            // Not authenticated, allow access to login page
            return null;
          }

          // ── Protected routes ──
          if (!guestSession.isAuthenticated) {
            return AppRoute.guestLogin.path;
          }

          return null; // Allow access
        },
        builder: (context, state, child) {
          // Login page never needs the nav rail
          if (state.matchedLocation == AppRoute.guestLogin.path) {
            final guestSession = Get.find<GuestSessionController>();

            // If auto-login is in progress, show loading instead of login
            return Obx(() {
              if (guestSession.isInitializing.value) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              return child;
            });
          }

          final guestSession = Get.find<GuestSessionController>();

          // Show loading indicator while session is initializing
          return Obx(() {
            if (guestSession.isInitializing.value) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            return GuestNavigationRailWrapper(
              child: ContentWrapper(
                child: child,
              ),
            );
          });
        },
        routes: [
          // Public guest login route
          GoRoute(
            path: AppRoute.guestLogin.path,
            builder: (context, state) => const GuestLoginPage(),
          ),

          // Guest responses preview page (authenticated)
          GoRoute(
            path: AppRoute.guestResponsesPreview.path,
            builder: (context, state) => const GuestResponsesPreviewPage(),
          ),

          // Guest demographics view page (authenticated)
          GoRoute(
            path: AppRoute.guestDemographicsView.path,
            builder: (context, state) => const GuestDemographicsViewPage(),
          ),

          // Guest menu selection view page (authenticated)
          GoRoute(
            path: AppRoute.guestMenuSelectionView.path,
            builder: (context, state) => const GuestMenuSelectionViewPage(),
          ),

          // Guest photo booth page (authenticated)
          GoRoute(
            path: AppRoute.guestPhotoBooth.path,
            builder: (context, state) => const GuestPhotoBoothPage(),
          ),

          // Guest demographics edit page (authenticated)
          GoRoute(
            path: AppRoute.guestDemographicsEdit.path,
            builder: (context, state) => const GuestDemographicsEditPage(),
          ),

          // Guest menu selection edit page (authenticated)
          GoRoute(
            path: AppRoute.guestMenuSelectionEdit.path,
            builder: (context, state) => const GuestMenuSelectionEditPage(),
          ),

          // Guest feed page (authenticated)
          GoRoute(
            path: AppRoute.guestFeed.path,
            builder: (context, state) {
              final guestSession = Get.find<GuestSessionController>();
              final eventId = guestSession.event.value?.eventId ?? '';
              final eventName = guestSession.event.value?.name;

              return GuestFeedPage(
                eventId: eventId,
                eventName: eventName,
              );
            },
          ),

          // TODO: Add more authenticated guest routes here
          // Example:
          // GoRoute(
          //   path: AppRoute.guestDashboard.path,
          //   builder: (context, state) => const GuestDashboardPage(),
          // ),
        ],
      ),

      // GUEST RESPONSE SHELL ROUTE
      // Public routes for guests responding to invitations (RSVP → Demographics → Menu → Thank You)
      ShellRoute(
        builder: (context, state, child) {
          final invitationId = state.uri.queryParameters['invitationId'] ?? '';
          final token = state.uri.queryParameters['token'] ?? '';

          final rsvpCtrl = Get.put(RsvpResponseController(), tag: invitationId);
          rsvpCtrl.invitationId = invitationId;
          rsvpCtrl.token = token;

          // Always ensure load at least once
          if (rsvpCtrl.invitationStatus.value == null &&
              !rsvpCtrl.isLoading.value) {
            rsvpCtrl.checkExistingResponse();
          }

          // ✅ CREATE GuestLayoutController HERE (not later)
          final guestLayout =
              Get.put(GuestLayoutController(), tag: invitationId);

          // start loading event immediately
          guestLayout.loadEventCoverImageFromInvitation(invitationId);

          return GuestPageWrapper(
            invitationId: invitationId,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: AppRoute.guestResponse.path,
            builder: (context, state) {
              final invitationId =
                  state.uri.queryParameters['invitationId'] ?? '';
              final token = state.uri.queryParameters['token'] ?? '';
              final eventName = state.uri.queryParameters['eventName'];

              final forceDetails =
                  (state.uri.queryParameters['view'] ?? '') == 'details';

              return RsvpResponsePage(
                invitationId: invitationId,
                token: token,
                eventName: eventName,
                forceDetails: forceDetails, // ✅ NEW
              );
            },
          ),
          GoRoute(
            path: AppRoute.guestCompanionsInfo.path,
            builder: (context, state) {
              final invitationId =
                  state.uri.queryParameters['invitationId'] ?? '';
              final token = state.uri.queryParameters['token'] ?? '';
              final eventName = state.uri.queryParameters['eventName'];
              return CompaignonsInfoPage(
                invitationId: invitationId,
                token: token,
                eventName: eventName,
              );
            },
          ),
          GoRoute(
            path: AppRoute.guestCompanions.path,
            builder: (context, state) {
              final invitationId =
                  state.uri.queryParameters['invitationId'] ?? '';
              final token = state.uri.queryParameters['token'] ?? '';
              final eventName = state.uri.queryParameters['eventName'];
              return GuestCountPage(
                invitationId: invitationId,
                token: token,
                eventName: eventName,
              );
            },
          ),
          GoRoute(
            path: AppRoute.demographics.path,
            builder: (context, state) {
              final invitationId =
                  state.uri.queryParameters['invitationId'] ?? '';
              final token = state.uri.queryParameters['token'] ?? '';

              // Parse companion index if provided
              final companionIndexStr =
                  state.uri.queryParameters['companionIndex'];
              final int? companionIndex = companionIndexStr != null
                  ? int.tryParse(companionIndexStr)
                  : null;

              // Get companion name if provided
              final companionName = state.uri.queryParameters['companionName'];

              return DemographicResponsePage(
                invitationId: invitationId,
                token: token,
                embedded: false,
                showInvitationInput: false,
                companionIndex: companionIndex,
                companionName: companionName,
              );
            },
          ),
          GoRoute(
            path: AppRoute.menuSelection.path,
            builder: (context, state) {
              final invitationId =
                  state.uri.queryParameters['invitationId'] ?? '';

              // Parse companion index if provided
              final companionIndexStr =
                  state.uri.queryParameters['companionIndex'];
              final int? companionIndex = companionIndexStr != null
                  ? int.tryParse(companionIndexStr)
                  : null;

              // Get companion name if provided
              final companionName = state.uri.queryParameters['companionName'];

              return GuestMenuSelectionPage(
                invitationId: invitationId,
                companionIndex: companionIndex,
                companionName: companionName,
              );
            },
          ),
          GoRoute(
            path: AppRoute.thankYou.path,
            redirect: (context, state) {
              final invitationId =
                  (state.uri.queryParameters['invitationId'] ?? '').trim();
              final token = (state.uri.queryParameters['token'] ?? '').trim();
              final eventName = state.uri.queryParameters['eventName'];

              // If invitationId is missing, just go to guest-response base route
              if (invitationId.isEmpty) {
                return AppRoute.guestResponse.path;
              }

              return Uri(
                path: AppRoute.guestResponse.path,
                queryParameters: {
                  'invitationId': invitationId,
                  if (token.isNotEmpty) 'token': token,
                  if (eventName != null && eventName.trim().isNotEmpty)
                    'eventName': eventName.trim(),
                },
              ).toString();
            },
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => CustomErrorPage(),
  );

  return router;
}
