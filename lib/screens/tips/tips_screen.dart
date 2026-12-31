import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/personal_note.dart';
import '../../models/public_tip.dart';
import '../../services/database_helper.dart';
import '../../services/firebase_bootstrap.dart';
import '../../services/firebase_tips_service.dart';
import '../../services/public_tips_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/bengali_format.dart';
import '../../utils/constants.dart';
import '../../widgets/disclaimer_banner.dart';
import '../../widgets/empty_state_card.dart';

class TipsScreen extends StatefulWidget {
  final VoidCallback? onNotesChanged;

  const TipsScreen({super.key, this.onNotesChanged});

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Public tips state
  final TextEditingController _publicSearchCtrl = TextEditingController();
  List<PublicTip> _publicTips = [];
  DateTime? _publicFetchedAt;
  bool _publicFromCache = true;
  bool _publicLoading = true;
  String? _publicError;
  String _publicCategory = 'সব';

  // Personal notes state
  final TextEditingController _noteSearchCtrl = TextEditingController();
  List<PersonalNote> _notes = [];
  bool _notesLoading = true;
  String _noteCategory = 'সব';

  bool get _isAdmin => FirebaseTipsService.instance.isAdmin;

  void _onAdminChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    FirebaseTipsService.instance.isAdminNotifier.addListener(_onAdminChanged);
    _initPublicTips();
    _loadNotes();
  }

  @override
  void dispose() {
    FirebaseTipsService.instance.isAdminNotifier
        .removeListener(_onAdminChanged);
    _tabController.dispose();
    _publicSearchCtrl.dispose();
    _noteSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initPublicTips() async {
    final cached = PublicTipsService.instance.loadCachedTips();
    if (mounted) {
      setState(() {
        _publicTips = cached.tips;
        _publicFetchedAt = cached.fetchedAt;
        _publicFromCache = true;
        _publicLoading = cached.tips.isEmpty;
      });
    }
    await _refreshPublicTips(silentIfCached: cached.tips.isEmpty);
  }

  Future<void> _refreshPublicTips({bool silentIfCached = false}) async {
    if (!silentIfCached && mounted) {
      setState(() {
        _publicLoading = _publicTips.isEmpty;
        _publicError = null;
      });
    }
    final result = await FirebaseTipsService.instance.fetchPublicTips();
    if (!mounted) return;
    setState(() {
      _publicTips = result.tips;
      _publicFetchedAt = result.fetchedAt;
      _publicFromCache = result.fromCache;
      _publicError = result.errorMessage;
      _publicLoading = false;
    });
  }

  Future<void> _loadNotes() async {
    final items = await DatabaseHelper.instance.getPersonalNotes();
    if (!mounted) return;
    setState(() {
      _notes = items;
      _notesLoading = false;
    });
  }

  List<String> get _availablePublicCategories {
    final categories = <String>{'সব', ...AppConstants.publicTipCategories};
    for (final tip in _publicTips) {
      if (tip.category.isNotEmpty) {
        categories.add(tip.category);
      }
    }
    return categories.toList();
  }

  List<PublicTip> get _filteredPublicTips {
    final query = _publicSearchCtrl.text.trim().toLowerCase();
    return _publicTips.where((tip) {
      final matchesCategory =
          _publicCategory == 'সব' || tip.category == _publicCategory;
      if (!matchesCategory) return false;
      if (query.isEmpty) return true;
      return tip.title.toLowerCase().contains(query) ||
          tip.content.toLowerCase().contains(query) ||
          tip.category.toLowerCase().contains(query) ||
          tip.author.toLowerCase().contains(query);
    }).toList();
  }

  List<PersonalNote> get _filteredNotes {
    final query = _noteSearchCtrl.text.trim().toLowerCase();
    return _notes.where((note) {
      final matchesCategory =
          _noteCategory == 'সব' || note.category == _noteCategory;
      if (!matchesCategory) return false;
      if (query.isEmpty) return true;
      return note.title.toLowerCase().contains(query) ||
          note.content.toLowerCase().contains(query) ||
          note.category.toLowerCase().contains(query);
    }).toList();
  }

  Color _categoryColor(AppPalette p, String category) {
    switch (category) {
      case 'ত্বকের যত্ন':
        return p.primary;
      case 'খাবার/ট্রিগার':
        return p.severityModerate;
      case 'ঘুম ও চাপ':
        return p.info;
      case 'ডাক্তারের পরামর্শ':
        return p.severityLow;
      default:
        return p.accent;
    }
  }

  Color _categoryBg(AppPalette p, String category) {
    switch (category) {
      case 'ত্বকের যত্ন':
        return p.primaryLight;
      case 'খাবার/ট্রিগার':
        return p.severityModerateBg;
      case 'ঘুম ও চাপ':
        return p.infoBg;
      case 'ডাক্তারের পরামর্শ':
        return p.severityLowBg;
      default:
        return p.accentLight;
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final p = context.palette;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: isError ? p.danger : p.snackBarBg,
        content: Text(
          message,
          style: TextStyle(color: isError ? Colors.white : p.snackBarFg),
        ),
      ),
    );
  }

  Future<bool> _openGitHubTipsEditor() async {
    final uri = Uri.parse(AppConstants.tipsGitHubEditUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) {
        _showSnack(
          'GitHub এডিটর খোলা হচ্ছে—public/tips.json-এর tips তালিকায় JSON পেস্ট করে কমিট করুন।',
        );
        return true;
      }
    } catch (_) {
      // Fall through to clipboard fallback below.
    }

    try {
      await Clipboard.setData(
        const ClipboardData(text: AppConstants.tipsGitHubEditUrl),
      );
      _showSnack('ব্রাউজার খোলা যায়নি—GitHub এডিট লিংক কপি করা হয়েছে।');
    } catch (_) {
      _showSnack(
        'ব্রাউজার খোলা যায়নি এবং লিংক কপি করা সম্ভব হয়নি।',
        isError: true,
      );
    }
    return false;
  }

  Future<void> _openAuthorPublishHelper() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AuthorPublishHelperSheet(
        onOpenGitHubEditor: _openGitHubTipsEditor,
        onShowFeedback: _showSnack,
      ),
    );
  }

  Future<void> _openAdminLogin() async {
    if (!FirebaseTipsService.instance.isAvailable) {
      final initFailed = FirebaseTipsService.instance.initFailed;
      final missingKeys = FirebaseTipsService.instance.missingConfigKeys;
      final hasBucket = FirebaseTipsService.instance.hasStorageBucket;
      final errorDetail = FirebaseTipsService.instance.initErrorDetail;

      await showDialog<void>(
        context: context,
        builder: (ctx) {
          final p = ctx.palette;
          return AlertDialog(
            title: Text(
              initFailed
                  ? 'Firebase চালু করা যায়নি'
                  : 'Firebase কনফিগার করা নেই',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    initFailed
                        ? 'এই বিল্ডে প্রয়োজনীয় FIREBASE_* কী পাওয়া গেছে, কিন্তু Firebase চালু হতে পারেনি। '
                            'GitHub Secrets/Variables-এর মানগুলো যাচাই করে নতুন Release APK বিল্ড করুন।'
                        : 'সরাসরি টিপস প্রকাশের জন্য এই বিল্ডে নিচের প্রয়োজনীয় FIREBASE_* কীগুলো পাওয়া যায়নি। '
                            'GitHub Settings → Secrets and variables → Actions-এ যুক্ত করে নতুন Release APK বিল্ড করুন।',
                    style: TextStyle(fontSize: 13.5, height: 1.45),
                  ),
                  SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (initFailed && errorDetail.isNotEmpty) ...[
                          Text(
                            'ত্রুটি কোড: $errorDetail',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: p.danger,
                            ),
                          ),
                          SizedBox(height: 8),
                        ],
                        if (!initFailed && missingKeys.isNotEmpty) ...[
                          Text(
                            'ফাঁকা থাকা আবশ্যক কী (${BnFormat.digits(missingKeys.length)}/৪):',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          SizedBox(height: 6),
                          ...missingKeys.map(
                            (key) => Padding(
                              padding: EdgeInsets.only(bottom: 3),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.cancel_outlined,
                                    size: 15,
                                    color: p.danger,
                                  ),
                                  SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      key,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontFamily: 'monospace',
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: 6),
                        ],
                        Row(
                          children: [
                            Icon(
                              hasBucket
                                  ? Icons.check_circle_outline
                                  : Icons.info_outline,
                              size: 15,
                              color: hasBucket ? p.severityLow : p.textMuted,
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${FirebaseBootstrap.keyStorageBucket}: '
                                '${hasBucket ? 'সেট করা আছে' : 'ফাঁকা (ঐচ্ছিক)'}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'বর্তমানে অ্যাপটি অফলাইন ক্যাশ, GitHub public/tips.json ও দৈনিক স্বয়ংক্রিয় টিপস ফিডে স্বাভাবিকভাবে চলছে।',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              if (!initFailed && missingKeys.isNotEmpty)
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: missingKeys.join('\n')),
                    );
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                    }
                    _showSnack('ফাঁকা FIREBASE_* কী-এর নামগুলো কপি করা হয়েছে।');
                  },
                  icon: const Icon(Icons.copy_outlined, size: 17),
                  label: const Text('কী-এর নাম কপি করুন'),
                ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('ঠিক আছে'),
              ),
            ],
          );
        },
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _AdminLoginDialog(),
    );
    if (ok == true && mounted) {
      _showSnack('অ্যাডমিন হিসেবে লগইন সফল হয়েছে।');
      await _refreshPublicTips(silentIfCached: true);
    }
  }

  Future<void> _signOutAdmin() async {
    await FirebaseTipsService.instance.signOutAdmin();
    if (!mounted) return;
    _showSnack('অ্যাডমিন অ্যাকাউন্ট থেকে লগআউট হয়েছে।');
  }

  Future<void> _openAdminTipEditor({PublicTip? existing}) async {
    if (!_isAdmin) {
      _showSnack('শুধুমাত্র অনুমোদিত অ্যাডমিন টিপস প্রকাশ করতে পারবেন।',
          isError: true);
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AdminTipEditorSheet(existing: existing),
    );
    if (saved == true && mounted) {
      _showSnack(existing == null
          ? 'নতুন টিপস সরাসরি প্রকাশিত হয়েছে।'
          : 'টিপস সফলভাবে আপডেট হয়েছে।');
      await _refreshPublicTips(silentIfCached: true);
    }
  }

  Future<void> _deletePublicTip(PublicTip tip) async {
    if (!_isAdmin) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('টিপস মুছে ফেলবেন?'),
        content: Text('"${tip.title}" সবার টিপস থেকে স্থায়ীভাবে মুছে যাবে।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('মুছে ফেলুন'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await FirebaseTipsService.instance.deleteTip(tip.id);
      if (!mounted) return;
      _showSnack('টিপসটি মুছে ফেলা হয়েছে।');
      await _refreshPublicTips(silentIfCached: true);
    } on FirebaseTipsException catch (e) {
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _openNoteEditor({PersonalNote? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    var selectedCategory =
        (existing != null && AppConstants.noteCategories.contains(existing.category))
            ? existing.category
            : AppConstants.noteCategories.first;
    var isPinned = existing?.isPinned ?? false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final p = ctx.palette;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        existing == null ? 'নতুন ব্যক্তিগত নোট' : 'নোট সম্পাদনা',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      SizedBox(height: 12),
                      TextField(
                        controller: titleCtrl,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'শিরোনাম *',
                          hintText: 'যেমন: শীতের রাতের ময়েশ্চারাইজার নোট',
                        ),
                      ),
                      SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedCategory,
                        decoration: InputDecoration(
                          labelText: 'ক্যাটাগরি',
                          prefixIcon: Icon(Icons.label_outline, color: p.primary),
                        ),
                        items: AppConstants.noteCategories
                            .map((cat) => DropdownMenuItem(
                                  value: cat,
                                  child: Text(cat),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedCategory = val);
                          }
                        },
                      ),
                      SizedBox(height: 12),
                      TextField(
                        controller: contentCtrl,
                        minLines: 4,
                        maxLines: 8,
                        decoration: InputDecoration(
                          labelText: 'বিস্তারিত নোট *',
                          hintText:
                              'আপনার পর্যবেক্ষণ, উপকারী অভ্যাস বা ডাক্তারকে জিজ্ঞাসার প্রশ্ন লিখুন...',
                          alignLabelWithHint: true,
                        ),
                      ),
                      SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.symmetric(horizontal: 4),
                        secondary: Icon(
                          isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                          color: isPinned ? p.accent : p.textSecondary,
                        ),
                        title: Text(
                          'উপরে পিন করে রাখুন',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'গুরুত্বপূর্ণ নোট সবসময় তালিকার শীর্ষে থাকবে',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                        value: isPinned,
                        onChanged: (val) =>
                            setSheetState(() => isPinned = val),
                      ),
                      SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (titleCtrl.text.trim().isEmpty ||
                              contentCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'দয়া করে নোটের শিরোনাম ও বিস্তারিত উভয়ই লিখুন।',
                                ),
                              ),
                            );
                            return;
                          }
                          Navigator.of(ctx).pop(true);
                        },
                        icon: Icon(Icons.save_outlined, size: 20),
                        label: Text(
                          existing == null ? 'নোট সংরক্ষণ করুন' : 'আপডেট করুন',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == true) {
      final now = DateTime.now();
      final note = PersonalNote(
        id: existing?.id,
        title: titleCtrl.text.trim(),
        content: contentCtrl.text.trim(),
        category: selectedCategory,
        isPinned: isPinned,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      if (existing == null) {
        await DatabaseHelper.instance.insertPersonalNote(note);
        _showSnack('নতুন ব্যক্তিগত নোট সংরক্ষিত হয়েছে।');
      } else {
        await DatabaseHelper.instance.updatePersonalNote(note);
        _showSnack('নোট আপডেট করা হয়েছে।');
      }
      widget.onNotesChanged?.call();
      await _loadNotes();
    }

    titleCtrl.dispose();
    contentCtrl.dispose();
  }

  Future<void> _togglePin(PersonalNote note) async {
    final updated = note.copyWith(
      isPinned: !note.isPinned,
      updatedAt: DateTime.now(),
    );
    await DatabaseHelper.instance.updatePersonalNote(updated);
    widget.onNotesChanged?.call();
    await _loadNotes();
    _showSnack(updated.isPinned ? 'নোটটি পিন করা হয়েছে।' : 'পিন সরানো হয়েছে।');
  }

  Future<void> _deleteNote(PersonalNote note) async {
    if (note.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('নোট মুছে ফেলবেন?'),
        content: Text('"${note.title}" স্থায়ীভাবে মুছে যাবে।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('বাতিল'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('মুছে ফেলুন'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await DatabaseHelper.instance.deletePersonalNote(note.id!);
      widget.onNotesChanged?.call();
      await _loadNotes();
      _showSnack('নোটটি মুছে ফেলা হয়েছে।');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: Text('টিপস ও নোট'),
        actions: [
          if (_tabController.index == 0)
            PopupMenuButton<String>(
              tooltip: 'টিপস প্রকাশ ও রিফ্রেশ',
              icon: Icon(Icons.more_vert, color: p.textPrimary),
              onSelected: (value) {
                if (value == 'admin_publish') {
                  _openAdminTipEditor();
                } else if (value == 'admin_login') {
                  _openAdminLogin();
                } else if (value == 'admin_logout') {
                  _signOutAdmin();
                } else if (value == 'publish') {
                  _openAuthorPublishHelper();
                } else if (value == 'github') {
                  _openGitHubTipsEditor();
                } else if (value == 'refresh') {
                  _refreshPublicTips();
                }
              },
              itemBuilder: (_) => [
                if (_isAdmin) ...[
                  const PopupMenuItem(
                    value: 'admin_publish',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(Icons.add_comment_outlined),
                      title: Text('সরাসরি টিপস প্রকাশ করুন'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'admin_logout',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(Icons.logout_outlined),
                      title: Text('অ্যাডমিন লগআউট'),
                    ),
                  ),
                ] else
                  const PopupMenuItem(
                    value: 'admin_login',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(Icons.admin_panel_settings_outlined),
                      title: Text('অ্যাডমিন লগইন'),
                    ),
                  ),
                const PopupMenuItem(
                  value: 'publish',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(Icons.edit_note_outlined),
                    title: Text('লেখকের টিপস তৈরি ও প্রকাশ'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'github',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(Icons.open_in_new),
                    title: Text('GitHub এডিটর খুলুন'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'refresh',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(Icons.refresh),
                    title: Text('টিপস রিফ্রেশ করুন'),
                  ),
                ),
              ],
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: p.primary,
          labelColor: p.primaryDark,
          unselectedLabelColor: p.textSecondary,
          labelStyle: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
          tabs: const [
            Tab(text: 'সবার টিপস'),
            Tab(text: 'আমার নোট'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildPublicTipsTab(p),
                _buildMyNotesTab(p),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: const DisclaimerBanner(text: AppConstants.tipsDisclaimer),
            ),
          ),
        ],
      ),
      floatingActionButton: _tabController.index == 1
          ? FloatingActionButton.extended(
              onPressed: () => _openNoteEditor(),
              icon: Icon(Icons.note_add_outlined),
              label: Text('নতুন নোট'),
            )
          : (_isAdmin
              ? FloatingActionButton.extended(
                  onPressed: () => _openAdminTipEditor(),
                  icon: Icon(Icons.publish_outlined),
                  label: Text('টিপস প্রকাশ'),
                )
              : null),
    );
  }

  Widget _buildPublicTipsTab(AppPalette p) {
    final filtered = _filteredPublicTips;
    final categories = _availablePublicCategories;
    final updatedText = _publicFetchedAt != null
        ? 'সর্বশেষ আপডেট: ${BnFormat.dateShort(_publicFetchedAt!)}, ${BnFormat.time12(_publicFetchedAt!.hour, _publicFetchedAt!.minute)}'
        : '';

    return RefreshIndicator(
      color: p.primary,
      backgroundColor: p.surfaceElevated,
      onRefresh: () => _refreshPublicTips(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 12, 16, _isAdmin ? 88 : 24),
        children: [
          if (_isAdmin) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: p.primarySoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 18,
                    color: p.primaryDark,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      FirebaseTipsService.instance.adminEmail.isNotEmpty
                          ? 'অ্যাডমিন মোড: ${FirebaseTipsService.instance.adminEmail}'
                          : 'অ্যাডমিন মোড সক্রিয়',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.primaryDark,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _signOutAdmin,
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text('লগআউট', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
          TextField(
            controller: _publicSearchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'টিপস খুঁজুন...',
              prefixIcon: Icon(Icons.search, color: p.textSecondary),
              suffixIcon: _publicSearchCtrl.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'মুছুন',
                      icon: Icon(Icons.close, color: p.textMuted),
                      onPressed: () {
                        _publicSearchCtrl.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
          ),
          SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final cat = categories[idx];
                return ChoiceChip(
                  label: Text(cat),
                  selected: _publicCategory == cat,
                  onSelected: (_) => setState(() => _publicCategory = cat),
                );
              },
            ),
          ),
          if (updatedText.isNotEmpty ||
              (_publicError != null && _publicTips.isNotEmpty)) ...[
            SizedBox(height: 10),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _publicError != null ? p.infoBg : p.primarySoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _publicError != null
                      ? p.info.withValues(alpha: 0.3)
                      : p.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _publicError != null
                        ? (_publicError!.contains('HTTP') ||
                                _publicError!.contains('পড়তে সমস্যা')
                            ? Icons.cloud_off_outlined
                            : Icons.wifi_off_rounded)
                        : (_publicFromCache
                            ? Icons.offline_pin_outlined
                            : Icons.cloud_done_outlined),
                    size: 16,
                    color: _publicError != null ? p.info : p.primaryDark,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _publicError ??
                          (_publicFromCache
                              ? 'অফলাইন ক্যাশ • $updatedText'
                              : updatedText),
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                  if (_publicError != null)
                    TextButton(
                      onPressed: () => _refreshPublicTips(),
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'আবার চেষ্টা',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ],
          SizedBox(height: 14),
          if (_publicLoading)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator(color: p.primary)),
            )
          else if (_publicTips.isEmpty)
            EmptyStateCard(
              icon: Icons.cloud_off_outlined,
              title: _publicError != null
                  ? 'টিপস লোড করা যায়নি'
                  : 'এখনো কোনো পাবলিক টিপস নেই',
              subtitle: _publicError ??
                  'টেনে রিফ্রেশ করুন অথবা পরে আবার চেষ্টা করুন।',
              actionLabel: 'আবার চেষ্টা করুন',
              onAction: () => _refreshPublicTips(),
            )
          else if (filtered.isEmpty)
            EmptyStateCard(
              icon: Icons.search_off_outlined,
              title: 'কোনো টিপস পাওয়া যায়নি',
              subtitle: 'অন্য শব্দ দিয়ে খুঁজুন বা "সব" ক্যাটাগরি বেছে নিন।',
            )
          else
            ...filtered.map(
              (tip) => Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: _buildPublicTipCard(p, tip),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPublicTipCard(AppPalette p, PublicTip tip) {
    final badgeColor = _categoryColor(p, tip.category);
    final badgeBg = _categoryBg(p, tip.category);
    final parsedDate =
        tip.date.isNotEmpty ? DateTime.tryParse(tip.date) : null;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          tip.category,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                          ),
                        ),
                      ),
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: tip.isAuto ? p.primarySoft : p.accentLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: tip.isAuto
                                ? p.primary.withValues(alpha: 0.25)
                                : p.accent.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              tip.isAuto
                                  ? Icons.auto_awesome_outlined
                                  : Icons.verified_outlined,
                              size: 11,
                              color: tip.isAuto ? p.primaryDark : p.accentText,
                            ),
                            SizedBox(width: 3),
                            Text(
                              tip.sourceLabel,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color:
                                    tip.isAuto ? p.primaryDark : p.accentText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (parsedDate != null) ...[
                  SizedBox(width: 8),
                  Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Text(
                      BnFormat.dateShort(parsedDate),
                      style: TextStyle(fontSize: 11.5, color: p.textMuted),
                    ),
                  ),
                ],
                if (_isAdmin && tip.id.isNotEmpty) ...[
                  SizedBox(width: 2),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    icon: Icon(Icons.more_vert, color: p.textSecondary),
                    tooltip: 'অ্যাডমিন অপশন',
                    onSelected: (value) {
                      if (value == 'edit') {
                        _openAdminTipEditor(existing: tip);
                      } else if (value == 'delete') {
                        _deletePublicTip(tip);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('সম্পাদনা করুন'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('মুছে ফেলুন'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            SizedBox(height: 8),
            Text(
              tip.title,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
                height: 1.35,
              ),
            ),
            SizedBox(height: 5),
            Text(
              tip.content,
              style: TextStyle(
                fontSize: 13.5,
                color: p.textSecondary,
                height: 1.5,
              ),
            ),
            if (tip.author.isNotEmpty) ...[
              SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.menu_book_outlined, size: 14, color: p.textMuted),
                  SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      tip.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMyNotesTab(AppPalette p) {
    final filtered = _filteredNotes;
    final categories = ['সব', ...AppConstants.noteCategories];

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 88),
      children: [
        TextField(
          controller: _noteSearchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'আমার নোট খুঁজুন...',
            prefixIcon: Icon(Icons.search, color: p.textSecondary),
            suffixIcon: _noteSearchCtrl.text.isNotEmpty
                ? IconButton(
                    tooltip: 'মুছুন',
                    icon: Icon(Icons.close, color: p.textMuted),
                    onPressed: () {
                      _noteSearchCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
          ),
        ),
        SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final cat = categories[idx];
              return ChoiceChip(
                label: Text(cat),
                selected: _noteCategory == cat,
                onSelected: (_) => setState(() => _noteCategory = cat),
              );
            },
          ),
        ),
        SizedBox(height: 14),
        if (_notesLoading)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator(color: p.primary)),
          )
        else if (_notes.isEmpty)
          EmptyStateCard(
            icon: Icons.sticky_note_2_outlined,
            title: 'এখনো কোনো ব্যক্তিগত নোট নেই',
            subtitle:
                'আপনার জন্য উপকারী টিপস, ঘরোয়া যত্নের রুটিন বা ডাক্তারের সাথে আলোচনার প্রশ্ন লিখে রাখুন। এগুলো অফলাইনে ও Google Drive ব্যাকআপে সংরক্ষিত থাকবে।',
            actionLabel: 'প্রথম নোট লিখুন',
            onAction: () => _openNoteEditor(),
          )
        else if (filtered.isEmpty)
          EmptyStateCard(
            icon: Icons.search_off_outlined,
            title: 'মিল থাকা কোনো নোট নেই',
            subtitle: 'অন্য শব্দ দিয়ে খুঁজুন বা ফিল্টার পরিবর্তন করুন।',
          )
        else
          ...filtered.map(
            (note) => Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: _buildPersonalNoteCard(p, note),
            ),
          ),
      ],
    );
  }

  Widget _buildPersonalNoteCard(AppPalette p, PersonalNote note) {
    final badgeColor = _categoryColor(p, note.category);
    final badgeBg = _categoryBg(p, note.category);

    return Card(
      shape: note.isPinned
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
            )
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openNoteEditor(existing: note),
        child: Padding(
          padding: EdgeInsets.fromLTRB(15, 13, 8, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      note.category,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ),
                  if (note.isPinned) ...[
                    SizedBox(width: 6),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.accentLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.push_pin, size: 12, color: p.accent),
                          SizedBox(width: 3),
                          Text(
                            'পিন করা',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.accentText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Spacer(),
                  IconButton(
                    tooltip: note.isPinned ? 'পিন সরান' : 'পিন করুন',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                      size: 19,
                      color: note.isPinned ? p.accent : p.textMuted,
                    ),
                    onPressed: () => _togglePin(note),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, size: 20, color: p.textSecondary),
                    onSelected: (value) {
                      if (value == 'edit') _openNoteEditor(existing: note);
                      if (value == 'pin') _togglePin(note);
                      if (value == 'delete') _deleteNote(note);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'edit', child: Text('সম্পাদনা করুন')),
                      PopupMenuItem(
                        value: 'pin',
                        child: Text(note.isPinned ? 'পিন সরান' : 'পিন করুন'),
                      ),
                      PopupMenuItem(value: 'delete', child: Text('মুছে ফেলুন')),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.only(right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                        height: 1.35,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      note.content,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: p.textSecondary,
                        height: 1.48,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'হালনাগাদ: ${BnFormat.relativeDate(note.updatedAt)}, ${BnFormat.time12(note.updatedAt.hour, note.updatedAt.minute)}',
                      style: TextStyle(fontSize: 11.5, color: p.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthorPublishHelperSheet extends StatefulWidget {
  final Future<bool> Function() onOpenGitHubEditor;
  final void Function(String message, {bool isError}) onShowFeedback;

  const _AuthorPublishHelperSheet({
    required this.onOpenGitHubEditor,
    required this.onShowFeedback,
  });

  @override
  State<_AuthorPublishHelperSheet> createState() =>
      _AuthorPublishHelperSheetState();
}

class _AuthorPublishHelperSheetState extends State<_AuthorPublishHelperSheet> {
  static const String _defaultAuthor = 'সোরিয়াসিস সহায়িকা টিম';

  late final String _todayIso;
  late final String _generatedId;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late final TextEditingController _authorCtrl;

  String _selectedCategory = AppConstants.publicTipCategories.first;
  String? _titleError;
  String? _bodyError;
  bool _copied = false;
  String? _statusMessage;
  bool _statusIsError = false;
  bool _statusIsInfo = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _todayIso = BnFormat.dateIso(now);
    final suffix =
        (now.millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');
    _generatedId = 'manual-${_todayIso.replaceAll('-', '')}-$suffix';
    _titleCtrl = TextEditingController();
    _bodyCtrl = TextEditingController();
    _authorCtrl = TextEditingController(text: _defaultAuthor);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _authorCtrl.dispose();
    super.dispose();
  }

  PublicTip _buildPreviewTip() {
    final author = _authorCtrl.text.trim();
    return PublicTip(
      id: _generatedId,
      category: _selectedCategory,
      title: _titleCtrl.text.trim(),
      content: _bodyCtrl.text.trim(),
      author: author.isEmpty ? _defaultAuthor : author,
      source: 'manual',
      date: _todayIso,
    );
  }

  void _onFieldChanged({bool clearTitle = false, bool clearBody = false}) {
    setState(() {
      if (clearTitle) _titleError = null;
      if (clearBody) _bodyError = null;
      _copied = false;
      _statusMessage = null;
      _statusIsError = false;
      _statusIsInfo = false;
    });
  }

  Future<void> _copyJson() async {
    final titleEmpty = _titleCtrl.text.trim().isEmpty;
    final bodyEmpty = _bodyCtrl.text.trim().isEmpty;
    if (titleEmpty || bodyEmpty) {
      setState(() {
        _titleError = titleEmpty ? 'টিপসের শিরোনাম লিখুন।' : null;
        _bodyError = bodyEmpty ? 'টিপসের বিস্তারিত লিখুন।' : null;
        _copied = false;
        _statusMessage = 'JSON কপি করার আগে শিরোনাম ও বিস্তারিত পূরণ করুন।';
        _statusIsError = true;
        _statusIsInfo = false;
      });
      return;
    }

    final jsonText = _buildPreviewTip().toFormattedJson();
    try {
      await Clipboard.setData(ClipboardData(text: jsonText));
      if (!mounted) return;
      const msg =
          'ফরম্যাট করা JSON কপি হয়েছে। GitHub এডিটরে public/tips.json-এর tips তালিকায় পেস্ট করুন।';
      setState(() {
        _copied = true;
        _statusMessage = msg;
        _statusIsError = false;
        _statusIsInfo = false;
      });
      widget.onShowFeedback(msg);
    } catch (_) {
      if (!mounted) return;
      const errMsg = 'ক্লিপবোর্ডে JSON কপি করা যায়নি। আবার চেষ্টা করুন।';
      setState(() {
        _copied = false;
        _statusMessage = errMsg;
        _statusIsError = true;
        _statusIsInfo = false;
      });
      widget.onShowFeedback(errMsg, isError: true);
    }
  }

  Future<void> _openEditor() async {
    final launched = await widget.onOpenGitHubEditor();
    if (!mounted) return;
    setState(() {
      _statusMessage = launched
          ? 'GitHub এডিটর খোলা হয়েছে—public/tips.json-এর tips তালিকায় কপি করা JSON পেস্ট করে কমিট করুন।'
          : 'ব্রাউজার খোলা যায়নি—GitHub এডিট লিংক ক্লিপবোর্ডে কপি করা হয়েছে।';
      _statusIsError = false;
      _statusIsInfo = !launched;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final previewJson = _buildPreviewTip().toFormattedJson();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: p.accentLight,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.edit_note_outlined,
                      color: p.accentText,
                      size: 22,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'লেখকের টিপস তৈরি ও প্রকাশ',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'বন্ধ করুন',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: p.textSecondary),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Text(
                'কোনো টোকেন বা পাসওয়ার্ড অ্যাপে সংরক্ষিত থাকে না। টিপস লিখে JSON কপি করুন, তারপর GitHub ওয়েব এডিটরে public/tips.json-এ যোগ করে কমিট করুন।',
                style: TextStyle(
                  fontSize: 12.5,
                  color: p.textSecondary,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _onFieldChanged(clearTitle: true),
                decoration: InputDecoration(
                  labelText: 'টিপসের শিরোনাম *',
                  hintText: 'যেমন: বর্ষায় ত্বকের ভাঁজ শুষ্ক রাখুন',
                  errorText: _titleError,
                ),
              ),
              SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'ক্যাটাগরি',
                  prefixIcon: Icon(Icons.label_outline, color: p.primary),
                ),
                items: AppConstants.publicTipCategories
                    .map((cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(cat),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    _selectedCategory = val;
                    _onFieldChanged();
                  }
                },
              ),
              SizedBox(height: 10),
              TextField(
                controller: _bodyCtrl,
                minLines: 3,
                maxLines: 6,
                onChanged: (_) => _onFieldChanged(clearBody: true),
                decoration: InputDecoration(
                  labelText: 'টিপসের বিস্তারিত *',
                  hintText: 'সাধারণ সচেতনতামূলক পরামর্শ লিখুন...',
                  alignLabelWithHint: true,
                  errorText: _bodyError,
                ),
              ),
              SizedBox(height: 10),
              TextField(
                controller: _authorCtrl,
                onChanged: (_) => _onFieldChanged(),
                decoration: InputDecoration(
                  labelText: 'লেখকের নাম',
                  hintText: _defaultAuthor,
                  prefixIcon: Icon(Icons.person_outline, color: p.primary),
                ),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'JSON প্রিভিউ (public/tips.json)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.accentLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: p.accent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      'লেখকের টিপস',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: p.accentText,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Container(
                constraints: BoxConstraints(maxHeight: 190),
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    previewJson,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontFamilyFallback: const [AppTheme.fontFamily],
                      fontSize: 11.5,
                      color: p.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 6),
              Text(
                'কপি করা অবজেক্টটি public/tips.json-এর "tips": [ ... ] তালিকায় কমা (,) দিয়ে যুক্ত করুন।',
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.textMuted,
                  height: 1.35,
                ),
              ),
              if (_statusMessage != null) ...[
                SizedBox(height: 10),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: _statusIsError
                        ? p.severityHighBg
                        : (_statusIsInfo ? p.infoBg : p.severityLowBg),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (_statusIsError
                              ? p.danger
                              : (_statusIsInfo ? p.info : p.severityLow))
                          .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _statusIsError
                            ? Icons.error_outline
                            : (_statusIsInfo
                                ? Icons.info_outline
                                : Icons.check_circle_outline),
                        size: 16,
                        color: _statusIsError
                            ? p.danger
                            : (_statusIsInfo ? p.info : p.severityLow),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _copyJson,
                icon: Icon(
                  _copied ? Icons.check_rounded : Icons.copy_outlined,
                  size: 19,
                ),
                label: Text(_copied ? 'JSON কপি হয়েছে' : 'JSON কপি করুন'),
              ),
              SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _openEditor,
                icon: Icon(Icons.open_in_new, size: 19),
                label: Text('GitHub এডিটর খুলুন'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminLoginDialog extends StatefulWidget {
  const _AdminLoginDialog();

  @override
  State<_AdminLoginDialog> createState() => _AdminLoginDialogState();
}

class _AdminLoginDialogState extends State<_AdminLoginDialog> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  bool _submitting = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'ইমেইল ও পাসওয়ার্ড উভয়ই দিন।');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await FirebaseTipsService.instance.signInAdmin(
        email: email,
        password: password,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FirebaseTipsException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.admin_panel_settings_outlined, color: p.primary),
          SizedBox(width: 8),
          const Expanded(child: Text('অ্যাডমিন লগইন')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'সরাসরি সবার টিপস প্রকাশ, সম্পাদনা ও মুছতে অনুমোদিত Firebase অ্যাডমিন অ্যাকাউন্ট দিয়ে লগইন করুন।',
              style: TextStyle(
                fontSize: 12.5,
                color: p.textSecondary,
                height: 1.4,
              ),
            ),
            SizedBox(height: 14),
            TextField(
              controller: _emailCtrl,
              enabled: !_submitting,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'অ্যাডমিন ইমেইল',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            SizedBox(height: 10),
            TextField(
              controller: _passwordCtrl,
              enabled: !_submitting,
              obscureText: _obscurePassword,
              onSubmitted: (_) => _submitting ? null : _submit(),
              decoration: InputDecoration(
                labelText: 'পাসওয়ার্ড',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'পাসওয়ার্ড দেখুন' : 'লুকান',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            if (_error != null) ...[
              SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                decoration: BoxDecoration(
                  color: p.severityHighBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: p.danger.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, size: 17, color: p.danger),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SelectableText(
                        _error!,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.danger,
                          fontWeight: FontWeight.w600,
                          height: 1.38,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'এরর কপি করুন',
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.copy_outlined,
                        size: 16,
                        color: p.danger,
                      ),
                      onPressed: () async {
                        final msg = _error;
                        if (msg == null || msg.isEmpty) return;
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(ClipboardData(text: msg));
                        if (!mounted) return;
                        messenger
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              backgroundColor: p.snackBarBg,
                              content: Text(
                                'এরর বার্তা কপি হয়েছে।',
                                style: TextStyle(color: p.snackBarFg),
                              ),
                            ),
                          );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('বাতিল'),
        ),
        ElevatedButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: p.onPrimary,
                  ),
                )
              : const Text('লগইন করুন'),
        ),
      ],
    );
  }
}

class _AdminTipEditorSheet extends StatefulWidget {
  final PublicTip? existing;

  const _AdminTipEditorSheet({this.existing});

  @override
  State<_AdminTipEditorSheet> createState() => _AdminTipEditorSheetState();
}

class _AdminTipEditorSheetState extends State<_AdminTipEditorSheet> {
  static const String _defaultAuthor = 'সোরিয়াসিস সহায়িকা টিম';

  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  late final TextEditingController _authorCtrl;
  late String _category;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _contentCtrl = TextEditingController(text: e?.content ?? '');
    _authorCtrl = TextEditingController(
      text: (e?.author.isNotEmpty ?? false) ? e!.author : _defaultAuthor,
    );
    _category =
        (e != null && AppConstants.publicTipCategories.contains(e.category))
            ? e.category
            : AppConstants.publicTipCategories.first;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    _authorCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final content = _contentCtrl.text.trim();
    final author = _authorCtrl.text.trim();
    if (title.isEmpty || content.isEmpty) {
      setState(() => _error = 'টিপসের শিরোনাম ও বিস্তারিত উভয়ই লিখুন।');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final todayIso = BnFormat.dateIso(DateTime.now());
      if (_isEditing) {
        final updated = widget.existing!.copyWith(
          title: title,
          content: content,
          category: _category,
          author: author.isEmpty ? _defaultAuthor : author,
          date: widget.existing!.date.isNotEmpty
              ? widget.existing!.date
              : todayIso,
        );
        await FirebaseTipsService.instance.updateTip(updated);
      } else {
        await FirebaseTipsService.instance.publishTip(
          title: title,
          content: content,
          category: _category,
          author: author.isEmpty ? _defaultAuthor : author,
          dateIso: todayIso,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FirebaseTipsException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'পাবলিক টিপস সম্পাদনা' : 'সরাসরি নতুন টিপস প্রকাশ',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: AppConstants.publicTipCategories.map((cat) {
                  return ChoiceChip(
                    label: Text(cat),
                    selected: _category == cat,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _category = cat),
                  );
                }).toList(),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'শিরোনাম *',
                  hintText: 'যেমন: শীতকালে ত্বকের আর্দ্রতা ধরে রাখুন',
                ),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _contentCtrl,
                enabled: !_saving,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'বিস্তারিত টিপস *',
                  hintText: 'সাধারণ ও নিরাপদ পরিচর্যার পরামর্শ লিখুন...',
                  alignLabelWithHint: true,
                ),
              ),
              SizedBox(height: 12),
              TextField(
                controller: _authorCtrl,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'লেখক / উৎস',
                ),
              ),
              if (_error != null) ...[
                SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.onPrimary,
                        ),
                      )
                    : Icon(_isEditing ? Icons.save_outlined : Icons.publish),
                label: Text(
                  _isEditing ? 'আপডেট প্রকাশ করুন' : 'সবার টিপসে প্রকাশ করুন',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
