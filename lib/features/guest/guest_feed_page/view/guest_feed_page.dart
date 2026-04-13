import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/features/guest/guest_feed_page/controller/guest_feed_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_feed_page/widgets/message_input_bar.dart';
import 'package:trax_guest_portal/features/guest/guest_feed_page/widgets/message_list_widget.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/theme/app_font_poppins.dart';

class GuestFeedPage extends StatelessWidget {
  final String eventId;
  final String? eventName;

  const GuestFeedPage({
    super.key,
    required this.eventId,
    this.eventName,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<GuestFeedController>(tag: eventId)
        ? Get.find<GuestFeedController>(tag: eventId)
        : Get.put(GuestFeedController(eventId: eventId), tag: eventId);

    final isPhone = ScreenSize.isPhone(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBFF),
      body: PoppinsTheme(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF7FBFF),
                Color(0xFFF3F8FF),
                Color(0xFFF7FAFF),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isPhone ? 16 : 40,
                    isPhone ? 16 : 24,
                    isPhone ? 16 : 40,
                    isPhone ? 16 : 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeaderBanner(isPhone),
                      const SizedBox(height: 18),
                      _buildConversationSection(
                        context,
                        controller,
                        isPhone,
                      ),
                      const SizedBox(height: 16),
                      Obx(
                        () => MessageInputBar(
                          controller: controller.messageTextController,
                          focusNode: controller.messageFocusNode,
                          onSendMessage: (_) => controller.sendMessage(),
                          onAttachFile: controller.selectPhoto,
                          onRemoveFile: controller.removeFileAt,
                          isEnabled: !controller.isSending.value,
                          isSending: controller.isSending.value,
                          hintText: 'Write a message...',
                          selectedFileNames:
                              controller.selectedFileNames.toList(),
                          selectedFileTypes:
                              controller.selectedFileTypes.toList(),
                          selectedFiles: controller.selectedFiles.toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBanner(bool isPhone) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primary.withValues(alpha: 0.95),
            AppColors.primaryAccent,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isPhone ? 18 : 24,
          isPhone ? 18 : 22,
          isPhone ? 18 : 24,
          isPhone ? 18 : 22,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eventName ?? 'Event Feed',
              style: GoogleFonts.poppins(
                fontSize: isPhone ? 28 : 31,
                fontWeight: FontWeight.w800,
                color: AppColors.white,
                height: 1.08,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.white.withValues(alpha: 0.22),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.forum_outlined,
                    size: 15,
                    color: AppColors.white,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Live Feed',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationSection(
    BuildContext context,
    GuestFeedController controller,
    bool isPhone,
  ) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: EdgeInsets.all(isPhone ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionIcon(
                  const Color(0xFFEDEBFF),
                  const Color(0xFF4F46E5),
                  Icons.chat_bubble_outline_rounded,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Conversation',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Messages appear in real time so everyone can stay connected.',
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFDFEFF),
                      Color(0xFFF7FAFF),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AppColors.borderSubtle.withValues(alpha: 0.85),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: MessageListWidget(
                    messages: controller.messages,
                    scrollController: controller.scrollController,
                    isLoading: controller.isLoading,
                    isLoadingMore: controller.isLoadingMore,
                    isMyMessage: controller.isMyMessage,
                    onDeleteMessage: controller.deleteMessage,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionIcon(Color background, Color iconColor, IconData icon) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        color: iconColor,
        size: 24,
      ),
    );
  }
}
