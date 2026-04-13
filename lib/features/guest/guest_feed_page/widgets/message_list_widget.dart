import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trax_guest_portal/features/guest/guest_feed_page/widgets/message_bubble.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/models/message.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class MessageListWidget extends StatelessWidget {
  final RxList<Message> messages;
  final ScrollController? scrollController;
  final RxBool isLoading;
  final RxBool isLoadingMore;
  final bool Function(String userId) isMyMessage;
  final Future<void> Function(String messageId)? onDeleteMessage;

  const MessageListWidget({
    super.key,
    required this.messages,
    this.scrollController,
    required this.isLoading,
    required this.isLoadingMore,
    required this.isMyMessage,
    this.onDeleteMessage,
  });

  @override
  Widget build(BuildContext context) {
    final isPhone = ScreenSize.isPhone(context);

    return Obx(() {
      if (isLoading.value && messages.isEmpty) {
        return Center(
          child: CircularProgressIndicator(
            color: AppColors.primaryAccent,
          ),
        );
      }

      if (messages.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: isPhone ? 88 : 104,
                  height: isPhone ? 88 : 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primaryAccent.withValues(alpha: 0.16),
                        AppColors.primaryAccent.withValues(alpha: 0.06),
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.primaryAccent.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: isPhone ? 38 : 44,
                    color: AppColors.primaryAccent,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'No messages yet',
                  style: TextStyle(
                    fontSize: isPhone ? 24 : 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Text(
                    'Start the conversation and this chat will update in real time for everyone at the event.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return ListView.separated(
        controller: scrollController,
        reverse: true,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          isPhone ? 14 : 24,
          isPhone ? 16 : 22,
          isPhone ? 14 : 24,
          isPhone ? 18 : 24,
        ),
        itemCount: messages.length + 1,
        separatorBuilder: (context, index) {
          if (index == messages.length) return const SizedBox.shrink();
          return SizedBox(height: isPhone ? 10 : 12);
        },
        itemBuilder: (context, index) {
          if (index == messages.length) {
            return Obx(() {
              if (!isLoadingMore.value) return const SizedBox.shrink();

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.borderSubtle.withValues(alpha: 0.9),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryAccent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Loading older messages...',
                          style: TextStyle(
                            color: AppColors.secondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            });
          }

          final message = messages[index];
          return MessageBubble(
            message: message,
            isOwnMessage: isMyMessage(message.userId),
            onDeleteMessage: onDeleteMessage,
          );
        },
      );
    });
  }
}
