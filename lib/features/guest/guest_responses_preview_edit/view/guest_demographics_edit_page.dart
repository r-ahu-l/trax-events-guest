import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/controller/global_controllers/snackbar_message_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_demographics_edit_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_question_card.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_portal_banner.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

/// Page for editing demographic responses (Guest Portal)
/// UI matches the Traxx demographics page for consistency
class GuestDemographicsEditPage extends StatefulWidget {
  const GuestDemographicsEditPage({super.key});

  @override
  State<GuestDemographicsEditPage> createState() =>
      _GuestDemographicsEditPageState();
}

class _GuestDemographicsEditPageState extends State<GuestDemographicsEditPage> {
  late final GuestDemographicsEditController controller;
  late final SnackbarMessageController snackbarController;
  late final GuestSessionController guestSession;
  final ScrollController _pageCtrl = ScrollController();
  final Map<String, GlobalKey> _questionKeys = {};

  @override
  void initState() {
    super.initState();
    controller = Get.put(GuestDemographicsEditController());
    snackbarController = Get.find<SnackbarMessageController>();
    guestSession = Get.find<GuestSessionController>();

    // Get guestId from navigation extra and initialize controller ONCE
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
      final guestId = extra?['guestId'] as String?;
      controller.initialize(guestId: guestId);
    });

    // Listen for validation errors and scroll to first error
    ever(controller.validationTrigger, (_) {
      final firstErrorId = controller.firstErrorQuestionId;
      if (firstErrorId != null) {
        _scrollToQuestion(firstErrorId);
      }
    });
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _questionKeys.clear();
    super.dispose();
  }

  /// Scroll to a specific question by ID
  void _scrollToQuestion(String questionId) {
    final key = _questionKeys[questionId];
    if (key == null || key.currentContext == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final context = key.currentContext;
        if (context != null && mounted) {
          Scrollable.ensureVisible(
            context,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
            alignment: 0.15,
          );
        }
      } catch (e) {
        debugPrint('Error scrolling to question: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.of(context).size.width < 700;
    final outerVPad = isPhone ? 10.0 : 14.0;
    final outerHPad = isPhone ? 12.0 : 16.0;

    return Stack(
      children: [
        // Page background
        const Positioned.fill(child: ColoredBox(color: gfBackground)),

        // Main scroll view
        Scrollbar(
          controller: _pageCtrl,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _pageCtrl,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.symmetric(
                horizontal: outerHPad, vertical: outerVPad),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ColoredBox(
                    color: gfBackground,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isPhone ? 16 : 40,
                        isPhone ? 16 : 22,
                        isPhone ? 16 : 40,
                        isPhone ? 14 : 18,
                      ),
                      child: Obx(() {
                        if (guestSession.invitationIsExpired) {
                          final expiresAt = guestSession.invitationExpiresAt;
                          final message = expiresAt == null
                              ? 'This invitation has expired. You can review your saved demographic responses, but editing is no longer available.'
                              : 'This invitation expired on ${DateFormat('MMM d, yyyy • h:mm a').format(expiresAt)}. You can review your saved demographic responses, but editing is no longer available.';

                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(40.0),
                              child: Text(
                                message,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  color: AppColors.secondary,
                                  height: 1.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }

                        if (controller.isLoading.value) {
                          return Center(
                            child: Padding(
                              padding: EdgeInsets.all(60.0),
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: AppColors.primaryAccent,
                              ),
                            ),
                          );
                        }

                        if (controller.demographicQuestions.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(40.0),
                              child: Text(
                                'No demographic questions found',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ),
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GuestPortalBanner(
                              isPhone: isPhone,
                              title: 'Demographics',
                              subtitle:
                                  'Update your profile details for this invitation.',
                              chipLabel: 'Edit Responses',
                              chipIcon: Icons.edit_note_rounded,
                            ),
                            const SizedBox(height: 16),

                            // Info card
                            _buildInfoCard(),
                            const SizedBox(height: 14),

                            // Questions list
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: ColoredBox(
                                color: gfBackground,
                                child: Column(
                                  children: [
                                    for (int idx = 0;
                                        idx <
                                            controller
                                                .demographicQuestions.length;
                                        idx++)
                                      Builder(
                                        builder: (context) {
                                          final question = controller
                                              .demographicQuestions[idx];
                                          // Create key only once per question
                                          _questionKeys.putIfAbsent(
                                              question.questionId,
                                              () => GlobalKey());
                                          final questionKey = _questionKeys[
                                              question.questionId]!;

                                          return Padding(
                                            key: ValueKey(
                                                'q_${question.questionId}'),
                                            padding: const EdgeInsets.only(
                                                bottom: 12),
                                            child: KeyedSubtree(
                                              key: questionKey,
                                              child: Obx(() =>
                                                  DemographicQuestionCard(
                                                    key: ValueKey(
                                                        'card_${question.questionId}'),
                                                    question: question,
                                                    isActive: controller
                                                            .activeQuestionId
                                                            .value ==
                                                        question.questionId,
                                                    answer: controller
                                                            .formAnswers[
                                                        question.questionId],
                                                    textController: controller
                                                        .getTextController(
                                                            question
                                                                .questionId),
                                                    freeTextCtrls: controller
                                                        .freeTextControllers,
                                                    onTap: () => controller
                                                        .setActiveQuestion(
                                                            question
                                                                .questionId),
                                                    onAnswerChanged: (answer) {
                                                      controller.updateAnswer(
                                                          question.questionId,
                                                          answer);
                                                    },
                                                    getFreeTextController:
                                                        controller
                                                            .getFreeTextController,
                                                    showValidation: controller
                                                        .showValidation.value,
                                                    validationError: controller
                                                            .validationErrors[
                                                        question.questionId],
                                                  )),
                                            ),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Action buttons
                            _buildActionButtons(context),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Submitting overlay
        Obx(() {
          if (!controller.isSaving.value) return const SizedBox.shrink();
          return Positioned.fill(
            child: Container(
              color: AppColors.surfaceCard.withValues(alpha: 0.35),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.primaryAccent,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildInfoCard() {
    return Card(
      color: Colors.white,
      elevation: 3,
      shadowColor: AppColors.black.withValues(alpha: 0.08),
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 6,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryAccent],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update Your Information',
                  style: GoogleFonts.poppins(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Please review and update your responses below. Fields marked with * are required.',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Obx(() => SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed:
                    controller.isSaving.value ? null : () => context.pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.secondary,
                  elevation: 2,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: AppColors.borderSubtle),
                  ),
                  textStyle: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Cancel'),
              ),
            )),
        const SizedBox(width: 12),
        Obx(() => SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: controller.isSaving.value
                    ? null
                    : () async {
                        final success = await controller.saveResponses();
                        if (context.mounted && success) {
                          snackbarController.showSuccessMessage(
                              'Demographics saved successfully');
                          // Use GoRouter's context.pop() instead of Navigator
                          if (context.mounted) {
                            context.pop();
                          }
                        } else if (context.mounted) {
                          snackbarController.showErrorMessage(
                              'Please answer all required questions');
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryAccent,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: controller.isSaving.value
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save Changes'),
              ),
            )),
      ],
    );
  }
}
