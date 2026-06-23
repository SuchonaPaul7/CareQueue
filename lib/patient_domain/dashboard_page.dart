import 'patient_token_page.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart'; // ✅ Added GoRouter import
import 'dashboard_service.dart';
import 'profile_page.dart';
import 'home_tab_content.dart';
import 'patient_doctor_profile_screen.dart';
import 'patient_theme.dart';
import 'patient_widgets.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _currentIndex = 0;
  String? _pendingSpecialityFilterId;


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<Widget> pages = [
      HomeTabContent(
        onCategorySelected: (specialityId) {
          setState(() {
            _pendingSpecialityFilterId = specialityId;
            _currentIndex = 1;
          });
        },
      ),
      SearchTabContent(preSelectedSpecialityId: _pendingSpecialityFilterId),
      ChatHelpTabContent(
        onBack: () {
          setState(() {
          _currentIndex = 0;
          });
        },
      ),
      const SizedBox.shrink(),
      const ProfilePage(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 3) {
            context.go('/patient/token');
          } else {
            setState(() {
              if (index != 1) _pendingSpecialityFilterId = null;
              _currentIndex = index;
            });
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.teal,
        unselectedItemColor: isDark ? Colors.grey.shade500 : Colors.grey.shade400,
        backgroundColor: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
        elevation: 12,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.search_rounded), label: 'Search'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_rounded), label: 'Chat Help'),
          BottomNavigationBarItem(icon: Icon(Icons.format_list_numbered_rounded), label: 'Queue'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}

class SearchTabContent extends StatefulWidget {
  final String? preSelectedSpecialityId;
  const SearchTabContent({super.key, this.preSelectedSpecialityId});

  @override
  State<SearchTabContent> createState() => _SearchTabContentState();
}

class _SearchTabContentState extends State<SearchTabContent> {
  final DashboardService _backend = DashboardService();

  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> _specialities = [];

  String _searchQuery = '';
  String? _selectedSpecialityId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    if (widget.preSelectedSpecialityId != null) {
      _selectedSpecialityId = widget.preSelectedSpecialityId;
    }

    _fetchInitialData();
  }
  @override
  void didUpdateWidget(covariant SearchTabContent oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.preSelectedSpecialityId != oldWidget.preSelectedSpecialityId) {
      setState(() {
        _selectedSpecialityId = widget.preSelectedSpecialityId;
      });
      _performSearch();
    }
  }


  Future<void> _fetchInitialData() async {
    setState(() => _isLoading = true);
    final specs = await _backend.getSpecialities();
    List<Map<String, dynamic>> docs;

    if (_selectedSpecialityId != null) {
      docs = await _backend.searchDoctors('', specialityId: _selectedSpecialityId);
    } else {
      docs = await _backend.getAllDoctors();
    }

    if (mounted) {
      setState(() {
        _specialities = specs;
        _searchResults = docs;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String val) {
    _searchQuery = val;
    _performSearch();
  }

  void _onSpecialitySelected(String? id) {
    setState(() {
      _selectedSpecialityId = id;
    });
    _performSearch();
  }

  Future<void> _performSearch() async {
    setState(() => _isLoading = true);

    List<Map<String, dynamic>> results;

    if (_searchQuery.trim().isEmpty && _selectedSpecialityId == null) {
      results = await _backend.getAllDoctors();
    }
    else if (_searchQuery.trim().isEmpty && _selectedSpecialityId != null) {
      results = await _backend.getAllDoctors(specialityId: _selectedSpecialityId);
    }
    else {
      results = await _backend.searchDoctors(
          _searchQuery,
          specialityId: _selectedSpecialityId
      );
    }

    if (mounted) {
      setState(() {
        _searchResults = results;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: PatientTheme.buildStandardAppBar(context, 'Find Doctor'),
      body: Container(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: TextField(
                onChanged: _onSearchChanged,
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  hintText: 'Search doctor by name or Speciality',
                  hintStyle: TextStyle(color: Colors.grey.shade400),
                  prefixIcon: const Icon(Icons.search_rounded, color: Colors.teal),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF334155) : Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),

            if (_specialities.isNotEmpty)
              SizedBox(
                height: 50,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _specialities.length + 1,
                  itemBuilder: (context, i) {
                    final isAllOption = i == 0;
                    final specId = isAllOption ? null : _specialities[i - 1]['id'].toString();
                    final specName = isAllOption ? 'All Specialists' : _specialities[i - 1]['name'].toString();
                    final isSelected = _selectedSpecialityId == specId;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(specName),
                        selected: isSelected,
                        selectedColor: Colors.teal,
                        backgroundColor: isDark ? PatientTheme.cardDark : Colors.white,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : (isDark ? Colors.grey.shade300 : Colors.grey.shade700),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        side: BorderSide(color: isSelected ? Colors.teal : (isDark ? Colors.transparent : Colors.grey.shade200)),
                        onSelected: (selected) {
                          if (selected) _onSpecialitySelected(specId);
                        },
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 10),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.teal))
                  : _searchResults.isEmpty
                  ? Center(child: Text('No doctors found.', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)))
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                itemCount: _searchResults.length,
                itemBuilder: (context, i) {
                  final doc = _searchResults[i];
                  final String docName = doc['name'] ?? 'Dr. Specialist';

                  String docDept = 'General Consultation';
                  if (doc['specialities'] != null && doc['specialities']['name'] != null) {
                    docDept = doc['specialities']['name'];
                  } else if (doc['dept'] != null) {
                    docDept = doc['dept'];
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isDark ? PatientTheme.cardDark : PatientTheme.cardLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: isDark ? Colors.transparent : Colors.grey.shade100),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        if (doc['id'] != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PatientDoctorProfileScreen(
                                doctorId: doc['id'].toString(),
                              ),
                            ),
                          );
                        }
                      },
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.teal.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person_rounded, color: Colors.teal),
                        ),
                        title: Text(
                          docName,
                          style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? PatientTheme.textDark : PatientTheme.textLight),
                        ),
                        subtitle: Text(
                          docDept,
                          style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.teal.shade700, fontWeight: FontWeight.w500),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                      ),
                    ),
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}

class ChatHelpTabContent extends StatefulWidget {
  final VoidCallback? onBack;
  const ChatHelpTabContent({super.key, this.onBack});

  @override
  State<ChatHelpTabContent> createState() => _ChatHelpTabContentState();
}

class _ChatHelpTabContentState extends State<ChatHelpTabContent> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final _msgController = TextEditingController();
  final _scrollController = ScrollController();

  late final String myId;
  late final Stream<List<Map<String, dynamic>>> _messagesStream;
  String? _supportDeskId;

  @override
  void initState() {
    super.initState();
    myId = _supabase.auth.currentUser?.id ?? '';
    _messagesStream = _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: true);

    _resolveSupportId();
  }

  Future<void> _resolveSupportId() async {
    try {
      final admin = await _supabase.from('admins').select('id').limit(1).maybeSingle();
      if (!mounted) return;

      if (admin != null) {
        setState(() {
          _supportDeskId = admin['id'].toString();
        });
        return;
      }
      final existing = await _supabase.from('messages').select('receiver_id').eq('sender_id', myId).limit(1).maybeSingle();
      if (!mounted) return;
      if (existing != null) {
        setState(() {
          _supportDeskId = existing['receiver_id'].toString();
        });
      }
    } catch (e) {
      debugPrint('Error resolving support ID: $e');
    }
  }

  void _send() async {
    if (_supportDeskId == null) await _resolveSupportId();

    final text = _msgController.text.trim();
    if (text.isEmpty || myId.isEmpty || _supportDeskId == null) return;

    _msgController.clear();

    try {
      await _supabase.from('messages').insert({
        'sender_id': myId,
        'receiver_id': _supportDeskId,
        'content': text,
      });
      _scrollToBottom();
    } catch (e) {
      debugPrint('Chat Send Error: $e');
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        debugPrint("Scroll omitted: Controller is currently unattached.");
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? PatientTheme.bgDark : PatientTheme.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF13132A) : Colors.teal,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else if (context.canPop()) {
              context.pop();
            }
          },
        ),
        title: const Text(
          'Live Support',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return Center(child: CircularProgressIndicator(color: isDark ? Colors.purpleAccent : Colors.teal));
                final msgs = snapshot.data!.where((m) => m['sender_id'] == myId || m['receiver_id'] == myId).toList();

                WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                if (msgs.isEmpty) {
                  return Center(
                      child: Text(
                          _supportDeskId == null ? 'Connecting to support...' : 'Start a conversation with the support desk.',
                          style: const TextStyle(color: Colors.grey)
                      )
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(20),
                  itemCount: msgs.length,
                  itemBuilder: (context, i) {
                    final msg = msgs[i];
                    final isMe = msg['sender_id'] == myId;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isMe
                              ? Colors.teal
                              : (isDark ? PatientTheme.cardDark : Colors.white),
                          borderRadius: BorderRadius.only(
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(isMe ? 16 : 4),
                            bottomRight: Radius.circular(isMe ? 4 : 16),
                            topLeft: const Radius.circular(16),
                          ),
                          border: isMe ? null : Border.all(color: isDark ? Colors.transparent : Colors.grey.shade200),
                        ),
                        child: Text(
                          msg['content'] ?? '',
                          style: TextStyle(
                              fontSize: 14,
                              color: isMe ? Colors.white : (isDark ? Colors.white : const Color(0xFF1E293B))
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
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: isDark ? PatientTheme.bgDark : Colors.white,
              border: Border(top: BorderSide(color: isDark ? Colors.transparent : Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgController,
                    onSubmitted: (_) => _send(),
                    style: TextStyle(color: isDark ? Colors.white : Colors.black),
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                      filled: true,
                      fillColor: isDark ? PatientTheme.cardDark : Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _send,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Colors.teal,
                      shape: BoxShape.circle,
                    ),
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

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}