import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:trax_guest_portal/features/guest/guest_feed_page/widgets/message_input_buttons.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class MessageInputBar extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final Function(String text) onSendMessage;
  final Function()? onAttachFile;
  final Function(int index)? onRemoveFile;
  final bool isEnabled;
  final bool isSending;
  final String? hintText;
  final List<String>? selectedFileNames;
  final List<String>? selectedFileTypes;
  final List<PlatformFile>? selectedFiles;

  const MessageInputBar({
    super.key,
    this.controller,
    this.focusNode,
    required this.onSendMessage,
    this.onAttachFile,
    this.onRemoveFile,
    this.isEnabled = true,
    this.isSending = false,
    this.hintText,
    this.selectedFileNames,
    this.selectedFileTypes,
    this.selectedFiles,
  });

  @override
  State<MessageInputBar> createState() => _MessageInputBarState();
}

class _MessageInputBarState extends State<MessageInputBar> {
  late TextEditingController _messageController;
  late FocusNode _focusNode;
  bool _hasText = false;
  bool _controllerOwned = false;
  bool _focusNodeOwned = false;

  @override
  void initState() {
    super.initState();

    if (widget.controller != null) {
      _messageController = widget.controller!;
    } else {
      _messageController = TextEditingController();
      _controllerOwned = true;
    }

    if (widget.focusNode != null) {
      _focusNode = widget.focusNode!;
    } else {
      _focusNode = FocusNode();
      _focusNodeOwned = true;
    }

    _messageController.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _messageController.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);

    if (_controllerOwned) _messageController.dispose();
    if (_focusNodeOwned) _focusNode.dispose();

    super.dispose();
  }

  void _onTextChanged() {
    final hasText = _messageController.text.trim().isNotEmpty;
    if (_hasText != hasText) {
      setState(() {
        _hasText = hasText;
      });
    }
  }

  void _onFocusChanged() {
    setState(() {});
  }

  void _handleSendMessage() {
    final text = _messageController.text.trim();
    final hasFiles = widget.selectedFileNames != null &&
        widget.selectedFileNames!.isNotEmpty;

    if ((text.isNotEmpty || hasFiles) && widget.isEnabled) {
      widget.onSendMessage(text);
      _messageController.clear();
      _focusNode.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = ScreenSize.isPhone(context);
    final hasFiles = widget.selectedFileNames != null &&
        widget.selectedFileNames!.isNotEmpty;

    return Container(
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
      padding: EdgeInsets.fromLTRB(
        isPhone ? 14 : 18,
        isPhone ? 14 : 18,
        isPhone ? 14 : 18,
        isPhone ? 14 : 16,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasFiles) ...[
              Text(
                'Attachments',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 10),
              _buildSelectedFilesWrap(context, isPhone),
              const SizedBox(height: 14),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (widget.onAttachFile != null) ...[
                  AttachButton(
                    onPressed: widget.isEnabled ? widget.onAttachFile : null,
                    isPhone: isPhone,
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: _focusNode.hasFocus
                            ? AppColors.primaryAccent.withValues(alpha: 0.5)
                            : AppColors.borderSubtle.withValues(alpha: 0.9),
                        width: _focusNode.hasFocus ? 2.0 : 1.8,
                      ),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: isPhone ? 16 : 18,
                      vertical: isPhone ? 3 : 4,
                    ),
                    child: Center(
                      child: TextField(
                        controller: _messageController,
                        focusNode: _focusNode,
                        enabled: widget.isEnabled,
                        minLines: 1,
                        maxLines: 4,
                        textAlignVertical: TextAlignVertical.center,
                        textCapitalization: TextCapitalization.sentences,
                        keyboardType: TextInputType.multiline,
                        style: TextStyle(
                          fontSize: isPhone ? 14.5 : 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primary,
                          height: 1.1,
                        ),
                        strutStyle: StrutStyle(
                          fontSize: isPhone ? 14.5 : 15,
                          height: 1.1,
                          forceStrutHeight: true,
                        ),
                        decoration: InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          fillColor: Colors.transparent,
                          hintText: widget.hintText ?? 'Write a message...',
                          hintStyle: TextStyle(
                            fontSize: isPhone ? 14.5 : 15,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                widget.isSending
                    ? Container(
                        width: isPhone ? 46 : 50,
                        height: isPhone ? 46 : 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF4A7BFF),
                              Color(0xFF2F6AF6),
                            ],
                          ),
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      )
                    : SendButton(
                        onPressed: (_hasText || hasFiles) && widget.isEnabled
                            ? _handleSendMessage
                            : null,
                        isPhone: isPhone,
                      ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedFilesWrap(BuildContext context, bool isPhone) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: List.generate(
        widget.selectedFileNames!.length,
        (index) => _buildSelectedFileCard(isPhone, index),
      ),
    );
  }

  Widget _buildSelectedFileCard(bool isPhone, int index) {
    final fileName = widget.selectedFileNames![index];
    final fileType = widget.selectedFileTypes![index];
    final isPdf = fileType == 'pdf';
    final isImage = fileType == 'image';

    return InkWell(
      onTap: isImage &&
              widget.selectedFiles != null &&
              index < widget.selectedFiles!.length
          ? () => _showImagePreview(context, widget.selectedFiles![index])
          : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: BoxConstraints(maxWidth: isPhone ? 240 : 280),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.primaryAccent.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: isPhone ? 42 : 46,
              height: isPhone ? 42 : 46,
              decoration: BoxDecoration(
                color: AppColors.primaryAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: isPdf
                    ? Icon(
                        Icons.picture_as_pdf_rounded,
                        size: isPhone ? 22 : 24,
                        color: AppColors.primaryAccent,
                      )
                    : isImage &&
                            widget.selectedFiles != null &&
                            index < widget.selectedFiles!.length
                        ? _buildThumbnail(widget.selectedFiles![index])
                        : Icon(
                            Icons.image_outlined,
                            size: isPhone ? 22 : 24,
                            color: AppColors.primaryAccent,
                          ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isPhone ? 14 : 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isPdf
                        ? 'PDF document'
                        : isImage
                            ? 'Tap to preview'
                            : 'Image attachment',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: isImage
                          ? AppColors.primaryAccent
                          : AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.onRemoveFile != null) ...[
              const SizedBox(width: 8),
              InkWell(
                onTap:
                    widget.isEnabled ? () => widget.onRemoveFile!(index) : null,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.borderSubtle.withValues(alpha: 0.9),
                    ),
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showImagePreview(BuildContext context, PlatformFile file) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: _buildImageWidget(file),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: IconButton(
                icon: Icon(Icons.close, color: AppColors.white, size: 32),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageWidget(PlatformFile file) {
    if (kIsWeb) {
      if (file.bytes != null) {
        return Image.memory(
          file.bytes!,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
        );
      }
    } else if (file.path != null) {
      return Image.file(
        File(file.path!),
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
      );
    }

    return _buildErrorWidget();
  }

  Widget _buildThumbnail(PlatformFile file) {
    if (kIsWeb) {
      if (file.bytes != null) {
        return Image.memory(
          file.bytes!,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.image_outlined,
            size: 20,
            color: AppColors.primaryAccent,
          ),
        );
      }
    } else if (file.path != null) {
      return Image.file(
        File(file.path!),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Icon(
          Icons.image_outlined,
          size: 20,
          color: AppColors.primaryAccent,
        ),
      );
    }

    return Icon(
      Icons.image_outlined,
      size: 20,
      color: AppColors.primaryAccent,
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            color: AppColors.white,
            size: 48,
          ),
          const SizedBox(height: 16),
          const Text(
            'Failed to load image',
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
