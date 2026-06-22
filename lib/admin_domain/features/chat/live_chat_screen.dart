import 'package:flutter/material.dart';
import '../../../../core/supabase_config.dart';
import '../../core/theme.dart';

class LiveChatScreen extends StatefulWidget {
  const LiveChatScreen({super.key});

  @override
  State<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends State<LiveChatScreen> {
  List<Map<String, dynamic>> _patients = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    try {
      final res = await SupabaseConfig.client
          .from('appointments')
          .select('patient_id, patient_name')
          .not('patient_id', 'is', null);

      final uniquePatients = <String, Map<String, dynamic>>{};
      for (var row in res as List) {
        final pId = row['patient_id'].toString();
        final pName = row['patient_name']?.toString().trim() ?? '';

        if (!uniquePatients.containsKey(pId)) {
          uniquePatients[pId] = {
            'id': pId,
            'name': pName.isNotEmpty ? pName : 'Unknown Patient',
          };
        }
      }

      if (mounted) {
        setState(() {
          _patients = uniquePatients.values.toList();
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Inbox Error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.themeModeNotifier,
        builder: (context, _, __) {
          return Scaffold(
            backgroundColor: AppTheme.bgPage,
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                    child: Row(
                      children: [
                        Text('Live Patient Support', style: AppText.h2.copyWith(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _patients.isEmpty
                        ? Center(child: Text('No patient records found.', style: AppText.bodyMd))
                        : ListView.builder(
                      itemCount: _patients.length,
                      itemBuilder: (context, i) {
                        final p = _patients[i];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primary.withOpacity(0.1),
                            child: Icon(Icons.person_rounded, color: AppTheme.primary),
                          ),
                          title: Text(p['name'], style: AppText.titleSm),
                          subtitle: Text('Tap to open live chat', style: TextStyle(fontSize: 12, color: AppTheme.textHint)),
                          trailing: Icon(Icons.chevron_right_rounded, color: AppTheme.textHint),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => LiveChatRoom(
                                  opponentId: p['id'],
                                  opponentName: p['name'],
                                ),
                              ),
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
    );
  }
}

class LiveChatRoom extends StatefulWidget {
  final String opponentId;
  final String opponentName;

  const LiveChatRoom({super.key, required this.opponentId, required this.opponentName});

  @override
  State<LiveChatRoom> createState() => _LiveChatRoomState();
}

class _LiveChatRoomState extends State<LiveChatRoom> {
  final TextEditingController _msgCtrl = TextEditingController();
  final String myId = SupabaseConfig.auth.currentUser!.id;
  late final Stream<List<Map<String, dynamic>>> _messagesStream;

  @override
  void initState() {
    super.initState();
    _messagesStream = SupabaseConfig.client
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: true);
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();

    try {
      await SupabaseConfig.client.from('messages').insert({
        'sender_id': myId,
        'receiver_id': widget.opponentId,
        'content': text,
      });
    } catch (e) {
      debugPrint('Chat Send Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
        valueListenable: AppTheme.themeModeNotifier,
        builder: (context, currentMode, _) {
          final isDark = currentMode == ThemeMode.dark;

          return Scaffold(
            backgroundColor: AppTheme.bgPage,
            appBar: AppBar(
              title: Text(widget.opponentName, style: AppText.h3),
              backgroundColor: AppTheme.bgCard,
              iconTheme: IconThemeData(color: AppTheme.textPrimary),
              elevation: 1,
              shadowColor: isDark ? Colors.black45 : Colors.grey.shade200,
            ),
            body: Column(
              children: [
                Expanded(
                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _messagesStream,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                      final messages = snapshot.data!.where((m) =>
                      (m['sender_id'] == myId && m['receiver_id'] == widget.opponentId) ||
                          (m['sender_id'] == widget.opponentId && m['receiver_id'] == myId)
                      ).toList();

                      if (messages.isEmpty) {
                        return Center(child: Text('Start the conversation!', style: AppText.bodyMd));
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, i) {
                          final msg = messages[i];
                          final isMe = msg['sender_id'] == myId;

                          return Align(
                            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: isMe ? AppTheme.primary : (isDark ? AppTheme.bgInput : Colors.grey.shade200),
                                borderRadius: BorderRadius.circular(16).copyWith(
                                  bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
                                  bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(0),
                                ),
                              ),
                              child: Text(
                                msg['content'],
                                style: TextStyle(
                                  color: isMe ? Colors.white : AppTheme.textPrimary,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                Container(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCard,
                    border: Border(top: BorderSide(color: AppTheme.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _msgCtrl,
                          style: TextStyle(color: AppTheme.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            hintStyle: TextStyle(color: AppTheme.textHint),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            filled: true,
                            fillColor: AppTheme.bgInput,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _sendMessage,
                        child: CircleAvatar(
                          backgroundColor: AppTheme.primary,
                          radius: 24,
                          child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          );
        }
    );
  }
}