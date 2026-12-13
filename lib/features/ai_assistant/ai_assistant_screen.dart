import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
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
  AiMode _currentAiMode = AiMode.automatic;
  String _selectedLanguage = 'English';
  String? _activeChatId;

  late AnimationController _sparkleController;

  final List<Map<String, dynamic>> _suggestedPrompts = [
    {
      'title': 'Explain my recent blood test report',
      'icon': Icons.biotech_rounded,
    },
    {
      'title': 'What are normal HbA1c levels?',
      'icon': Icons.bloodtype_outlined,
    },
    {
      'title': 'How to interpret cholesterol results?',
      'icon': Icons.favorite_outline_rounded,
    },
    {'title': 'Questions to ask my doctor', 'icon': Icons.help_outline_rounded},
  ];

  User? get _user => FirebaseAuth.instance.currentUser;

  CollectionReference<Map<String, dynamic>>? get _chatsCollection {
    final uid = _user?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('ai_chats');
  }

  @override
  void initState() {
    super.initState();
    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _initChatSession();

    if (widget.initialReportContext != null &&
        widget.initialReportContext!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sendMessage(
          'Please explain this medical report in simple professional language.',
        );
      });
    }
  }

  @override
  void dispose() {
    _sparkleController.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initChatSession() async {
    _activeChatId ??= _uuid.v4();
    await _loadCloudMessages();
  }

  Future<void> _loadCloudMessages() async {
    final col = _chatsCollection;
    if (col == null || _activeChatId == null) {
      _addWelcomeMessage();
      return;
    }

    try {
      final doc = await col
          .doc(_activeChatId)
          .collection('messages')
          .orderBy('timestamp')
          .get();
      if (doc.docs.isNotEmpty) {
        setState(() {
          _messages.clear();
          for (final d in doc.docs) {
            _messages.add(ChatMessage.fromJson(d.data()));
          }
        });
        _scrollToBottom();
      } else {
        _addWelcomeMessage();
      }
    } catch (e) {
      debugPrint('Error loading chat messages from Firestore: $e');
      if (_messages.isEmpty) _addWelcomeMessage();
    }
  }

  Future<void> _saveMessageToCloud(ChatMessage msg) async {
    final col = _chatsCollection;
    if (col == null || _activeChatId == null) return;

    try {
      final firstText = _messages.isNotEmpty
          ? _messages.first.text
          : 'Health Consultation';
      final title = firstText.length > 30
          ? firstText.substring(0, 30)
          : firstText;

      await col.doc(_activeChatId).set({
        'updatedAt': FieldValue.serverTimestamp(),
        'title': title,
      }, SetOptions(merge: true));

      await col
          .doc(_activeChatId)
          .collection('messages')
          .doc(msg.id)
          .set(msg.toJson());
    } catch (e) {
      debugPrint('Error saving message to Firestore: $e');
    }
  }

  void _addWelcomeMessage() {
    if (_messages.isNotEmpty) return;
    final welcome = ChatMessage(
      id: _uuid.v4(),
      text:
          'Assalamu Alaikum! I am MedVault AI, your professional health intelligence companion.\n\n'
          'I can assist you in understanding laboratory reports (CBC, HbA1c, Lipid Profile), medical terminology, '
          'and preparing structured questions for your next physician consultation.\n\n'
          'You can also attach a photo of your medical report or prescription using the attachment button below!\n\n'
          'How can I help with your health today?',
      isUser: false,
      timestamp: DateTime.now(),
    );
    setState(() => _messages.add(welcome));
    _saveMessageToCloud(welcome);
  }

  Future<void> _createNewChat() async {
    setState(() {
      _activeChatId = _uuid.v4();
      _messages.clear();
      _attachedImage = null;
    });
    _addWelcomeMessage();
    Navigator.pop(context);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() => _attachedImage = File(picked.path));
      }
    } catch (e) {
      debugPrint('Image pick error: $e');
    }
  }

  void _showAttachmentSource() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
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
                  'Attach Medical Document',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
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
                        icon: const Icon(
                          Icons.camera_alt_rounded,
                          color: AppColors.teal,
                        ),
                        label: const Text(
                          'Camera',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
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
                        icon: const Icon(
                          Icons.photo_library_rounded,
                          color: AppColors.teal,
                        ),
                        label: const Text(
                          'Gallery',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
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

  Future<void> _sendMessage([String? suggestedText]) async {
    final text = (suggestedText ?? _messageController.text).trim();
    final image = _attachedImage;

    if ((text.isEmpty && image == null) || _isThinking) return;

    _messageController.clear();
    setState(() => _attachedImage = null);

    String? ocrText;
    if (image != null) {
      try {
        final extracted = await OcrService.extractTextFromImage(image.path);
        if (extracted.isNotEmpty) {
          ocrText = '<REPORT_OCR_TEXT>\n$extracted\n</REPORT_OCR_TEXT>';
        }
      } catch (e) {
        debugPrint('OCR error: $e');
      }
    }

    final prompt = text.isNotEmpty
        ? text
        : 'Please analyze this medical document image.';

    final languageInstruction = switch (_selectedLanguage) {
      'Urdu' => 'Urdu mein jawab dein. Sirf Urdu script istemal karein; Devanagari ya Roman Urdu nahi.',
      'Roman Urdu' => 'Roman Urdu mein jawab dein. Sirf Roman Urdu istemal karein; Urdu script ya Devanagari nahi.',
      _ => 'Please respond in simple English only.',
    };

    final aiPrompt = '$prompt\n\n$languageInstruction';

    final userMsg = ChatMessage(
      id: _uuid.v4(),
      text: prompt,
      isUser: true,
      timestamp: DateTime.now(),
      imagePath: image?.path,
    );

    setState(() {
      _messages.add(userMsg);
      _isThinking = true;
    });

    _saveMessageToCloud(userMsg);
    _scrollToBottom();

    try {
      final combinedContext = [
        if (widget.initialReportContext != null) widget.initialReportContext,
        if (ocrText != null) ocrText,
      ].join('\n\n');

      final reply = await _aiService.askAI(
        aiPrompt,
        reportContext: combinedContext.isEmpty ? null : combinedContext,
        mode: _currentAiMode,
      );

      if (!mounted) return;

      final aiMsg = ChatMessage(
        id: _uuid.v4(),
        text: reply.trim().isEmpty
            ? 'I could not generate a response. Please try again.'
            : reply.trim(),
        isUser: false,
        timestamp: DateTime.now(),
      );

      setState(() => _messages.add(aiMsg));
      _saveMessageToCloud(aiMsg);
    } catch (e) {
      if (!mounted) return;
      final errorMsg = ChatMessage(
        id: _uuid.v4(),
        text: 'MedVault AI encountered a connection issue. Please check your internet connection or local backend.',
        isUser: false,
        timestamp: DateTime.now(),
      );
      setState(() => _messages.add(errorMsg));
      _saveMessageToCloud(errorMsg);
    } finally {
      if (mounted) {
        setState(() => _isThinking = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _clearChatHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Clear Chat?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Are you sure you want to clear this conversation?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final col = _chatsCollection;
    if (col != null && _activeChatId != null) {
      try {
        final docs = await col.doc(_activeChatId).collection('messages').get();
        for (final d in docs.docs) {
          await d.reference.delete();
        }
      } catch (_) {}
    }

    setState(() {
      _messages.clear();
      _addWelcomeMessage();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      drawer: _buildSidebarDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.initialReportContext != null) _buildReportBanner(),
            _buildModeSelectorBar(),
            Expanded(
              child: _messages.isEmpty ? _buildEmptyState() : _buildChatList(),
            ),
            if (_attachedImage != null) _buildImagePreviewCard(),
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
      toolbarHeight: 66,
      title: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.darkTeal, AppColors.teal],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: MedVaultLogo(
                size: 24,
                showFrame: false,
                logoColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MedVault AI',
                style: TextStyle(
                  color: AppColors.dark,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Clinical Intelligence',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'New Chat',
          onPressed: _createNewChat,
          icon: const Icon(Icons.add_comment_outlined, color: AppColors.teal),
        ),
        IconButton(
          tooltip: 'Clear Chat',
          onPressed: _clearChatHistory,
          icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.muted),
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  Widget _buildSidebarDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.pale,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const MedVaultLogo(size: 32, logoColor: AppColors.teal),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MedVault AI',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.dark,
                        ),
                      ),
                      Text(
                        'Conversations Vault',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _createNewChat,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New Chat Session'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.teal,
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'PAST CONVERSATIONS',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _chatsCollection
                    ?.orderBy('updatedAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No past chat history',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();
                      final isSelected = doc.id == _activeChatId;

                      return ListTile(
                        selected: isSelected,
                        selectedTileColor: AppColors.pale,
                        leading: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: AppColors.teal,
                          size: 20,
                        ),
                        title: Text(
                          data['title'] ?? 'Health Consultation',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        onTap: () {
                          setState(() {
                            _activeChatId = doc.id;
                          });
                          Navigator.pop(context);
                          _loadCloudMessages();
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeSelectorBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: AppColors.teal,
              ),
              const SizedBox(width: 5),
              const Text(
                'AI Mode:',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SegmentedButton<AiMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: AiMode.automatic, label: Text('Auto')),
                    ButtonSegment(value: AiMode.online, label: Text('Online')),
                    ButtonSegment(
                      value: AiMode.offline,
                      label: Text('Offline'),
                    ),
                  ],
                  selected: {_currentAiMode},
                  onSelectionChanged: (val) =>
                      setState(() => _currentAiMode = val.first),
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 5),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(
                Icons.language_rounded,
                size: 17,
                color: AppColors.teal,
              ),
              const SizedBox(width: 7),
              const Text(
                'Response language:',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              const Spacer(),
              DropdownButton<String>(
                value: _selectedLanguage,
                underline: const SizedBox.shrink(),
                isDense: true,
                items: const [
                  DropdownMenuItem(value: 'English', child: Text('English')),
                  DropdownMenuItem(value: 'Urdu', child: Text('اردو')),
                  DropdownMenuItem(
                    value: 'Roman Urdu',
                    child: Text('Roman Urdu'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedLanguage = value);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportBanner() {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.pale,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.description_rounded, color: AppColors.teal, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Report OCR context attached to this AI consultation.',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Icon(Icons.check_circle_rounded, color: AppColors.teal, size: 16),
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
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              height: 34,
              width: 34,
              margin: const EdgeInsets.only(right: 10, top: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.darkTeal, AppColors.teal],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (imagePath != null && File(imagePath).existsSync()) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.65,
                      maxHeight: 180,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(File(imagePath), fit: BoxFit.cover),
                    ),
                  ),
                ],
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.8,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.teal : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 6),
                      bottomRight: Radius.circular(isUser ? 6 : 18),
                    ),
                    border: isUser ? null : Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.dark.withValues(
                          alpha: isUser ? 0.08 : 0.03,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: SelectableText(
                          message.text,
                          style: TextStyle(
                            color: isUser ? Colors.white : AppColors.dark,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ),
                      if (!isUser) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: message.text),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Copied to clipboard'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          child: const Icon(
                            Icons.copy_rounded,
                            size: 15,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThinkingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(left: 44, bottom: 20),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RotationTransition(
                turns: _sparkleController,
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.teal,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'MedVault AI is thinking...',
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

  Widget _buildEmptyState() {
    return const Center(
      child: Text(
        'How can I help with your health today?',
        style: TextStyle(
          color: AppColors.muted,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildImagePreviewCard() {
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
              width: 45,
              height: 45,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Report attached for AI analysis',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.dark,
              ),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _attachedImage = null),
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.red,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _suggestedPrompts.map((item) {
            final title = item['title'] as String;
            final icon = item['icon'] as IconData;

            return Container(
              margin: const EdgeInsets.only(right: 8),
              child: ActionChip(
                avatar: Icon(icon, size: 16, color: AppColors.teal),
                label: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                  ),
                ),
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.border),
                onPressed: _isThinking ? null : () => _sendMessage(title),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.dark.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: _isThinking ? null : _showAttachmentSource,
                  icon: const Icon(
                    Icons.add_photo_alternate_rounded,
                    color: AppColors.teal,
                    size: 22,
                  ),
                  tooltip: 'Attach report image',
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
                      hintText: 'How can I help with your health today?',
                      hintStyle: TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 13,
                      ),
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
        ],
      ),
    );
  }
}
