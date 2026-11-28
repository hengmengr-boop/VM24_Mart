import 'package:flutter/material.dart';

class MomoAiMessage {
  MomoAiMessage({required this.role, required this.text});
  final String role; // 'user' or 'assistant'
  String text;
}

void showMomoAiDialog(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _MomoAiSheet(),
  );
}

class _MomoAiSheet extends StatefulWidget {
  const _MomoAiSheet();

  @override
  State<_MomoAiSheet> createState() => _MomoAiSheetState();
}

class _MomoAiSheetState extends State<_MomoAiSheet> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _typing = false;

  final List<MomoAiMessage> _messages = [
    MomoAiMessage(
      role: 'assistant',
      text: 'សួស្តី! 👋 ខ្ញុំឈ្មោះ **MOMO** ជាជំនួយការ AI របស់ **VM24 Online Mart**! តើអ្នកកំពុងស្វែងរកផលិតផល ឬប្រូម៉ូសិនអ្វីដែរ?',
    ),
  ];

  final List<String> _quickPrompts = [
    'Recommend items under \$50',
    'Best shoes and bags in stock?',
    'How do I use VM24 promo & delivery?',
    'ណែនាំផលិតផលលក់ដាច់ និង Size',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send(String text) async {
    if (text.trim().isEmpty || _typing) return;
    final query = text.trim();
    _controller.clear();

    setState(() {
      _messages.add(MomoAiMessage(role: 'user', text: query));
      _typing = true;
    });
    _scrollToBottom();

    await Future.delayed(const Duration(milliseconds: 900));

    String reply;
    final q = query.toLowerCase();
    if (q.contains('promo') || q.contains('code') || q.contains('discount') || q.contains('delivery') || q.contains('ship') || q.contains('ដឹក')) {
      reply = 'ប្រើកូដ **`VM24`** ឬ **`WELCOME10`** នៅផ្ទាំង Cart ដើម្បីទទួលបាន **10% OFF** ភ្លាមៗ! លើសពីនេះ ការបញ្ជាទិញចាប់ពី **\$100.00** ឡើងទៅនឹងទទួលបាន **FREE Delivery** (ក្រោម \$100 គិត \$2.50)។';
    } else if (q.contains('size') || q.contains('fit') || q.contains('ខ្នាត')) {
      reply = 'សម្រាប់សម្លៀកបំពាក់នៅ **VM24 Online Mart** មាន Size S, M, L, XL (S: 45-52kg, M: 53-60kg, L: 61-68kg)។ អ្នកអាចចុចលើទំនិញដើម្បីជ្រើសរើស Color និង Size មុនពេល Add to Cart។';
    } else if (q.contains('50') || q.contains('cheap') || q.contains('budget') || q.contains('under') || q.contains('ថោក')) {
      reply = 'ផលិតផលក្រោម \$50 ដែលណែនាំ៖\n• **Structured Leather Tote** (\$48.00)\n• **Minimalist Crossbody Bag** (\$29.00)\n• **Relaxed Linen Overshirt** (\$34.00)';
    } else {
      reply = 'ខ្ញុំបានពិនិត្យបញ្ជីទំនិញនៅ **VM24 Online Mart** ហើយ! សាកសួរខ្ញុំបន្ថែមអំពី **ទំនិញក្រោម \$50**, **Size**, ឬ **កូដបញ្ចុះតម្លៃ VM24** បានគ្រប់ពេលណា!';
    }

    if (!mounted) return;
    setState(() {
      _messages.add(MomoAiMessage(role: 'assistant', text: reply));
      _typing = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);

    return Container(
      height: size.height * 0.8,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF143D2B), Color(0xFF246340)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC7F36A),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Text('MM', style: TextStyle(color: Color(0xFF143D2B), fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('MOMO • VM24 AI Assistant', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('Friendly shopping & style helper', style: TextStyle(color: Color(0xFFDCF2E3), fontSize: 11)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Quick Prompts
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final p in _quickPrompts)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionButtonChip(label: p, onPressed: () => _send(p)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_typing ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length) {
                  return const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          CircleAvatar(radius: 14, backgroundColor: Color(0xFFDCF2E3), child: Text('AI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
                          SizedBox(width: 8),
                          SizedBox(width: 40, child: LinearProgressIndicator()),
                        ],
                      ),
                    ),
                  );
                }
                final m = _messages[index];
                final isUser = m.role == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(maxWidth: size.width * 0.75),
                    decoration: BoxDecoration(
                      color: isUser ? const Color(0xFF143D2B) : const Color(0xFFF7F8F2),
                      borderRadius: BorderRadius.circular(18).copyWith(
                        bottomRight: isUser ? const Radius.circular(4) : null,
                        bottomLeft: !isUser ? const Radius.circular(4) : null,
                      ),
                    ),
                    child: Text(
                      m.text,
                      style: TextStyle(color: isUser ? Colors.white : theme.colorScheme.onSurface, fontSize: 13, height: 1.3),
                    ),
                  ),
                );
              },
            ),
          ),

          // Input Bar
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      decoration: InputDecoration(
                        hintText: 'Ask MOMO about products, prices, sizes...',
                        filled: true,
                        fillColor: const Color(0xFFF7F8F2),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _send(_controller.text),
                    icon: const Icon(Icons.send_rounded),
                    style: IconButton.styleFrom(backgroundColor: const Color(0xFF143D2B)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ActionButtonChip extends StatelessWidget {
  const ActionButtonChip({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      backgroundColor: const Color(0xFFDCF2E3),
      side: BorderSide.none,
      onPressed: onPressed,
    );
  }
}
