import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trax_guest_portal/features/guest/guest_feed_page/widgets/attachment_chip.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/models/message.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/utils/enums/attachment_type.dart';

class MessageBubble extends StatefulWidget {
  final Message message;
  final bool isOwnMessage;
  final Future<void> Function(String messageId)? onDeleteMessage;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isOwnMessage,
    this.onDeleteMessage,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  String _formatTimestamp(DateTime? timestamp) {
    if (timestamp == null) return '';

    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d, yyyy').format(timestamp);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = ScreenSize.isPhone(context);
    final avatarSize = isPhone ? 34.0 : 38.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxBubbleWidth = constraints.maxWidth * (isPhone ? 0.8 : 0.68);

        return Padding(
          padding: EdgeInsets.symmetric(vertical: isPhone ? 2 : 3),
          child: widget.isOwnMessage
              ? _buildOwnMessage(context, avatarSize, maxBubbleWidth, isPhone)
              : _buildOtherMessage(
                  context,
                  avatarSize,
                  maxBubbleWidth,
                  isPhone,
                ),
        );
      },
    );
  }

  Widget _buildOtherMessage(
    BuildContext context,
    double avatarSize,
    double maxBubbleWidth,
    bool isPhone,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _buildAvatar(avatarSize),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMetaRow(isOwn: false),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                  child: _buildBubble(isOwn: false, isPhone: isPhone),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOwnMessage(
    BuildContext context,
    double avatarSize,
    double maxBubbleWidth,
    bool isPhone,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildMetaRow(isOwn: true),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                  child: GestureDetector(
                    onLongPress: () => _showDeleteConfirmation(context),
                    child: _buildBubble(isOwn: true, isPhone: isPhone),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _buildAvatar(avatarSize),
      ],
    );
  }

  Widget _buildMetaRow({required bool isOwn}) {
    final textColor =
        widget.message.isHost ? AppColors.primaryAccent : AppColors.secondary;

    final metaChildren = <Widget>[
      if (!isOwn && widget.message.isHost) ...[
        _buildHostBadge(),
        const SizedBox(width: 8),
      ],
      Text(
        widget.message.userName,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
      const SizedBox(width: 8),
      Text(
        _formatTimestamp(widget.message.createdAt),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
      ),
      if (isOwn && widget.message.isHost) ...[
        const SizedBox(width: 8),
        _buildHostBadge(),
      ],
    ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: isOwn ? metaChildren.reversed.toList() : metaChildren,
    );
  }

  Widget _buildHostBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryAccent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Host',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryAccent,
        ),
      ),
    );
  }

  Widget _buildBubble({required bool isOwn, required bool isPhone}) {
    final isHostHighlight = widget.message.isHost && !isOwn;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? 14 : 16,
        vertical: isPhone ? 11 : 12,
      ),
      decoration: BoxDecoration(
        gradient: isOwn
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryAccent,
                  const Color(0xFF2F6AF6),
                ],
              )
            : null,
        color: isOwn
            ? null
            : (isHostHighlight ? const Color(0xFFF4F8FF) : Colors.white),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(isOwn ? 22 : 8),
          topRight: Radius.circular(isOwn ? 8 : 22),
          bottomLeft: const Radius.circular(22),
          bottomRight: const Radius.circular(22),
        ),
        border: isOwn
            ? null
            : Border.all(
                color: isHostHighlight
                    ? AppColors.primaryAccent.withValues(alpha: 0.18)
                    : AppColors.borderSubtle.withValues(alpha: 0.9),
              ),
        boxShadow: [
          BoxShadow(
            color: isOwn
                ? AppColors.primaryAccent.withValues(alpha: 0.18)
                : AppColors.black.withValues(alpha: 0.04),
            blurRadius: isOwn ? 16 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message.text.isNotEmpty)
            Text(
              widget.message.text,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: isOwn ? Colors.white : AppColors.primary,
                height: 1.42,
              ),
            ),
          if (widget.message.attachments.isNotEmpty) ...[
            if (widget.message.text.isNotEmpty) const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.message.attachments.map((attachment) {
                return AttachmentChip(
                  fileName: attachment.name,
                  type: attachment.type.displayName,
                  attachmentUrl: attachment.url,
                  attachmentType: attachment.type,
                  isOwnMessage: isOwn,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAvatar(double avatarSize) {
    return Container(
      width: avatarSize,
      height: avatarSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryAccent.withValues(alpha: 0.14),
            AppColors.primaryAccent.withValues(alpha: 0.06),
          ],
        ),
      ),
      child: CircleAvatar(
        radius: avatarSize / 2,
        backgroundColor: Colors.transparent,
        backgroundImage: widget.message.userPhoto != null
            ? NetworkImage(widget.message.userPhoto!)
            : null,
        child: widget.message.userPhoto == null
            ? Icon(
                Icons.person_rounded,
                size: avatarSize / 2,
                color: AppColors.primaryAccent,
              )
            : null,
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Delete Message',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        content: Text(
          'Are you sure you want to delete this message? This action cannot be undone.',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.secondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _deleteMessage();
            },
            child: Text(
              'Delete',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.inputError,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteMessage() {
    if (widget.message.messageId == null) return;
    widget.onDeleteMessage?.call(widget.message.messageId!);
  }
}
