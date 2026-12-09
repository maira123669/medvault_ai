import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/ai_service.dart';
import '../../core/services/ocr_service.dart';
import '../../core/widgets/app_logo.dart';

class AIAssistantScreen extends StatefulWidget {
  final String? initialReportContext;

  const AIAssistantScreen({super.key, this.initialReportContext});

  @override
  State<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends State<AIAssistantScreen>
    with SingleTickerProviderStateMixin {
  final AIService _aiService = AIService();
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];

  final Uuid _uuid = const Uuid();

  bool _isThinking = false;
  File? _attachedImage;
  late AnimationController _sparkleController;

  static const String _historyStorageKey = 'medvault_ai_chat_history';

  final List<Map<String, dynamic>> _suggestions = [
    {
      'title': 'Explain my CBC report',
      'icon': Icons.biotech_rounded,
    },
    {
      'title': 'What is HbA1c blood sugar?',
      'icon': Icons.bloodtype_outlined,
    },
    {
      'title': 'Explain cholesterol levels',
      'icon': Icons.favorite_outline_rounded,
    },
    {
      'title': 'What questions to ask my doctor?',
      'icon': Icons.help_outline_rounded,
    },
  ];

  @override
  void initState() {
    super.initState();

    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _loadChatHistory();

  }

  @override
  void dispose() {
    _sparkleController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }


  // CHAT HISTORY PERSISTENCE

  Future<void> _loadChatHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedHistory = prefs.getString(_historyStorageKey);

      if (savedHistory != null && savedHistory.trim().isNotEmpty) {
        final decoded = jsonDecode(savedHistory);
        if (decoded is List) {
          _messages
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map((item) => ChatMessage.fromJson(
                Map<String, dynamic>.from(item),
              )),
            );
        }
      }
    } catch (e) {
      debugPrint('Error loading chat history: $e');
      _messages.clear();
    }

    if (!mounted) return;

    if (_messages.isEmpty) {
      _addWelcomeMessage();
    }

    setState(() {});
    _scrollToBottom();

    final reportContext = widget.initialReportContext;
    if (reportContext != null && reportContext.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isThinking) {
          _sendMessage('Please explain this medical report in simple language.');
        }
      });
    }
  }

  Future<void> _saveChatHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyList = _messages.map((message) => message.toJson()).toList();
      await prefs.setString(_historyStorageKey, jsonEncode(historyList));
    } catch (e) {
      debugPrint('Error saving chat history: $e');
    }
  }

  Future<void> _sendMessage([String? suggestedMessage]) async {
    final cleanMessage = (suggestedMessage ?? _messageController.text).trim();
    final attachedFile = _attachedImage;

    if ((cleanMessage.isEmpty && attachedFile == null) || _isThinking) {
      return;
    }

    final effectivePrompt = cleanMessage.isNotEmpty
        ? cleanMessage
        : 'Please explain the medical information in this attached report.';

    _messageController.clear();

    final userMessage = ChatMessage(
      id: _uuid.v4(),
      text: effectivePrompt,
      isUser: true,
      timestamp: DateTime.now(),
      imagePath: attachedFile?.path,
    );

    setState(() {
      _isThinking = true;
      _attachedImage = null;
      _messages.add(userMessage);
    });

    await _saveChatHistory();
    _scrollToBottom();

    try {
      String? imageOcrContext;

      // OCR runs on the phone. The AI receives extracted text, not the raw image.
      if (attachedFile != null) {
        if (!await attachedFile.exists()) {
          throw const _ImageOcrException(
            'The selected image is no longer available. Please attach it again.',
          );
        }

        try {
          final extractedText =
          await OcrService.extractTextFromImage(attachedFile.path);

          if (extractedText.trim().isEmpty) {
            throw const _ImageOcrException(
              'No readable text was found in this image.',
            );
          }

          imageOcrContext = '''
<REPORT_OCR_TEXT>
${extractedText.trim()}
</REPORT_OCR_TEXT>
''';
        } on _ImageOcrException {
          rethrow;
        } catch (e) {
          debugPrint('MedVault AI OCR error: $e');
          throw const _ImageOcrException(
            'I could not read this image. Please try a clearer, well-lit report photo.',
          );
        }
      }

      final existingContext = widget.initialReportContext?.trim() ?? '';
      final combinedContext = [
        if (existingContext.isNotEmpty) existingContext,
        if (imageOcrContext != null) imageOcrContext,
      ].join('\n\n');

      // AIService uses online Qwen when available and the built-in offline engine as fallback.
      final response = await _aiService.askAI(
        effectivePrompt,
        reportContext: combinedContext.isEmpty ? null : combinedContext,
      );

      if (!mounted) return;

      setState(() {
        _messages.add(
          ChatMessage(
            id: _uuid.v4(),
            text: response.trim().isEmpty
                ? 'I could not prepare a response. Please try asking in a different way.'
                : response.trim(),
            isUser: false,
            timestamp: DateTime.now(),
          ),
        );
      });
      await _saveChatHistory();
    } on _ImageOcrException catch (error) {
      if (!mounted) return;

      setState(() {
        _messages.add(
          ChatMessage(
            id: _uuid.v4(),
            text: error.message,
            isUser: false,
            timestamp: DateTime.now(),
          ),
        );
      });
      await _saveChatHistory();
    } catch (error) {
      if (!mounted) return;

      debugPrint('MedVault AI request error: $error');
      setState(() {
        _messages.add(
          ChatMessage(
            id: _uuid.v4(),
            text: 'I could not get an AI response right now. Please try again. '
                'If you are using the online assistant, check that the backend is running '
                'and your phone is connected to the same Wi-Fi network.',
            isUser: false,
            timestamp: DateTime.now(),
          ),
        );
      });
      await _saveChatHistory();
    } finally {
      if (mounted) {
        setState(() => _isThinking = false);
        _scrollToBottom();
      }
    }
  }

  void _addWelcomeMessage() {
    _messages.add(
      ChatMessage(
        id: _uuid.v4(),
        text:
        'Assalamu Alaikum! I am MedVault AI, your personal medical information assistant.\n\n'
            'I can help explain medical report terms and lab values such as CBC, HbA1c, and cholesterol. '
            'I can also help you prepare questions for your doctor.\n\n'
            'Attach a clear report photo using the image button, or type your question below.\n\n'
            'How can I help you today?',
        isUser: false,
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isThinking) return;

    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (picked == null || !mounted) return;

      final selectedFile = File(picked.path);
      if (!await selectedFile.exists()) {
        throw const FileSystemException('Selected image does not exist.');
      }

      setState(() => _attachedImage = selectedFile);
    } catch (e) {
      debugPrint('MedVault AI image picker error: $e');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not attach this image. Please try again.'),
        ),
      );
    }
  }

  void _showImageSourcePicker() {
    if (_isThinking) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Attach Report Image',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _pickImage(ImageSource.camera);
                        },
                        icon: const Icon(Icons.camera_alt_rounded, color: AppColors.teal),
                        label: const Text(
                          'Camera',
                          style: TextStyle(color: AppColors.dark, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _pickImage(ImageSource.gallery);
                        },
                        icon: const Icon(Icons.photo_library_rounded, color: AppColors.teal),
                        label: const Text(
                          'Gallery',
                          style: TextStyle(color: AppColors.dark, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  Future<void> _clearChat() async {
    if (_isThinking) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Clear Chat History?', style: TextStyle(color: AppColors.dark, fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to clear your saved AI conversation history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear History'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _messages.clear();
      _addWelcomeMessage();
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyStorageKey);

    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.initialReportContext != null &&
                widget.initialReportContext!.trim().isNotEmpty)
              _buildReportBanner(),
            Expanded(
              child: _messages.isEmpty ? _buildEmptyChat() : _buildChatList(),
            ),
            if (_attachedImage != null) _buildAttachedImagePreview(),
            if (_messages.length <= 1 && !_isThinking) _buildSuggestions(),
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 68,
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.darkTeal, AppColors.teal],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppColors.teal.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Center(
              child: MedVaultLogo(
                size: 26,
                showFrame: false,
                logoColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'MedVault AI',
                      style: TextStyle(
                        color: AppColors.dark,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.teal,
                      size: 15,
                    ),
                  ],
                ),
                SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.circle, size: 7, color: Color(0xFF10B981)),
                    SizedBox(width: 5),
                    Text(
                      'Medical Intelligence Assistant',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Clear history',
          onPressed: _clearChat,
          icon: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.pale,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.delete_sweep_outlined,
              color: AppColors.dark,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  Widget _buildReportBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.pale,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.description_rounded, color: AppColors.teal, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Report OCR context attached to this conversation.',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Icon(
            Icons.check_circle_rounded,
            color: AppColors.teal,
            size: 16,
          ),
        ],
      ),
    );
  }

  Widget _buildChatList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      itemCount: _messages.length + (_isThinking ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length) {
          return _buildThinkingIndicator();
        }

        return _buildMessageBubble(_messages[index]);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.isUser;
    final imagePath = message.imagePath;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        mainAxisAlignment:
        isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              height: 36,
              width: 36,
              margin: const EdgeInsets.only(right: 10, top: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.darkTeal, AppColors.teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.teal.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (imagePath != null && File(imagePath).existsSync()) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.65,
                      maxHeight: 200,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(
                        File(imagePath),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ],
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.78,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.teal : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(isUser ? 20 : 6),
                      bottomRight: Radius.circular(isUser ? 6 : 20),
                    ),
                    border: isUser ? null : Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.dark.withValues(
                          alpha: isUser ? 0.08 : 0.03,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: SelectableText(
                    message.text,
                    style: TextStyle(
                      color: isUser ? Colors.white : AppColors.dark,
                      fontSize: 14,
                      height: 1.55,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    _formatTime(message.timestamp),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildThinkingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(left: 46, bottom: 20),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.dark.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RotationTransition(
                turns: _sparkleController,
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.teal,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'MedVault AI is analyzing your question...',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyChat() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 90,
              width: 90,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.teal.withValues(alpha: 0.15),
                    AppColors.pale,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.teal.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 42,
                  color: AppColors.teal,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'MedVault AI Companion',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ask anything about your lab reports, medical terminology, '
                  'or attach a report photo to analyze with OCR.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachedImagePreview() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.teal),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(
              _attachedImage!,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Report Photo Attached',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'OCR will extract text from this image',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _attachedImage = null),
            icon: const Icon(Icons.close_rounded, color: AppColors.red, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Row(
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 14,
                  color: AppColors.teal,
                ),
                SizedBox(width: 5),
                Text(
                  'SUGGESTED PROMPTS',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _suggestions.map((item) {
                final title = item['title'] as String;
                final icon = item['icon'] as IconData;

                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: _isThinking ? null : () => _sendMessage(title),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.dark.withValues(alpha: 0.025),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(icon, size: 16, color: AppColors.teal),
                          const SizedBox(width: 8),
                          Text(
                            title,
                            style: const TextStyle(
                              color: AppColors.dark,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: AppColors.border),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.dark.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _isThinking ? null : _showImageSourcePicker,
                  tooltip: 'Attach report image',
                  icon: const Icon(
                    Icons.add_photo_alternate_rounded,
                    color: AppColors.teal,
                    size: 22,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    enabled: !_isThinking,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: const InputDecoration(
                      hintText:
                      'Ask MedVault AI about your health or report...',
                      hintStyle: TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 13,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Material(
                    color: AppColors.teal,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: _isThinking ? null : () => _sendMessage(),
                      customBorder: const CircleBorder(),
                      child: Container(
                        height: 38,
                        width: 38,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.arrow_upward_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 11,
                color: AppColors.muted,
              ),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  'MedVault AI provides educational health information. Consult a doctor for medical decisions.',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
} // IMPORTANT: closes _AIAssistantScreenState


class _ImageOcrException implements Exception {
  final String message;

  const _ImageOcrException(this.message);

  @override
  String toString() => message;
}


class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? imagePath;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.imagePath,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'isUser': isUser,
    'timestamp': timestamp.toIso8601String(),
    'imagePath': imagePath,
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      isUser: json['isUser'] == true,
      timestamp: DateTime.tryParse(
        json['timestamp']?.toString() ?? '',
      ) ??
          DateTime.now(),
      imagePath: json['imagePath']?.toString(),
    );
  }
}
